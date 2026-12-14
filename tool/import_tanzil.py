#!/usr/bin/env python3
"""Turn a Tanzil Qur'an text file into SQL for canon.* tables.

Input: the Tanzil "Text (with aya numbers)" download, one Ayah per line as
    surah|ayah|text
Lines starting with '#' and blank lines are ignored.

The text is copied verbatim (Tanzil's terms forbid changes). Each Ayah gets a
SHA-256 checksum, which the database re-checks on insert. Words are split on
spaces; tokens made only of Qur'anic annotation marks (pause signs etc.) are
not counted as words. Word splitting is a draft until the reviewer checks it.

Usage:
    python3 tool/import_tanzil.py FILE --surahs 114,113 > import.sql
"""
import argparse
import hashlib
import sys
import unicodedata

SOURCE_ID = "tanzil-uthmani"


def q(s):
    return "'" + s.replace("'", "''") + "'"


def is_mark_only(token):
    # Mn = nonspacing mark, Mc/Me = other marks, plus Arabic small high
    # signs and pause marks which Unicode classes as Mn or Po/So.
    return all(unicodedata.category(c)[0] in ("M", "P", "S") for c in token)


def parse(path):
    ayahs = {}
    with open(path, encoding="utf-8") as f:
        for n, line in enumerate(f, 1):
            line = line.rstrip("\n").rstrip("\r")
            if not line.strip() or line.startswith("#"):
                continue
            parts = line.split("|", 2)
            if len(parts) != 3:
                sys.exit(f"line {n}: expected surah|ayah|text")
            s, a, text = int(parts[0]), int(parts[1]), parts[2]
            if (s, a) in ayahs:
                sys.exit(f"line {n}: duplicate {s}:{a}")
            ayahs[(s, a)] = text
    return ayahs


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("file")
    ap.add_argument("--surahs", help="comma-separated Surah numbers to import (default all)")
    ap.add_argument("--retrieved", default=None, help="date the file was downloaded, YYYY-MM-DD")
    args = ap.parse_args()

    ayahs = parse(args.file)
    # Tanzil can add the Bismillah to the start of each Surah's first Ayah.
    # That shifts every word position, so such files are refused: download
    # again with the Bismillah option turned off.
    bismillah = ayahs.get((1, 1))
    if bismillah:
        for (s, a), text in ayahs.items():
            if a == 1 and s not in (1, 9) and text.startswith(bismillah):
                sys.exit(f"{s}:1 starts with the Bismillah: download the text without the Bismillah option")
    wanted = sorted({s for s, _ in ayahs}) if not args.surahs else [int(x) for x in args.surahs.split(",")]

    out = ["begin;"]
    out.append(
        "insert into canon.sources (id, kind, title, url, licence_note, retrieved_at) values ("
        f"{q(SOURCE_ID)}, 'quran_text', 'Tanzil Quran Text (Uthmani)', 'https://tanzil.net/download/', "
        "'Verbatim copies allowed in any app with the source credited and linked; changing the text is not allowed.', "
        f"{q(args.retrieved) if args.retrieved else 'null'}) on conflict (id) do nothing;"
    )
    for s in wanted:
        nums = sorted(a for (ss, a) in ayahs if ss == s)
        if not nums:
            sys.exit(f"surah {s} not in file")
        if nums != list(range(1, len(nums) + 1)):
            sys.exit(f"surah {s}: Ayah numbers are not 1..{len(nums)}")
        out.append(f"insert into canon.surahs (number, ayah_count) values ({s}, {len(nums)}) "
                   "on conflict (number) do update set ayah_count = excluded.ayah_count;")
        for a in nums:
            text = ayahs[(s, a)]
            digest = hashlib.sha256(text.encode("utf-8")).hexdigest()
            out.append(
                "insert into canon.ayahs (surah_number, ayah_number, text_uthmani, sha256, source_id) values "
                f"({s}, {a}, {q(text)}, {q(digest)}, {q(SOURCE_ID)});"
            )
            pos = 0
            for token in text.split():
                if is_mark_only(token):
                    continue
                pos += 1
                out.append(
                    "insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values "
                    f"({q(f's{s}a{a}w{pos}')}, {s}, {a}, {pos}, {q(token)}, {q(SOURCE_ID)});"
                )
    out.append("commit;")
    print("\n".join(out))


if __name__ == "__main__":
    main()
