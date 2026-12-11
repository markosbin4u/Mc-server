#!/usr/bin/env bash
# تجميع العالم والسجلات لرفعها كـ artifact
# الاستخدام: collect-world.sh <mc_dir> <out_dir> <persist_world:true|false>
set -uo pipefail

DIR="${1:?mc_dir مطلوب}"
OUT="${2:?out_dir مطلوب}"
PERSIST="${3:-true}"

mkdir -p "$OUT"

# أحدث سجل
if [ -f "$DIR/logs/latest.log" ]; then
  cp "$DIR/logs/latest.log" "$OUT/latest.log"
elif [ -f "$DIR/logs/console.log" ]; then
  cp "$DIR/logs/console.log" "$OUT/latest.log"
fi

if [ "$PERSIST" != "true" ]; then
  echo "ℹ PERSIST_WORLD=false — لن يُحفظ العالم"
  rmdir "$OUT" 2>/dev/null || true
  exit 0
fi

STAMP="$(date -u +%Y%m%d-%H%M%S)"
ZIP="$OUT/world-${STAMP}.zip"

echo "▸ ضغط العالم"
if [ ! -d "$DIR/world" ]; then
  echo "⚠ لا يوجد مجلد world — لا شيء لأضغطه"
  exit 0
fi

# نضغط العوالم الثلاثة (world + nether + end) في ملف واحد
WORLDS=()
for w in "$DIR"/world*; do
  [ -d "$w" ] && WORLDS+=("$(basename "$w")")
done

if [ "${#WORLDS[@]}" -eq 0 ]; then
  echo "⚠ لم أجد مجلدات عالم"
  exit 0
fi

# إزالة أقفال الجلسة (lock) لأنها تُفسد الاستعادة
find "$DIR" -maxdepth 2 -name session.lock -delete 2>/dev/null || true

(cd "$DIR" && zip -r -q -9 "$ZIP" "${WORLDS[@]}" -x '*/session.lock' '*/.lock' 2>/dev/null)

if [ -f "$ZIP" ]; then
  SIZE="$(stat -c%s "$ZIP" 2>/dev/null || echo 0)"
  echo "✔ $ZIP ($(( SIZE / 1024 / 1024 )) MB)"
  {
    echo ""
    echo "### 💾 محتوى الحفظ"
    echo "- العوالم: ${WORLDS[*]}"
    echo "- الحجم: $(( SIZE / 1024 / 1024 ))MB"
  } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
else
  echo "⚠ فشل إنشاء ملف المضغوط"
fi
