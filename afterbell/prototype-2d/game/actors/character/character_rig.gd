class_name CharacterRig
extends Node2D
## Paper-doll renderer shared by the player and NPCs.
##
## Stacks one Sprite2D per layer (shoes, legs, torso, body, face, hair) over
## a soft ground shadow. All layers share the frame grid described by
## character_layout.json, so a single frame index drives the whole stack.
## The node's origin is the character's feet.

signal animation_looped(anim: String)

var anim: String = "idle"
var direction: String = "down"   # "down", "up" or "side"
var flip: bool = false            # side view facing left
var speed_scale: float = 1.0

var _layout: Dictionary
var _layers: Dictionary = {}       # layer name -> Sprite2D
var _frame: int = 0
var _time: float = 0.0
var _appearance: CharacterAppearance


func _ready() -> void:
	_layout = Assets.character_layout
	_build()
	if _appearance == null:
		_appearance = CharacterAppearance.new()
	set_appearance(_appearance)
	_refresh()


func _build() -> void:
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	var g := Gradient.new()
	g.set_color(0, Color(0.08, 0.07, 0.12, 0.42))
	g.set_color(1, Color(0.08, 0.07, 0.12, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	shadow.texture = tex
	shadow.scale = Vector2(0.62, 0.24)
	shadow.position = Vector2(0, -2)
	add_child(shadow)

	var fs: Array = _layout["frame_size"]
	var feet: Array = _layout["feet"]
	var rows := 0
	for a: String in _layout["animations"]:
		rows += (_layout["animations"][a]["rows"] as Dictionary).size()
	for layer: String in _layout["layers_bottom_to_top"]:
		var sp := Sprite2D.new()
		sp.name = layer.capitalize()
		sp.centered = false
		sp.offset = Vector2(-float(feet[0]), -float(feet[1]))
		sp.hframes = int(_layout["columns"])
		sp.vframes = rows
		add_child(sp)
		_layers[layer] = sp
	# frame size sanity: the textures must match the layout
	assert(int(fs[0]) > 0 and int(fs[1]) > 0)


func set_appearance(appearance: CharacterAppearance) -> void:
	_appearance = appearance
	if _layers.is_empty():
		return
	for layer: String in _layers:
		var sp: Sprite2D = _layers[layer]
		var tex_name := layer if layer != "hair" else "hair_" + appearance.hair_style
		sp.texture = Assets.character_texture(tex_name)
		sp.modulate = appearance.tint_for(layer)


func get_appearance() -> CharacterAppearance:
	return _appearance


## Switches animation. Restarts only when the animation actually changes.
func play(new_anim: String, new_direction: String = direction, new_flip: bool = flip) -> void:
	if not _layout["animations"].has(new_anim):
		push_warning("Unknown animation " + new_anim)
		return
	var changed := new_anim != anim
	anim = new_anim
	direction = new_direction
	flip = new_flip
	if changed:
		_frame = 0
		_time = 0.0
	_refresh()


## Sets the facing from a movement vector (keeps the old one for ~zero vectors).
func face(v: Vector2) -> void:
	if v.length_squared() < 0.0001:
		return
	if absf(v.x) > absf(v.y) * 1.1:
		direction = "side"
		flip = v.x < 0.0
	else:
		direction = "down" if v.y > 0.0 else "up"
		flip = false
	_refresh()


func _process(delta: float) -> void:
	var info: Dictionary = _layout["animations"][anim]
	var frames := int(info["frames"])
	if frames <= 1:
		return
	_time += delta * float(info["fps"]) * speed_scale
	if _time >= 1.0:
		var steps := int(_time)
		_time -= steps
		_frame += steps
		if _frame >= frames:
			if info["loop"]:
				_frame %= frames
				animation_looped.emit(anim)
			else:
				_frame = frames - 1
		_refresh()


func _refresh() -> void:
	if _layers.is_empty():
		return
	var info: Dictionary = _layout["animations"][anim]
	var row := int(info["rows"][direction])
	var idx := row * int(_layout["columns"]) + mini(_frame, int(info["frames"]) - 1)
	for layer: String in _layers:
		var sp: Sprite2D = _layers[layer]
		sp.frame = idx
		sp.flip_h = flip
	# flip_h mirrors around the sprite's own rect; re-centre on the feet
	var feet: Array = _layout["feet"]
	var fs: Array = _layout["frame_size"]
	for layer: String in _layers:
		var sp: Sprite2D = _layers[layer]
		sp.offset.x = -float(fs[0]) + float(feet[0]) if flip else -float(feet[0])


func current_frame() -> int:
	return _frame
