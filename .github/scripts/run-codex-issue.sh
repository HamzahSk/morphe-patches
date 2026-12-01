#!/usr/bin/env bash
# Menjalankan Codex untuk satu komentar issue dan MELANJUTKAN sesi
# (session id disimpan di $CODEX_HOME/issue-state/session-id).
#
# Pemakaian: ISSUE_NUMBER=7 bash .github/scripts/run-codex-issue.sh <prompt-file>

set -Eeuo pipefail

prompt_file="${1:?prompt file wajib diisi}"
max_attempts="${CODEX_MAX_ATTEMPTS:-3}"
attempt_timeout_minutes="${CODEX_ATTEMPT_TIMEOUT_MINUTES:-40}"

: "${CODEX_HOME:?CODEX_HOME harus menunjuk ke direktori persisten}"
: "${ISSUE_NUMBER:?ISSUE_NUMBER belum diset}"

state_dir="${CODEX_ISSUE_STATE_DIR:-$CODEX_HOME/issue-state}"
session_file="$state_dir/issue-${ISSUE_NUMBER}-session-id"
out_msg="$state_dir/issue-${ISSUE_NUMBER}-last-message.txt"
run_label="${GITHUB_RUN_ATTEMPT:-1}"
event_log="$state_dir/issue-${ISSUE_NUMBER}-events-${run_label}.jsonl"
response_dir="codex_output"

mkdir -p "$state_dir" "$response_dir"
rm -f "$out_msg"
: > "$event_log"

if [[ ! -s "$prompt_file" ]]; then
  echo "::error::Prompt kosong atau tidak ditemukan: $prompt_file"
  exit 2
fi

extract_session_id() {
  jq -Rsr '
    [split("\n")[] | fromjson? | select(.type == "thread.started") | .thread_id]
    | last // empty
  ' "$1"
}

has_event() {
  jq -Rsr --arg event_type "$1" '
    [split("\n")[] | fromjson? | select(.type == $event_type)] | length > 0
  ' "$2"
}

status=1
resumed=false

for (( attempt = 1; attempt <= max_attempts; attempt++ )); do
  : > "$event_log"

  if [[ -s "$session_file" ]]; then
    session_id="$(<"$session_file")"
    echo "=== Percobaan $attempt/$max_attempts: melanjutkan sesi $session_id ==="
    command=(
      codex exec resume
      --dangerously-bypass-approvals-and-sandbox
      --json
      --output-last-message "$out_msg"
      "$session_id"
      "$(cat "$prompt_file")"
    )
    use_stdin=false
    resumed=true
  else
    echo "=== Percobaan $attempt/$max_attempts: sesi baru ==="
    command=(
      codex exec
      --dangerously-bypass-approvals-and-sandbox
      --json
      --output-last-message "$out_msg"
      -
    )
    use_stdin=true
    resumed=false
  fi

  set +e
  if [[ "$use_stdin" == "true" ]]; then
    timeout --signal=TERM --kill-after=30s "${attempt_timeout_minutes}m" \
      "${command[@]}" < "$prompt_file" 2>&1 | tee "$event_log"
  else
    timeout --signal=TERM --kill-after=30s "${attempt_timeout_minutes}m" \
      "${command[@]}" 2>&1 | tee "$event_log"
  fi
  pipeline_status=("${PIPESTATUS[@]}")
  set -e

  status="${pipeline_status[0]}"
  discovered="$(extract_session_id "$event_log")"
  if [[ -n "$discovered" ]]; then
    printf '%s\n' "$discovered" > "$session_file"
  fi

  if (( status == 0 )) && [[ "$(has_event turn.completed "$event_log")" == "true" ]]; then
    echo "Codex selesai pada percobaan $attempt."
    break
  fi

  echo "::warning::Codex gagal pada percobaan $attempt (exit $status)"
  if [[ "$resumed" == "true" ]]; then
    echo "Sesi lama tidak bisa dilanjutkan; percobaan berikutnya memakai sesi baru."
    rm -f "$session_file"
  fi
  if (( attempt < max_attempts )); then
    sleep $((attempt * 10))
  fi
done

if [[ -s "$out_msg" ]]; then
  cp "$out_msg" "$response_dir/codex-response.md"
fi
cp "$event_log" "$response_dir/codex-events.jsonl" 2>/dev/null || true

exit "$status"
