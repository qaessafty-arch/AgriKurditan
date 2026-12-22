# Environment brief: the prompt to reuse for every scenery pass

Owner, 2026-12-22: "the graphic is correct but not the environment; make a
prompt and reuse it". Paste the block below at the start of a pass, name the
place, and work down the list. Rules that always win:
`docs/PRODUCTION_RULES.md`, `.claude/rules/`.

```text
Improve the environment of Rojan at <PLACE> so that it could pass for a
photograph of a Zagros foothill valley. Keep the light and colour as they are.

1. LOOK FIRST. Take eye-level pictures (1.7 m up) at 8:00, 12:00 and 18:00:
   one near (0-10 m), one middle (10-80 m), one far (80 m+). Write down, for
   each, the three things that most give it away as a game. Fix those, in
   that order. Nothing else.
2. NEAR. Is there bare flat ground bigger than a carpet? Add what lies there
   in life: stones half sunk in, dry stems, leaf litter, tracks, dung, chips.
   Do edges (wall to ground, road to grass, rock to soil) blend or cut?
3. MIDDLE. Does each tree have a trunk that forks, gaps you see sky through,
   and a different outline from its neighbour? Do plants grow in groups for a
   reason (water, shade, north slopes, walls), not scattered evenly?
4. FAR. Do slopes show gullies, scree, ledges and scattered trees at the
   right size? Does anything repeat, float, pop or end in a straight line?
5. LIFE. What do people do here, and what did they leave out? One lived-in
   detail per ten metres of village, from the sourced list in
   docs/culture/, never invented.
6. COST. Count draw calls and triangles at the same camera before and after.
   Phone medium: 300 draws, 500k triangles. New detail scales with the
   presets; pay for it by joining meshes, not by removing trees or grass.
7. PROVE. The same pictures again. Keep a change only if it is better at
   normal size, not zoomed in. Assets CC0 with their licence on record. Tests
   for: on the ground, not in roads, water or doorways, walkable, same seed
   same world. Say what was not checked.
```
