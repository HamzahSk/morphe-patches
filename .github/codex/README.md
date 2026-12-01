# Codex config (dipakai `.github/workflows/codex.yml`)

| File | Fungsi |
|------|--------|
| `config.toml` | Isi `$CODEX_HOME/config.toml`: model, provider, `base_url`, retry, timeout. Salinan dilakukan oleh workflow. |
| `issue-rules.md` | Aturan yang ditempel ke prompt saat Codex dipanggil dari komentar issue. |

`config.toml` **tidak** berisi API key — hanya `env_key = "XINGCHIAPI_API_KEY"`,
yaitu nama environment variable yang diisi dari repository secret.

## Ganti model / endpoint

Edit `config.toml`:

```toml
model = "gpt-6.1-sol"
model_reasoning_effort = "medium"   # minimal | low | medium | high

[model_providers.agentrouter]
base_url = "https://api.xingchiapi.com/v1"
wire_api = "responses"
env_key = "XINGCHIAPI_API_KEY"
```

Kalau nama secret-nya beda, ubah juga `env_key` dan blok `env:` di workflow.

## Mode yang tersedia

1. **Prompt file** — `workflow_dispatch` atau push yang mengubah `prompt.md`:
   `codex.yml` menjalankan `.github/scripts/run-codex-with-recovery.sh` dengan checkpoint
   worktree + resume sesi otomatis.
2. **Issue** — komentar issue berisi `@codex ...` atau `/codex ...` (hanya
   owner/member/collaborator):
   - `.github/scripts/run-codex-issue.sh` menjalankan Codex dan menyimpan `session_id`
     per issue di cache, jadi komentar berikutnya memakai `codex exec resume <id>`.
   - Workspace memakai branch `codex/issue-<nomor>` kalau sudah ada, jadi perubahan
     sebelumnya ikut terbawa.
   - Hasil kerja di-commit dan di-push ke branch itu, lalu dibalas sebagai komentar issue.

Sesi disimpan di `$CODEX_HOME` yang di-cache dengan key `codex-session-issue-<nomor>-*`
untuk mode issue, dan `codex-session-<run id>` untuk mode prompt file.
