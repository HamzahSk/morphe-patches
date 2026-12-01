# Claude Code config (dipakai workflow `.github/workflows/claude.yml`)

`settings.json` di folder ini di-load lewat flag `--settings`, jadi **bukan** script:
semua konfigurasi endpoint/timeout cukup diubah di sini.

| Key | Fungsi |
|-----|--------|
| `env.ANTHROPIC_BASE_URL` | Endpoint API. Default `https://api.anthropic.com`. Ganti kalau memakai proxy/gateway yang kompatibel Anthropic. |
| `env.API_TIMEOUT_MS` | Timeout request API. |
| `env.BASH_*_TIMEOUT_MS` | Timeout perintah bash yang dijalankan agent (build Gradle bisa lama). |
| `env.CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | Matikan trafik non-esensial (telemetry) di CI. |

Yang **tidak** ditaruh di sini: API key. Key tetap dari secret `ANTHROPIC_API_KEY`
(`ANTHROPIC_API_KEY` di secret → env step → dipakai CLI). Jangan pernah commit key.

Kalau `ANTHROPIC_BASE_URL` dihapus dari `env`, CLI memakai default (API resmi Anthropic).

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
