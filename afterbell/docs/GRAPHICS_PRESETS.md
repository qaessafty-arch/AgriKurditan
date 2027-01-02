# Graphics presets (2026-12-26)

The four presets the owner decided to keep. They already existed; this page
describes what the code does (`Settings.quality_value`, `phone_value`,
`core/advanced_graphics.gd`). **Speed on a phone or PC: NOT RUN.**

| | Low | Medium, phone | Medium, computer | High | Ultra |
|---|---|---|---|---|---|
| For | Older phones | Most phones | Older PCs | Good PCs, strong phones | Strong PCs |
| Sun's shadow reaches | none | 40 m | 100 m | 150 m | 220 m |
| Single trees drawn in full (forest) | 150 m | 115 m | 220 m | 320 m | 420 m |
| Far forest reaches | 440 m | 1,100 m | 1,100 m | 1,500 m | 1,900 m |
| Trees, open woodland | 45% | 70% | 70% | 100% | 125% |
| Meadow round the player | 45 m | 55 m | 80 m | 110 m | 140 m |
| Stones, herbs, shrubs | 35% | 42% | 60% | 100% | 140% |
| Crop fields | 50 m | 80 m | 80 m | 120 m | 170 m |
| Cloud shadows on the land | no | no | yes | yes | yes |
| Edge smoothing | 2x | 2x | 2x | 2x | 4x |
| Reads of a shadow's edge (Windows, advanced mode) | 1st step | - | 2nd | 3rd | 4th |
| Windows' advanced mode adds | - | - | contact shade | contact shade | contact shade and bounced light |

The render scale and the frame limit are their own settings. A preset is chosen in Settings and takes
hold when the map loads.

**Fair play.** Enemies, players, animals, damage, walls, houses and terrain are the
same on every preset. **Trees are not quite**: a lower preset leaves out some of them,
trunks included, so a trunk one player stands behind may be missing on a friend's
low preset. It was so before this work; bullets are judged by the host. The militia sees by a straight line against solid things
(`rojan_soldier.gd` `sees`), so grass hides nobody from them on any preset. Between
two players, denser grass on a high preset may hide a lying person a little better from
the one who has it: not measured, to look at in a two-player test.

Limits: phone medium 300 draws and 500,000 triangles; Windows high 1,500 and 3
million (`.claude/rules/performance.md`). Last counts: `PERFORMANCE_REPORT.md`.
