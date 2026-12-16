-- Milestone M5: lesson completion, XP, personal streak and revision queue.
-- All scoring happens here on the server. The app can only call
-- app.complete_lesson and read its own results.

grant usage on schema game to authenticated;

-- Values to approve in decision D14 (placeholders until then).
create table game.config (
  key   text primary key,
  value integer not null,
  note  text
);
insert into game.config (key, value, note) values
  ('xp_first_completion', 10, 'PLACEHOLDER pending D14: first time a lesson is completed'),
  ('xp_repeat_completion', 5, 'PLACEHOLDER pending D14: repeat of a lesson, once per lesson per day'),
  ('qualifying_min_score', 50, 'PLACEHOLDER pending D14: score needed for a lesson to count for the streak');

create table game.xp_events (
  id          bigint generated always as identity primary key,
  user_id     uuid not null references app.profiles (id) on delete cascade,
  amount      integer not null check (amount > 0),
  reason      text not null,
  lesson_id   text references curriculum.lessons (id),
  local_date  date not null,
  created_at  timestamptz not null default now(),
  -- At most one XP award per lesson, reason and day: no farming.
  unique (user_id, lesson_id, reason, local_date)
);

create table game.daily_activity (
  user_id         uuid not null references app.profiles (id) on delete cascade,
  local_date      date not null,
  first_lesson_at timestamptz not null,
  primary key (user_id, local_date)
);

create table game.streaks (
  user_id          uuid primary key references app.profiles (id) on delete cascade,
  current_days     integer not null default 0,
  longest_days     integer not null default 0,
  last_active_date date
);

-- Every completion request, so a retried request changes nothing.
create table game.lesson_completions (
  request_id   uuid primary key,
  user_id      uuid not null references app.profiles (id) on delete cascade,
  lesson_id    text not null references curriculum.lessons (id),
  score        smallint not null,
  result       jsonb not null,
  created_at   timestamptz not null default now()
);

create table app.revision_queue (
  user_id     uuid not null references app.profiles (id) on delete cascade,
  word_id     text not null references canon.words (id),
  wrong_count integer not null default 1,
  due_on      date not null,
  primary key (user_id, word_id)
);

alter table game.config enable row level security;
alter table game.xp_events enable row level security;
alter table game.daily_activity enable row level security;
alter table game.streaks enable row level security;
alter table game.lesson_completions enable row level security;
alter table app.revision_queue enable row level security;
create policy xp_own on game.xp_events for select to authenticated using (user_id = auth.uid());
create policy daily_own on game.daily_activity for select to authenticated using (user_id = auth.uid());
create policy streak_own on game.streaks for select to authenticated using (user_id = auth.uid());
create policy completions_own on game.lesson_completions for select to authenticated using (user_id = auth.uid());
create policy revision_own on app.revision_queue for select to authenticated using (user_id = auth.uid());
grant select on game.xp_events, game.daily_activity, game.streaks, game.lesson_completions, app.revision_queue to authenticated;

-- Core logic, with the time passed in so it can be tested. Not callable by users.
create function game.complete_lesson_at(
  p_user uuid, p_lesson text, p_score smallint, p_wrong_words text[], p_request uuid, p_at timestamptz)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_tz        text;
  v_today     date;
  v_prev      jsonb;
  v_first     boolean;
  v_xp        integer := 0;
  v_reason    text;
  v_new_day   boolean := false;
  v_streak    game.streaks;
  v_min       integer;
  v_result    jsonb;
