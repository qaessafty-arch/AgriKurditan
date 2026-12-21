# Distribution: getting a build to friends

Owner decision, 2026-12-21: prepare a Windows download and an Android APK,
with a download page, for online distribution if feasible, else for manual
sharing. **Nothing is published until the owner approves it.** This file
says what was prepared, how to publish it, and what is still the owner's
step.

## What a build is

| Package | Contents | Built from |
|---|---|---|
| `null-mythology-<version>-windows-x64.zip` | `null-mythology.exe`, `null-mythology.pck` (the game data, next to the exe), `README.txt` (from `distribution/README-windows.txt`), `THIRD-PARTY-NOTICES.txt` (Godot's licence and its libraries', written by the engine: `Engine.get_license_text()`, `get_copyright_info()`, `get_license_info()`), `CREDITS.txt` (the asset folders' credit files) | preset "Windows Desktop", Godot 4.7 release template |
| `null-mythology-<version>-android-test.apk` | arm64-v8a, ETC2/ASTC textures | preset "Android", Godot 4.7 release template, no Gradle |
| `SHA256SUMS.txt` | a checksum per file | `sha256sum` |

Templates come from the official Godot 4.7 release on GitHub, checked
against the release's `SHA512-SUMS.txt`. Nothing from the repository's
unrelated apps (`backend.py`, `index.html`) is in a build. `tests/`,
`builds/` and `tools/` (editor helpers no game code uses) are excluded by
the presets.

### Signing

- **Android.** The APK made in the build container is a **test build**
  signed with a throwaway key created for that one build and then thrown
  away (as for the 0.1.0 slice, `docs/SLICE_3D.md`). It installs on any
  phone that allows apps from outside the store. Android only installs an
  update over an app signed with the **same** key, so before the first
  build friends keep, the owner makes the project's release keystore
  (D23: it stays with the owner, never in the repository) and builds with
  it; see "Building it yourself". Until then, a friend updating from one
  test build to the next uninstalls the old one first (saves are lost).
- **Windows.** The exe is not code-signed (a certificate costs money).
  Windows SmartScreen shows "Windows protected your PC" on first launch;
  "More info" then "Run anyway" starts it.

## The 0.15.0 build (2026-12-21)

Built in the cloud container from commit `a3c4c11` plus docs; kept
outside the repository, not published.

| File | Size | SHA-256 |
|---|---|---|
| `null-mythology-0.15.0-windows-x64.zip` | 238,855,366 bytes (exe 109 MB, pck 302 MB unpacked) | `a0de79361a5680bfbe9e8a9a1c2f7f65a8c567e8a2b08d6ce8d9a5c3bec475aa` |
| `null-mythology-0.15.0-android-test.apk` | 318,679,329 bytes | `27476bbcc17a6bb32c47852a9c6fdb3b34fe0cf691c15b76c392cf0514c965b5` |

Checked here (not on hardware):
- Windows: the exe is a PE32+ x86-64 GUI program; the pack boots
  headless on Linux with the same engine (`--main-pack`) with no script
  errors (the first boot found B16, fixed before this build); the pack
  holds no `tests/`, `tools/`, keystore or credentials.
- Android: `apksigner verify` passes (v2 and v3 schemes, test key
  `CN=NULL-METHOLOGY test build`); `aapt`: package
  `com.nulltech.nullmythology`, version 0.15.0 (code 19), min SDK 24
  (Android 7.0), target SDK 36, permissions INTERNET,
  ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE (co-op) and VIBRATE (haptics).
- Running either build on a device: **NOT RUN** (owner, F16).

Open for the owner: the APK carries the in-game Credits line "Godot
Engine, MIT licence." but not the licence's full text; the Windows zip and
the download page carry it. Showing `THIRD-PARTY-NOTICES.txt` in the
Credits screen would close that gap for Android (not done: a UI change).

## Where to host it

| Option | Cost | Fit | Notes |
|---|---|---|---|
| **GitHub Releases** on this repository (recommended) | Free | Good | The repository is public, so friends need no account. Release files up to 2 GiB each (GitHub's documented limit). Direct links for the page below. The owner creates the release (tag `v<version>`) and attaches the files. |
| itch.io | Free (optional payments) | Good | A game page with Windows and Android downloads; can be kept private with download keys for friends. Needs an itch.io account; large uploads go through itch's `butler` tool. Check its current size limits. |
| Google Drive or similar | Free up to the account quota | Manual | Share a folder link. Large files show a "can't scan for viruses" notice. |
| Vercel / Netlify / GitHub Pages | Free tiers | Page only | Fine for the download page; not for the builds themselves (per-file limits on these hosts are far below a 200+ MB game). |

No store (Play Store, Steam) is in scope: both need accounts, fees and
review, and the owner asked for sharing with friends.

## The download page

`afterbell/distribution/index.html` is a single self-contained page (no
scripts from other sites, no tracking). Its links point at the GitHub
release `v<version>`; they work once the owner publishes that release.
It can be hosted on GitHub Pages, Vercel, itch.io (as the page text) or
just sent as a file. The page lists the checksums, install steps for both
platforms, how co-op connects, and the privacy note.

## Privacy and licences (checked for this build)

- The game sends nothing to any server: no accounts, analytics or ads
  (`grep` for HTTP use in `game/`: none). Co-op is peer to peer (ENet, UDP
  port 24711): the host's device is the server, and players' names, looks
  and IP addresses go to the other players in the session only. Over the
  internet the host forwards the port or both use a VPN (`net/net.gd`).
- Every third-party asset is CC0 except the set pieces in
  `assets/environment`, which are **CC-BY 4.0** and need credit:
  `assets/environment/CREDITS.txt` and the in-game Credits screen
  (`docs/ASSETS.md`). Distribution is allowed for all of them.
- Godot Engine is MIT-licensed; its licence text should travel with the
  game (the Windows zip's `README.txt` names it and links the licence).

## Before publishing (owner)

1. Play both builds yourself (Android phone, Windows PC): they are
   **NOT RUN** on hardware (`docs/TEST_REPORT.md`).
2. Decide on the Android key: keep test builds, or make the release
   keystore now (outside the repository) and rebuild.
3. Create the GitHub release `v<version>`, attach the three files, and
   publish it; or upload to the host you chose.
4. Host or send the download page.

## Building it yourself

Requirements, none in the repository: Godot 4.7 with its export templates
(`~/.local/share/godot/export_templates/4.7.stable/`), for Android also a
JDK 17+ and the Android SDK build-tools 35 (set in Godot's editor settings,
`export/android/android_sdk_path` and `java_sdk_path`), and a keystore.

```sh
cd afterbell/game && mkdir -p builds/windows
godot --headless --path . --export-release "Windows Desktop" builds/windows/null-mythology.exe
# Android: the release keystore is given through the environment, never the repo
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=/path/outside/the/repo/release.keystore
export GODOT_ANDROID_KEYSTORE_RELEASE_USER=<alias>
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<password>
godot --headless --path . --export-release "Android" builds/null-mythology.apk
"$ANDROID_HOME"/build-tools/35.0.0/apksigner verify --print-certs builds/null-mythology.apk
```

`builds/`, keystores and `export_credentials.cfg` are git-ignored.
