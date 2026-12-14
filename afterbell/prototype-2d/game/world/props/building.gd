class_name Building
extends Node2D
## A building seen in three-quarter view. The node sits on the front-left
## corner of the ground footprint (so y-sorting puts characters behind it
## when they walk past its back), the art extends upwards from there, and the
## whole footprint is solid. Door markers are exposed for interior
## transitions (Stage 2).

var building_id: String = ""
var spec: Dictionary = {}
var footprint: Rect2          # local, pixels
var doors: Dictionary = {}    # door id -> local position (in front of the door)


static func create(id: String, spec_dict: Dictionary) -> Building:
	var b := Building.new()
	b.building_id = id
	b.spec = spec_dict
	b.name = "Building_" + id
	b._build()
	return b


func _build() -> void:
	const T := MapData.TILE
	var w := float(spec["w"]) * T
	var d := float(spec["d"]) * T
	footprint = Rect2(0, -d, w, d)
	var sprite := Sprite2D.new()
	sprite.name = "Sprite"
	sprite.centered = false
	sprite.texture = Assets.prop_texture("building_" + building_id)
	sprite.offset = -Assets.prop_origin("building_" + building_id)
	add_child(sprite)
	var body := StaticBody2D.new()
	body.name = "Body"
	add_child(body)
	Prop.add_shape(body, {"rect": [0, -d, w, d - 4]})
	for door: Dictionary in spec.get("doors", []):
		var p := Vector2((float(door["x"]) + float(door["w"]) / 2.0) * T, 12)
		doors[str(door["id"])] = p
		var m := Marker2D.new()
		m.name = "Door_" + str(door["id"])
		m.position = p
		add_child(m)
