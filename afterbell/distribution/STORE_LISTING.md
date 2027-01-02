# NULL-METHOLOGY store listing (draft)

> Draft for the owner, 2026-12-24. Store forms are declarations the owner
> makes: read each answer against the build you submit and change what is
> wrong. Lines marked **#56** describe draft PR #56 and hold only once it
> is merged and played. Limits are Google Play's (title 30, short
> description 80, full description 4,000 characters).

## Name

Title: **[one name: NULL-METHOLOGY, or another (DECISIONS Q4)]**
The Android package name `com.nulltech.nullmythology` cannot change after
the first Play upload.

## Short description (80 characters)

> Open-world action in Kurdish-inspired mountains. Explore alone or in co-op.

## Full description

> Ride, climb and fight across Rojan, a 4 by 4 km open world inspired by
> the mountains, villages and forests of Kurdistan.
>
> - Explore valleys, hamlets and forests on foot, on horseback, in an
>   off-roader or on a giant eagle.
> - Take on missions, meet the villagers, sit down to tea with a host.
> - Fight with seven firearms against a fictional militia.
> - Play with friends in co-op: one player hosts, the others join with a
>   code. No accounts and no servers.
> - Plays on Android phones and Windows PCs, with graphics presets for
>   each.
>
> **#56:** grenades, first-person view, passengers in co-op, clans.
>
> No ads. No in-app purchases. No data collected.

Keep to features a player can see in the build you submit. A note for the
owner: naming real armed forces or a real conflict in a store text can
lead a reviewer to look more closely; the draft says "fictional militia"
and leaves real names out.

## Pictures and video

- Google Play: app icon 512 x 512 PNG; feature graphic 1024 x 500; at
  least 2 phone screenshots (landscape).
- itch.io: cover 630 x 500, 3 to 5 screenshots.
- Steam: capsules and at least 5 screenshots (Steamworks lists the sizes).
- Take them from a real phone and PC, not the container's software
  renderer.

## Draft answers for Google Play's forms

**Data safety:** the app collects no data and shares no data. Data stays
on the device. In co-op the IP address and player name go straight to
other players' devices, not to the developer: check Google's current
wording on whether that counts as "shared" and answer yourself.

**Content rating (IARC questionnaire):** category Game. Expected answers:
realistic violence with firearms and, with #56, grenades, against human
enemies; hunting, where a wounded animal leaves a blood trail
(`world/rojan/rojan_animal.gd`; check what people show when hit); no
sexual content; no gambling; no purchases. Players can interact online
(co-op) and, with #56, write chat text in clans. The rating comes from
the questionnaire, not from this draft.

**Target audience:** 13 and older, or older if the rating says so. Not
designed for children.

**Ads:** no. **In-app purchases:** no. **Account needed:** no.

**Privacy policy address:** where you publish `distribution/PRIVACY.md`.

**User-generated content (#56 clans):** Google Play asks games with chat
for a way to report and block other players. Ship clans only once that
exists, or hide clans in the first public build.

## itch.io

- Kind: downloadable game. Platforms: Windows, Android.
- Files: the Windows zip and the APK from the player presets
  (`docs/LAUNCH.md`), plus `SHA256SUMS.txt`.
- Price: free or name-your-own-price.
- Can be kept private behind download keys during the play-test.
