class_name ArtStyle
extends RefCounted
## Every chapter is its own dimension in look and in feel: a full-screen
## art style (shaders/art_style.gdshader), a player tint, and a few play
## rules the game systems read through ArtStyle.rule().
##
## The rules are a static table set when a chapter starts (apply_chapter)
## and cleared in open regions and menus (clear). Every rule defaults to
## "no change", so code outside a chapter never sees a difference.

## Shader mode ids (match the constants in art_style.gdshader).
const MODES := {
	"editorial": 0, "brutalism": 1, "minimalism": 2, "art_deco": 3, "pixel": 4, "maximalism": 5,
	"glass": 6, "ukiyo_e": 7, "cyberpunk": 8, "noir": 9, "pop_art": 10, "matrix": 11,
}
const GRADE_MODE := 12   ## default: a light chapter grade over the one art bible

## chapter -> style. "rules" keys:
##   speed, jump, gravity, dodge    player movement multipliers
##   damage_out, damage_in          blade damage dealt / damage taken
##   knockback, attack_speed        blade feel
##   cooldown                       power cooldown multiplier
##   toll                           ultimate gauge gain multiplier
##   crit                           added crit chance (blades)
##   bullet_time                    seconds enemies slow after a dodge
##   hud_alpha                      HUD opacity (minimalism)
##   kill_words                     comic words float on kills
const CHAPTERS := {
	1: {"id": "editorial", "name": "Editorial", "tag": "Ink on newsprint. Every fall gets a headline.",
		"tint": "26222c", "rules": {"kill_words": true}},
	2: {"id": "brutalism", "name": "Brutalism", "tag": "Raw mass. You move like stone and hit like it.",
		"tint": "8a8780", "rules": {"speed": 0.88, "damage_out": 1.45, "knockback": 1.8, "attack_speed": 0.85}},
	3: {"id": "minimalism", "name": "Minimalism", "tag": "Only what matters. Less on screen; every hit counts double.",
		"tint": "f2f2ee", "rules": {"hud_alpha": 0.75, "damage_out": 1.5, "damage_in": 1.5}},
	4: {"id": "art_deco", "name": "Art Deco", "tag": "Black and gold. Precision is rewarded.",
		"tint": "d4a040", "rules": {"crit": 0.3}},
	5: {"id": "pixel", "name": "Pixel", "tag": "Sixteen colours of snow. Snappy, high-jumping, retro.",
		"tint": "5ab0ff", "rules": {"speed": 1.15, "jump": 1.3, "gravity": 1.35}},
	6: {"id": "maximalism", "name": "Maximalism", "tag": "More of everything. The bell charges twice as fast.",
		"tint": "d94aa0", "rules": {"toll": 2.0, "knockback": 1.3}},
	7: {"id": "glass", "name": "Glassmorphism", "tag": "Frosted air. You fall slowly and leap far.",
		"tint": "bfe4ff", "rules": {"gravity": 0.55, "jump": 1.15, "dodge": 1.25}},
	8: {"id": "ukiyo_e", "name": "Ukiyo-e", "tag": "A woodblock world. The blade is quicker here.",
		"tint": "c8452e", "rules": {"attack_speed": 1.3}},
	9: {"id": "cyberpunk", "name": "Cyberpunk", "tag": "Neon and static. Faster on your feet, powers recharge fast.",
		"tint": "ff2a9a", "rules": {"speed": 1.2, "cooldown": 0.5}},
	10: {"id": "noir", "name": "Noir", "tag": "Black, white and red. The dark bites harder.",
		"tint": "d01810", "rules": {"damage_in": 1.3, "damage_out": 1.2}},
	11: {"id": "pop_art", "name": "Pop Art", "tag": "Bold dots and big hits. POW.",
		"tint": "ffd21a", "rules": {"knockback": 2.2, "kill_words": true}},
	12: {"id": "matrix", "name": "Matrix", "tag": "The code under every story. Dodge and time bends.",
		"tint": "1aff5a", "rules": {"bullet_time": 1.4, "dodge": 1.2}},
}

static var current := -1           ## chapter whose style is active, -1 = none
static var rules := {}
static var enabled := true         ## settings / tests can turn the look off


static func of(chapter: int) -> Dictionary:
	return CHAPTERS.get(chapter, {})


static func rule(key: String, default: Variant = 1.0) -> Variant:
	return rules.get(key, default)


static func apply_chapter(chapter: int) -> void:
	current = chapter
	rules = (of(chapter).get("rules", {}) as Dictionary).duplicate()


## Bold per-chapter styles are an option (Settings: graphics/chapter_styles);
## by default every chapter gets the light grade.
static func bold() -> bool:
	return bool(Settings.get_value("graphics/chapter_styles"))


static func shader_mode(chapter: int) -> int:
	return int(MODES.get(String(of(chapter).get("id", "")), 0)) if bold() else GRADE_MODE


static func clear() -> void:
	current = -1
	rules = {}


## The full-screen pass for `chapter`, as a CanvasLayer under the HUD.
static func make_overlay(chapter: int) -> CanvasLayer:
	var s := of(chapter)
	var layer := CanvasLayer.new()
	layer.name = "ArtStyle"
	layer.layer = 4
	var rect := ColorRect.new()
	rect.name = "Pass"
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/art_style.gdshader")
	m.set_shader_parameter("mode", shader_mode(chapter))
	m.set_shader_parameter("accent", Color(String(s.get("tint", "ffffff"))))
	m.set_shader_parameter("strength", 1.0 if enabled and not s.is_empty() else 0.0)
	rect.material = m
	layer.add_child(rect)
	layer.visible = enabled and not s.is_empty()
	var refresh := func() -> void: m.set_shader_parameter("mode", shader_mode(chapter))
	Events.settings_changed.connect(refresh)
	layer.tree_exiting.connect(func() -> void: Events.settings_changed.disconnect(refresh))
	return layer


## Tints the player's outfit toward the style colour, so Wren belongs to
## each world (cel-ink in Editorial, neon trim in Cyberpunk, and so on).
static func tint_player(player: Node3D, chapter: int) -> void:
	var s := of(chapter)
	if s.is_empty() or player == null or not bold():
		return
	var col := Color(String(s.tint))
	for mi: Node in player.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.get_parent() is Node3D and String(m.name).to_lower().contains("sword"):
			continue
		var ov := StandardMaterial3D.new()
		ov.albedo_color = col
		ov.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		ov.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ov.rim_enabled = false
		ov.albedo_color.a = 0.22
		ov.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_overlay = ov


const KILL_WORDS := ["POW!", "WHAM!", "KRAK!", "BOOM!", "ZAP!", "THWACK!", "BAM!"]
const HEADLINES := ["FALLS!", "EXTRA!", "STRUCK!", "FINIS.", "-30-"]


## Comic word over a defeated foe (Editorial, Pop Art).
static func kill_word(parent: Node, pos: Vector3) -> void:
	if not bool(rule("kill_words", false)) or parent == null:
		return
	var words: Array = HEADLINES if String(of(current).get("id", "")) == "editorial" else KILL_WORDS
	var l := Label3D.new()
	l.text = words[randi() % words.size()]
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.fixed_size = true
	l.pixel_size = 0.0022
	l.font_size = 64
	l.outline_size = 16
	l.modulate = Color(String(of(current).get("tint", "ffffff"))).lightened(0.2)
	l.outline_modulate = Color(0.05, 0.04, 0.06)
	parent.add_child(l)
	l.global_position = pos + Vector3.UP * 2.2
	l.rotation_degrees.z = randf_range(-12.0, 12.0)
	l.scale = Vector3.ONE * 0.4
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)
