# Launch checklist: NULL-METHOLOGY on Android and Windows

Written 2026-12-24 from `main` at `ce6f7fa` and draft PR #56
(`claude/kind-hamilton-vx3g1w`, head `4b3680e`). Nothing here is published.
Every step that publishes, signs, pays, opens an account or submits a form
is the owner's (CLAUDE.md, "Approval needed from the owner").

Words as in CLAUDE.md: **TESTED** (automated), **VERIFIED** (a person
played it), **NOT RUN**.

## 1. Already done

| Item | Where | State |
|---|---|---|
| Co-op cheat fixes: Cheats only in debug builds, host keeps health, host checks shots | PR #46, merged 2026-12-21 | TESTED |
| Co-op version check: the host refuses a different protocol with "Version mismatch: update the game" | `game/net/net.gd` `_hello` | TESTED, but see 2.2 |
| Android preset: arm64-v8a, package `com.nulltech.nullmythology`, 0.15.0 (code 19), target SDK 36, min SDK 24, only INTERNET, network state, Wi-Fi state, VIBRATE | `game/export_presets.cfg`, `DISTRIBUTION.md` | built 0.15.0, NOT RUN on a phone |
| Windows preset: x86_64, Forward+ with a fallback `.bat` | `game/export_presets.cfg`, `tools/export.sh` | built 0.15.0, NOT RUN on a PC |
| Download page, Windows README with install steps, privacy note, credits and licences | `distribution/`, `DISTRIBUTION.md` | ready, not hosted |
| No accounts, analytics, ads or servers; co-op is peer to peer | `grep` of `game/` (only `net.gd` uses the network) | static check |

Google Play's current rules checked on 2026-12-24 (Google's own pages):
new apps must target API 36 (met by the 0.15.0 APK); an app bundle's base
module may be up to 500 MB compressed (the 0.15.0 APK is 319 MB, so no
asset packs are needed); a personal developer account made after
2023-11-13 needs a closed test with at least 12 testers opted in for 14
days in a row before it may publish to everyone.

## 2. Problems found

### 2.1 Nothing has been played on a device
Both 0.15.0 builds and everything in PR #56 are NOT RUN on a phone or a
PC. The medium preset measured 982 draw calls at the start view against a
300 budget (ROJAN_SLICE S7). This is the first launch blocker.

### 2.2 The "update the game" message will not reach older builds
Godot numbers a node's network calls by sorting their names
(`modules/multiplayer/scene_rpc_interface.cpp`, `_parse_rpc_config`). PR
#56 adds `_grenade`, `_request_grenade`, `_request_seat` and `_seats` to
`net.gd`, so `_hello` moves from number 10 to 11 and `_rejected` from 19
to 20. An older build's `_hello` then arrives at the new host as
`_health_fix`, which only the host may call, so it is dropped: the player
waits for a timeout and never sees "update the game". The same happens
every time a call is added or removed before `_hello` in the alphabet.

No build has been published yet, so fixing this before 1.0 covers every
later version. Proposed fix (not built: it changes `net.gd`, which PR #56
is still changing):
- A small child node of `Net`, for example `Handshake`, with only two
  calls, `hello(profile, protocol, version)` and `refused(reason, host_version)`,
  whose names and arguments never change. `Net` joins through it; the
  rest of `net.gd` stays as it is.
- The refusal names both versions: "This host runs 1.0.1. Update the game
  to join."
- A test that fails if `Handshake` gains or loses a call.

### 2.3 The test presets carry the performance test
Both presets export with the feature `testing` (F32), which puts the
performance test in the pause menu. **Prepared in this branch:** two
presets for players, below.

### 2.4 Version number
`main` and PR #56 both say 0.15.0 (Android code 19), though #56 changes the
protocol to 9. A public build needs its own number, and each Android update
a higher code.

### 2.5 Signing
- Android: the 0.15.0 APK is signed with a throwaway test key. A phone only
  installs an update signed with the same key, so the first public build
  needs the owner's release keystore, kept outside the repository (D23).
  On Google Play the owner's key becomes the upload key and Google keeps
  the app signing key (Play App Signing).
- Windows: the exe is not code-signed, so SmartScreen warns on first start
  (the README says what to do). A certificate costs money.

