#!/usr/bin/env bash
# إيقاف وحذف حاوية النفق
# الاستخدام: stop-tunnel.sh <data_dir>
set -euo pipefail

DATA_DIR="${1:-$PWD/playit}"

if docker ps -a --format '{{.Names}}' | grep -qx 'playit-agent'; then
  docker logs playit-agent > "$DATA_DIR/playit.log" 2>&1 || true
  docker stop playit-agent >/dev/null 2>&1 || true
  docker rm -f playit-agent >/dev/null 2>&1 || true
  echo "✔ أُوقف النفق"
else
  echo "ℹ لا توجد حاوية نفق"
fi
