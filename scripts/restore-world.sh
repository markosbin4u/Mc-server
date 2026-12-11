#!/usr/bin/env bash
# استعادة عالم من artifact سبق تنزيله
# الاستخدام: restore-world.sh <artifacts_dir> <mc_dir>
set -euo pipefail

SRC="${1:?artifacts_dir مطلوب}"
DIR="${2:?mc_dir مطلوب}"
TEMPLATES="${TEMPLATES:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../templates" && pwd)}"

ZIP_FILE="$(find "$SRC" -maxdepth 3 -name '*.zip' | head -1 || true)"
if [ -z "$ZIP_FILE" ]; then
  echo "⚠ لم أجد ملف zip في $SRC — سأبدأ بعالم جديد"
  exit 0
fi

echo "▸ استعادة من $(basename "$ZIP_FILE")"
unzip -q -o "$ZIP_FILE" -d "$DIR"
find "$DIR" -maxdepth 2 -name session.lock -delete 2>/dev/null || true

# نُطهّر قيم القالب التي لا تصلح لعالم موجود
if [ -f "$DIR/server.properties" ]; then
  sed -i 's|^level-seed=.*|level-seed=|' "$DIR/server.properties" || true
fi

echo "✔ تمت الاستعادة: $(ls -d "$DIR"/world* 2>/dev/null | xargs -n1 basename 2>/dev/null | tr '\n' ' ')"
