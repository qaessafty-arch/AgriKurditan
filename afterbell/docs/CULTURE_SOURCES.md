# Culture sources: the communities of Rojan

Rojan is invented. Its civilian places draw on all four parts of Kurdistan,
and **each place keeps one tradition**: its houses, trees, rugs, clothes and
speech come from one part, never a mixture (owner, 2026-12-22).

**Status: not reviewed.** Written by an AI. Nobody who knows these places has
checked it. Do not describe the game as culturally accurate until someone has.

**How the sources were read:** on 2026-12-22 through a search service that
returned excerpts. The pages themselves could not be opened from the build
machine (its network does not allow those sites), so every "sourced" line
below rests on an excerpt and should be checked against the page.

## Rules

1. One place, one tradition. A new place names its part of Kurdistan and what
   it is modelled on, in `game/world/rojan/rojan_regions.gd`.
2. No clothing set is used in two parts.
3. No real town, unit, party, flag or event is shown. "After Akre" says what
   a place learned from; it is not Akre.
4. What has a source is listed under "Sourced". Everything else is "Filled
   in", and stays there until a reviewer or a source moves it.
5. Missing knowledge is left out, not invented: a host whose speech has no
   sourced greeting greets in English.
6. Kurdish words need a fluent speaker of that variety before release.

The history chapters (`docs/HISTORY.md`) are the exception to rule 3: the
owner's document sets them in real places and events (F118). Their sources, and
what in them is invented, are listed there.

## The places

| Place in the game | Part | Modelled on | Sourced | Filled in |
|---|---|---|---|---|
| The Old Village | Southern | mountain villages round Soran | nothing new; built before this page | all of it |
| West Terrace Hamlet | Southern | Badinan hill towns such as Akre | terraced layout on steep ground, local stone [1]; red and white check scarf [2] | colours of the suits, roof wall, upper rooms |
| Mill Hamlet | Southern | courtyard houses of the Erbil plain | houses facing an inner yard, mud brick and timber, mostly two floors [1] | one floor instead of two, wall height, dress |
| Spring Hamlet | Northern | tall stone houses of Hakkari (Cukurca) | two to four floors, local stone, flat roofs of timber joists under earth [3] | the upper floor is one room; its size |
| North Hamlet | Northern | black basalt courtyards of Amed | black basalt, courtyards [4] | the vaulted open room (eyvan) and the fountain are not built |
| South Hamlet | Eastern | thick-walled villages of Mukriyan | compact plans, small windows, heavy walls, flat roofs [5] | pale render, window size |
| Lodge Hamlet | Eastern | dry-stone villages of Hawraman | dry-stone building, terraced villages and fields on steep ground [6] | the ground here is not steep enough to step the houses |
| Pasture Hamlet | Western | olive country of Afrin | olives [7] | the houses: no source on Afrin's houses was found |
| Riverside Hamlet | Western | mud-brick villages of the plain round Kobani | mud brick, flat roofs on poplar beams in northern Syria [8] | that Kobani's villages match; domed houses are left out, as the source places them round Aleppo and Raqqa |

## Dress

| Set | Sourced | Filled in |
|---|---|---|
| `villager_badinan` | red and white check [2] | everything else |
| `villager_north` | full trousers close at the lower leg, neck scarf, waistcoat [9] | colours; the woven suit (sal u sapik) is plain here, its weave is not drawn |
| `villager_east` | shirt, waistcoat, wide trousers close at the ankle [10]; women's low round hat wound with a scarf [10]; a felt waistcoat in Hawraman [11] | colours; the long pointed sleeve ends (sorani) are missing |
| `villager_west` | women's kofi in the villages round Kobani [12] | the men's dress: no source found |

**Long dresses (2026-12-23, awaiting review):** women villagers now wear a
long dress under the coat and sash, made for the game. It is one plain,
generic cut in every community: how the dress differs from region to region
is not sourced and not drawn. Before this they wore wide trousers.

## Food

Read by excerpt, like the rest. A host names a food only where one was found.

| Place | Food named | Source |
|---|---|---|
| West Terrace | dolma on a wood fire, pomegranate syrup | Akre [14] |
| Spring | stew of dried plums | Hakkari, registered dish Girara Huluga [15] |
| North | lamb and aubergine sour with sumac | Diyarbakir, meftune [16] |
| Lodge | meat, wheat and dried yogurt, cooked together by a village in winter | Hawraman, kashkak [17] |
| Pasture | lentils, bulgur and vegetables in olive oil | Afrin, one interview [18] |
| Riverside | bulgur boiled, dried in the sun, ground by hand | Western Kurdistan in general, not Kobani [19] |
| Mill, South | bread only | none found for Erbil's plain or Mukriyan |
| all | tea for a guest | general accounts of Kurdish homes [20] |

