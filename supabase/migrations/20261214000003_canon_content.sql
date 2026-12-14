-- Milestone M4: canonical Qur'an data and reviewed learning content.
-- canon.* holds source text exactly as published by its source, with a
-- checksum per Ayah. Nothing in the app can write to it; only the import
-- pipeline (service role) can. Every translated or explained item carries
-- its source edition and a review status; the app sees approved items only.

create table canon.sources (
  id             text primary key,           -- e.g. 'tanzil-uthmani'
  kind           text not null check (kind in ('quran_text', 'morphology', 'translation', 'word_translation', 'audio', 'transliteration')),
  title          text not null,
  author         text,
  edition        text,
  publisher      text,
  url            text,
  licence_note   text not null,               -- what the terms allow, in plain words
  permission_obtained boolean not null default false,
  retrieved_at   date
);

create table canon.surahs (
  number      smallint primary key check (number between 1 and 114),
  ayah_count  smallint not null check (ayah_count > 0)
);

create table canon.ayahs (
  surah_number smallint not null references canon.surahs (number),
  ayah_number  smallint not null check (ayah_number >= 1),
  text_uthmani text not null,
  sha256       text not null,                 -- of text_uthmani as imported
  source_id    text not null references canon.sources (id),
  primary key (surah_number, ayah_number),
  check (sha256 = encode(sha256(convert_to(text_uthmani, 'UTF8')), 'hex'))
);

create table canon.words (
  id           text primary key,              -- 's114a1w1'
  surah_number smallint not null,
  ayah_number  smallint not null,
  position     smallint not null check (position >= 1),
  text_arabic  text not null,
  source_id    text not null references canon.sources (id),
  foreign key (surah_number, ayah_number) references canon.ayahs (surah_number, ayah_number),
  unique (surah_number, ayah_number, position)
);

-- Review status shared by every reviewed item.
create type content.review_status as enum ('draft', 'in_review', 'approved', 'rejected');

create table canon.word_grammar (
  word_id      text primary key references canon.words (id),
  root         text,
  lemma        text,
  word_class   text not null,                 -- noun, verb, particle
  features     text,                          -- e.g. 'imperative, 2nd person, masculine, singular'
  source_id    text not null references canon.sources (id),
  status       content.review_status not null default 'draft'
);

create table canon.word_meanings (
  word_id      text not null references canon.words (id),
  language     text not null check (language in ('en', 'ur')),
  meaning      text not null,
  meaning_ur_roman text,                      -- required for Urdu
  source_id    text not null references canon.sources (id),
  status       content.review_status not null default 'draft',
  primary key (word_id, language),
  check (language <> 'ur' or length(trim(coalesce(meaning_ur_roman, ''))) > 0)
);

create table canon.word_pronunciations (
  word_id      text primary key references canon.words (id),
  transliteration text not null,
  source_id    text not null references canon.sources (id),
  status       content.review_status not null default 'draft'
);

create table canon.ayah_translations (
  surah_number smallint not null,
  ayah_number  smallint not null,
  language     text not null check (language in ('en', 'ur')),
  text         text not null,
  text_ur_roman text,
  source_id    text not null references canon.sources (id),
  status       content.review_status not null default 'draft',
  primary key (surah_number, ayah_number, language),
  foreign key (surah_number, ayah_number) references canon.ayahs (surah_number, ayah_number),
  check (language <> 'ur' or length(trim(coalesce(text_ur_roman, ''))) > 0)
);

-- Audit trail of every review decision.
create table content.reviews (
  id          bigint generated always as identity primary key,
  item_table  text not null,
  item_key    text not null,
  reviewer    text not null,
  decision    content.review_status not null,
  notes       text,
  decided_at  timestamptz not null default now()
);

-- Read access: canonical text is readable; everything reviewed is readable
-- only once approved. No write grants for app users anywhere in canon.
grant usage on schema canon to authenticated;
alter table canon.sources enable row level security;
alter table canon.surahs enable row level security;
alter table canon.ayahs enable row level security;
alter table canon.words enable row level security;
alter table canon.word_grammar enable row level security;
alter table canon.word_meanings enable row level security;
alter table canon.word_pronunciations enable row level security;
alter table canon.ayah_translations enable row level security;
alter table content.reviews enable row level security;

create policy sources_read on canon.sources for select to authenticated using (true);
create policy surahs_read on canon.surahs for select to authenticated using (true);
create policy ayahs_read on canon.ayahs for select to authenticated using (true);
create policy words_read on canon.words for select to authenticated using (true);
create policy grammar_read on canon.word_grammar for select to authenticated using (status = 'approved');
create policy meanings_read on canon.word_meanings for select to authenticated using (status = 'approved');
create policy pron_read on canon.word_pronunciations for select to authenticated using (status = 'approved');
create policy ayah_tr_read on canon.ayah_translations for select to authenticated using (status = 'approved');
grant select on all tables in schema canon to authenticated;

-- A lesson only opens when everything it needs is approved.
create function curriculum.refresh_content_ready(p_lesson text) returns boolean
language plpgsql security definer set search_path = '' as $$
declare ready boolean;
begin
  select coalesce(bool_and(
           exists (select 1 from canon.word_grammar g where g.word_id = w.id and g.status = 'approved')
       and exists (select 1 from canon.word_pronunciations p where p.word_id = w.id and p.status = 'approved')
       and exists (select 1 from canon.word_meanings m where m.word_id = w.id and m.language = 'en' and m.status = 'approved')
       and exists (select 1 from canon.word_meanings m where m.word_id = w.id and m.language = 'ur' and m.status = 'approved')
         ), false)
    into ready
    from curriculum.lessons l
    join canon.words w on w.surah_number = l.surah_number and w.ayah_number = l.ayah_number
   where l.id = p_lesson;
  update curriculum.lessons set content_ready = ready where id = p_lesson;
  return ready;
end $$;
revoke all on function curriculum.refresh_content_ready(text) from public;
