-- Row-level security tests for the foundation migration.
\set ON_ERROR_STOP on
insert into auth.users values ('11111111-1111-1111-1111-111111111111'), ('22222222-2222-2222-2222-222222222222');

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
insert into app.profiles (id, username, display_name, time_zone, mascot, mascot_look, level, daily_goal_xp)
values ('11111111-1111-1111-1111-111111111111', 'amina_1', 'Amina', 'Asia/Karachi', 'girl', 'girl-base', 'beginner', 20);

do $$ begin
  -- Cannot create a profile for someone else.
  begin
    insert into app.profiles (id, username, display_name, time_zone, mascot, mascot_look, level, daily_goal_xp)
    values ('22222222-2222-2222-2222-222222222222', 'other', 'Other', 'UTC', 'boy', 'boy-base', 'beginner', 10);
    raise exception 'FAIL: inserted profile for another user';
  exception when insufficient_privilege then null; end;
  -- Cannot pick a look that belongs to the other mascot.
  begin
    update app.profiles set mascot_look = 'boy-base' where id = auth.uid();
    raise exception 'FAIL: mismatched mascot look accepted';
  exception when raise_exception then
    if sqlerrm like 'FAIL%' then raise; end if;
  end;
  -- Can switch mascot.
  update app.profiles set mascot = 'boy', mascot_look = 'boy-base' where id = auth.uid();
  if (select count(*) from app.user_mascot_unlocks) <> 2 then raise exception 'FAIL: base looks not unlocked'; end if;
  if (select progress_visibility from app.privacy_settings) <> 'friends' then raise exception 'FAIL: privacy default'; end if;
  if (select count(*) from curriculum.tracks) <> 6 then raise exception 'FAIL: six tracks expected'; end if;
end $$;

-- Second user cannot see the first user's data and cannot take the username.
set request.jwt.claim.sub = '22222222-2222-2222-2222-222222222222';
do $$ begin
  if (select count(*) from app.profiles) <> 0 then raise exception 'FAIL: other profile visible'; end if;
  if (select count(*) from app.privacy_settings) <> 0 then raise exception 'FAIL: other privacy visible'; end if;
  if (select count(*) from app.user_mascot_unlocks) <> 0 then raise exception 'FAIL: other unlocks visible'; end if;
  if app.username_available('AMINA_1') then raise exception 'FAIL: username should be taken'; end if;
  if not app.username_available('bilal') then raise exception 'FAIL: username should be free'; end if;
  begin
    insert into app.user_mascot_unlocks (user_id, look_id) values (auth.uid(), 'boy-base');
    raise exception 'FAIL: client wrote an unlock';
  exception when insufficient_privilege then null; end;
end $$;

-- Signed-out users see nothing.
reset role;
set role anon;
do $$ begin
  begin
    perform 1 from app.profiles;
    raise exception 'FAIL: anon read profiles';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'ALL RLS TESTS PASSED' as result;
