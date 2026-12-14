-- Fahm foundation (milestone M2).
-- Canonical Qur'an data, other religious content, the learning sequence and
-- per-user data live in separate schemas so the curriculum can never edit
-- canonical text. Canonical tables arrive with milestone M4.

create schema if not exists canon;
create schema if not exists content;
create schema if not exists curriculum;
create schema if not exists app;
create schema if not exists game;
create schema if not exists social;
create schema if not exists league;
create schema if not exists challenge;

grant usage on schema curriculum, app, game to authenticated;

-- Six independent learning tracks ----------------------------------------
create table curriculum.tracks (
  id            smallint primary key,
  slug          text not null unique,
  name_en       text not null,
  name_ur       text not null,
  name_ur_roman text not null check (length(trim(name_ur_roman)) > 0),
  sort_order    smallint not null unique
);

alter table curriculum.tracks enable row level security;
create policy tracks_read on curriculum.tracks for select to authenticated using (true);
grant select on curriculum.tracks to authenticated;

-- Urdu names below are PLACEHOLDERS until reviewed by the content reviewer.
insert into curriculum.tracks (id, slug, name_en, name_ur, name_ur_roman, sort_order) values
  (1, 'quran-words',   'Qur''an Word by Word',      'قرآن لفظ بہ لفظ', 'Qur''an Lafz ba Lafz', 1),
  (2, 'memorisation',  'Surah Memorisation',        'حفظِ سورت',        'Hifz-e-Surat',         2),
  (3, 'grammar',       'Qur''anic Arabic Grammar',  'قرآنی عربی گرامر', 'Qur''ani Arabi Grammar', 3),
  (4, 'reading',       'Daily Qur''an Reading',     'روزانہ تلاوت',     'Rozana Tilawat',       4),
  (5, 'namaz',         'Namaz',                     'نماز',             'Namaz',                5),
  (6, 'azkar',         'Daily Azkar',               'روزانہ اذکار',     'Rozana Azkar',         6);

-- Mascots and looks --------------------------------------------------------
create table app.mascot_looks (
  id            text primary key,              -- e.g. 'boy-base', 'girl-30'
  mascot        text not null check (mascot in ('boy', 'girl')),
  streak_days   smallint not null check (streak_days >= 0),
  name_en       text not null,
  approved      boolean not null default false, -- art approved by reviewer
  unique (mascot, streak_days)
);
alter table app.mascot_looks enable row level security;
create policy mascot_looks_read on app.mascot_looks for select to authenticated using (true);
grant select on app.mascot_looks to authenticated;

insert into app.mascot_looks (id, mascot, streak_days, name_en) values
  ('boy-base', 'boy', 0, 'Base'), ('girl-base', 'girl', 0, 'Base');

-- Profiles -----------------------------------------------------------------
create table app.profiles (
  id             uuid primary key references auth.users (id) on delete cascade,
  username       text not null check (username ~ '^[a-z0-9_]{3,20}$'),
  display_name   text not null check (length(trim(display_name)) between 1 and 40),
  time_zone      text not null,                      -- IANA name, e.g. Asia/Karachi
  ui_language    text not null default 'en' check (ui_language in ('en', 'ur')),
  mascot         text not null check (mascot in ('boy', 'girl')),
  mascot_look    text not null references app.mascot_looks (id),
  level          text not null check (level in ('beginner', 'intermediate', 'advanced')),
  daily_goal_xp  smallint not null check (daily_goal_xp in (10, 20, 30, 50)),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create unique index profiles_username_key on app.profiles (lower(username));

alter table app.profiles enable row level security;
-- Owner only for now. Friends get summaries through a permission check in M8.
create policy profiles_select_own on app.profiles for select to authenticated using (id = auth.uid());
create policy profiles_insert_own on app.profiles for insert to authenticated with check (id = auth.uid());
create policy profiles_update_own on app.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
grant select, insert, update on app.profiles to authenticated;

-- A mascot look must belong to the chosen mascot and be unlocked.
create table app.user_mascot_unlocks (
  user_id     uuid not null references app.profiles (id) on delete cascade,
  look_id     text not null references app.mascot_looks (id),
  unlocked_at timestamptz not null default now(),
  primary key (user_id, look_id)
);
alter table app.user_mascot_unlocks enable row level security;
create policy unlocks_select_own on app.user_mascot_unlocks for select to authenticated using (user_id = auth.uid());
grant select on app.user_mascot_unlocks to authenticated;
-- No insert grant: unlocks are written by server code only.

create function app.profiles_before_write() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from app.mascot_looks l where l.id = new.mascot_look and l.mascot = new.mascot) then
    raise exception 'mascot look % does not belong to mascot %', new.mascot_look, new.mascot;
  end if;
  if new.mascot_look not like '%-base' and not exists (
      select 1 from app.user_mascot_unlocks u where u.user_id = new.id and u.look_id = new.mascot_look) then
    raise exception 'mascot look % is not unlocked', new.mascot_look;
  end if;
  new.updated_at := now();
  return new;
end $$;
create trigger profiles_before_write before insert or update on app.profiles
  for each row execute function app.profiles_before_write();

-- Base looks for both mascots are unlocked for everyone at sign-up, so the user can switch.
create function app.profiles_after_insert() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into app.user_mascot_unlocks (user_id, look_id)
  values (new.id, 'boy-base'), (new.id, 'girl-base') on conflict do nothing;
  insert into app.privacy_settings (user_id) values (new.id) on conflict do nothing;
  return new;
end $$;

-- Privacy ------------------------------------------------------------------
create table app.privacy_settings (
  user_id          uuid primary key references app.profiles (id) on delete cascade,
  progress_visibility text not null default 'friends' check (progress_visibility in ('friends', 'hidden')),
  prayer_logs_private boolean not null default true check (prayer_logs_private), -- always private for now
  updated_at       timestamptz not null default now()
);
alter table app.privacy_settings enable row level security;
create policy privacy_select_own on app.privacy_settings for select to authenticated using (user_id = auth.uid());
create policy privacy_update_own on app.privacy_settings for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
grant select, update on app.privacy_settings to authenticated;

create trigger profiles_after_insert after insert on app.profiles
  for each row execute function app.profiles_after_insert();

-- Username availability without exposing other profiles.
create function app.username_available(p_username text) returns boolean
language sql stable security definer set search_path = '' as $$
  select p_username ~ '^[a-z0-9_]{3,20}$'
     and not exists (select 1 from app.profiles where lower(username) = lower(p_username));
$$;
revoke all on function app.username_available(text) from public;
grant execute on function app.username_available(text) to authenticated;
