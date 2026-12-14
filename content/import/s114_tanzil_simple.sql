-- Derived from the Tanzil Quran Text. Copyright (C) 2007-2026 Tanzil Project.
-- License: Creative Commons Attribution 3.0. Verbatim copy; changing the text is not allowed.
-- Source: https://tanzil.net  (check updates at http://tanzil.net/updates/)
begin;
insert into canon.sources (id, kind, title, edition, url, licence_note, retrieved_at) values ('tanzil-simple', 'quran_text', 'Tanzil Quran Text (Simple, Version 1.1)', '1.1', 'https://tanzil.net/download/', 'Tanzil Project, tanzil.net, Creative Commons Attribution 3.0. Verbatim copies allowed in any app with the source credited and linked to tanzil.net; changing the text is not allowed. Imported with the download''s added Bismillah removed from first Ayahs.', '2026-12-14') on conflict (id) do nothing;
insert into canon.surahs (number, ayah_count) values (114, 6) on conflict (number) do update set ayah_count = excluded.ayah_count;
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 1, 'قُلْ أَعُوذُ بِرَبِّ النَّاسِ', 'a32116ab4318b64767d1f5acc9b62d67e88d3b916ba936e02e7a85322ed869f8', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a1w1', 114, 1, 1, 'قُلْ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a1w2', 114, 1, 2, 'أَعُوذُ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a1w3', 114, 1, 3, 'بِرَبِّ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a1w4', 114, 1, 4, 'النَّاسِ', 'tanzil-simple');
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 2, 'مَلِكِ النَّاسِ', '7a73933cc6a9bc35f70da4ce1e5f6f7e7999da78c5d11180408eb8cc3b374db9', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a2w1', 114, 2, 1, 'مَلِكِ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a2w2', 114, 2, 2, 'النَّاسِ', 'tanzil-simple');
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 3, 'إِلَـٰهِ النَّاسِ', 'e904875b642f4d81e9a3517c8145b34d5f92c877514531dd109ea6055ec4d121', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a3w1', 114, 3, 1, 'إِلَـٰهِ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a3w2', 114, 3, 2, 'النَّاسِ', 'tanzil-simple');
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 4, 'مِن شَرِّ الْوَسْوَاسِ الْخَنَّاسِ', 'a1d7ef4547ba98ee8d83f7c896024806b9ff0dacd5407a4b4e1ce77b9f61f752', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a4w1', 114, 4, 1, 'مِن', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a4w2', 114, 4, 2, 'شَرِّ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a4w3', 114, 4, 3, 'الْوَسْوَاسِ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a4w4', 114, 4, 4, 'الْخَنَّاسِ', 'tanzil-simple');
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 5, 'الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ', 'a1dc4610c034e149adf6e7475d7080297391dfb50fb55a31ac392868d9c85b4d', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a5w1', 114, 5, 1, 'الَّذِي', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a5w2', 114, 5, 2, 'يُوَسْوِسُ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a5w3', 114, 5, 3, 'فِي', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a5w4', 114, 5, 4, 'صُدُورِ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a5w5', 114, 5, 5, 'النَّاسِ', 'tanzil-simple');
insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values (114, 6, 'مِنَ الْجِنَّةِ وَالنَّاسِ', 'bbd8a9f769315cae0a16308b1452b42bd9fdb512ee313fcddd4483fe22adfbfb', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a6w1', 114, 6, 1, 'مِنَ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a6w2', 114, 6, 2, 'الْجِنَّةِ', 'tanzil-simple');
insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values ('s114a6w3', 114, 6, 3, 'وَالنَّاسِ', 'tanzil-simple');
commit;
