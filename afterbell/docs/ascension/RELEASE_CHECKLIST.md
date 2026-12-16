# Release checklist (Stage 12)

Status of each store-review item as of this build (0.4.0, version code 4).
**Done** means checked in this repository. **Owner** means it needs a
decision or an account that only the owner has. **Open** means work remains.

## Build and package

| Item | Status | Notes |
|---|---|---|
| Release-signed APK builds | Done earlier | Signed with the new release keystore (kept outside the repo; credentials come from `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables). Not rebuilt for this stage. |
| Google Play needs an AAB, not an APK | **Open** | `export_presets.cfg` has `gradle_build/use_gradle_build=false` and `export_format=0` (APK). An AAB needs the Godot Android build template and Gradle. |
| Package name | **Owner** | `com.nulltech.nullmythology` (chosen by the owner, 2026-12-16). It cannot change after the first upload. |
| Version code and name | Open | Bump `version/code` (4) and `version/name` (0.4.0) for each upload. |
| 64-bit only (arm64-v8a) | Done | Play requires 64-bit; armeabi-v7a is off, which drops very old 32-bit phones. |
| Target SDK | Open | Set by the Godot export template. Check it meets Play's current target-API rule at upload time. |
| Debug and test code excluded | Done | `exclude_filter="tests/*, builds/*"`. |
| APK not committed | Done | `builds/` is git-ignored. |

## Privacy, permissions and data

| Item | Status | Notes |
|---|---|---|
| Permissions | Done | Only `VIBRATE`. There is no internet permission and no network code (checked for HTTPRequest, HTTPClient, WebSocket, TCP and UDP: none). |
| Data collection | Done | None. Saves and settings stay in app storage on the device. The Play Data-safety form can declare "no data collected or shared". |
| Privacy policy URL | **Owner** | Play asks for one even for apps that collect nothing. It needs a hosted page. |
| Save safety | Done (Stage 12) | Atomic save with a `.bak` fallback; deleting a game removes the backup (`test_save_safety`). Settings still save in place; a damaged settings file falls back to defaults. |

## Content and listing

| Item | Status | Notes |
|---|---|---|
| Content rating questionnaire | **Owner** | Fantasy melee combat against non-human "hollows", no blood, no gambling, no purchases, no chat. Likely a low teen or 12+ rating; the questionnaire decides. |
| Cultural review of the mythologies | **Owner** | Listed in 10_ROADMAP as an owner decision before release. |
| Asset licences | Done | All third-party art is CC0 (docs/ASSETS.md); the credits screen names Quaternius and ambientCG. Icons are original. |
| Font | Open | The Godot default font is in use. An OFL font is planned (ASSETS.md). |
| Store icon, feature graphic, screenshots | **Open** | `icon.svg` exists. A 512 px icon, a 1024×500 feature graphic and phone screenshots are needed; in-game screenshots can be taken with `tools/screenshot.sh`. |
| Music | Open | Generated ambience and effects only; there are no music tracks. |

## Quality

| Item | Status | Notes |
|---|---|---|
| Automated tests | Done | 164 tests, 0 failed. |
| UI fits at 0.85–1.3 text, both orientations | Done | `test_ui_fit`. |
| Performance on real phones | **Open** | Nothing has been profiled on a device. The counts below come from the desktop software renderer. |
| Crash and ANR reporting | Open | None, by design (no network). Play Console's Android vitals still report crashes. |

## Measured scene cost (Stage 12)

Measured with `tools/screenshot.sh ... --perf` at 1280×720 on the CI
software Vulkan device, after one frame of the given view. These are counts
the renderer submitted, not timings. The budgets are from 09.

| View | Draw calls | Triangles | Enemies | Budget (mid) |
|---|---|---|---|---|
| Aegean village, day | 277 | 251k | 0 | 300 / 400k / 12 |
| Olive grove with camp | 302 | 309k | 4 | |
| Olive grove during an incursion | 434 | 522k | 9 | **over mid, inside high** |
| Echo village, day | 320 | 334k | 9 | slightly over on draw calls |
| Chapter 3 / 6 / 9 arenas | 176 / 211 / 214 | 112k / 100k / 120k | 0 at start | inside |

Before camp streaming, every camp on the island spawned at load: 12 hollows
in Greece and up to 20 in the Echo Realm, with 409 draw calls in the Echo
village. Camps now exist only within 45 m of the player and leave past 65 m.

What remains: the cost per character. Each hollow is a full skinned
character (about 40k triangles and several draw calls). To fit fights with
eight or more hollows into the mid tier, characters need LODs or a cheaper
enemy mesh. That is listed for the quality pass.