**The market town** (2026-12-26) is invented. A covered market of stone piers and round arches with a
timber roof, sellers in two rows and cloth sold beside fruit and fish is a general form of the region's
bazaars, not a copy of one; no real town is named or claimed. The sellers wear the communities' clothes
already on record above. The fish (carp, barbel, trout, catfish) are filled in from general knowledge, without a source, in
general. Not reviewed by anyone who knows the subject: see `CULTURE_REVIEW.md`.

**On the cloths and the market's stalls** (`RojanWares.GOODS`): the same
foods as raw goods, that is pomegranates, dried plums, aubergines, dried yogurt, olives
and bulgur; Mill has wheat and South bread, both filled in. Filled in too: that
they are dried or sorted on the square, the table and benches, the kettle, the
shape of the glasses, and the market itself. Its sellers are the Old Village's
own people, so no region's dress is worn out of its place.

## Words

| Word | Used by | Source |
|---|---|---|
| Bi xêr hatî | hosts of the Kurmanji places | two language sites, by excerpt [13] |
| Bexêr bêyt | hosts of the Sorani places | two language sites, by excerpt [13] |
| none | the Hawraman host greets in English | no source found |

## Sources

1. Study comparing Erbil and Akre houses, https://pp.bme.hu/ar/article/download/13338/8374 ; Erbil citadel houses, https://mei.edu/publications/portal-past-restoration-erbils-architectural-heritage
2. https://www.heartofkurdistan.org/newroz/ (an informal guide)
3. Study of twenty stone houses in Cukurca, https://gcris.yyu.edu.tr/items/a16e83a3-1c78-45c1-997e-a71d32518c0e
4. https://kureansiklopedi.com/en/detay/diyarbakir-architecture-9b7f2 ; https://www.lonelyplanet.com/points-of-interest/diyarbakir-houses/1248909
5. Study of 70 buildings in nine villages of Mahabad County, Journal of Rural Research 15 (4), 2024, https://jrur.ut.ac.ir/article_100231_eb60ed9e558ba6e04c1f09c70f546c23.pdf
6. UNESCO, Cultural Landscape of Hawraman/Uramanat, https://whc.unesco.org/en/list/1647
7. https://www.rudaw.net/english/middleeast/syria/05042025 ; https://syriadirect.org/with-olive-harvest-underway-obstacles-remain-for-afrin-residents/
8. University of Florence, Earthen Domes and Habitats, https://flore.unifi.it/bitstream/2158/594998/1/Glossary%20of%20earthen%20architectural%20terms%20in%20Syria.pdf
9. https://www.hevseltimes.org/post/attire-and-identity-the-cultural-significance-of-kurdish-clothing-1
10. Encyclopaedia Iranica, Clothing xvi and xxi, https://www.iranicaonline.org/articles/clothing-xvi/ , https://www.iranicaonline.org/articles/clothing-xxi/
11. https://en.wikipedia.org/wiki/Kurdish_traditional_clothing (weak; to be replaced)
12. https://kurdshop.net/en/culture/2927 (an informal page)
13. https://learn-a-new-language.eu/en/learn-kurdish/kurdish-phrases/ , https://learn-a-new-language.eu/en/learn-kurdish/sorani-phrases/
14. https://www.kurdistan24.net/en/opinion/919888/the-taste-of-the-mountains-how-wood-fired-dolma-became-akres-ultimate-tourist-attraction ; https://rudaw.net/english/kurdistan/15112024
15. https://goturkiye.com/hakkari/taste
16. https://blog.turkishairlines.com/en/what-to-eat-and-where-to-eat-in-diyarbakir/
17. https://www.rudaw.net/english/middleeast/iran/250120251
18. https://agricultural-voices.sussex.ac.uk/wp-content/uploads/2025/03/Amanis-Story-3.pdf
19. https://www.kurdistan24.net/en/story/936608
20. https://kurdishcentral.org/cuisine/ ; https://mei.edu/publication/iraqi-kurdistan-theres-more-just-tea-brewing-teahouse/
