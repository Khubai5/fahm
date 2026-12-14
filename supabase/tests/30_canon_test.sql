-- Canonical content: import checks, immutability and review gating.
\set ON_ERROR_STOP on
\i :fixture_sql
do $$ begin
  if (select count(*) from canon.words where surah_number = 114) <> 5 then
    raise exception 'FAIL: expected 5 words (pause mark skipped)';
  end if;
  -- A wrong checksum is rejected by the database.
  begin
    insert into canon.ayahs values (114, 3, 'zeta', 'deadbeef', 'tanzil-uthmani');
    raise exception 'FAIL: bad checksum accepted';
  exception when check_violation then null; end;
  -- Urdu meaning without Roman Urdu is rejected.
  insert into canon.sources (id, kind, title, licence_note) values ('test-wbw', 'word_translation', 'Test', 'test');
  begin
    insert into canon.word_meanings (word_id, language, meaning, source_id) values ('s114a1w1', 'ur', 'x', 'test-wbw');
    raise exception 'FAIL: Urdu without Roman Urdu accepted';
  exception when check_violation then null; end;
  insert into canon.word_meanings values ('s114a1w1', 'ur', 'x', 'x-roman', 'test-wbw', 'draft');
end $$;

set role authenticated;
set request.jwt.claim.sub = '11111111-1111-1111-1111-111111111111';
do $$ begin
  if (select count(*) from canon.ayahs where surah_number = 114) <> 2 then raise exception 'FAIL: ayahs not readable'; end if;
  if (select count(*) from canon.word_meanings) <> 0 then raise exception 'FAIL: draft meaning visible'; end if;
  begin
    update canon.ayahs set text_uthmani = 'changed' where surah_number = 114;
    raise exception 'FAIL: client changed canonical text';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
update canon.word_meanings set status = 'approved' where word_id = 's114a1w1';
set role authenticated;
do $$ begin
  if (select count(*) from canon.word_meanings) <> 1 then raise exception 'FAIL: approved meaning hidden'; end if;
end $$;
reset role;
-- Lesson opens only when every word of its Ayah is fully approved.
do $$ begin
  if curriculum.refresh_content_ready('t1-s114-a1') then raise exception 'FAIL: lesson ready too early'; end if;
  insert into canon.word_meanings (word_id, language, meaning, meaning_ur_roman, source_id, status)
    select id, 'en', 'x', null, 'test-wbw', 'approved' from canon.words where surah_number = 114 and ayah_number = 1;
  insert into canon.word_meanings (word_id, language, meaning, meaning_ur_roman, source_id, status)
    select id, 'ur', 'x', 'x', 'test-wbw', 'approved' from canon.words where surah_number = 114 and ayah_number = 1
    on conflict do nothing;
  insert into canon.word_grammar (word_id, word_class, source_id, status)
    select id, 'noun', 'test-wbw', 'approved' from canon.words where surah_number = 114 and ayah_number = 1;
  if curriculum.refresh_content_ready('t1-s114-a1') then raise exception 'FAIL: ready without pronunciation'; end if;
  insert into canon.word_pronunciations (word_id, transliteration, source_id, status)
    select id, 'x', 'test-wbw', 'approved' from canon.words where surah_number = 114 and ayah_number = 1;
  if not curriculum.refresh_content_ready('t1-s114-a1') then raise exception 'FAIL: lesson should be ready'; end if;
end $$;
select 'ALL CANON TESTS PASSED' as result;
