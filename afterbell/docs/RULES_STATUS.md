# Where the game stands against the production rules

Checked 2026-12-22 against `PRODUCTION_RULES.md`, by reading the code and the
sources page. **Met** means built that way and tested; no line here means a
person who knows the culture has agreed.

## Culture (rules 1 to 4)

| Rule | Status | What is there, what is missing |
|---|---|---|
| Regions stay distinguishable | Met | One tradition per place, tested. Botan, Sanandaj and Qamishlo have no place yet |
| Clothing by region | Partly | Five sets, none shared between parts. Hakkari and Amed share one, as do Mukriyan and Hawraman, and Afrin and Kobani. Nothing changes by work or season. Women's long dresses are missing: no model |
| Architecture | Partly | Mountain stone, plains clay, farm walls and orchards, one small open-air market. No modern or town building |
| Hospitality | Partly | Hosts offer tea in words, and in every village someone carries the kettle from the fire to a table where people sit. The player cannot sit or drink. Who serves, and how, is not reviewed |
| Languages | Partly | One word of welcome each in Kurmanji and Sorani, by place. No Kurdish text otherwise. Hawrami has no source, so that host uses English |
| Names | Not started | People are called by role and places by English names, until a reviewer suggests names |
| Music | Not started | Rojan has natural sound only, no music. Left empty rather than guessed |
| Food | Partly | Six hamlets name a food with a source; Mill and South only bread, as none was found |
| Military culture | Partly | Peshmerga by name; the Varn Militia is invented and has no real badge. No ranks. No real history is claimed. Needs review |
| Geography | Met after a fix | The arrival text put an invented hamlet in "Northern Kurdistan"; it now says "Inspired by" |
| Traditions and everyday life | Partly | Tea, water from the well, a harvest on its cloth, a kitchen garden, a market with every hamlet's goods. No celebrations, livestock, school or craft |
| Women, elders, civilians in meaningful roles | Partly | Women host four of eight hamlets; one in four Peshmerga looks is a woman; an elder gives the mission. Villagers now have work, though most still have no words |
| Regional review | Not done | One sheet per region is ready in `CULTURE_REVIEW.md` |

## World and performance (rules 5 to 7)

| Rule | Status | What is there, what is missing |
|---|---|---|
| Vegetation that makes sense | Met | Placed by height, slope, water and slope direction; not raised for its own sake |
| Seasons, weather, light | Met | Rojan only |
| Instancing, detail levels, distance limits, shadow limits | Met | Per preset, with a phone's own medium |
| Occlusion culling | Not used | Whether it pays on a phone depends on its processor; to be tried once there are device numbers |
| Bottleneck first | Met | The touch controls cost 129 draw calls and now 58; the far ground, up to 68 in one view, is drawn four squares at a time with the same triangles. Nothing was taken from the world |
| Medium on a Galaxy S25 Ultra, three places | **NOT RUN** | The owner's test. How: `DEVICE_TEST.md` |
| The same on a PC | **NOT RUN** | The owner's test |

## Proposed order for what is missing

1. **Device numbers** (owner), so later work has a real budget.
2. ~~Everyday life in the hamlets~~: the first part is built (2026-12-22): work,
   tea and a market. Crafts and a school are still to come.
3. **Models to find or buy**: a long dress, sheep and goats.
4. **Names, words and music**: only after reviewers answer.
5. **Botan, Sanandaj and Qamishlo**, and a town with modern buildings.
