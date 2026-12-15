#!/usr/bin/env python3
"""Turn a Corpus grammar CSV into SQL for canon.word_grammar and
canon.word_pronunciations (status draft).

CSV columns: surah, ayah, position, transliteration, word_class, features.
Root and lemma are left empty unless a column provides them; nothing is
guessed. Each row must match an imported word.
"""
import argparse
import csv


def q(s):
    return "null" if s is None or s == "" else "'" + s.replace("'", "''") + "'"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file")
    ap.add_argument("--source-id", default="quranic-arabic-corpus")
    args = ap.parse_args()
    out = ["begin;",
           "insert into canon.sources (id, kind, title, author, url, licence_note) values ("
           f"{q(args.source_id)}, 'morphology', 'The Quranic Arabic Corpus (word by word)', 'Kais Dukes', "
           "'https://corpus.quran.com', 'GNU General Public License with terms of use: verbatim, source credited "
           "and linked. Legal view on GPL use pending.') on conflict (id) do nothing;"]
    with open(args.file, encoding="utf-8") as f:
        for row in csv.DictReader(f):
            wid = f"s{int(row['surah'])}a{int(row['ayah'])}w{int(row['position'])}"
            out.append(
                "do $$ begin if not exists (select 1 from canon.words where id = "
                f"{q(wid)}) then raise exception 'word {wid} not imported'; end if; end $$;")
            out.append(
                "insert into canon.word_grammar (word_id, root, lemma, word_class, features, source_id, status) values "
                f"({q(wid)}, {q(row.get('root'))}, {q(row.get('lemma'))}, {q(row['word_class'])}, {q(row['features'])}, "
                f"{q(args.source_id)}, 'draft') on conflict (word_id) do update set word_class = excluded.word_class, "
                "features = excluded.features, source_id = excluded.source_id, status = 'draft';")
            out.append(
                "insert into canon.word_pronunciations (word_id, transliteration, source_id, status) values "
                f"({q(wid)}, {q(row['transliteration'])}, {q(args.source_id)}, 'draft') on conflict (word_id) do update "
                "set transliteration = excluded.transliteration, source_id = excluded.source_id, status = 'draft';")
    out.append("commit;")
    print("\n".join(out))


if __name__ == "__main__":
    main()
