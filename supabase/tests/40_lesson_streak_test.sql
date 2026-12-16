-- Lesson completion, XP and streak rules. User 1 lives in Asia/Karachi (UTC+5).
\set ON_ERROR_STOP on
update curriculum.lessons set content_ready = true where id in ('t1-s114-a1', 't1-s114-a2');
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$
declare
  u uuid := '11111111-1111-1111-1111-111111111111';
  r jsonb; r2 jsonb;
  req uuid := '00000000-0000-0000-0000-000000000001';
begin
  -- Day 1 (15 Dec local): first lesson.
  r := game.complete_lesson_at(u, 't1-s114-a1', 80::smallint, array['s114a1w2'], req, '2026-12-15T05:00:00Z');
  if (r->>'xp_awarded')::int <> 10 or (r->>'streak_days')::int <> 1 or not (r->>'streak_increased')::bool then
    raise exception 'FAIL day 1: %', r; end if;
  -- Same request again: nothing changes.
  r2 := game.complete_lesson_at(u, 't1-s114-a1', 80::smallint, null, req, '2026-12-15T05:00:00Z');
  if r2 <> r then raise exception 'FAIL: retry changed result'; end if;
  if (select count(*) from game.xp_events where user_id = u) <> 1 then raise exception 'FAIL: retry gave XP'; end if;
  -- Repeat of the same lesson the same day: repeat XP once, streak unchanged.
  r := game.complete_lesson_at(u, 't1-s114-a1', 90::smallint, null, gen_random_uuid(), '2026-12-15T09:00:00Z');
  if (r->>'xp_awarded')::int <> 5 or (r->>'streak_increased')::bool then raise exception 'FAIL repeat: %', r; end if;
  r := game.complete_lesson_at(u, 't1-s114-a1', 90::smallint, null, gen_random_uuid(), '2026-12-15T10:00:00Z');
  if (r->>'xp_awarded')::int <> 0 then raise exception 'FAIL: XP farmed: %', r; end if;
  -- Another lesson the same day: XP yes, streak no.
  r := game.complete_lesson_at(u, 't1-s114-a2', 70::smallint, null, gen_random_uuid(), '2026-12-15T11:00:00Z');
  if (r->>'xp_awarded')::int <> 10 or (r->>'streak_increased')::bool or (r->>'streak_days')::int <> 1 then
    raise exception 'FAIL second lesson: %', r; end if;
  -- 20:00 UTC on 15 Dec is 01:00 on 16 Dec in Karachi: a new local day.
  r := game.complete_lesson_at(u, 't1-s114-a2', 70::smallint, null, gen_random_uuid(), '2026-12-15T20:00:00Z');
  if (r->>'streak_days')::int <> 2 or not (r->>'streak_increased')::bool then raise exception 'FAIL day 2: %', r; end if;
  -- Day 3 with a low score does not count for the streak.
  r := game.complete_lesson_at(u, 't1-s114-a1', 30::smallint, null, gen_random_uuid(), '2026-12-17T06:00:00Z');
  if (r->>'streak_increased')::bool then raise exception 'FAIL: low score counted'; end if;
  -- Stats on day 3: streak still shown (only one day since last activity).
  if (app.my_stats_at('2026-12-17T08:00:00Z')->>'streak_days')::int <> 2 then raise exception 'FAIL stats day 3'; end if;
  -- Stats on day 4 with day 3 missed: streak shows 0.
  if (app.my_stats_at('2026-12-18T08:00:00Z')->>'streak_days')::int <> 0 then raise exception 'FAIL stats after gap'; end if;
  -- Day 5 lesson restarts the streak at 1; longest stays 2.
  r := game.complete_lesson_at(u, 't1-s114-a1', 100::smallint, null, gen_random_uuid(), '2026-12-19T06:00:00Z');
  if (r->>'streak_days')::int <> 1 then raise exception 'FAIL restart: %', r; end if;
  if (select longest_days from game.streaks where user_id = u) <> 2 then raise exception 'FAIL longest'; end if;
  -- Wrong word went to the revision queue.
  if not exists (select 1 from app.revision_queue where user_id = u and word_id = 's114a1w2') then
    raise exception 'FAIL: revision queue'; end if;
  -- A lesson that is not ready cannot be completed.
  begin
    perform game.complete_lesson_at(u, 't1-s113-a1', 100::smallint, null, gen_random_uuid(), now());
    raise exception 'FAIL: locked lesson completed';
  exception when raise_exception then
    if sqlerrm like 'FAIL%' then raise; end if;
  end;
end $$;

-- App users cannot reach the internal function or write game tables.
set role authenticated;
do $$ begin
  begin
    perform game.complete_lesson_at('11111111-1111-1111-1111-111111111111', 't1-s114-a1', 100::smallint, null, gen_random_uuid(), now());
    raise exception 'FAIL: internal function callable';
  exception when insufficient_privilege then null; end;
  begin
    insert into game.xp_events (user_id, amount, reason, local_date) values (auth.uid(), 1000, 'cheat', current_date);
    raise exception 'FAIL: client wrote XP';
  exception when insufficient_privilege then null; end;
  -- The public entry point works and only for the caller.
  perform app.complete_lesson('t1-s114-a1', 100::smallint, null, gen_random_uuid());
  if (select count(distinct user_id) from game.xp_events) <> 1 then raise exception 'FAIL: saw other users XP'; end if;
end $$;
reset role;
select 'ALL LESSON AND STREAK TESTS PASSED' as result;
