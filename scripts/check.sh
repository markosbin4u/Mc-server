#!/usr/bin/env bash
# فحص محلي سريع: هل السكربتات صحيحة؟ (لا يشغّل سيرفرًا)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAIL=0

ok()   { echo "  ✔ $1"; }
bad()  { echo "  ✖ $1"; FAIL=$((FAIL+1)); }

echo "▸ فحص الصيغة (bash -n)"
while IFS= read -r -d '' f; do
  if bash -n "$f" 2>/dev/null; then ok "$(basename "$f")"; else bad "$(basename "$f")"; bash -n "$f"; fi
done < <(find "$ROOT/scripts" -name '*.sh' -print0)

echo "▸ فحص python"
if python3 -m py_compile "$ROOT/scripts/rcon.py" 2>/dev/null; then ok "rcon.py"; else bad "rcon.py"; fi

echo "▸ فحص YAML"
if python3 - "$ROOT" <<'PY'
import sys, glob
try:
    import yaml  # noqa
except ImportError:
    sys.exit(3)
root = sys.argv[1]
for f in glob.glob(root + "/.github/workflows/*.yml"):
    yaml.safe_load(open(f))
PY
then ok "workflows"
else
  code=$?
  if [ "$code" -eq 3 ]; then echo "  ℹ PyYAML غير مثبت — تخطّي الفحص"; else bad "workflows"; fi
fi

echo "▸ فحص JSON"
for f in "$ROOT"/templates/*.json "$ROOT"/templates/*.json.example; do
  [ -f "$f" ] || continue
  if python3 -c "import json,sys; json.load(open(sys.argv[1]))" "$f"; then ok "$(basename "$f")"; else bad "$(basename "$f")"; fi
done

echo "▸ فحص صلاحيات التنفيذ"
for f in "$ROOT"/scripts/*.sh; do
  [ -x "$f" ] && ok "$(basename "$f")" || bad "$(basename "$f") غير قابل للتنفيذ"
done

echo ""
if [ "$FAIL" -eq 0 ]; then echo "✔ كل الفحوص نجحت"; else echo "✖ $FAIL فحص فشل"; exit 1; fi
