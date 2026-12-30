# Device test: Medium on the Galaxy S25 Ultra, and a PC

**Status: no result yet.** One round was started on a Galaxy S25 Ultra (SM-S938B,
Adreno 830, Medium, 90% render scale, limit 120) on 2026-12-24 and stopped in the
first place; that build threw such a round away, so it holds no numbers. Rules: `PRODUCTION_RULES.md`, part 6.

The test packages have a tool for it. A build for players does not: it is
exported without the feature `testing` (`game/export_presets.cfg`).

1. Install the test package, open Rojan, and set Settings > Graphics > Quality
   to **Medium**. Leave Frame rate as it is and note it.
2. Pause > **Performance test (4 min)**. It takes you to the elder's square, Pasture
   Hamlet, the starting base and the cliffs above the dry gorge, a minute each,
   all at 11:00 in clear weather. The cliffs are not one of the three places the
   rules name; they are there to judge the new rock (F117). Walk, run, turn the camera, go through the grass and between houses.
3. At the end tap **Copy results** and paste them somewhere safe. Stopped early,
   it still reports what it had. **Full test (20 min)** on the report runs the
   five minutes a place the rules ask for; only that one shows slowing by heat.
4. Run it again at once: that is the warm round.
5. Note by hand what the tool cannot know: how hot the phone felt, any crash,
   anything that looked wrong or was missing, and where.

It records average frame rate, the slowest hundredth, hitches, memory, and the
first minute beside the last (slower at the end suggests the phone is cooling
itself). Your saved game is not touched while it runs, but an animal hunted or a
fight had during the test does stay in the game you were playing.

| Date | Device | Round | Place | Average fps | Slowest 1% | Over 100 ms | Heat, faults |
|---|---|---|---|---|---|---|---|
| | | | | | | | |
