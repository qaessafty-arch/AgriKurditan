# Status at 0.9.0 (M2.5, portals, M3, M2.6)

## Done and verified

| Item | Evidence |
|---|---|
| **Crown vault dungeon** (M2.5): lever puzzle, flame vents, secret hoard, knights' antechamber, throne room | `tests/unit/test_zz_vault.gd` (9 tests), screenshots in this folder |
| **The Ash King**: three phases (fire shield at 66 %, closing fire ring and hound summons at 33 %), braziers break the shield, crown and exit after the kill | same tests; boss bar screenshot |
| **Every portal uses the starter ring** (waystones, chapter exits): cold until touched, opens, carries you through | `test_zz_echo.gd`, `test_zz_chapter.gd` |
| **Online co-op, 2 to 4 players** (M3): host-authoritative ENet, puppet enemies on clients, validated client blows, shared kill XP, synced clock and region, party HUD, separate co-op save | `tools/net_smoke.sh`: two real processes, 19/19 checks; `test_zz_net.gd` (7 tests); `shots/m3_coop_live.png` is a frame from a live session |
| **Title screen**: Continue, New Game, (Chapters), Online Co-op, Settings, Credits | `shots/m3_coop_menu.png` |
| **Ash save round-trip** (M2.6): quests, vault flags, portal flags, clock, satchel and level survive save → fresh start → load | `test_zz_persist_ash.gd` |
| **APK 0.9.0, code 9**: signed with the release key (SHA-256 `cf8e2e0f…c230`), adds INTERNET, ACCESS_NETWORK_STATE, ACCESS_WIFI_STATE | `aapt2 dump badging` |

Full suite: 288 tests, 0 failed.

## Honest limits

* **Internet co-op** works only with a router port forward (UDP 24711) or a
  shared VPN. There is no relay, matchmaking or account server, because
  those need paid hosting, which the owner declined.
* **Not tested on devices**: two phones on Wi-Fi, more than two players,
  touch feel of the co-op menu. No device is attached to this environment.
* The vault is single-player only; co-op players see a message at its door.
* A modified client can lie about its own position and health. The host
  bounds damage (cap, rate and reach) but cannot prevent that without a
  dedicated server.
* **Owner admin tools**: not built. Doing them safely needs a server that
  checks identity. Client-side checks would be trivially bypassed, and the
  directive forbids them. This waits for a hosting decision.

## Still open from the transformation directive

Ocean and coast rebuild, character fidelity pass, more chapters at the
Ash standard, HUD customisation, more weapons, and audio polish. Each is
a milestone of its own. None is claimed here.