begin
  if p_score < 0 or p_score > 100 then raise exception 'score out of range'; end if;

  select result into v_prev from game.lesson_completions where request_id = p_request and user_id = p_user;
  if found then return v_prev; end if;

  if not exists (select 1 from curriculum.lessons where id = p_lesson and content_ready) then
    raise exception 'lesson % is not available', p_lesson;
  end if;

  select time_zone into v_tz from app.profiles where id = p_user;
  if v_tz is null then raise exception 'no profile'; end if;
  v_today := (p_at at time zone v_tz)::date;

  -- One completion at a time per user: lock the streak row.
  insert into game.streaks (user_id) values (p_user) on conflict do nothing;
  select * into v_streak from game.streaks where user_id = p_user for update;

  v_first := not exists (select 1 from app.lesson_progress where user_id = p_user and lesson_id = p_lesson);
  insert into app.lesson_progress (user_id, lesson_id, completed_at, best_score)
  values (p_user, p_lesson, p_at, p_score)
  on conflict (user_id, lesson_id) do update set best_score = greatest(app.lesson_progress.best_score, excluded.best_score);

  -- XP: first completion, or one repeat award per lesson per day.
  v_reason := case when v_first then 'lesson_first' else 'lesson_repeat' end;
  insert into game.xp_events (user_id, amount, reason, lesson_id, local_date, created_at)
  select p_user, c.value, v_reason, p_lesson, v_today, p_at
    from game.config c
   where c.key = case when v_first then 'xp_first_completion' else 'xp_repeat_completion' end
  on conflict do nothing
  returning amount into v_xp;
  v_xp := coalesce(v_xp, 0);

  -- Streak: only the first qualifying lesson of a local day counts.
  select value into v_min from game.config where key = 'qualifying_min_score';
  if p_score >= v_min then
    insert into game.daily_activity (user_id, local_date, first_lesson_at)
    values (p_user, v_today, p_at) on conflict do nothing;
    v_new_day := found;
    if v_new_day then
      v_streak.current_days := case
        when v_streak.last_active_date = v_today - 1 then v_streak.current_days + 1
        else 1 end;
      v_streak.longest_days := greatest(v_streak.longest_days, v_streak.current_days);
      v_streak.last_active_date := v_today;
      update game.streaks set current_days = v_streak.current_days,
        longest_days = v_streak.longest_days, last_active_date = v_today where user_id = p_user;
    end if;
  end if;

  -- Words answered wrongly go to the revision queue for tomorrow.
  insert into app.revision_queue (user_id, word_id, wrong_count, due_on)
  select p_user, w, 1, v_today + 1 from unnest(coalesce(p_wrong_words, '{}')) as w
   where exists (select 1 from canon.words cw where cw.id = w)
  on conflict (user_id, word_id) do update
    set wrong_count = app.revision_queue.wrong_count + 1, due_on = excluded.due_on;

  v_result := jsonb_build_object(
    'xp_awarded', v_xp,
    'streak_days', v_streak.current_days,
    'streak_increased', v_new_day,
    'local_date', v_today);
  insert into game.lesson_completions (request_id, user_id, lesson_id, score, result)
  values (p_request, p_user, p_lesson, p_score, v_result);
  return v_result;
end $$;
revoke all on function game.complete_lesson_at(uuid, text, smallint, text[], uuid, timestamptz) from public;

-- What the app calls. The server's clock decides the day.
create function app.complete_lesson(p_lesson text, p_score smallint, p_wrong_words text[], p_request uuid)
returns jsonb language sql security definer set search_path = '' as $$
  select game.complete_lesson_at(auth.uid(), p_lesson, p_score, p_wrong_words, p_request, now());
$$;
revoke all on function app.complete_lesson(text, smallint, text[], uuid) from public;
grant execute on function app.complete_lesson(text, smallint, text[], uuid) to authenticated;

-- Dashboard numbers. A streak still shows until a whole day is missed.
create function app.my_stats_at(p_at timestamptz) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_today date; v_s game.streaks; v_tz text;
begin
  select time_zone into v_tz from app.profiles where id = auth.uid();
  if v_tz is null then return null; end if;
  v_today := (p_at at time zone v_tz)::date;
  select * into v_s from game.streaks where user_id = auth.uid();
  return jsonb_build_object(
    'streak_days', case when v_s.last_active_date >= v_today - 1 then v_s.current_days else 0 end,
    'longest_days', coalesce(v_s.longest_days, 0),
    'total_xp', (select coalesce(sum(amount), 0) from game.xp_events where user_id = auth.uid()),
    'today_xp', (select coalesce(sum(amount), 0) from game.xp_events where user_id = auth.uid() and local_date = v_today));
end $$;
revoke all on function app.my_stats_at(timestamptz) from public;

create function app.my_stats() returns jsonb language sql stable security definer set search_path = '' as $$
  select app.my_stats_at(now());
$$;
revoke all on function app.my_stats() from public;
grant execute on function app.my_stats() to authenticated;
