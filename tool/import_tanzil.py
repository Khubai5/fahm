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
    ap.add_argument("--script", choices=["uthmani", "simple"], default="uthmani")
    ap.add_argument("--version", default=None, help="Tanzil version from the file's header, e.g. 1.1")
    ap.add_argument("--strip-added-bismillah", action="store_true",
                    help="remove the Bismillah that Tanzil's download option adds to the start of "
                         "each Surah's first Ayah (exact match of 1:1 only); the rest stays verbatim")
    args = ap.parse_args()

    ayahs = parse(args.file)
    # Tanzil can add the Bismillah to the start of each Surah's first Ayah.
    # That shifts every word position, so such files are refused: download
    # again with the Bismillah option turned off.
    bismillah = ayahs.get((1, 1))
    if bismillah:
        for (s, a), text in list(ayahs.items()):
            if a == 1 and s not in (1, 9) and text.startswith(bismillah):
                if not args.strip_added_bismillah:
                    sys.exit(f"{s}:1 starts with the Bismillah: download the text without the "
                             "Bismillah option, or pass --strip-added-bismillah")
                ayahs[(s, a)] = text[len(bismillah):].lstrip(" ")
    wanted = sorted({s for s, _ in ayahs}) if not args.surahs else [int(x) for x in args.surahs.split(",")]

    source_id = f"tanzil-{args.script}"
    title = f"Tanzil Quran Text ({args.script.capitalize()}{', Version ' + args.version if args.version else ''})"
    note = ("Tanzil Project, tanzil.net, Creative Commons Attribution 3.0. Verbatim copies allowed in any app "
            "with the source credited and linked to tanzil.net; changing the text is not allowed."
            + (" Imported with the download's added Bismillah removed from first Ayahs." if args.strip_added_bismillah else ""))
    out = ["-- Derived from the Tanzil Quran Text. Copyright (C) 2007-2026 Tanzil Project.",
           "-- License: Creative Commons Attribution 3.0. Verbatim copy; changing the text is not allowed.",
           "-- Source: https://tanzil.net  (check updates at http://tanzil.net/updates/)",
           "begin;"]
    out.append(
        "insert into canon.sources (id, kind, title, edition, url, licence_note, retrieved_at) values ("
        f"{q(source_id)}, 'quran_text', {q(title)}, {q(args.version) if args.version else 'null'}, 'https://tanzil.net/download/', "
        f"{q(note)}, {q(args.retrieved) if args.retrieved else 'null'}) on conflict (id) do nothing;"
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
                "insert into canon.ayahs (surah_number, ayah_number, text_arabic, sha256, source_id) values "
                f"({s}, {a}, {q(text)}, {q(digest)}, {q(source_id)});"
            )
            pos = 0
            for token in text.split():
                if is_mark_only(token):
                    continue
                pos += 1
                out.append(
                    "insert into canon.words (id, surah_number, ayah_number, position, text_arabic, source_id) values "
                    f"({q(f's{s}a{a}w{pos}')}, {s}, {a}, {pos}, {q(token)}, {q(source_id)});"
                )
    out.append("commit;")
    print("\n".join(out))


if __name__ == "__main__":
    main()
