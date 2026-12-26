class_name HeroPortrait
extends SubViewport
## The hero's face for the HUD's player card (Stage 2), rendered once from
## the game's own hero model in a small world of its own: a head-and-
## shoulders shot under a warm key light, on a transparent background. No
## painted portrait exists in the assets, so this is it.
##
## With no real renderer (headless tests) the texture stays empty: `rendered`
## stays false and the card draws a plain silhouette instead.

const PX := 128
## Framing, in the model's metres: the head bone sits at about 1.67 m.
const LOOK_AT := Vector3(0.0, 1.64, 0.12)
const CAMERA_AT := Vector3(0.1, 1.55, 1.2)
const FOV := 21.0

var rendered := false
## Whose face: the story's winged hero, or a side's field clothes (Rojan).
var outfit := "huntress"
var look := "hero"
var person := ""      ## a PersonLook code, with field clothes
var _frames := 0


func _init() -> void:
	size = Vector2i(PX, PX)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	msaa_3d = Viewport.MSAA_4X
	positional_shadow_atlas_size = 0


func _ready() -> void:
	# drawn the way the main view is, scaled or not: a picture of the other
	# kind makes the engine prepare every material on the map again (B19)
	if get_tree().root.scaling_3d_scale != 1.0:
		scaling_3d_scale = 1.5
	if FieldClothes.is_field(outfit):
		_add_fighter()
	elif not _add_hero():
		return
	var cam := Camera3D.new()
	cam.fov = FOV
	add_child(cam)
	cam.look_at_from_position(CAMERA_AT, LOOK_AT)
	var key := DirectionalLight3D.new()
	key.light_color = Color("fff1dc")
	key.light_energy = 1.25
	add_child(key)
	key.look_at_from_position(Vector3(1.2, 2.4, 1.6), LOOK_AT)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b9c2cc")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


signal finished(ok: bool)


func _add_fighter() -> void:
	var model := CharacterModel.new()
	model.outfit = outfit
	model.outfit_variant = look
	model.person = PersonLook.read(person)
	add_child(model)
	model.anim_player.play("Idle")
	model.anim_player.seek(0.0, true)
	model.anim_player.pause()


func _add_hero() -> bool:
	var path := CharacterModel.HERO
	if not ResourceLoader.exists(path):
		return false
	var model := (load(path) as PackedScene).instantiate() as Node3D
	add_child(model)
	# The hero's own pose library: stand at ease rather than in the T-pose.
	for ap: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		for anim in ap.get_animation_list():
			if String(anim).to_lower().contains("idle"):
				ap.play(anim)
				ap.seek(0.0, true)
				ap.pause()
				break
	# Weapons are drawn by the game elsewhere; not in a portrait.
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).to_lower().contains("weapon"):
			m.visible = false
	return true


func _process(_delta: float) -> void:
	# Once the single frame is drawn, check that the face is on it.
	_frames += 1
	if _frames < 3:
		return
	set_process(false)
	if DisplayServer.get_name() == "headless":
		finished.emit(false)   # the dummy renderer draws nothing to read back
		return
	var img := get_texture().get_image() if get_texture() else null
	if img != null and not img.is_empty():
		rendered = img.get_pixel(PX / 2, PX / 2).a > 0.1
	finished.emit(rendered)
