#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${APP_NAME:-tarot}"
APP_PORT="${APP_PORT:-3000}"
APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "==> Deploying $APP_NAME from $APP_DIR on port $APP_PORT"
cd "$APP_DIR"

# Install dependencies cleanly
echo "==> Installing dependencies (npm ci)"
npm ci

# Build Next.js production bundle
echo "==> Building Next.js app"
npm run build

# Stop temporary Python test server if still running on port 3000
if pgrep -f "http.server ${APP_PORT}" >/dev/null 2>&1; then
  echo "==> Stopping temporary Python HTTP server on port ${APP_PORT}"
  pkill -f "http.server ${APP_PORT}" || true
  sleep 1
fi

# Ensure pm2 is installed
if ! command -v pm2 >/dev/null 2>&1; then
  echo "==> Installing pm2 globally"
  npm install -g pm2
fi

# Start or restart Next.js bound to 0.0.0.0 so InstaBox ingress proxy can reach it
if pm2 describe "$APP_NAME" >/dev/null 2>&1; then
  echo "==> Restarting pm2 process: $APP_NAME"
  pm2 restart "$APP_NAME" --update-env
else
  echo "==> Starting pm2 process: $APP_NAME"
  pm2 start ./node_modules/next/dist/bin/next \
    --name "$APP_NAME" \
    -- start -H 0.0.0.0 -p "$APP_PORT"
fi

pm2 save

# Wait briefly and verify local HTTP response
echo "==> Running local health check on http://127.0.0.1:${APP_PORT}"
for i in $(seq 1 20); do
  if curl -sfI "http://127.0.0.1:${APP_PORT}" >/dev/null; then
    echo "==> Health check passed!"
    curl -sI "http://127.0.0.1:${APP_PORT}" | head -n 1
    exit 0
  fi
  sleep 1
done

echo "==> Health check FAILED. Recent logs:"
pm2 logs "$APP_NAME" --lines 40 --nostream || true
exit 1
