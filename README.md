# Fahm (فَهْم)

Islamic learning and daily practice app for Android and iOS. Flutter + Supabase.

Planning documents: Stage 1 product plan and mascot brief (shared in the project thread).

## Status: milestones M2 (foundation) and M3 (winding path)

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
| My Path: six-track switcher; Track 1 winding path with units, done / current / locked lessons, treasure chests, milestones and the mascot beside the current lesson | Implemented (M3) |
| Track 1 path data: Juz 30 from Surah 114 downward; only An-Naas (114) and Al-Falaq (113) seeded so far | Implemented; more Surahs arrive with the content import (M4) |
| Paths for Tracks 2 to 6 | **Not built yet**: shows a labelled empty state until their lessons exist |
| Lesson player for all six An-Naas Ayahs: Ayah intro, word cards (Arabic, transliteration, English, Urdu with Roman Urdu, grammar), English and Urdu choice questions, match pairs, arrange the Ayah, results. Wrong options come from the whole Surah, and short Ayahs bring back earlier words in the matching round | Implemented (M5); Start opens a lesson only when all its word content is approved |
| Opening chests | **Not built yet** (Stage 9) |
| Mascot art | **Placeholder** drawn in code until approved illustrations arrive |
| Streak, XP and daily goal progress, worked out on the server in the user's own time zone; wrong words go to a revision queue | Implemented (M5) |
| XP amounts (10 first time, 5 repeat, once per lesson per day) and the 50% score a streak day needs | **Placeholder values** in `game.config` until decision D14 is approved |
| Progress, Friends, Leagues tabs; social sections on Home | **Not built yet** (later milestones) |
| Canonical text tables, checksums, review status, Tanzil importer | Implemented (M4) |
| An-Naas Arabic text (Tanzil Simple 1.1) and Urdu word meanings (Hafiz Nazar Ahmad) | Imported; Urdu and Roman Urdu approved by Khubaib on 2026-12-15 |
| An-Naas English meanings, grammar and transliteration (Quranic Arabic Corpus, from screenshots) | Imported; approved by Khubaib on 2026-12-15; root and lemma not yet recorded |
| Audio: Ayah recitation and word-by-word clips streamed from Quran Foundation through the `qf-audio` Edge Function (the secret stays on the server; nothing is rehosted) | Implemented; **needs Quran Foundation credentials** (see "Audio setup") |
| Bundle id `app.fahm` | **Placeholder**, change before store setup |

## Run it

1. Create a Supabase project.
2. Apply `supabase/migrations/*.sql` in order (Supabase CLI `supabase db push`, or the SQL editor).
3. In the Supabase dashboard API settings, add `app`, `curriculum` and `canon` to the exposed schemas.
4. In Auth settings, add `app.fahm://login-callback` as a redirect URL. Enable Google and Apple providers when their credentials are ready.
5. Run the app with your project's URL and publishable key (never commit them):

```
flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR-KEY
```

Without these values the app shows a "not configured" screen.

## Importing Qur'an text (M4)

Fahm uses the Tanzil Quran Text, Simple script, version 1.1 (chosen 14 Dec 2026).
Ready-made imports live in `content/import/` (An-Naas so far): run them against the
database with the service role, Tanzil text first, then word meanings.
`supabase/tests/run_content.sh` checks they line up.

To import more Surahs: `python3 tool/import_tanzil.py quran-simple.txt --script simple --version 1.1 --surahs 113 --retrieved YYYY-MM-DD [--strip-added-bismillah] > import.sql`.
Every Ayah's checksum is re-checked by the database.

Word grammar, pronunciation, meanings and translations start as `draft`. The app only sees `approved` rows, and a lesson opens only when every word of its Ayah is approved (`curriculum.refresh_content_ready`).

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

## Audio setup

Audio comes from the Quran Foundation Content API. The app never holds the
client secret: it calls the `qf-audio` Edge Function, which gets a token,
looks up the Ayah and word audio URLs, and returns them. The phone then
streams the files from Quran Foundation's CDN. Pre-live credentials only
cover Surahs 1 and 2, so use production credentials.

1. Create a Backend/server app at https://dev-console.quran.foundation and
   note the production client ID and secret.
2. In this GitHub repository, add the secrets `QF_CLIENT_ID` and
   `QF_CLIENT_SECRET`. CI then runs `tool/qf_audio_smoke.ts`, which checks
   that all six An-Naas Ayahs and their 20 word clips stream.
3. Add `SUPABASE_ACCESS_TOKEN` and `SUPABASE_PROJECT_REF` secrets, then run
   the "Deploy audio function" workflow from the Actions tab. It copies the
   Quran Foundation secrets to Supabase and deploys `qf-audio`.

Optional repository variables: `QF_RECITATION_ID` (an Ayah-by-Ayah
recitation id, default 7) and `QF_SCOPE`.

Local check: `QF_CLIENT_ID=... QF_CLIENT_SECRET=... deno run --allow-net --allow-env tool/qf_audio_smoke.ts`