### 2.6 Google Play needs an app bundle, not an APK
The presets export an APK without Gradle. Play takes only `.aab` for new
apps. That needs the Android build template installed from the Godot
editor (Project > Install Android Build Template), then
`gradle_build/use_gradle_build=true` and `gradle_build/export_format=1`
in a Play preset. Not done here: Godot is not installed in this container,
and the template adds an `android/` folder the owner should see first.
GitHub Releases and itch.io take the APK as it is.

### 2.7 Windows details
The player preset has no icon yet: PR #56 adds `res://ui/brand/app.ico`
to the test preset only. After #56 merges, copy that line to
"Windows Desktop (players)" (the new test fails until it is copied, on
purpose). Product version, company name and copyright are empty.

### 2.8 Clans in PR #56
Clan chat and clan connections are not encrypted (the PR says so), and
chat is text written by players. Google Play's user-generated content
rules ask for a way to report and block, and a public release should
not carry unencrypted connections. Either clans stay hidden in the first
public build or encryption, report and block come first.

### 2.9 Smaller items
- Product name: `null-mythology` in the presets, NULL-METHOLOGY in the
  docs (Q4 still open). A store page needs one.
- `project.godot` `config/description` still says "Original 3D
  school-life fantasy action-adventure."
- The Android build shows "Godot Engine, MIT licence." but not the full
  licence text (DISTRIBUTION.md).
- Crash reports: the game sends none. Godot keeps log files on Windows
  (in the user data folder, `logs/`), not on phones by default. For a
  first release, asking players for that log is enough.
- Clothing, houses, livestock and 21 villager lines in PR #56 wait for a
  cultural reviewer (`CULTURE_REVIEW.md`, PRODUCTION_RULES).

## 3. Prepared in this branch (`claude/launch-readiness`)

| File | What |
|---|---|
| `game/export_presets.cfg` | Presets "Android (players)" and "Windows Desktop (players)": copies of the test presets without `testing`, exporting to `builds/players/` |
| `game/tests/unit/test_release_presets.gd` | Fails if a player preset gains `testing` or drifts from its test preset |
| `docs/LAUNCH.md` | This checklist |
| `distribution/PRIVACY.md` | A privacy policy draft for the owner to publish at a web address |
| `distribution/STORE_LISTING.md` | Store text and draft answers for Google Play, itch.io and Steam forms |

Export a build for players with the same script:

```sh
cd afterbell/game
../tools/export.sh "Windows Desktop (players)" builds/players/windows/null-mythology.exe
../tools/export.sh "Android (players)" builds/players/null-mythology.apk   # keystore through GODOT_ANDROID_KEYSTORE_RELEASE_*
```

Checks: static only. The new test and both exports are **NOT RUN**
(Godot is not installed here).

## 4. Only the owner can do these

1. Play the game on an Android phone and a Windows PC, alone and in co-op
   (`DEVICE_TEST.md`), and say what breaks.
2. Choose where it goes first (section 5).
3. Make the Android release keystore on your own computer and keep two
   copies offline. It never goes into the repository or a chat.
4. Create store accounts, pay any fee, and fill in identity checks.
5. Publish the privacy policy at a web address (GitHub Pages, itch.io page
   text, or any site) and give that address to the store.
6. Answer the store's content-rating and data forms yourself (drafts in
   `STORE_LISTING.md`), add screenshots and a short video.
7. For Google Play: find 12 testers who stay in the closed test for 14 days.
8. Upload, submit and publish. Merge PRs into `main`.

## 5. Where to launch

| Option | Cost | What it needs | Fit |
|---|---|---|---|
| GitHub Releases + download page | Free | A release `v<version>` with the zip, APK and checksums | Ready now for friends |
| itch.io | Free | An account, a game page, the same files | Public page soon, no review wait |
| Google Play | One-time sign-up fee | App bundle (2.6), release key, privacy policy address, content rating, data safety form, 12 testers for 14 days | Weeks, not days |
| Steam | 100 USD per game, paid back after 1,000 USD of sales (Steamworks page) | Steamworks account, tax and bank forms, store page review | Windows only |

Suggested order: GitHub Releases or itch.io first for the play-test round,
then Google Play once the phone build holds up, Steam later if wanted.
