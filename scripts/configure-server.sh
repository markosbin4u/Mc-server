#!/usr/bin/env bash
# تجهيز server.properties والبلجنات وملفات الإدارة.
# الاستخدام: configure-server.sh <mc_dir> <online_mode> <max_players> <port>
set -euo pipefail

DIR="${1:?mc_dir مطلوب}"
ONLINE_MODE="${2:-true}"
MAX_PLAYERS="${3:-10}"
PORT="${4:-25565}"

TEMPLATES="${TEMPLATES:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../templates" && pwd)}"
PLUGINS_SRC="${PLUGINS_FILE:-$TEMPLATES/plugins.txt}"
PAPER_API="${PAPER_API:-https://fill.papermc.io/v3}"
UA_HEADER="${UA:-markosbin-mc-server/1.0 (+https://github.com/markosbin4u/Mc-server)}"

MOTD="${MOTD:-§6Mine§fCraft §7| GitHub Actions §8| §aPaper ${MC_VERSION:-latest}}"
RCON_PASSWORD="$(head -c 24 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 18)"

# إزالة § من MOTD (ملف properties لا يدعم unicode escapes هنا بشكل موثوق)
MOTD_CLEAN="$(printf '%s' "$MOTD" | sed 's/§[0-9a-fk-orA-FK-OR]//g')"

WHITELIST="false"
if [ "${ENABLE_WHITELIST:-false}" = "true" ]; then WHITELIST="true"; fi

echo "▸ كتابة server.properties"
sed -e "s|__MOTD__|${MOTD_CLEAN}|g" \
    -e "s|__MAX_PLAYERS__|${MAX_PLAYERS}|g" \
    -e "s|__PORT__|${PORT}|g" \
    -e "s|__ONLINE_MODE__|${ONLINE_MODE}|g" \
    -e "s|__WHITELIST__|${WHITELIST}|g" \
    -e "s|__RCON_PASSWORD__|${RCON_PASSWORD}|g" \
    "$TEMPLATES/server.properties" > "$DIR/server.properties"

# القيم القادمة من أسرار/متغيرات المستخدم
if [ -n "${LEVEL_SEED:-}" ]; then
  sed -i "s|^level-seed=.*|level-seed=${LEVEL_SEED}|" "$DIR/server.properties"
fi
if [ -n "${LEVEL_NAME:-}" ]; then
  sed -i "s|^level-name=.*|level-name=${LEVEL_NAME}|" "$DIR/server.properties"
fi
if [ -n "${DIFFICULTY:-}" ]; then
  sed -i "s|^difficulty=.*|difficulty=${DIFFICULTY}|" "$DIR/server.properties"
fi
if [ -n "${VIEW_DISTANCE:-}" ]; then
  sed -i "s|^view-distance=.*|view-distance=${VIEW_DISTANCE}|" \
         -e "s|^simulation-distance=.*|simulation-distance=$(( VIEW_DISTANCE > 4 ? VIEW_DISTANCE - 2 : 4 ))|" "$DIR/server.properties"
fi

# ملفات القوائم إن وُجدت في القالب
for f in ops.json whitelist.json; do
  if [ -f "$TEMPLATES/$f" ]; then cp "$TEMPLATES/$f" "$DIR/$f"; fi
done

# ─────────── تعديلات Paper (paper-global.yml) ───────────
# ننشئها بعد أول تشغيل عادةً؛ هنا نضبط القيم الحسّاسة إن كان الملف موجودًا
mkdir -p "$DIR/config"
if [ -f "$DIR/config/paper-global.yml" ]; then
  echo "▸ ضبط config/paper-global.yml"
  # السماح بالاتصالات من خلف نفق playit.gg (بدون تعطيل الحماية كلّيًا)
  sed -i 's/^\(\s*velocity:\s*\)$/\1/' "$DIR/config/paper-global.yml" || true
fi

# ─────────── البلجنات ───────────
mkdir -p "$DIR/plugins"

modrinth_jar() { # <slug> [version]
  local slug="$1" want="${2:-}" json url
  json="$(curl -fsSL -H "User-Agent: ${UA_HEADER}" \
    "https://api.modrinth.com/v2/project/${slug}/version?loaders=%5B%22paper%22,%22bukkit%22,%22spigot%22,%22purpur%22%5D")" || return 1
  if [ -n "$want" ] && [ "$want" != "latest" ]; then
    url="$(jq -r --arg v "$want" 'first(.[] | select(.version_number == $v) | .files[] | select(.primary == true) | .url) // empty' <<<"$json")"
  else
    url="$(jq -r 'first(.[] | .files[] | select(.primary == true) | .url) // empty' <<<"$json")"
  fi
  [ -n "$url" ] && [ "$url" != "null" ] || return 1
  echo "$url"
}

download_plugin() {
  local spec="$1"
  case "$spec" in
    modrinth:*)
      local slug ver url
      slug="${spec#modrinth:}"; ver="latest"
      case "$slug" in *@*) ver="${slug##*@}"; slug="${slug%@*}" ;; esac
      if url="$(modrinth_jar "$slug" "$ver")"; then
        echo "  ↓ modrinth:$slug"
        curl -fsSL -o "$DIR/plugins/$(basename "${url%%\?*}")" "$url" || echo "  ⚠ فشل تنزيل $slug"
      else
        echo "  ⚠ $slug غير متوفر لـ Paper ${MC_VERSION:-?} — تم تجاهله"
      fi
      ;;
    url:*)
      local u="${spec#url:}"
      echo "  ↓ $u"
      curl -fsSL -O --output-dir "$DIR/plugins" "$u" || echo "  ⚠ فشل تنزيل $u"
      ;;
    hangar:*)
      echo "  ⚠ hangar غير مدعوم في هذا الإصدار من السكربت — استخدم modrinth أو url"
      ;;
    "")
      ;;
    *)
      echo "  ⚠ صيغة غير معروفة: $spec"
      ;;
  esac
}

if [ -f "$PLUGINS_SRC" ]; then
  echo "▸ البلجنات من $(basename "$PLUGINS_SRC")"
  while IFS= read -r line; do
    line="${line%%#*}"; line="$(echo "$line" | xargs)"
    [ -z "$line" ] && continue
    download_plugin "$line"
  done < "$PLUGINS_SRC"
fi

echo "✔ الإعداد جاهز ($(ls "$DIR/plugins" | wc -l) بلجن)"
