#!/usr/bin/env bash
# Starts the God's Eye View dev server and makes its port public.
# Safe to run more than once: it does nothing if the server is already up.
set -u

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR" || exit 0

VIS_LOG=/tmp/gev-vis.log
: > "$VIS_LOG"
{
  echo "token=${GITHUB_TOKEN:+yes}"
  echo "codespace=${CODESPACE_NAME:-unset}"
  echo "gh=$(command -v gh || echo none)"
} >> "$VIS_LOG"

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

if ! curl -sf -o /dev/null "http://localhost:4173/" 2>/dev/null; then
  setsid nohup npm run dev >/tmp/gev-dev.log 2>&1 < /dev/null &
  disown 2>/dev/null || true
  sleep 8
fi

# Make the port public so the link opens without a GitHub login.
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
  if [ -n "${GITHUB_TOKEN:-}" ]; then
    code=$(curl -s -o /tmp/gev-vis-body.json -w '%{http_code}' -X PATCH \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      -H "Accept: application/vnd.github+json" \
      "https://api.github.com/user/codespaces/${CODESPACE_NAME}/ports/4173" \
      -d '{"visibility":"public"}')
    echo "attempt $i code=$code body=$(head -c 200 /tmp/gev-vis-body.json 2>/dev/null)" >> "$VIS_LOG"
    [ "$code" = "200" ] && break
  else
    echo "attempt $i no-token" >> "$VIS_LOG"
    break
  fi
  sleep 4
done
exit 0
