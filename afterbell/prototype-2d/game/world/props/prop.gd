class_name Prop
extends Node2D
## A static world object: y-sorted sprite anchored at its ground point plus a
## collision footprint, both described by data (props_layout.json for art,
## data/props.json for gameplay).

var prop_type: String = ""
var sprite: Sprite2D
var body: StaticBody2D


static func create(type: String, art: String = "") -> Prop:
	var p := Prop.new()
	p.prop_type = type
	p.name = type.to_pascal_case()
	p._build(art if art != "" else type)
	return p


func _build(art: String) -> void:
	sprite = Sprite2D.new()
	sprite.name = "Sprite"
	sprite.centered = false
	set_art(art)
	add_child(sprite)
	var data: Dictionary = Assets.props_data.get(prop_type, {})
	body = StaticBody2D.new()
	body.name = "Body"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	if data.has("footprint"):
		add_shape(body, data["footprint"])
	for extra: Dictionary in data.get("posts", []):
		add_shape(body, extra)


func set_art(art: String) -> void:
	sprite.texture = Assets.prop_texture(art)
	sprite.offset = -Assets.prop_origin(art)


## Adds a {"rect": [x,y,w,h]} or {"circle": [x,y,r]} shape to `target`.
static func add_shape(target: CollisionObject2D, spec: Dictionary) -> CollisionShape2D:
	var cs := CollisionShape2D.new()
	if spec.has("rect"):
		var r: Array = spec["rect"]
		var shape := RectangleShape2D.new()
		shape.size = Vector2(r[2], r[3])
		cs.shape = shape
		cs.position = Vector2(r[0] + r[2] / 2.0, r[1] + r[3] / 2.0)
	elif spec.has("circle"):
		var c: Array = spec["circle"]
		var shape := CircleShape2D.new()
		shape.radius = c[2]
		cs.shape = shape
		cs.position = Vector2(c[0], c[1])
	target.add_child(cs)
	return cs


static func rect_from(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])
