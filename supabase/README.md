# FluentMe backend (Supabase)

Deployed automatically by `.github/workflows/supabase.yml` on every push that
changes this folder. Required repository secrets: `SUPABASE_URL`,
`SUPABASE_DB_PASSWORD`, `SUPABASE_ACCESS_TOKEN`, `GEMINI_API_KEY` (optional
`AI_MODEL`). See `docs/SETUP.md`.

- `migrations/`: schema, Row Level Security, HSK versioning, AI quotas
- `functions/ai-tutor`: AI orchestration (prompts, quota, validation, logging)
- `functions/delete-account`: permanent account deletion
- `tests/`: database tests (`npm install && npm test`)

