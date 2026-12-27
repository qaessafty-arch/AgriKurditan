# How Rojan's people are made (2026-12-26)

Everything is made by scripts from sources with a licence, so a person can be
rebuilt, changed and undone. Blender's Python module (`bpy`) is a tool on the
maker's computer only; the game does not need it.

## Steps

| Step | Command (`tools/assets/`) | Makes |
|---|---|---|
| Skeleton | `dump_skeleton.gd` | The game's 65 bones as `skel.json` |
| Men (0.15.0zs) | `real_men/dump_rocketbox.py`, then `real_men/build_real_men.py RAW TEX UAL OUT` | `assets/characters/real`: heads, clothes and hands of all men (`RealMen`). The rows below now serve women and the fitting room |
| Heads | `build_heads.py ASSETS OUT` | Six heads and `T_Men_Heads.png` |
| Necks | `fit_necks.py men_heads.glb` | Brings the foot of the men's necks inside their collars. Run after `build_heads.py`; a second run changes nothing |
| The hero's head | `build_hero_head.py BODIES HAIR game` | `hero_head.glb` and `T_Hero*.png` from Quaternius' male face and beard. Needs `men_heads.glb` and `T_Men*.png` |
| Cloth | `build_people.py drape jacket\|full\|straight\|fitted ASSETS SKEL WORK` | Jacket and trousers fall onto the body by cloth simulation |
| Everything | `build_people.py finish ASSETS SKEL WORK FABRIC OUT HEADS` | `people.glb`, the clothes' maps, the skin maps |
| A man's lengths | `fit_men.py people.glb Superhero_Male_FullBody.gltf` | Moves the men's parts onto a man's joints, then a man's body (Quaternius, CC0, not shipped) pushes the cloth out where it would come through. Last step; a second run changes nothing |
| In the game | `player/field_clothes.gd` picks parts and dyes, `character_model.gd` merges a person into two draws | |

`ASSETS` is MakeHuman's CC0 data (npm `ara3d-data` 1.4.0); `FABRIC` holds Poly
Haven's *Rough Linen* and *Brown Leather* (CC0).

## Standards

- **Feet** on 0.
- **Bones** 65, names never change. A man's joints differ from the skeleton file by
  `FRAME` in `player/rojan_men.gd`: shoulders 37.4 cm apart, hips 19.0, upper arm 28.4,
  forearm 27.0, hips to shoulders 50.5. The legs keep the file's lengths, or the
  crouching clips lift the feet 15 mm. `tools/assets/fit_men.py` cuts the clothes to the
  same joints; `SHOULDER` and `HIP` in `people_body.py` are only the draping's start. A
  test holds the clothes and the bones together. Women keep the file's own.
- **Man's height** 1.81 m to the crown with these lengths (1.78 before).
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

`git revert` the commit: the scripts, `people.glb`, the maps and `FRAME` in
`rojan_men.gd` belong together and must go back together.

## Adding a face with a texture of its own

A look wears a head by name. The six in `men_heads.glb` share one texture;
`RojanMen.OWN` lists heads that bring their own, like the hero's.

1. **The mesh:** one surface, in the library skeleton's rest space: eyes at
   1.656 m with their front at z = 0.0745, neck down to about 1.42 m, UV2 =
   weights of `Head` and `neck_01`. A man's extra height is added in code.
2. **The neck:** below 1.52 m it must be no wider than the other heads', or it
   comes through the collar. `build_hero_head.py` pulls each point in to the
   outline of `men_heads.glb` there, and takes that head's weights.
3. **The three shapes:** `blink`, `talk`, `look`, in that order, as whole
   distances. Lids go over the ball (its radius and 1.4 mm), the lashes go with
   them, the jaw turns about the ear. Everything by the eyes and lips hangs on
   `Head` alone, or it slides when he nods.
4. **The texture:** the hands are in it too; `hands` in `OWN` says where.
   Tone them to the cheek.
5. **In the game:** a man: an entry in `RealMen.TONES` and `HEADS` in `build_real_men.py`; then the name in
   `FieldClothes.HEADS`, or `CharacterModel.head` for one person.
   `test_zz_rojan_face` and `test_zz_rojan_men` check every entry.

`build_hero_head.py` finds the lids and lips by numbers read off this one
face (`SKIN_EYE`, `BALL`, `LINE`, `top`, `bot`). Another kit's face needs its
own.

## The fitting room's faces

    python3 tools/assets/build_faces.py ASSETS game/assets/characters/faces WORK
    godot --headless --path game -s res://tools/bake_faces.gd -- WORK

`ASSETS` is the same MakeHuman data. A person is a `PersonLook` (a short text in the
save and over the wire); `FaceRecipes` holds the ready faces, `FaceKit` mixes the
head's points and dresses `shaders/person_skin.gdshader`. Look at them with
`tools/face_sheet.sh OUT.jpg [--sex=woman] [--bare] [--moves=blink,talk,look]
[--slider] [--random=SEED]`, and take the tiles again (`--thumbs`) after a recipe changes.
