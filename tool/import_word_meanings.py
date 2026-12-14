#!/usr/bin/env python3
"""Turn a word-meanings CSV into SQL for canon.word_meanings (status draft).

CSV columns: surah, ayah, position, arabic_reference, language, meaning,
meaning_ur_roman. Rows are matched to canon.words by surah, ayah and position;
the import fails if a word is missing, so meanings can never attach to the
wrong word. Urdu rows must have Roman Urdu.

Usage:
    python3 tool/import_word_meanings.py FILE.csv --source-id ID \
        --title "..." --author "..." > meanings.sql
"""
import argparse
import csv
import sys


def q(s):
    return "null" if s is None else "'" + s.replace("'", "''") + "'"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file")
    ap.add_argument("--source-id", required=True)
    ap.add_argument("--title", required=True)
    ap.add_argument("--author")
    ap.add_argument("--edition")
    ap.add_argument("--publisher")
    args = ap.parse_args()

    out = ["begin;"]
    out.append(
        "insert into canon.sources (id, kind, title, author, edition, publisher, licence_note) values ("
        f"{q(args.source_id)}, 'word_translation', {q(args.title)}, {q(args.author)}, {q(args.edition)}, "
        f"{q(args.publisher)}, 'Permission from the publisher required before publishing.') on conflict (id) do nothing;"
    )
    with open(args.file, encoding="utf-8") as f:
        for n, row in enumerate(csv.DictReader(f), 2):
            lang = row["language"].strip()
            roman = (row.get("meaning_ur_roman") or "").strip() or None
            if lang not in ("en", "ur"):
                sys.exit(f"line {n}: language must be en or ur")
            if lang == "ur" and not roman:
                sys.exit(f"line {n}: Urdu meaning without Roman Urdu")
            word_id = f"s{int(row['surah'])}a{int(row['ayah'])}w{int(row['position'])}"
            out.append(
                "do $$ begin if not exists (select 1 from canon.words where id = "
                f"{q(word_id)}) then raise exception 'word {word_id} not imported'; end if; end $$;"
            )
            out.append(
                "insert into canon.word_meanings (word_id, language, meaning, meaning_ur_roman, source_id, status) "
                f"values ({q(word_id)}, {q(lang)}, {q(row['meaning'].strip())}, {q(roman)}, {q(args.source_id)}, 'draft') "
                "on conflict (word_id, language) do update set meaning = excluded.meaning, "
                "meaning_ur_roman = excluded.meaning_ur_roman, source_id = excluded.source_id, status = 'draft';"
            )
    out.append("commit;")
    print("\n".join(out))


if __name__ == "__main__":
    main()
