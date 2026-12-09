#!/usr/bin/env bash
# ==============================================================================
# Synthetic Smoke & Post-Deployment Integration Test Suite (Nginx + Node API)
# ==============================================================================
# Usage:
#   ./scripts/post_deploy_test.sh <TARGET_URL>
# Examples:
#   ./scripts/post_deploy_test.sh http://127.0.0.1:8080
#   ./scripts/post_deploy_test.sh "https://${DOMAIN_NAME}"
# ==============================================================================

set -euo pipefail

TARGET_URL="${1:-}"
if [ -z "${TARGET_URL}" ]; then
  if [ -n "${DOMAIN_NAME:-}" ]; then
    TARGET_URL="https://${DOMAIN_NAME}"
  else
    echo "[-] Error: TARGET_URL argument (or DOMAIN_NAME env var) is required."
    exit 1
  fi
fi
TARGET_URL="${TARGET_URL%/}"

echo "=================================================================="
echo "[+] Starting Synthetic Probes on: ${TARGET_URL}"
echo "=================================================================="

# 1. Nginx Liveness Probe (/healthz)
echo "[+] Test 1: Checking /healthz nginx liveness probe..."
HEALTH_BODY=$(curl -fsS "${TARGET_URL}/healthz")
if ! grep -q '"status":"ok"' <<< "${HEALTH_BODY}"; then
  echo "[-] FAILED: /healthz payload unexpected: ${HEALTH_BODY}"
  exit 1
fi
echo "    PASS: /healthz returned 200 OK (${HEALTH_BODY})"

# 2. Upstream Node.js Readiness Probe (/readyz -> 127.0.0.1:3000/api/health)
echo "[+] Test 2: Checking /readyz upstream Node.js readiness probe..."
READY_BODY=$(curl -fsS "${TARGET_URL}/readyz")
if ! grep -q '"status":"ready"' <<< "${READY_BODY}"; then
  echo "[-] FAILED: /readyz payload unexpected: ${READY_BODY}"
  exit 1
fi
echo "    PASS: /readyz verified Node.js backend behind nginx (${READY_BODY})"

# 3. Root HTML Content & Zero mailto: Verification
echo "[+] Test 3: Verifying root HTML renders and contains no mailto: links..."
HTML_BODY=$(curl -fsS "${TARGET_URL}/")
if ! grep -q "<!DOCTYPE html>" <<< "${HTML_BODY}"; then
  echo "[-] FAILED: Root response did not return expected HTML document"
  exit 1
fi
if grep -qi "mailto:" <<< "${HTML_BODY}"; then
  echo "[-] FAILED: Unexpected mailto: link found in HTML"
  exit 1
fi
echo "    PASS: Root HTML rendered cleanly with zero mailto: links"

# 4. Security Headers & Server Banner Suppression
echo "[+] Test 4: Verifying security headers and hidden nginx version..."
HEADERS=$(curl -fsSI "${TARGET_URL}/")
for REQUIRED_HEADER in "x-content-type-options: nosniff" "x-frame-options: deny" "strict-transport-security:" "content-security-policy:"; do
  if ! grep -qi "${REQUIRED_HEADER}" <<< "${HEADERS}"; then
    echo "[-] FAILED: Missing expected security header: ${REQUIRED_HEADER}"
    exit 1
  fi
done
if grep -qiE '^server:.*nginx/[0-9]' <<< "${HEADERS}"; then
  echo "[-] FAILED: Nginx version banner is exposed in Server header"
  exit 1
fi
echo "    PASS: Security headers present (including CSP & HSTS) and nginx version hidden"

# 5. Static Assets Delivery (CSS, JS, Favicon)
echo "[+] Test 5: Verifying static assets (CSS, JS, SVG favicon)..."
for ASSET in "/css/styles.css" "/js/main.js" "/assets/favicon.svg"; do
  CODE=$(curl -s -o /dev/null -w "%{http_code}" "${TARGET_URL}${ASSET}")
  if [ "${CODE}" -ne 200 ]; then
    echo "[-] FAILED: ${ASSET} returned HTTP ${CODE} (expected 200)"
    exit 1
  fi
