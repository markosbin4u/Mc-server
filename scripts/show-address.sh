#!/usr/bin/env bash
# إظهار عنوان الانضمام في ملخّص التشغيل
# الاستخدام: show-address.sh <data_dir> [expected_address]
set -euo pipefail

DATA_DIR="${1:?data_dir مطلوب}"
EXPECTED="${2:-}"
LOG="$DATA_DIR/playit.log"

ADDR="${ADDRESS:-}"
if [ -z "$ADDR" ] && [ -f "$LOG" ]; then
  ADDR="$(grep -Eo '([a-z0-9-]+\.)+(joinmc\.link|playit\.gg)' "$LOG" | grep -v '^playit\.gg$' | head -1 || true)"
fi
if [ -z "$ADDR" ] && [ -n "$EXPECTED" ]; then ADDR="$EXPECTED"; fi
if [ -z "$ADDR" ]; then ADDR="(راجع playit.gg/account/tunnels)"; fi

{
  echo "## 🎮 السيرفر جاهز"
  echo ""
  echo "| | |"
  echo "|---|---|"
  echo "| **عنوان الانضمام** | \`${ADDR}\` |"
  echo "| **المنفذ** | 25565 (الافتراضي — لا تحتاج كتابته) |"
  echo "| **نوع السيرفر** | Paper ${MC_VERSION:-?} |"
  echo "| **حسابات أصلية فقط** | ${ONLINE_MODE:-true} |"
  echo "| **أقصى لاعبين** | ${MAX_PLAYERS:-10} |"
  echo "| **المدة** | ${SESSION_MINUTES:-300} دقيقة |"
  echo ""
  echo "### كيف تنضم؟"
  echo "1. افتح Minecraft **Java Edition** (نسخة ${MC_VERSION:-26.3})."
  echo "2. Multiplayer → Add Server → الصق العنوان أعلاه."
  echo "3. انضم. إذا لم يتصل، انتظر دقيقة واحدة وجرّب مجددًا."
  echo ""
  echo "> فيديوهات/توثيق: انظر \`README.md\` في المستودع."
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"

echo "JOIN_ADDRESS=$ADDR"
