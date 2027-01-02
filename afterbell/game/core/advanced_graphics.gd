class_name AdvancedGraphics
extends RefCounted
## Windows' advanced graphics mode (owner, 2026-12-22): Godot's Forward+
## renderer in place of the Mobile one that phones use, and what it adds to
## the picture. Weaker PCs can go back to the standard mode in Settings.
##
## A renderer is picked before any script runs, so the player's choice is
## kept in a small file that the engine itself reads at the next start
## (`application/config/project_settings_override.windows`). The file only
## exists while the standard mode is chosen.

const CHOICE_FILE := "user://graphics_mode.cfg"
const SECTION := "rendering"
const KEY := "renderer/rendering_method.windows"


## The game is running on Forward+ now.
static func on() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


## Only Windows has both modes; phones always use the standard one.
static func can_choose() -> bool:
	return OS.has_feature("windows")


## Writes "standard" down for the next start, or takes it back.
static func remember(mode: String, file := CHOICE_FILE) -> void:
	if mode == "standard":
		var cfg := ConfigFile.new()
		cfg.set_value(SECTION, KEY, "mobile")
		var err := cfg.save(file)
		if err != OK:
			push_warning("Could not save the graphics mode (%s)" % error_string(err))
	elif FileAccess.file_exists(file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file))


## What each quality preset adds in the advanced mode. Low adds nothing, so
## a PC that only just manages keeps its frame rate. Tried and left out after
## looking at pictures: volumetric fog (greyed the far woods) and a soft sun
## (a dotted pattern on the ground).
static func plan(quality: String) -> Dictionary:
	var order := ["low", "medium", "high", "ultra"].find(quality)
	return {
		"contact_shade": order >= 1,   # SSAO: corners, eaves, feet, grass roots
		"bounce": order >= 3,          # SSIL: sunlit ground lights a wall
		# how many times a shadow's edge is read: few leave it jagged or dotted
		"shadow_soft": [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
				RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][maxi(order, 0)],
		"shadow_size": [2048, 2048, 4096, 8192][maxi(order, 0)],
	}


## Adds them to a land's environment. Does nothing in the standard mode.
static func dress(env: Environment, quality: String) -> void:
	if on():
		apply_plan(env, plan(quality))


static func apply_plan(env: Environment, p: Dictionary) -> void:
	env.ssao_enabled = p.contact_shade
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.7
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.12
	env.ssil_enabled = p.bounce
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	RenderingServer.directional_shadow_atlas_set_size(p.shadow_size, true)
	RenderingServer.directional_soft_shadow_filter_set_quality(p.shadow_soft)
