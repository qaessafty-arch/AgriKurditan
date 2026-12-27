class_name HudParts
## The HUD's parts, each a small scene of its own (ui/hud/modules): it can be
## opened, drawn and changed alone, and knows only what it is told.

const DIR := "res://ui/hud/modules/%s.tscn"
const ALL := ["compass", "corner_map", "vitals", "weapon", "equipment", "squad", "party", "notice", "ride", "prompt", "damage", "way"]


static func make(id: String) -> Control:
	return (load(DIR % id) as PackedScene).instantiate() as Control
