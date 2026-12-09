# ==============================================================================
# Hardened, Non-Root Nginx + Thin Node.js Contact Backend Container
# ==============================================================================
# Stage 1: Install production-only AWS SESv2 client dependencies inside Node 22
# Stage 2: Official nginxinc/nginx-unprivileged Alpine + nodejs runtime
#          - Runs strictly as non-root UID 101
#          - Nginx serves static assets on :8080 and proxies /api/* -> 127.0.0.1:3000
# ==============================================================================

FROM node:22-alpine AS backend-deps
WORKDIR /app/server
COPY server/package.json ./
RUN npm install --omit=dev --no-audit --no-fund

FROM nginxinc/nginx-unprivileged:1.27-alpine

USER root
RUN apk add --no-cache nodejs

# Install nginx reverse-proxy & static site configuration
COPY --chown=101:101 nginx/default.conf /etc/nginx/conf.d/default.conf

# Install static frontend assets
COPY --chown=101:101 index.html /usr/share/nginx/html/index.html
COPY --chown=101:101 css/ /usr/share/nginx/html/css/
COPY --chown=101:101 js/ /usr/share/nginx/html/js/
COPY --chown=101:101 assets/ /usr/share/nginx/html/assets/

# Install thin Node.js backend + production dependencies
COPY --from=backend-deps --chown=101:101 /app/server/node_modules /app/server/node_modules
COPY --chown=101:101 server/package.json /app/server/package.json
COPY --chown=101:101 server/index.js /app/server/index.js
COPY --chown=101:101 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

USER 101

ENV NODE_ENV=production \
    API_HOST=127.0.0.1 \
    API_PORT=3000 \
    EMAIL_TRANSPORT=log

EXPOSE 8080

HEALTHCHECK --interval=15s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -q -O /dev/null http://127.0.0.1:8080/readyz || exit 1

ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]
