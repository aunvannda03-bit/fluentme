# FluentMe: server setup (enables AI features)

The app works offline without any of this. Follow these steps to switch on the AI teachers and AI feedback.

## 1. Create a Supabase project

1. Sign up at supabase.com and create a project.
2. Install the Supabase CLI, then from this repository:

   ```bash
   supabase init                               # once; creates supabase/config.toml
   supabase link --project-ref YOUR-PROJECT-REF
   supabase db push                            # applies supabase/migrations in order
   ```

## 2. Choose an AI provider and set secrets

AI keys live **only** in Supabase secrets, never in the app or the APK.

```bash
cp supabase/functions/.env.example supabase/functions/.env
# edit supabase/functions/.env, then:
supabase secrets set --env-file supabase/functions/.env
```

| Secret | Purpose |
|---|---|
| `AI_PROVIDER` | `anthropic` (default) or `openai` (any OpenAI-compatible API) |
| `ANTHROPIC_API_KEY` | key for `anthropic` |
| `OPENAI_API_KEY`, `OPENAI_BASE_URL` | key and endpoint for `openai` |
| `AI_MODEL` | optional model name override |
| `AI_DAILY_LIMIT` | AI requests per learner per day (default 80) |
| `USER_STORAGE_BUCKETS` | private buckets to empty on account deletion (optional) |

English News uses web search, which is available with the `anthropic` provider.

## 3. Deploy the functions

```bash
supabase functions deploy ai-tutor
supabase functions deploy delete-account
```

## 4. Connect the app build

Add two **repository secrets** on GitHub (Settings → Secrets and variables → Actions):

- `SUPABASE_URL`: `https://YOUR-PROJECT-REF.supabase.co`
- `SUPABASE_ANON_KEY`: the project's publishable (anon) key

The next push builds an APK that connects to your project. Learners create an account in the app (Profile → Sign in) to use AI features.

For local builds: copy `env.example.json` to `env.json`, fill it in and run
`flutter run --dart-define-from-file=env.json`. `env.json` is git-ignored.

## 5. Tests

```bash
flutter test                                    # app unit and widget tests
cd supabase/tests && npm install && npm test    # database schema and RLS tests
```

## Release signing (before Google Play)

CI builds release APKs signed with the debug key, which is fine for installing on your own phone. For Google Play, create an upload keystore, add it as repository secrets, and configure `android/app/build.gradle.kts` to sign with it. Then build an App Bundle with `flutter build appbundle`.
