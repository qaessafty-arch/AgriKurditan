# Theme system and UI foundation

Source of truth for the visual identity: `game/themes/theme_registry.gd`
(`ThemeRegistry`). Shared tokens (type sizes, panel colours) live in
`game/ui/theme/ui_theme.gd` (`UITheme`), which the registry reads so the two
cannot drift apart.

## Rules

- **One global identity.** Menus and the HUD use the global palette,
  typography, icon style and motion rules in every world.
- **Dimensions add accents, never a new UI.** A dimension supplies its accent,
  palette, materials, lighting and VFX. Entering a dimension never restyles
  menus.
- **Planned dimensions are documentation only.** Only `academy` has status
  `built`. A planned dimension must not be reachable from any screen.
- **No decoration without function.** No neon, no glowing borders, no
  placeholder controls.

## Status (2026-12-14)

| Dimension | Status | Accent |
|---|---|---|
| Academy | built | sky blue `58c8ff` |
| Echo Realm (near shore) | built (Chapter 1, AcademyBuilder's Veil variant) | violet `9a86e6` |
| Mesopotamia, Greece, Egypt, Norse, Persia, Celtic, Japan, China, Maya, Slavic | built (Chapters 2-11, generated; see CHAPTERS.md) | see registry |
| First Gate | built (Chapter 12, generated) | red ink `c8302a` |

Each dimension's sky, fog, sun, props, weather and ambience live in
`world/dimension_styles.gd`. The First Gate is the editorial world: the
Curator's archive in black, ivory and red ink. None of the colours have been reviewed on a
device yet.

## Screens and what they do

| Screen | Entries | Notes |
|---|---|---|
| Title (`scenes/title`, `ui/menus/title_screen.gd`) | Continue (only if a save exists, first), New Game, Settings, Credits | Live courtyard behind a left-side scrim, built by the same `AcademyBuilder` as the game; the camera sways slowly (still under reduced motion). Staggered fade-in that never blocks input. New Game asks for confirmation when a save exists; the safe answer has focus and the menu behind cannot take focus. |
| Pause menu | Resume, Settings, Main menu | Main menu returns to the title; progress was already saved. |
| Settings | Tabs: Audio, Graphics, Camera, Controls, Accessibility, Interface | Each row changes real behaviour. Sliders show their value. The last tab is remembered between openings. Tabs scroll sideways in portrait and the selected one stays in view. |
| Credits | Game, characters and animation, environment, sound, engine | |

Not shown until built: Chapters, Dimensions, Multiplayer, Character, Weapons,
Skills, Collection.

## Accessibility settings and what they change

| Setting | Effect |
|---|---|
| Reduced motion | The world-swap swirl becomes a plain colour fade; camera shake is off. |
| Camera shake | Scales every shake (0 = none). |
| High-contrast panels | Menu panels become nearly opaque with a thick edge, and labels turn white. |
| Aim assist strength | Scales the soft-aim cone in combat (0 = off). |

Not yet built, and therefore not shown: subtitles (no dialogue exists yet),
colour-assist modes, difficulty, HUD visibility presets, lock-on behaviour
options, and language (English only until the fonts for Kurdish and Arabic are
licensed and checked).

## Save

`user://afterbell_save.json`, version 1. Written on every objective change,
and when a new game starts. Load validates every field; a corrupt or
hand-edited file is ignored and the state is left unchanged. The player's exact
position is not saved: resuming starts in the courtyard.

## Components

`ui/components/`:
- `UIButton`: primary (gold label) and secondary. Default, hover, pressed,
  focus and disabled states come from `UITheme`.
- Selected and pressed states use a gold edge and gold text, never a colour
  fill. Switches are drawn 72x40 pills (gold when on).
- `ConfirmDialog`: two answers, emits `confirmed` or `cancelled`, focuses the
  safe answer by default.
