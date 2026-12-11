#!/usr/bin/env bash
# ملخّص نهائي في صفحة التشغيل
set -euo pipefail

STATUS="${1:-انتهت الجلسة}"

{
  echo ""
  echo "---"
  echo "## 🏁 انتهى التشغيل"
  echo "- **الحالة:** $STATUS"
  echo "- **النسخة:** ${SERVER_TYPE:-PAPER} ${MC_VERSION:-?}"
  echo "- **المدة المطلوبة:** ${SESSION_MINUTES:-300} دقيقة"
  echo "- السجلات في artifacts باسم \`logs-${GITHUB_RUN_ID:-run}\`"
  echo ""
  echo "> لإعادة التشغيل: Actions ← Minecraft Server ← Run workflow"
} >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
