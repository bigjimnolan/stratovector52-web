#!/bin/sh
set -eu

# Start thin Node.js contact backend bound strictly to loopback (127.0.0.1:3000)
node /app/server/index.js &
NODE_PID=$!

# Start hardened non-root nginx on port 8080
nginx -g "daemon off;" &
NGINX_PID=$!

cleanup() {
  kill -TERM "$NGINX_PID" "$NODE_PID" 2>/dev/null || true
  wait "$NGINX_PID" 2>/dev/null || true
  wait "$NODE_PID" 2>/dev/null || true
}

trap cleanup INT TERM

# Exit non-zero if either process terminates unexpectedly so ECS restarts the task
while kill -0 "$NODE_PID" 2>/dev/null && kill -0 "$NGINX_PID" 2>/dev/null; do
  sleep 1
done

cleanup
exit 1
