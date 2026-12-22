# Production rules: culture and world

The owner's own rules (2026-12-22), kept word for word; only headings and the
table were given markdown marks. They bind all later work. Where the game
stands against them is in `RULES_STATUS.md`.

## 1. Core Cultural Direction

NULL-METHOLOGY is a fictional Kurdish-inspired world drawing inspiration from Kurdish regions and communities.

The world must represent Kurdish culture respectfully and authentically. It must not treat all Kurdish regions as culturally identical.

The world can draw inspiration from:

- Southern Kurdistan — Erbil, Soran, Duhok, Sulaymaniyah and surrounding communities.
- Northern Kurdistan — Amed, Botan, Hakkari and surrounding communities.
- Eastern Kurdistan — Mahabad, Mukriyan, Sanandaj and surrounding communities.
- Western Kurdistan — Kobani, Afrin, Qamishlo and surrounding communities.

These are examples, not an exhaustive list. Research and review the specific communities that inspire each location.

Important: The world can connect different Kurdish regions, but their cultural identities must remain distinguishable.

## 2. Cultural Production Rules

Clothing

- Give different regions their own clothing styles.
- Consider regional differences in fabrics, colours, patterns and accessories.
- Do not randomly mix clothing styles from different regions.
- Make clothing appropriate to the character, location, occupation, season and social context.
- Have culturally knowledgeable reviewers check important designs.

Architecture

Include appropriate architectural variation:

- Mountain stone villages.
- Plains settlements.
- Traditional Kurdish houses.
- Rural homes and farm buildings.
- Markets and public spaces.
- Modern buildings and urban environments.

Architecture should reflect geography, local materials, climate and the particular community being represented.

Hospitality

Represent hospitality through believable everyday interactions:

- Welcoming guests.
- Tea and food customs.
- Bread and shared meals.
- Respectful interactions between visitors and hosts.
- Different local customs where applicable.

Do not assume every community follows exactly the same customs.

Languages

- Preserve differences between Sorani and Kurmanji.
- Consider other regional linguistic varieties where relevant.
- Use appropriate dialects for characters and locations.
- Do not invent Kurdish words and present them as authentic.
- Have native speakers review important dialogue, greetings, names and terminology.

Names

- Use authentic Kurdish personal and geographical names where appropriate.
- Check spelling, pronunciation and regional suitability.
- Do not invent names and claim they are historically or culturally authentic without verification.

Music

- Consider regional musical traditions, instruments and styles.
- Use music appropriate to the environment and situation.
- Do not combine unrelated traditions without a deliberate reason.
- Verify cultural references before presenting them as authentic.

Food

- Include regional dishes, ingredients and cooking traditions.
- Make food part of believable daily life.
- Avoid treating all Kurdish communities as having identical food traditions.

Military Culture

- Represent Peshmerga history, identity and culture respectfully.
- Make military roles, responsibilities, equipment and ranks believable.
- Avoid inventing historical claims about real Peshmerga groups or communities.
- Clearly distinguish fictional military organizations from real ones.

Geography

- Create fictional locations inspired by Kurdish landscapes.
- Use believable mountains, valleys, rivers, forests, plains, villages and roads.
- Do not misrepresent real settlements.
- Do not present fictional geography or events as real Kurdish history.

Traditions and Everyday Life

Represent regional differences in:

- Celebrations and gatherings.
- Family and community interactions.
- Local etiquette.
- Farming and livestock.
- Markets and trade.
- Schools and education.
- Crafts and traditional work.
- Village and city life.

The world must feel inhabited, not like a collection of military bases and combat locations.

## 3. Cultural Accuracy Safeguards

1. Do not homogenize Kurdish culture.
2. Do not mix regional clothing, traditions or language without a reason.
3. Do not invent Kurdish words and label them authentic.
4. Preserve dialect differences.
5. Avoid stereotypes and shallow cultural representation.
6. Do not attribute invented history to real communities.
7. Consult people familiar with the specific regions being represented.
8. Keep fictional geography separate from real-world claims.
9. Represent women, elders, civilians and military personnel as believable people with meaningful roles.
10. Include ordinary life alongside conflict and military activity.

## 4. Regional Cultural Review

A person familiar with each represented region must review the relevant cultural material.

The review must not rely on one person being treated as representative of every Kurdish community.

Suggested review coverage:

| Region | Suggested review focus |
|---|---|
| Southern Kurdistan | Sorani, clothing, hospitality, village life |
| Northern Kurdistan | Kurmanji, clothing, architecture, traditions |
| Eastern Kurdistan | Mukriyan, Sanandaj, language and customs |
| Western Kurdistan | Kobani, Afrin, Qamishlo, traditions |

Reviewers should be familiar with the particular community or subregion they are reviewing.

