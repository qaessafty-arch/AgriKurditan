# Technical risk assessment

Ranked by likelihood × impact. Each risk has an owner stage and a mitigation
that is already in place or planned.

| # | Risk | L | I | Mitigation | Stage |
|---|---|---|---|---|---|
| R1 | **Scope.** The brief describes a multi-year, multi-team commercial game. Built as one effort it will be wide and shallow. | High | High | Strict stage gates with acceptance criteria (`ROADMAP.md`); each stage ships playable; content is data so it scales without code. | All |
| R2 | **Art quality.** Code-generated art is coherent and reproducible but will not reach "hand-crafted commercial" quality alone. | High | High | Generated assets are placeholders with a stable pipeline: layouts are JSON, so an artist can replace any PNG with the same grid without code changes. Budget for a 2D artist from Stage 3 (see `ASSETS.md`). | 2–7 |
| R3 | **NPC simulation cost on mobile** (150+ NPCs with schedules, pathfinding, perception). | Med | High | Simulation LOD tiers; schedules resolved analytically off-screen; A* on a coarse grid with cached routes between named places; perception via physics layers at ≤10 Hz. Budget: AI < 2 ms/frame. | 3 |
| R4 | **Multiplayer cheating and abuse.** | Med | High | Server-authoritative Nakama matches; client sends inputs only; rewards granted server-side; rate limits; chat filter + report/block from day one. | 6 |
| R5 | **Real-time networking on mobile networks** (latency, packet loss, carrier NAT, app backgrounding). | High | Med | Server-authoritative 20 Hz snapshots with interpolation; client prediction only for the local player; reconnection with session resume; modes designed to tolerate 150 ms. | 6 |
| R6 | **Save corruption / data loss.** | Med | High | Write to temp file then atomic rename; checksum; keep last two good saves; version field with migrations; tests over corrupt and old saves. Settings already reject invalid data. | 4 |
| R7 | **Device fragmentation** (GPU drivers, aspect ratios 4:3 to 21:9, notches). | High | Med | Compatibility renderer (GLES3) for widest reach; `expand` aspect; safe-area insets; screenshot tests at several ratios; low/medium/high quality. | 1, 8 |
| R8 | **Touch control feel.** | Med | High | Floating stick, auto-run at full tilt, large targets, multitouch, repositionable controls (done). Playtests on real phones each stage. | 1, 7 |
| R9 | **Godot version churn.** 4.7 introduced a native `VirtualJoystick` class that collided with ours. | Med | Low | Engine version pinned in `project.godot`; project classes use names unlikely to collide; upgrades are deliberate and run the test suite. | All |
| R10 | **iOS build needs macOS + Xcode + Apple account.** Not available in this environment. | High | Med | Keep exports reproducible from CI (GitHub Actions macOS runner); no iOS-only code paths. | 8 |
| R11 | **Repo co-tenancy** with unrelated web projects. | Med | Low | Isolated folder; recommend splitting into its own repo before Stage 6. | 6 |
| R12 | **IP proximity to the inspiration.** | Low | High | All names, characters, places, story, art and audio are original. Design references systems, not content. Review checklist in `ASSETS.md`. | All |
