#!/usr/bin/env bash
# تنزيل Paper / Purpur / Vanilla من المصادر الرسمية.
# الاستخدام: download-server.sh <version> <PAPER|PURPUR|VANILLA> <output.jar>
set -euo pipefail

VERSION="${1:?version مطلوب}"
TYPE="${2:-PAPER}"
OUT="${3:-server.jar}"
API="${PAPER_API:-https://fill.papermc.io/v3}"
UA_HEADER="${UA:-markosbin-mc-server/1.0 (+https://github.com/markosbin4u/Mc-server)}"

find_paper_url() {
  local version="$1" response url

  # Fill API: builds/latest يعيد أحدث بناء متوفر (روابط التنزيل مدمجة في الاستجابة)
  response="$(curl -fsSL -H "User-Agent: ${UA_HEADER}" \
    "${API}/projects/paper/versions/${version}/builds/latest")" || true

  if [ -n "${response:-}" ] && ! grep -q '"ok"[[:space:]]*:[[:space:]]*false' <<<"$response"; then
    url="$(jq -r '.downloads["server:default"].url // empty' <<<"$response")"
    if [ -n "$url" ] && [ "$url" != "null" ]; then
      echo >&2 "✔ Paper ${version} build $(jq -r '.id' <<<"$response") ($(jq -r '.channel' <<<"$response"))"
      echo "$url"
      return 0
    fi
  fi

  # بديل: أحدث بناء بقناة STABLE
  response="$(curl -fsSL -H "User-Agent: ${UA_HEADER}" \
    "${API}/projects/paper/versions/${version}/builds")" || true
  if [ -n "${response:-}" ]; then
    url="$(jq -r 'first(.[] | select(.channel == "STABLE") | .downloads["server:default"].url) // empty' <<<"$response")"
    if [ -n "$url" ]; then
      echo >&2 "✔ Paper ${version} (STABLE)"
      echo "$url"
      return 0
    fi
    url="$(jq -r '.[0].downloads["server:default"].url // empty' <<<"$response")"
    if [ -n "$url" ]; then
      echo >&2 "⚠ لا يوجد بناء STABLE لـ ${version}، سأستخدم أحدث بناء متاح"
      echo "$url"
      return 0
    fi
  fi
  return 1
}

find_vanilla_url() {
  local version="$1" manifest
  manifest="$(curl -fsSL https://piston-meta.mojang.com/mc/game/version_manifest_v2.json)"
  local meta_url
  meta_url="$(jq -r --arg v "$version" \
    'first(.versions[] | select(.id == $v) | .url) // empty' <<<"$manifest")"
  if [ -z "$meta_url" ]; then
    # لو كانت النسخة "latest" نستخدم أحدث إصدار release
    meta_url="$(jq -r 'first(.versions[] | select(.type == "release") | .url)' <<<"$manifest")"
  fi
  curl -fsSL "$meta_url" | jq -r '.downloads.server.url'
}

find_purpur_url() {
  local version="$1" json
  json="$(curl -fsSL "https://api.purpurmc.org/v2/purpur/${version}")"
  local build
  build="$(jq -r '.builds.latest // empty' <<<"$json")"
  if [ -z "$build" ]; then
    build="$(jq -r '.builds.all[-1] // empty' <<<"$json")"
  fi
  [ -n "$build" ] || return 1
  echo >&2 "✔ Purpur ${version} build ${build}"
  echo "https://api.purpurmc.org/v2/purpur/${version}/${build}/download"
}

main() {
  local url=""
  case "$TYPE" in
    PAPER)   url="$(find_paper_url "$VERSION")" || { echo "✖ فشل إيجاد بناء Paper للنسخة ${VERSION}" >&2; exit 1; } ;;
    PURPUR)  url="$(find_purpur_url "$VERSION")" || { echo "✖ فشل إيجاد بناء Purpur للنسخة ${VERSION}" >&2; exit 1; } ;;
    VANILLA) url="$(find_vanilla_url "$VERSION")" || { echo "✖ فشل إيجاد نسخة Vanilla ${VERSION}" >&2; exit 1; } ;;
    *) echo "✖ نوع سيرفر غير معروف: $TYPE (المسموح: PAPER, PURPUR, VANILLA)" >&2; exit 1 ;;
  esac

  [ -n "$url" ] && [ "$url" != "null" ] || { echo "✖ لم أستطع تحديد رابط التنزيل" >&2; exit 1; }
  echo "↓ تنزيل $TYPE $VERSION"
  echo "  $url"
  curl -fL --retry 3 --retry-delay 2 -H "User-Agent: ${UA_HEADER}" -o "$OUT" "$url"

  local size
  size="$(stat -c%s "$OUT" 2>/dev/null || echo 0)"
  if [ "$size" -lt 5000000 ]; then
    echo "✖ الملف صغير جدًا (${size} بايت) — يبدو أنه ليس ملف جار صالح" >&2
    rm -f "$OUT"
    exit 1
  fi
  echo "✔ تم: $OUT ($(( size / 1024 / 1024 )) MB)"
}

main "$@"
