-- Milestone M3: learning path structure.
-- The learning ORDER is data in curriculum.*; canonical Surah and Ayah numbers
-- are only referenced, never changed. Canonical text arrives with M4.

create table curriculum.units (
  id            text primary key,                 -- e.g. 't1-s114'
  track_id      smallint not null references curriculum.tracks (id),
  sort_order    integer not null,
  title_en      text not null,
  title_ur      text not null,
  title_ur_roman text not null check (length(trim(title_ur_roman)) > 0),
  surah_number  smallint check (surah_number between 1 and 114),  -- Track 1 and 2 only
  unique (track_id, sort_order)
);

create table curriculum.lessons (
  id            text primary key,                 -- e.g. 't1-s114-a1'
  track_id      smallint not null references curriculum.tracks (id),
  unit_id       text not null references curriculum.units (id),
  sort_order    integer not null,
  title_en      text not null,
  title_ur      text not null,
  title_ur_roman text not null check (length(trim(title_ur_roman)) > 0),
  surah_number  smallint check (surah_number between 1 and 114),
  ayah_number   smallint check (ayah_number >= 1),
  -- false until content is imported, reviewed and approved (M4).
  content_ready boolean not null default false,
  unique (track_id, sort_order)
);

create table curriculum.path_nodes (
  id          text primary key,
  track_id    smallint not null references curriculum.tracks (id),
  unit_id     text not null references curriculum.units (id),
  sort_order  integer not null,
  kind        text not null check (kind in ('lesson', 'chest', 'milestone')),
  lesson_id   text references curriculum.lessons (id),
  check ((kind = 'lesson') = (lesson_id is not null)),
  unique (track_id, sort_order)
);

alter table curriculum.units enable row level security;
alter table curriculum.lessons enable row level security;
alter table curriculum.path_nodes enable row level security;
create policy units_read on curriculum.units for select to authenticated using (true);
create policy lessons_read on curriculum.lessons for select to authenticated using (true);
create policy path_nodes_read on curriculum.path_nodes for select to authenticated using (true);
grant select on curriculum.units, curriculum.lessons, curriculum.path_nodes to authenticated;

-- Completed lessons per user. Written only by the server-side lesson
-- completion function (M5); the app can only read its own rows.
create table app.lesson_progress (
  user_id      uuid not null references app.profiles (id) on delete cascade,
  lesson_id    text not null references curriculum.lessons (id),
  completed_at timestamptz not null default now(),
  best_score   smallint not null default 0 check (best_score between 0 and 100),
  primary key (user_id, lesson_id)
);
alter table app.lesson_progress enable row level security;
create policy lesson_progress_select_own on app.lesson_progress
  for select to authenticated using (user_id = auth.uid());
grant select on app.lesson_progress to authenticated;

-- Seed: Track 1 starts with Juz 30 in descending Surah order (114, 113, ...).
-- Only the first two Surahs are seeded; the rest arrive with the content
-- import. Ayah counts (114: 6, 113: 5) are re-checked against the canonical
-- text in M4. Urdu titles are drafts pending review.
insert into curriculum.units (id, track_id, sort_order, title_en, title_ur, title_ur_roman, surah_number) values
  ('t1-s114', 1, 1, 'Surah An-Naas (114)', 'سورۃ الناس (114)', 'Surah An-Naas (114)', 114),
  ('t1-s113', 1, 2, 'Surah Al-Falaq (113)', 'سورۃ الفلق (113)', 'Surah Al-Falaq (113)', 113);

insert into curriculum.lessons (id, track_id, unit_id, sort_order, title_en, title_ur, title_ur_roman, surah_number, ayah_number)
select format('t1-s%s-a%s', s.surah, a),
       1, format('t1-s%s', s.surah), s.base + a,
       format('Ayah %s', a), format('آیت %s', a), format('Ayat %s', a),
       s.surah, a
from (values (114, 6, 0), (113, 5, 100)) as s(surah, ayahs, base),
     generate_series(1, s.ayahs) as a;

-- Path: lessons in order, a treasure chest after Ayah 3 of each Surah,
-- and a milestone at the end of each Surah.
insert into curriculum.path_nodes (id, track_id, unit_id, sort_order, kind, lesson_id)
select 'n-' || l.id, 1, l.unit_id, l.sort_order * 10, 'lesson', l.id
from curriculum.lessons l where l.track_id = 1;

insert into curriculum.path_nodes (id, track_id, unit_id, sort_order, kind) values
  ('n-t1-s114-chest1', 1, 't1-s114', 35, 'chest'),
  ('n-t1-s114-done',   1, 't1-s114', 65, 'milestone'),
  ('n-t1-s113-chest1', 1, 't1-s113', 1035, 'chest'),
  ('n-t1-s113-done',   1, 't1-s113', 1055, 'milestone');
