# Claude Code config (dipakai workflow `.github/workflows/claude.yml`)

`settings.json` di folder ini di-load lewat flag `--settings`, jadi **bukan** script:
semua konfigurasi endpoint/timeout cukup diubah di sini.

| Key | Fungsi |
|-----|--------|
| `effortLevel` | Tingkat "think" agent: `low` / `medium` / `high` / `xhigh`. Default di sini `high`. |
| `env.ANTHROPIC_BASE_URL` | Endpoint API. Default `https://api.anthropic.com`. Ganti kalau memakai proxy/gateway yang kompatibel Anthropic. |
| `env.MAX_THINKING_TOKENS` | Budget extended thinking (di sini 32000). `0` = matikan thinking. |
| `env.API_TIMEOUT_MS` | Timeout request API. |
| `env.BASH_*_TIMEOUT_MS` | Timeout perintah bash yang dijalankan agent (build Gradle bisa lama). |
| `env.CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | Matikan trafik non-esensial (telemetry) di CI. |

Yang **tidak** ditaruh di sini: API key. Key tetap dari secret `ANTHROPIC_API_KEY`
(`ANTHROPIC_API_KEY` di secret → env step → dipakai CLI). Jangan pernah commit key.

Kalau `ANTHROPIC_BASE_URL` dihapus dari `env`, CLI memakai default (API resmi Anthropic).

## Troubleshooting

### `401 Invalid API key` / `authentication_error`

Artinya endpoint di `env.ANTHROPIC_BASE_URL` menolak `ANTHROPIC_API_KEY`. Workflow menjalankan
preflight `.github/scripts/check-claude-api.sh` sebelum agent start, jadi errornya muncul lebih awal
beserta endpoint yang dipakai.

1. Key resmi Anthropic (`sk-ant-...`) → base URL harus `https://api.anthropic.com`.
2. Key dari relay/gateway → base URL harus endpoint relay itu, **dan** relay-nya harus
   Anthropic-compatible (`POST /v1/messages`), bukan OpenAI-compatible saja.
3. Pastikan secret tidak terbawa spasi/newline: `printf '%s' "$KEY" | gh secret set ANTHROPIC_API_KEY`.

Tes cepat dari mesin sendiri:

```bash
curl -sS -o /dev/null -w '%{http_code}\n' https://api.anthropic.com/v1/models \
  -H "x-api-key: $ANTHROPIC_API_KEY" -H 'anthropic-version: 2023-06-01'
```

### Log menyebut `permissionMode: bypassPermissions`

Normal di CI: workflow memakai `--dangerously-skip-permissions` agar agent bisa menulis file.

## `issue-rules.md`

Aturan yang ditempel ke prompt untuk mode issue (`claude-issue.yml`). Ubah di sini kalau
perilaku agent saat menjawab issue perlu disesuaikan.

## Sesi lewat issue (`.github/workflows/claude-issue.yml`)

- Tulis komentar issue berisi `@claude ...` atau `/claude ...` (hanya owner/member/collaborator).
- Job menjalankan agent di repo, lalu membalas sebagai komentar issue.
- Sesi per-issue (`session_id`) disimpan di cache `claude-issue-<nomor>-*`, jadi komentar
  berikutnya memakai `claude --resume <session_id>` → percakapan berlanjut, bukan mulai dari nol.
- Kalau ada file berubah, hasilnya di-commit dan di-push ke branch `claude/issue-<nomor>`
  (branch yang sama ditimpa tiap balasan); tautannya ada di komentar balasan.
- `workflow_dispatch` bisa dipakai untuk melanjutkan sesi: isi `issue_number` (+ `prompt` opsional).
