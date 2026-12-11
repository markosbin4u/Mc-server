#!/usr/bin/env bash
# تشغيل السيرفر ومراقبته حتى انتهاء المدة.
#   - يطبع السجل مباشرة في GitHub Actions (تشاهد ما يحدث لحظيًا)
#   - يوقف السيرفر بأمان (stop) عند انتهاء الوقت أو عند طلب keepalive=off
#   - يعيد تشغيلًا تلقائيًا إذا انهار السيرفر
# الاستخدام: run-server.sh <mc_dir> <session_minutes> <memory> <port> [repo]
set -uo pipefail

DIR="${1:?mc_dir مطلوب}"
MINUTES="${2:-300}"
MEMORY="${3:-5G}"
PORT="${4:-25565}"
REPO="${5:-}"

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RCON_PASSWORD="$(grep -E '^rcon.password=' "$DIR/server.properties" | cut -d= -f2-)"
RCON_PORT="$(grep -E '^rcon.port=' "$DIR/server.properties" | cut -d= -f2-)"
RCON_PORT="${RCON_PORT:-25575}"

cd "$DIR"
mkdir -p logs
CONSOLE="$DIR/logs/console.log"
: > "$CONSOLE"

# ── إعدادات JVM: Aikar's flags (مُحسّنة لـ Minecraft) ──
# ملاحظة: الذاكرة الكبيرة (>8G) تحتاج تحديثات أداء إضافية للحفاظ على استقرار الـ tick
OPT_FLAGS=()
MEM_NUM="${MEMORY%G}"
if [ "${MEM_NUM:-0}" -gt 8 ] 2>/dev/null; then
  OPT_FLAGS+=(-XX:+UnlockDiagnosticVMOptions -XX:+AlwaysActAsServerClassMachine -XX:+UseStringDeduplication)
fi

JAVA_FLAGS=(
  -Xms"$MEMORY" -Xmx"$MEMORY"
  -XX:+UseG1GC
  -XX:+ParallelRefProcEnabled
  -XX:MaxGCPauseMillis=200
  -XX:+UnlockExperimentalVMOptions
  -XX:+DisableExplicitGC
  -XX:+AlwaysPreTouch
  -XX:G1NewSizePercent=30
  -XX:G1MaxNewSizePercent=40
  -XX:G1HeapRegionSize=8M
  -XX:G1ReservePercent=20
  -XX:G1HeapWastePercent=5
  -XX:G1MixedGCCountTarget=4
  -XX:InitiatingHeapOccupancyPercent=15
  -XX:G1MixedGCLiveThresholdPercent=90
  -XX:G1RSetUpdatingPauseTimePercent=5
  -XX:SurvivorRatio=32
  -XX:+PerfDisableSharedMem
  -XX:MaxTenuringThreshold=1
  -Dusing.aikars.flags=https://mcflags.emc.gs
  -Daikars.new.flags=true
  -Dterminal.jline=false
  -Dterminal.ansi=true
)

# ── متغيّرات التحكّم عن بُعد (Settings → Variables) ──
# MC_STOP=1   → إغلاق آمن فور
# MC_EXTEND=1 → تمديد الجلسة 120 دقيقة
GH_REPO_TARGET="${GH_REPO_OVERRIDE:-${REPO:-}}"

gh_var() { # <name> → يطبع القيمة أو فراغًا
  [ -n "$GH_REPO_TARGET" ] && command -v gh >/dev/null 2>&1 || { echo ""; return 0; }
  gh api "repos/${GH_REPO_TARGET}/actions/variables/$1" --jq '.value' 2>/dev/null || echo ""
}

gh_var_clear() { # <name> → تعيين القيمة "0"
  [ -n "$GH_REPO_TARGET" ] && command -v gh >/dev/null 2>&1 || return 0
  gh api -X PATCH "repos/${GH_REPO_TARGET}/actions/variables/$1" \
    -f name="$1" -f value=0 >/dev/null 2>&1 || true
}

rcon() {
  if [ -n "${RCON_PASSWORD:-}" ]; then
    python3 "$SCRIPTS/rcon.py" 127.0.0.1 "$RCON_PORT" "$RCON_PASSWORD" "$*" 2>/dev/null || true
  fi
}

start_server() {
  : > "$CONSOLE"
  echo "▸ تشغيل Java $(java -version 2>&1 | head -1 | sed 's/.*version //;s/"//g') — الذاكرة $MEMORY"
  java "${JAVA_FLAGS[@]}" "${OPT_FLAGS[@]:-}" -jar server.jar nogui >> "$CONSOLE" 2>&1 &
  JAVA_PID=$!

  # بث السجل إلى مخرجات Actions
  tail -n +1 -f "$CONSOLE" --pid="$JAVA_PID" 2>/dev/null &
  TAIL_PID=$!
}

