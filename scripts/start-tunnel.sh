#!/usr/bin/env bash
# تشغيل نفق playit.gg بصورة رسمية (ghcr.io/playit-cloud/playit-agent)
# الاستخدام: start-tunnel.sh <port> <data_dir>
set -euo pipefail

PORT="${1:-25565}"
DATA_DIR="${2:-$PWD/playit}"
SECRET="${PLAYIT_SECRET:-${SECRET_KEY:-}}"

mkdir -p "$DATA_DIR"
[ -n "$SECRET" ] || { echo "✖ PLAYIT_SECRET فارغ" >&2; exit 1; }

# نحفظ السجل في ملف دائم لاستخراج عنوان الانضمام لاحقًا
: > "$DATA_DIR/playit.log"
chmod 600 "$DATA_DIR/playit.log" 2>/dev/null || true

echo "▸ تشغيل playit-agent (host network) → 127.0.0.1:${PORT}"
docker run -d --name playit-agent \
  --restart unless-stopped \
  --network host \
  -e SECRET_KEY="$SECRET" \
  -e PLAYIT_LOG=info \
  -v "$DATA_DIR:/var/lib/playit" \
  ghcr.io/playit-cloud/playit-agent:latest

# انتظار ظهور العنوان (حتى ~60 ثانية)
for i in $(seq 1 30); do
  sleep 2
  docker logs playit-agent > "$DATA_DIR/playit.log" 2>&1 || true
  if grep -Eo '[a-z0-9-]+\.(joinmc\.link|playit\.gg|at\.playit\.gg|auto\.playit\.gg|cx\.playit\.gg)|[a-z0-9-]+\.playit\.gg' "$DATA_DIR/playit.log" | head -1 | grep -q .; then
    break
  fi
done

echo "──── سجل النفق ────"
tail -n 30 "$DATA_DIR/playit.log" || true

# العنوان الثابت (بدون منفذ) — نستخرجه من أي سطر يحتوي نطاق playit
ADDR="$(grep -Eo '([a-z0-9-]+\.)+(joinmc\.link|playit\.gg)' "$DATA_DIR/playit.log" \
        | grep -v '^playit\.gg$' | head -1 || true)"

if [ -n "$ADDR" ]; then
  echo "ADDRESS=$ADDR" >> "$GITHUB_ENV" 2>/dev/null || export ADDRESS="$ADDR"
  echo "✔ عنوان الانضمام: $ADDR"
else
  echo "::warning::لم يظهر عنوان playit في السجل بعد. افتح https://playit.gg/account/tunnels لرؤية العنوان."
  echo "ADDRESS=" >> "$GITHUB_ENV" 2>/dev/null || true
fi
