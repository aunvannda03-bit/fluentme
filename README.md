# FluentMe

**Learn languages. Build fluency. Achieve your goals.**

FluentMe is an Android app (Flutter) with two academies:

- **English Academy**: British English fluency and IELTS Academic preparation (target band 7.5 by default).
- **Chinese Academy**: Mandarin from complete beginner, with Simplified characters, pinyin, tones and the HSK 3.0 pathway.

## Download the APK

Every push to `main` is built by GitHub Actions. Open **Releases** on this repository from your Android phone, download the newest `FluentMe-….apk` and open it to install. Android will ask you to allow installs from your browser or file manager the first time.

## What works offline (no server needed)

- 60-minute daily plan (30 English + 30 Chinese, adjustable), streaks, weekly charts and progress
- Built-in reading, listening and grammar sets for both languages, with automatic marking
- IELTS Writing editor (Journal, Task 1 with chart, Task 2), timers, word count and autosave
- IELTS Speaking Parts 1–3 with examiner voice, timers and speech-to-text
- Pinyin trainer, tone quiz, Record & Compare, Mandarin basics (initials, finals, tone rules)
- Flashcards with spaced repetition (English academic words, Chinese beginner words)
- Chinese characters: stroke-order animation and handwriting practice with stroke checking
- IELTS and HSK centres, official result tracking, mock test

## What needs the FluentMe server (Supabase + an AI provider)

- English and Chinese AI teachers (chat, roleplay, corrections)
- AI writing and speaking assessment (band estimates, labelled as estimates)
- AI-generated practice sets, English News, new Task 1 charts, example sentences

Without a server the app shows a clear "not set up" message for these features and never pretends AI is working. See [docs/SETUP.md](docs/SETUP.md).

## Honesty rules built into the app

- Every score is labelled as a **quiz score**, an **AI estimate** or an **official result entered by you**.
- AI scores are never presented as official IELTS or HSK results. FluentMe is not affiliated with IELTS or HSK.
- Short listening and reading practice sets are shown as % correct, not converted to IELTS bands.
- Pronunciation and tones are not scored automatically (speech-to-text gives a transcript only).
- No official HSK figures are shown until they are entered from the official standard and verified.

## Project layout

```
lib/
  core/        config, theme, routing, services (TTS, speech, recorder, AI), utils
  data/        models, local store (AppController), stats, built-in content
  features/    onboarding, home, academies, ielts, practice, chinese, hsk, coach, progress, profile
  shared/      reusable widgets and vector artwork
supabase/
  migrations/  database schema, Row Level Security, HSK versioning, AI quotas
  functions/   ai-tutor (AI orchestration), delete-account
  tests/       database tests (PGlite)
test/          unit and widget tests
docs/          setup and architecture
```

## Develop

```bash
flutter pub get
flutter analyze
flutter test
flutter run --dart-define-from-file=env.json     # env.json is optional; see env.example.json
```
