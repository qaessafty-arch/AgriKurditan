---
paths:
  - "game/assets/**"
---
# Asset importing and licensing

- Before adding any asset: confirm the licence from the **source's own licence
  file or page**, not a third-party listing. Acceptable without asking: CC0.
  CC-BY 4.0 only with credit added to `CREDITS.txt` and the in-game Credits.
  Anything else (CC-BY-SA, NC, ND, "free for personal use", unknown, ripped,
  AI-generated with unclear rights): ask the owner first.
- Every asset folder has a `SOURCE.txt`, `CREDITS.txt` or `LICENSE*` naming
  author, link, licence and changes made; and a row in `docs/ASSETS.md`.
- Do not delete, rename or move existing assets without owner approval; scenes
  and code reference them by `res://` path.
- Import for Android and Windows: VRAM compression on (ETC2/ASTC and S3TC/BPTC
  are both enabled in `project.godot`), mipmaps for 3D textures, LODs on meshes,
  1k textures unless justified, scale in metres, colliders from simple shapes.
- Record triangle counts and texture sizes for anything placed many times or
  large on screen, against the budgets in `performance.md`.
- Placeholders are allowed only when marked as placeholders (in `ASSETS.md` and
  the inventory) and swappable without code changes.
- Cultural content (clothing, architecture, music, inscriptions, language):
  needs a recorded source; Kurdish and Arabic text needs a fluent reviewer;
  machine translation only as a marked placeholder (`docs/MASTER_GAME_DESIGN.md` §4).
