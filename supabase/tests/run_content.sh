#!/usr/bin/env bash
# Applies migrations plus the real content imports in content/import to a
# throwaway local Postgres and checks they line up.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$here/../.."
pgbin="${PGBIN:-/usr/lib/postgresql/16/bin}"
tmp="$(mktemp -d)"
trap '"$pgbin/pg_ctl" -D "$tmp/data" stop -m immediate >/dev/null 2>&1 || true; rm -rf "$tmp"' EXIT
"$pgbin/initdb" -D "$tmp/data" -U postgres >/dev/null 2>&1
"$pgbin/pg_ctl" -D "$tmp/data" -o "-k $tmp -c listen_addresses=''" -w start >/dev/null
psql=(psql -h "$tmp" -U postgres -d postgres -v ON_ERROR_STOP=1 -q)
"${psql[@]}" -f "$here/00_local_shim.sql"
for f in "$root"/supabase/migrations/*.sql; do "${psql[@]}" -f "$f"; done
for f in "$root"/content/import/*tanzil*.sql; do "${psql[@]}" -f "$f"; done
for f in "$root"/content/import/*meanings*.sql "$root"/content/import/*grammar*.sql; do "${psql[@]}" -f "$f"; done
cp "$root"/content/import/*review*.sql "$tmp/" && chmod a+r "$tmp"/*review*.sql
"${psql[@]}" <<'SQL'
do $$ begin
  if (select ayah_count from canon.surahs where number = 114) <> 6 then raise exception 'FAIL: An-Naas should have 6 Ayahs'; end if;
  if (select count(*) from canon.words where surah_number = 114) <> 20 then raise exception 'FAIL: An-Naas word count'; end if;
  if (select text_arabic from canon.words where id = 's114a1w1') is null then raise exception 'FAIL: first word missing'; end if;
  if exists (select 1 from canon.words w where w.surah_number = 114
             and not exists (select 1 from canon.word_meanings m where m.word_id = w.id and m.language = 'ur')) then
    raise exception 'FAIL: An-Naas word without Urdu meaning';
  end if;
  if exists (select 1 from canon.words w where w.surah_number = 114 and (
       not exists (select 1 from canon.word_meanings m where m.word_id = w.id and m.language = 'en')
    or not exists (select 1 from canon.word_grammar g where g.word_id = w.id)
    or not exists (select 1 from canon.word_pronunciations p where p.word_id = w.id))) then
    raise exception 'FAIL: An-Naas word missing English, grammar or pronunciation';
  end if;
  if exists (select 1 from canon.word_meanings where status <> 'draft') then raise exception 'FAIL: imports must be draft'; end if;
  if curriculum.refresh_content_ready('t1-s114-a1') then raise exception 'FAIL: lesson must stay closed until review'; end if;
end $$;
SQL
# Apply the recorded review decisions, then the lessons must be open.
for f in "$tmp"/*review*.sql; do "${psql[@]}" -f "$f" >/dev/null; done
"${psql[@]}" <<'SQL'
do $$ begin
  if (select count(*) from curriculum.lessons where surah_number = 114 and content_ready) <> 6 then
    raise exception 'FAIL: all six An-Naas lessons should open after approval';
  end if;
  if (select count(*) from content.reviews where reviewer = 'Khubaib') <> 60 then raise exception 'FAIL: review trail'; end if;
end $$;
select 'CONTENT IMPORT CHECKS PASSED' as result;
SQL
