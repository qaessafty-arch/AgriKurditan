class_name RojanGround
extends RefCounted
## What Rojan's ground is underfoot (S6, docs/ROJAN_SLICE.md), for prints
## and dust: snow where the snow lies, mud on the river banks and in the
## rain, dust on dry summer ground, hard ground otherwise. A pure rule; the
## scene answers `Reactions.ground_surface` with it, so the shared
## footprint layer (`Footprints`) leaves prints in mud and snow and the
## scene kicks up dust.

const BANK := 14.0              ## metres from the river's line that are muddy
const DRY := 0.55               ## season dryness above which bare ground is dust
const SURFACE_DUST := &"dust"   ## not a print surface: no print, a puff of dust


## The surface at a spot `height` metres up, `river` metres from the
## river's line, in `season` (with its `snow_line` and `dryness`), in rain
## or not. &"" is hard ground: no print, no dust.
static func surface(season: String, height: float, snow_line: float, dryness: float,
		rainy: bool, river: float) -> StringName:
	if height > snow_line or (season == "winter" and rainy):
		return &"snow"
	if river < BANK or rainy:
		return &"mud"
	if dryness > DRY:
		return SURFACE_DUST
	return &""
