#!/usr/bin/env bash
# Kelola id sesi Codex yang disimpan di dalam prompt.md.
#
# Pemakaian:
#   bash .github/scripts/codex-session.sh get   <file>          # cetak id sesi (kosong bila tidak ada)
#   bash .github/scripts/codex-session.sh strip <in> <out>      # salin prompt tanpa baris penanda
#   bash .github/scripts/codex-session.sh set   <file> <id>     # tulis / ganti baris penanda
#
# Bentuk penanda yang diterima di prompt.md (salah satu):
#   <!-- codex-session: 019ad9c5-1e2b-7c3f-8a4b-6d5e2f1a0b9c -->
#   session_id: 019ad9c5-1e2b-7c3f-8a4b-6d5e2f1a0b9c
#   codex resume 019ad9c5-1e2b-7c3f-8a4b-6d5e2f1a0b9c
#
# Kalau tidak ada penanda sama sekali, workflow memulai sesi Codex baru.

set -Eeuo pipefail

id_pattern='[A-Za-z0-9][A-Za-z0-9._:-]{5,}'

usage() {
  sed -n '2,16p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

get_session_id() {
  local file="$1" id=""

  [[ -s "$file" ]] || return 0

  # 1) Penanda HTML comment: <!-- codex-session: <id> -->
  id="$(sed -nE \
    "s/.*<!--[[:space:]]*codex-session[[:space:]]*:[[:space:]]*(${id_pattern})[[:space:]]*-->.*/\1/Ip" \
    "$file" | head -n1)"
  if [[ -n "$id" ]]; then printf '%s\n' "$id"; return 0; fi

  # 2) Baris kunci: session_id: <id> / session-id: <id> / codex_session_id: <id>
  id="$(sed -nE \
    "s/^[[:space:]>*_~-]*\**((codex[[:space:]_-]?)?session[[:space:]_-]?id)[[:space:]]*[:=][[:space:]]*\**\`?(${id_pattern})\`?\**.*/\3/Ip" \
    "$file" | head -n1)"
  if [[ -n "$id" ]]; then printf '%s\n' "$id"; return 0; fi

  # 3) Perintah resume: codex resume <id> / codex exec resume <id>
  id="$(sed -nE \
    "s/^[[:space:]>*_~-]*codex[[:space:]]+(exec[[:space:]]+)?resume[[:space:]]+(${id_pattern}).*/\2/Ip" \
    "$file" | head -n1)"
  if [[ -n "$id" ]]; then printf '%s\n' "$id"; fi
}

strip_marker() {
  local input="$1" output="$2"

  # Buang hanya baris penanda, isi prompt tetap utuh.
  grep -vE \
    '(<!--[[:space:]]*codex-session[[:space:]]*:)|(^[[:space:]]*(codex[[:space:]_-]?)?session[[:space:]_-]?id[[:space:]]*[:=])|(^[[:space:]]*codex[[:space:]]+(exec[[:space:]]+)?resume[[:space:]]+[A-Za-z0-9])' \
    "$input" > "$output" || true
}

set_session_id() {
  local file="$1" id="$2" tmp

  if [[ -z "$id" ]]; then
    echo "::error::id sesi kosong" >&2
    return 2
  fi

  tmp="$(mktemp)"

  if grep -qiE '<!--[[:space:]]*codex-session[[:space:]]*:' "$file"; then
    sed -E "s|<!--[[:space:]]*codex-session[[:space:]]*:.*-->|<!-- codex-session: ${id} -->|I" \
      "$file" > "$tmp"
  else
    cp "$file" "$tmp"
    # Pastikan ada baris kosong sebelum penanda.
    if [[ -n "$(tail -c1 "$tmp" || true)" ]]; then printf '\n' >> "$tmp"; fi
    printf '\n<!-- codex-session: %s -->\n' "$id" >> "$tmp"
  fi

  mv "$tmp" "$file"
}

case "${1:-}" in
  get)
    [[ -n "${2:-}" ]] || usage
    get_session_id "$2"
    ;;
  strip)
    [[ -n "${3:-}" ]] || usage
    strip_marker "$2" "$3"
    ;;
  set)
    [[ -n "${3:-}" ]] || usage
    set_session_id "$2" "$3"
    ;;
  *)
    usage
    ;;
esac
