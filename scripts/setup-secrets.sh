#!/usr/bin/env bash
# إعداد أسرار ومتغيّرات المستودع على GitHub (يحتاج gh CLI مسجّلًا)
#
# الاستخدام:
#   scripts/setup-secrets.sh --secret <PLAYIT_SECRET> [--repo owner/name] [--timer]
#
# مثال:
#   scripts/setup-secrets.sh --secret abc123... --timer
set -euo pipefail

REPO=""
SECRET=""
TIMER="false"

while [ $# -gt 0 ]; do
  case "$1" in
    --secret) SECRET="$2"; shift 2 ;;
    --repo)   REPO="$2";   shift 2 ;;
    --timer)  TIMER="true"; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "خيار غير معروف: $1" >&2; exit 1 ;;
  esac
done

command -v gh >/dev/null || { echo "✖ gh CLI غير مثبت" >&2; exit 1; }

if [ -z "$REPO" ]; then
  REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null || true)"
fi
[ -n "$REPO" ] || { echo "✖ لم أستطع تحديد المستودع، استخدم --repo owner/name" >&2; exit 1; }

echo "▸ المستودع: $REPO"

if [ -n "$SECRET" ]; then
  # السر الأساسي للنفق (playit.gg)
  gh secret set PLAYIT_SECRET --repo "$REPO" --body "$SECRET"
  echo "  ✔ PLAYIT_SECRET"
fi

put_var() { # name value
  if gh variable set "$1" --repo "$REPO" --body "$2" >/dev/null 2>&1; then
    echo "  ✔ متغيّر $1=$2"
  else
    echo "  ⚠ تعذّر ضبط $1 (تأكد من صلاحية Actions variables)"
  fi
}

# متغيّرات التحكم الأساسية (تفيد حتى بدون الجدولة)
put_var MC_STOP 0
put_var MC_EXTEND 0

if [ "$TIMER" = "true" ]; then
  echo "▸ ضبط إعدادات الجدولة"
  put_var TIMER_ENABLED true
  put_var TIMER_TZ Africa/Algiers
  put_var TIMER_START_HOUR 8
  put_var TIMER_STOP_HOUR 23
  put_var TIMER_MAX_MINUTES 330
  put_var TIMER_DURATION 300
  put_var TIMER_ONLINE_MODE true
  put_var TIMER_MAX_PLAYERS 10
fi

echo ""
echo "✔ انتهى الإعداد"
echo "  جرّب الآن: Actions → Minecraft Server → Run workflow"
echo "  ثم:      Actions → Server Control (timer & remote stop) → Run workflow (action=stop) للإيقاف"
