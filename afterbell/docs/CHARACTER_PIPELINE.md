# How Rojan's people are made (2026-12-26)

Everything is made by scripts from sources with a licence, so a person can be
rebuilt, changed and undone. Blender's Python module (`bpy`) is a tool on the
maker's computer only; the game does not need it.

## Steps

| Step | Command (`tools/assets/`) | Makes |
|---|---|---|
| Skeleton | `dump_skeleton.gd` | The game's 65 bones as `skel.json` |
| Heads | `build_heads.py ASSETS OUT` | Six heads and `T_Men_Heads.png` |
| Cloth | `build_people.py drape jacket\|full\|straight\|fitted ASSETS SKEL WORK` | Jacket and trousers fall onto the body by cloth simulation |
| Everything | `build_people.py finish ASSETS SKEL WORK FABRIC OUT HEADS` | `people.glb`, the clothes' maps, the skin maps |
| In the game | `player/field_clothes.gd` picks parts and dyes, `character_model.gd` merges a person into two draws | |

`ASSETS` is MakeHuman's CC0 data (npm `ara3d-data` 1.4.0); `FABRIC` holds Poly
Haven's *Rough Linen* and *Brown Leather* (CC0).

## Standards

- **Height** 1.78 m for a man, feet on 0.
- **Bones** 65, names never change. A man's shoulder joints stand 24 mm further out
  each side and his hip joints 14 mm further in than the skeleton file says:
  `SHOULDER` and `HIP` in `people_body.py` and the same in `player/rojan_men.gd`.
  A test holds the clothes and the bones together. Women keep the file's own.
- **Triangles** a whole person under 25,000 nearest, at least four lighter copies.
- **Materials** two draws a person, one set of 2048 maps shared by everybody.
- **Joints** at most four bones a vertex, weights adding up to one.
- **Dyes** plain colours in `FieldClothes.DYES`; the maps stay grey.
- **Names** `Part` for men, `W_Part` for women.

## Check a change

1. `tools/character_showcase.sh OUT --neutral --views=front,side,rear,face`
   (plain light, fixed cameras) and `--views=full,back,chest,hands,boots,game`,
   before and after, for `peshmerga`, `militia` and `villager`.
2. Tests `zz_rojan_people_kit`, `zz_rojan_soldiers`, `zz_rojan_ride_ground`, then all.
3. `CULTURE_REVIEW.md` if clothing changed.

## A model from outside

Licence first (CC0 freely; CC-BY with credit; anything else: ask the owner), then a
row in `ASSETS.md` and the licence beside the files, then this page's standards.

## Undo

`git revert` the commit: the scripts, `people.glb`, the maps and the two numbers in
`rojan_men.gd` belong together and must go back together.