CULTURE_REVIEW.md

The document "afterbell/docs/CULTURE_REVIEW.md" requires review by people familiar with the relevant Kurdish regions.

The current review material concerns:

- Rojan's first mission.
- The fictional mountain region.
- The fictional Varn Militia.
- The player as a Peshmerga fighter.
- The mission "The Road to the Village."
- Dialogue, greetings, hospitality, titles and clothing.
- The use of the Peshmerga name.
- Sorani, Kurmanji or both.
- Place names and possible similarities to real events.

Do not mark this document culturally approved until the relevant reviews have actually happened.

Record reviewer feedback and corrections. Apply verified changes to the appropriate game files, including the quest and terrain files identified in the review document.

## 5. World and Environment Production Rules

The world should feel like a believable, detailed Kurdish-inspired open world.

Priorities:

- Larger and more convincing grass coverage.
- Dense, natural-looking forests where geographically appropriate.
- More trees, bushes and vegetation variety.
- Better terrain and landscape composition.
- Believable mountain and village environments.
- Better environmental lighting and atmosphere.
- Seasonal variation.
- Natural vegetation distribution rather than repetitive placement.
- Strong visual quality without destroying Android performance.

Do not add trees and grass everywhere just to increase density. Vegetation must make geographical and environmental sense.

Use performance-aware techniques:

- GPU instancing where supported.
- Vegetation LOD.
- Distance-based visibility.
- Occlusion culling.
- Controlled shadow distance.
- Appropriate foliage density by location.
- Efficient terrain and vegetation rendering.

Preserve visual quality while maintaining stable performance.

## 6. Android and PC Performance Testing

Android device

Target test device: Samsung Galaxy S25 Ultra.

Test quality

Use Medium quality for the required Android performance tests.

Three required test locations

### 1. Old Village — Elder's Square

This is the heaviest village view measured so far and must be treated as the primary village performance test.

Test:

- Villagers and NPC activity.
- Buildings and surrounding structures.
- Vegetation.
- Shadows.
- Multiple simultaneous NPCs.
- Camera movement and player movement.
- Stuttering and frame-time spikes.

### 2. Pasture Hamlet

Test:

- Dense grass.
- Trees and bushes.
- Foliage density.
- Terrain.
- Vegetation LOD.
- Movement through dense vegetation.
- Rendering performance at different viewing distances.

### 3. Starting Base

Test:

- Buildings and structures.
- NPCs.
- Equipment and props.
- Shadows.
- Environmental effects.
- Player movement and camera movement.

Testing procedure

On the Samsung S25 Ultra:

1. Set graphics to Medium.
2. Test all three locations.
3. Spend at least five minutes in each location.
4. Repeat tests after the device has warmed up.
5. Record average FPS.
6. Record frame-time spikes and noticeable stuttering.
7. Record memory usage where measurable.
8. Observe device temperature and thermal throttling.
9. Check for crashes, visual glitches and missing assets.

On PC:

- Test the same three locations.
- Record the same available performance measurements.
- Check that improvements do not introduce visual problems or gameplay regressions.

Do not claim performance has passed unless actual test results support that conclusion.

## 7. Performance Improvement Policy

Do not blindly remove trees, grass, NPCs or environmental detail to improve FPS.

Investigate the actual bottleneck first.

Prefer:

- Better instancing.
- Better LOD transitions.
- More efficient vegetation rendering.
- Occlusion culling.
- Controlled shadow rendering.
- Better scene organization.
- Efficient collision and physics.
- Reduced unnecessary processing.

Every optimization must be checked for visual quality and gameplay regressions.

## 8. Development and Verification Rules

Before changing existing systems:

1. Inspect the current repository and relevant files.
2. Identify existing working features.
3. Identify actual problems and bottlenecks.
4. Do not duplicate existing systems.
5. Preserve working gameplay, networking, assets and scenes.
6. Make small, testable changes.
7. Run available automated tests.
8. Perform Android and PC testing.
9. Document what changed and what remains unverified.
10. Never claim a test passed without evidence.

Do not replace functioning systems merely because a new implementation seems more attractive.

## 9. Final Production Standard

NULL-METHOLOGY must achieve all of the following:

- Respectful and regionally accurate Kurdish cultural representation.
- A believable fictional world inspired by different Kurdish regions.
- Distinct environments, settlements and communities.
- Beautiful, dense and natural landscapes.
- Strong visual quality with performance-aware implementation.
- Stable Medium-quality gameplay on the Samsung S25 Ultra.
- Reliable PC performance.
- No unverified cultural claims.
- No false performance claims.
- No unnecessary destruction of existing working features.

The goal is not simply to make the world bigger or add more vegetation. The goal is to make it feel like a real, living Kurdish-inspired world while keeping the game technically stable.
