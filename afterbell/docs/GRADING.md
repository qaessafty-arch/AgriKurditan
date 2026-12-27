# Colour, light and air: the grading guide

Owner's briefs of 2026-12-27 (colour; atmosphere). Decision F100.
Everything here runs on both renderers: Mobile (Android) and Forward+ (Windows).

## Who decides what

| Part | File | Holds |
|---|---|---|
| The world's light: sun, ambient, haze, exposure for an hour and a weather | `world/rojan/rojan_light.gd` | pure functions, no nodes |
| A grade: what a place or mood does to the finished picture | `world/look_grade.gd` | a Resource, edited in the inspector |
| The presets | `world/grades/*.tres` | `day sunset night rain fog snow` (moods), `forest mountain village city` (places) |
| Puts both on the sun and environment, gradually | `world/rojan/rojan_look.gd` | the only writer of the environment while playing |

A mood is mixed first (day, toward sunset, toward night, then rain, mist, snow
on top). Then the place's grade is laid over it; by night it counts 30%,
because a place is then known by its lamps. A new place settles in about 5
seconds, a new weather in 14.

There is no modern city in the game. The `city` preset is used on the concrete
military posts, the only modern built ground there is.

## Rules for a grade

- Neutral changes nothing. A grade leans by at most 0.05 anywhere on the curve
  (tested). To change the light itself, change `RojanLight`, not a grade.
- Lights and darks are never pushed to opposite colours far enough to be seen
  as a filter: no teal and orange.
- Watch **contrast**: it turns round the middle grey, so it pushes the darks
  below black. That, not the light, made 5-38% of the night pictures pure
  black. The night preset takes it out.
- Judge with `tools/grade_shots.sh OUT android-high --chart`, and by its numbers:
  aim for `crushed` under 1% by day and `clipped` at 0. The six balls (grey
  card, white cloth, dark cloth, leaf, brick, metal) are the same material under
  every preset; the grey one must stay grey by day.

## The environment, exactly

| Setting | Value |
|---|---|
| Tonemapper | Filmic, white 6.0 (kept: works on Mobile, holds the sky's cloud) |
| Exposure | 1.16 by day, to 1.42 at dusk, 1.26 at night, times the grade's |
| Contrast | 1.10, times the grade's |
| Saturation | 1.05 by day to 0.62 at night, times the grade's and the player's |
| Colour correction | `GradientTexture1D`, 256 wide, float |
| Depth fog | from 18 m to 1,700 m (clear), 1,150 m (low sun), 430 m (rain), times 0.6 in morning mist; curve 0.62 |
| Height fog | its top 9-25 m over the valley's floor within 560 m, always 8 m under the eye |
| Sun | 38 degrees up at midday (where it is in the photographed sky); sinks to 9 degrees and goes 58 degrees round toward evening |

## The player's settings (Settings, Graphics)

Brightness (bends the middle tones, leaves black and white), Colour strength,
Colours of each place (off: the light alone). They change the 3D picture only;
the HUD and menus are drawn after it.

## What each platform gets

| Effect | Android (Mobile) | Windows (Forward+) |
|---|---|---|
| Tonemapping, exposure, contrast, saturation, colour curve | native | native |
| Depth haze, height mist, glow of the haze round a low sun | native | native |
| Moving sun with long evening shadows | native | native |
| Volumetric fog and real light shafts | **not supported** by the renderer; the haze round the sun stands in | supported, left off: tried earlier and rejected for noise and cost (`core/advanced_graphics.gd`) |
| Ambient occlusion | not supported; baked relief and vertex shade stand in | native |
| A full 3D colour table (LUT) | works, not used: it could not change gradually without being rebuilt each step | the same |
| Automatic exposure | not supported on Mobile; exposure follows the hour | left off, so both look alike |

## Not done

Colour-blind correction needs channels mixed into each other, so a 3D table:
deferred. Nobody has compared a real phone's screen with a real monitor: NOT RUN.
The mountains' baked far shadows still belong to the midday sun.

## Taking it back

Revert the merge. Nothing is stored in saves, nothing is sent in co-op. A player
can turn the grades off in Settings.
