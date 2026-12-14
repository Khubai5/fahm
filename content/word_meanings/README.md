# Word meanings

Sources chosen by Khubaib on 14 Dec 2026:

| Layer | Source |
| --- | --- |
| Arabic text | Tanzil Quran Text |
| English word by word | Quranic Arabic Corpus (corpus.quran.com) |
| Urdu word by word | Aasaan Urdu Tarjuma Quran Majeed, Hafiz Nazar Ahmad, Muslim Academy, 18/29 Muhammad Nagar, Lahore. Title page checked 14 Dec 2026 (digital copy); it shows no edition number or year. |

Meanings are stored per word occurrence (Surah, Ayah, position), never per
dictionary word, so each meaning keeps the sense it has in its own Ayah.
English and Urdu are separate rows linked to the same Arabic word.

`s114_ur_hafiz_nazir_ahmad.csv`: Urdu word-by-word meanings for Surah An-Naas,
transcribed from a scanned page of the book supplied by Khubaib on 14 Dec 2026.

- `meaning` (Urdu) is transcribed from the scan. **Draft until checked against the page.**
- `meaning_ur_roman` was written by Claude. **Draft until approved by the reviewer.**
- `arabic_reference` is only a reading aid copied from the page; the app's Arabic
  always comes from the Tanzil text in `canon.words`, matched by surah, ayah and position.
- Edition and year: not shown on the title page; recorded as unknown.
- Publisher permission: to be obtained by Khubaib before publishing.

Import with `tool/import_word_meanings.py`; rows load with status `draft`.
