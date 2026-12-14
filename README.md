# Fahm (فَهْم)

Islamic learning and daily practice app for Android and iOS. Flutter + Supabase.

Planning documents: Stage 1 product plan and mascot brief (shared in the project thread).

## Status: milestone M2 (foundation)

| Area | State |
| --- | --- |
| Email sign-up, log-in, email confirmation | Implemented |
| Google and Apple sign-in | Implemented in code; **pending provider setup** in Supabase, Google Cloud and Apple Developer |
| Registration: language, profile, unique username, time zone, mascot, level, daily goal | Implemented |
| No guest access (router blocks the app until sign-up and onboarding finish) | Implemented |
| Urdu always shown with Roman Urdu in brackets; test fails if a Roman Urdu string is missing | Implemented |
| Urdu and Roman Urdu interface strings | **Draft, pending reviewer approval** |
| Database: schemas, six tracks, profiles, privacy defaults, mascot looks, row-level security | Implemented, tested locally |
| Six-tab navigation; Home with profile, mascot and six tracks from the database | Implemented |
| Mascot art | **Placeholder** drawn in code until approved illustrations arrive |
| Streak, XP, daily goal progress, continue learning | **Placeholder** (M5) |
| My Path, Progress, Friends, Leagues tabs; social sections on Home | **Not built yet** (later milestones) |
| Bundle id `app.fahm` | **Placeholder**, change before store setup |

## Run it

1. Create a Supabase project.
2. Apply `supabase/migrations/*.sql` in order (Supabase CLI `supabase db push`, or the SQL editor).
3. In the Supabase dashboard API settings, add `app` and `curriculum` to the exposed schemas.
4. In Auth settings, add `app.fahm://login-callback` as a redirect URL. Enable Google and Apple providers when their credentials are ready.
5. Run the app with your project's URL and publishable key (never commit them):

```
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR-KEY
```

Without these values the app shows a "not configured" screen.

## Tests

- `flutter analyze` and `flutter test`
- `supabase/tests/run_local.sh` runs the migrations and row-level security tests on a throwaway local Postgres (needs Postgres 16 binaries; run as a non-root user).

## Layout

```
lib/
  app/          app widget, router, theme, providers
  core/         config, interface strings, shared widgets
  features/     auth, onboarding, mascot, home, common
supabase/
  migrations/   SQL migrations, one schema per area
  tests/        local RLS test harness
```