done
echo "    PASS: All static assets returned HTTP 200"

# 6. Dotfile Exposure Defense
echo "[+] Test 6: Verifying hidden dotfiles (/.env) are blocked..."
DOT_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${TARGET_URL}/.env")
if [ "${DOT_CODE}" -ne 403 ] && [ "${DOT_CODE}" -ne 404 ]; then
  echo "[-] FAILED: /.env returned HTTP ${DOT_CODE} (expected 403 or 404)"
  exit 1
fi
echo "    PASS: /.env blocked with HTTP ${DOT_CODE}"

# 7. Non-Existent Route Handling (404)
echo "[+] Test 7: Verifying unknown routes return HTTP 404..."
NF_CODE=$(curl -s -o /dev/null -w "%{http_code}" "${TARGET_URL}/does-not-exist-probe")
if [ "${NF_CODE}" -ne 404 ]; then
  echo "[-] FAILED: Unknown route returned HTTP ${NF_CODE} (expected 404)"
  exit 1
fi
echo "    PASS: Unknown route properly returned HTTP 404"

# 8. Contact API Input Validation (POST /api/contact with invalid payload -> 400)
echo "[+] Test 8: Verifying POST /api/contact rejects invalid payloads with HTTP 400..."
BAD_API_CODE=$(curl -s -o /dev/null -w "%{http_code}" -X POST "${TARGET_URL}/api/contact" \
  -H "Content-Type: application/json" \
  -d '{"name":"A","email":"not-an-email","notes":"short"}')
if [ "${BAD_API_CODE}" -ne 400 ]; then
  echo "[-] FAILED: Invalid /api/contact payload returned HTTP ${BAD_API_CODE} (expected 400)"
  exit 1
fi
echo "    PASS: Invalid contact payload rejected with HTTP 400"

# 9. Contact API End-to-End Proxy Path (honeypot probe avoids spamming live SES inbox)
echo "[+] Test 9: Verifying Nginx -> Node.js POST /api/contact end-to-end JSON path..."
HP_RES=$(curl -fsS -X POST "${TARGET_URL}/api/contact" \
  -H "Content-Type: application/json" \
  -d '{"name":"Synthetic Probe","email":"probe@example.com","notes":"Automated post-deploy check","website":"synthetic-noop"}')
if ! grep -q '"ok":true' <<< "${HP_RES}"; then
  echo "[-] FAILED: /api/contact proxy probe failed: ${HP_RES}"
  exit 1
fi
echo "    PASS: /api/contact proxy round-trip returned 200 OK (${HP_RES})"

# 10. Full Contact Forwarding Path (localhost log-transport mode only)
if grep -qE '^http://(127\.0\.0\.1|localhost)' <<< "${TARGET_URL}"; then
  echo "[+] Test 10: Verifying full POST /api/contact forwarding in local log mode..."
  LIVE_RES=$(curl -fsS -X POST "${TARGET_URL}/api/contact" \
    -H "Content-Type: application/json" \
    -d '{"name":"Jane Founder","email":"jane@example.com","company":"Acme Cloud","engagement":"Turnkey Cloud Platform for Your App","focusAreas":["CI/CD & OIDC Automation"],"notes":"Looking to modernize our Terraform and OIDC deployment pipeline next quarter."}')
  if ! grep -q '"ok":true' <<< "${LIVE_RES}"; then
    echo "[-] FAILED: Local /api/contact submission failed: ${LIVE_RES}"
    exit 1
  fi
  echo "    PASS: Local /api/contact forwarding succeeded (${LIVE_RES})"
fi

echo "=================================================================="
echo "[+] ALL SYNTHETIC PROBES PASSED SUCCESSFULLY!"
echo "=================================================================="
