#!/usr/bin/env bash
# Cek kredensial sebelum agent dijalankan, supaya error 401 tidak muncul
# sebagai dua percobaan yang gagal tanpa petunjuk.
#
# Pemakaian: ANTHROPIC_API_KEY=... bash .github/scripts/check-claude-api.sh [settings.json]

set -Eeuo pipefail

settings="${1:-.github/claude/settings.json}"

: "${ANTHROPIC_API_KEY:?ANTHROPIC_API_KEY belum diset}"

base=""
if [[ -f "$settings" ]]; then
  base="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("env",{}).get("ANTHROPIC_BASE_URL",""))' "$settings")"
fi
[[ -n "$base" ]] || base="https://api.anthropic.com"
base="${base%/}"

echo "Endpoint : $base"
echo "Key      : ${#ANTHROPIC_API_KEY} karakter, prefix '${ANTHROPIC_API_KEY:0:6}…'"

body="$(mktemp)"
code="$(curl -sS -m 30 -o "$body" -w '%{http_code}' \
  "$base/v1/models" \
  -H "x-api-key: $ANTHROPIC_API_KEY" \
  -H "anthropic-version: 2023-06-01" || echo "000")"

echo "HTTP     : $code"
head -c 400 "$body" || true
echo

case "$code" in
  2??)
    echo "✅ Kredensial diterima endpoint ini."
    ;;
  401)
    echo "::error::API key ditolak (401) oleh $base."
    echo "::error::Penyebab umum: key milik provider lain (mis. key relay) tapi ANTHROPIC_BASE_URL masih https://api.anthropic.com, atau key sudah dicabut/salah copy."
    echo "::error::Perbaikan: samakan key dengan endpoint di .github/claude/settings.json (env.ANTHROPIC_BASE_URL)."
    rm -f "$body"
    exit 1
    ;;
  403)
    echo "::error::Akses ditolak (403) oleh $base. Key valid tapi tidak diizinkan untuk endpoint/model ini."
    rm -f "$body"
    exit 1
    ;;
  404|405)
    echo "::warning::Endpoint $base/v1/models menjawab $code. Bisa jadi base URL butuh/terlarang suffix /v1, atau gateway tidak menyediakan /v1/models. Lanjut dengan peringatan."
    ;;
  *)
    echo "::warning::Preflight tidak konklusif (HTTP $code). Lanjut dengan peringatan."
    ;;
esac

rm -f "$body"
