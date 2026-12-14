-- Learning path structure and access tests.
\set ON_ERROR_STOP on
set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$
declare first_lesson text;
begin
  select lesson_id into first_lesson from curriculum.path_nodes
   where track_id = 1 and kind = 'lesson' order by sort_order limit 1;
  if first_lesson <> 't1-s114-a1' then
    raise exception 'FAIL: Track 1 must start with An-Naas 114:1, got %', first_lesson;
  end if;
  if (select count(*) from curriculum.lessons where surah_number = 114) <> 6 then
    raise exception 'FAIL: An-Naas lesson count';
  end if;
  -- Unit order is descending Surah number.
  if (select array_agg(surah_number order by sort_order) from curriculum.units where track_id = 1) <> array[114,113]::smallint[] then
    raise exception 'FAIL: Juz 30 must run 114, 113, ...';
  end if;
  -- The app cannot mark lessons complete itself.
  begin
    insert into app.lesson_progress (user_id, lesson_id) values (auth.uid(), 't1-s114-a1');
    raise exception 'FAIL: client wrote lesson progress';
  exception when insufficient_privilege then null; end;
  -- The app cannot change the curriculum.
  begin
    update curriculum.lessons set sort_order = 999 where id = 't1-s114-a1';
    raise exception 'FAIL: client changed curriculum';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
select 'ALL PATH TESTS PASSED' as result;
