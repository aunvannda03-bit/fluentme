# FluentMe architecture

## App (Flutter)

- **State**: Riverpod 3. `AppController` (a `Notifier`) owns `AppData` and persists it to `shared_preferences`. English and Chinese learning records are separate `LanguageRecord`s under separate keys, so the two academies never share data.
- **Navigation**: go_router with a five-tab `StatefulShellRoute` (Home, Academies, AI Coach, Progress, Profile). Lessons open full screen above the tabs.
- **UI**: Material 3 via `material_ui`, colours from the design mockups (navy, blue, amber, green for English, red for Chinese, blue for listening, purple for writing). All artwork (logo, flags, London and pagoda scenes, examiner) is drawn in code.
- **Device services**: `flutter_tts` (British `en-GB` and Mandarin `zh-CN` voices from the phone), `speech_to_text` (transcripts for speaking practice), `record` + `just_audio` (Record & Compare).
- **AI**: `AiService` is provider-independent. `SupabaseAiService` calls the `ai-tutor` Edge Function with a task name and structured input. Without a configured server, `UnconfiguredAiService` reports why AI is unavailable and the UI says so.
- **Scores**: every `LogEntry` stores a `ScoreSource` (`objective`, `aiEstimate`, `official`), shown as a badge wherever a score appears.

## Server (Supabase)

- **Migrations** (`supabase/migrations`): profiles, preferences, one programme per language, goals, daily plans, completions and streaks; Row Level Security on every private table; versioned HSK syllabus (HSK 3.0 current, HSK 2.0 historical, no unverified official figures); AI usage quotas and logs.
- **ai-tutor**: authenticates the learner, enforces the daily quota and a burst limit, builds the prompt on the server from structured input, calls the configured provider, validates the JSON reply (one retry), logs the call and returns `{ result }`.
- **delete-account**: authenticated, requires explicit confirmation, empties the learner's storage folders and deletes the auth user, which cascades through all tables.

## Data flow for an AI request

```
App → supabase.functions.invoke('ai-tutor', {task, input})
    → JWT check → consume_ai_quota() → prompt template → AI provider
    → JSON validation → { result } → App validates again → UI
```

## Known limits in this version

- Learning records are stored on the phone; server-side progress sync is not implemented yet.
- Pronunciation and tone accuracy are not scored; a dedicated speech-assessment service would be needed.
- Reminders and notifications are not implemented.
- Built-in content is a starter set; AI generation provides more when the server is configured.