stop_server() {
  local reason="$1"
  echo ""
  echo "▸ إيقاف السيرفر: $reason"
  rcon "say §eالسيرفر سيُغلق خلال 30 ثانية — احفظ أمتعتك!"
  rcon "save-all flush"
  sleep 5
  rcon "stop"
  # انتظار الإغلاق الآمن
  for _ in $(seq 1 60); do
    kill -0 "$JAVA_PID" 2>/dev/null || return 0
    sleep 2
  done
  echo "⚠ السيرفر لم يُغلق في الوقت المحدد — إيقاف قسري"
  kill "$JAVA_PID" 2>/dev/null || true
  sleep 3
  kill -9 "$JAVA_PID" 2>/dev/null || true
}

cleanup() {
  [ -n "${TAIL_PID:-}" ] && kill "$TAIL_PID" 2>/dev/null
  return 0
}
trap cleanup EXIT

# ── مراقبة: المدة + keepalive + انهيار السيرفر ──
DEADLINE=$(( $(date +%s) + MINUTES * 60 ))
RESTARTS=0
MAX_RESTARTS=3
STARTED_AT=$(date +%s)

start_server

READY=0
LAST_LOG_SIZE=0
STALL_CHECKS=0
while true; do
  sleep 15
  NOW=$(date +%s)

  # 1) هل انتهت المدة؟
  if [ "$NOW" -ge "$DEADLINE" ]; then
    stop_server "انتهاء المدة (${MINUTES} دقيقة)"
    break
  fi

  # 2) إشارات التحكّم عن بُعد من workflow "Server Control"
  if [ "$(gh_var MC_STOP)" = "1" ]; then
    gh_var_clear MC_STOP
    stop_server "طلب إيقاف عن بُعد (MC_STOP)"
    break
  fi
  if [ "$(gh_var MC_EXTEND)" = "1" ]; then
    gh_var_clear MC_EXTEND
    DEADLINE=$(( NOW + 120 * 60 ))
    echo "▸ تم تمديد الجلسة 120 دقيقة"
    rcon "say §aتم تمديد مدة السيرفر 120 دقيقة إضافية"
  fi
  # إشارات محلية (لو كان التحكم يتم من الـ runner مباشرة)
  if compgen -G "$DIR/keepalive-stop-*" > /dev/null; then
    stop_server "طلب إيقاف يدوي محلي"
    break
  fi
  if compgen -G "$DIR/keepalive-extend-*" > /dev/null; then
    DEADLINE=$(( NOW + 120 * 60 ))
    rm -f "$DIR"/keepalive-extend-*
    echo "▸ تم تمديد الجلسة 120 دقيقة (محلي)"
  fi

  # 3) هل انهار السيرفر؟
  if ! kill -0 "$JAVA_PID" 2>/dev/null; then
    wait "$JAVA_PID"; CODE=$?
    echo "✖ توقف السيرفر فجأة (exit=$CODE)"
    tail -n 40 "$CONSOLE" || true
    RESTARTS=$((RESTARTS+1))
    if [ "$RESTARTS" -gt "$MAX_RESTARTS" ]; then
      echo "✖ تجاوز عدد مرات إعادة التشغيل المسموح ($MAX_RESTARTS) — إيقاف"
      break
    fi
    echo "▸ إعادة تشغيل تلقائي ($RESTARTS/$MAX_RESTARTS)…"
    sleep 5
    start_server
    READY=0
    continue
  fi

  # 4) هل انتهى تحميل العالم/done؟
  if [ "$READY" -eq 0 ] && grep -q 'Done (' "$CONSOLE" 2>/dev/null; then
    READY=1
    echo "✔ السيرفر جاهز لاستقبال اللاعبين"
    if [ -n "${ADDRESS:-}" ]; then
      rcon "say §6عنوان الانضمام: §f$ADDRESS"
    fi
    rcon "save-on" || true
  fi

  # 5) حماية من التعليق: منفذ مغلق + سجل لا يتغيّر لمدة 5 دقائق
  SIZE=$(stat -c%s "$CONSOLE" 2>/dev/null || echo 0)
  if [ "$READY" -eq 1 ] && [ "$SIZE" -eq "$LAST_LOG_SIZE" ] && [ $(( NOW - STARTED_AT )) -gt 120 ]; then
    STALL_CHECKS=$((STALL_CHECKS+1))
    if [ "$STALL_CHECKS" -ge 20 ]; then
      echo "⚠ السجل متوقف عن الحركة منذ 5 دقائق — إعادة تشغيل"
      kill -9 "$JAVA_PID" 2>/dev/null || true
      STALL_CHECKS=0
      continue
    fi
  else
    STALL_CHECKS=0
  fi
  LAST_LOG_SIZE=$SIZE

  # 6) ملخّص دوري حالة (كل 5 دقائق)
  ELAPSED=$(( NOW - STARTED_AT ))
  if [ $(( ELAPSED % 300 )) -lt 15 ]; then
    PLAYERS=$(rcon "list" | tr -d '\r' | tail -1)
    REM=$(( (DEADLINE - NOW) / 60 ))
    echo "▸ [$(date -u +%H:%M:%S)] $PLAYERS | متبقٍ ${REM} دقيقة"
  fi
done

# احفظ العالم قبل الخروج
rcon "save-all flush" || true
echo "✔ انتهت الجلسة — السجلات في $CONSOLE"
exit 0
