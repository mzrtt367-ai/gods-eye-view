#!/usr/bin/env bash
# Starts the God's Eye View dev server every time this codespace starts.
# Safe to run more than once: it does nothing if the server is already up.
set -u

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR" || exit 0

if curl -sf -o /dev/null "http://localhost:4173/" 2>/dev/null; then
  exit 0
fi

export NVM_DIR="${NVM_DIR:-/usr/local/share/nvm}"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"
  nvm install 24 >/tmp/gev-node.log 2>&1
  nvm use 24 >>/tmp/gev-node.log 2>&1
fi

if [ ! -d node_modules ]; then
  npm ci >/tmp/gev-npm.log 2>&1
fi

HOST_NAME="${CODESPACE_NAME:-codespace}-4173.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
export GEV_ALLOWED_HOSTS="$HOST_NAME"
setsid nohup npm run dev >/tmp/gev-dev.log 2>&1 < /dev/null &
disown 2>/dev/null || true
exit 0
