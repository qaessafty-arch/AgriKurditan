#!/usr/bin/env python3
"""Writes docs/LANGUAGE_REVIEW.md, the sheet a fluent reader marks, from
game/i18n/words.json. Run it after changing the words."""
import json
import pathlib

HERE = pathlib.Path(__file__).resolve().parent.parent
rows = json.loads((HERE / "game/i18n/words.json").read_text(encoding="utf8"))


def cell(text: str) -> str:
    return text.replace("|", "\\|").replace("\n", " / ").replace("\u00a0", " ")


out = ["""# Languages: the sheet to review

**Every translation here is a draft. It was written by a machine and nobody
fluent has read it.** The game says so in Settings and stays English until the
player chooses a language.

- Sorani (Arabic letters), Kurmanji (Latin letters) and Arabic. Badini in
  Arabic letters is not written yet: a reviewer should say if it is wanted.
- `{0}`, `{1}` stand for what the game fills in: a number, a place, a name.
- A `-` means that text is still English in that language.
- Checked against published wording for a few plain interface words only
  (close, show, copy, loading: the MUI and Ant Design libraries' Kurdish).
- Write corrections in the last column, or change `game/i18n/words.json` and
  run `tools/language_sheet.py`.

| Reviewer | Language | Date | Result |
|---|---|---|---|
| | Sorani | | not reviewed |
| | Kurmanji | | not reviewed |
| | Arabic | | not reviewed |

| # | English | Sorani | Kurmanji | Arabic | Correction |
|---|---|---|---|---|---|"""]
for i, (english, words) in enumerate(rows.items(), 1):
    words = [cell(w) for w in words] + ["-"] * (3 - len(words))
    out.append(f"| {i} | {cell(english)} | {' | '.join(words)} | |")
(HERE / "docs/LANGUAGE_REVIEW.md").write_text("\n".join(out) + "\n", encoding="utf8")
print(len(rows), "rows")
