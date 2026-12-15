-- Review decision: Khubaib approved the An-Naas (114) word content on 2026-12-15
-- (Urdu meanings and Roman Urdu, English meanings, grammar, pronunciation).
begin;
insert into content.reviews (item_table, item_key, reviewer, decision, notes, decided_at)
select t.tbl, w.id, 'Khubaib', 'approved', 'An-Naas word content review', '2026-12-15T10:44:35Z'
from canon.words w
cross join (values ('canon.word_meanings'), ('canon.word_grammar'), ('canon.word_pronunciations')) as t(tbl)
where w.surah_number = 114;
update canon.word_meanings set status = 'approved' where word_id like 's114a%';
update canon.word_grammar set status = 'approved' where word_id like 's114a%';
update canon.word_pronunciations set status = 'approved' where word_id like 's114a%';
select curriculum.refresh_content_ready(id) from curriculum.lessons where surah_number = 114;
commit;
