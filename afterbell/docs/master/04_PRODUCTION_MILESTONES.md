# Production milestones after Kingdom of Ash

Tracker for the six gates. A gate is VERIFIED only when its implementation
has been exercised in the running game: tests that drive it, screenshots,
and a device check where touch or performance matters.

| Gate | Status |
|---|---|
| Ocean and coastline | IN PROGRESS: sea, swimming, diving, breath and underwater view done and tested; coast set pieces and sea life not started (see 05_LIVING_WORLD_PLAN.md) |
| Character production | NOT STARTED |
| Remaining chapters | NOT STARTED (decided: the twelve named territories, see 05) |
| HUD customization | IN PROGRESS: built and tested in-engine; a touch check on a phone is still due |
| Weapon expansion | NOT STARTED |
| Audio polish | NOT STARTED |

Order: HUD first (smallest, unblocks testing on phones), then ocean and
coast, weapons, character, audio, and chapters last, one at a time, each at
the Ash standard before the next starts.

---

## Gate 4: HUD customization

### Audit (before)

* Layout edit mode existed: drag to move, one global button size, one
  global opacity, a Reset. Reachable only from the in-game pause menu.
* Missing: per-control size and opacity, hiding, presets, guides, minimap
  and panel size, access from the title screen, teammate indicators and a
  shared objective in co-op.

### Implementation

| Piece | File |
|---|---|
| Layout model: per-control offset, size (60–160 %), opacity (20–100 %), hidden; minimap scale; panel scale; presets; snapping | `game/ui/hud/hud_layout.gd` |
| Editor toolbar: selection, Size −/+, Opacity −/+, Hide/Show, Map −/+, Panels −/+, five presets, Reset, Done | `game/ui/hud/hud_editor_bar.gd` |
| Drag with snapping to an 8-unit grid, to other controls' centre lines and to the screen centre, with dashed guide lines; selected control drawn in cyan; hidden controls drawn crossed out while editing | `touch_control.gd`, `hud.gd` |
| Settings → Edit HUD from the title screen opens a live preview of the real HUD; also from the pause menu in play | `title_screen.gd`, `settings_panel.gd` |
| Co-op: party panel (status, members, health), host's objective line for clients, edge arrows with name and distance for friends off screen | `party_panel.gd`, `teammate_markers.gd`, `net_world.gd` |

* Presets: **Default**, **Minimal** (fewer, fainter buttons, smaller map),
  **Combat** (bigger strike, dodge, guard, lock), **Exploration** (bigger
  map, jump and sprint; combat extras hidden), **Custom** (set by any
  manual change).
* Moving, striking, jumping, dodging, interacting and pause can never be
  hidden.
* Layouts are per orientation and are saved immediately in
  `settings.cfg`. Layouts saved before this change still load.
* Safe areas: every control is still placed from the safe area and
  clamped on screen while dragging.

### Verification

* `tests/unit/test_zz_hud_editor.gd` (7 tests). Touches are pushed into
  the viewport like a finger: a touch selects a control, a drag moves it
  and it snaps, and the result is saved. It also checks size and opacity
  limits, that only optional controls can be hidden, presets, reset, a
  save → reload, and old saves.
* `tests/unit/test_hud_layout.gd`: the existing layout checks (inside the
  safe area, no overlaps, left-handed) still pass.
* `tests/unit/test_zz_net.gd`: edge-marker placement and the party
  objective line. The two-process co-op smoke test still passes with
  protocol 2.
* Screenshots: `shots/p4_hud_editor_landscape.png`,
  `shots/p4_hud_editor_portrait.png`.

### Performance

The editor exists only while editing. In play, a control costs one extra
dictionary read when the layout is recomputed (on rotation and settings
changes), not per frame. Teammate markers draw only during a co-op
session: one projection per friend per frame.

### Known issues / remaining

* Not yet checked by touch on a phone; the in-engine touch simulation is
  the evidence so far.
* While editing, the toolbar covers the quest card at the top. This is by
  design; it goes away on Done.
* Text panels scale but do not move; only the touch controls can be dragged.

---

## Decision needed: chapter list

The new directive lists twelve chapters with new names (Whispering Forest,
Sunken Empire, Frozen Thrones, …). The game's current twelve chapters are
the mythological set the owner chose earlier (decision D1). Before any
chapter work starts, the owner decides whether to rename the existing
myths to the new titles or to replace them.
