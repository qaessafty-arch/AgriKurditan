class_name Sword
extends BoneAttachment3D
## The blade in Wren's right hand. Built from primitives so each weapon has
## its own silhouette and colour: a glowing edge in the weapon colour, a
## dark fuller, a guard and a grip. Hidden while bare-handed.
##
## `blade_axis` orients the blade relative to the hand bone; the default
## matches the Universal Animation Library's sword grip.

const BLADE_ROT := Vector3(90.0, 0.0, 0.0)   # degrees: blade +Y onto the bone +Z (thumb side, forward in the grip)
const BLADE_OFFSET := Vector3(0.0, 0.08, 0.02)

var weapon_id := ""
var _pivot: Node3D
var _edge_mat: StandardMaterial3D
var _glow := 1.0


static func attach(model: CharacterModel) -> Sword:
	var s := Sword.new()
	s.name = "Sword"
	s.bone_name = "hand_r"
	model.skeleton.add_child(s)
	return s


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.position = BLADE_OFFSET
	_pivot.rotation_degrees = BLADE_ROT
	add_child(_pivot)
	visible = false


func set_weapon(id: String) -> void:
	weapon_id = id
	for c in _pivot.get_children():
		c.queue_free()
	if id == "":
		visible = false
		return
	visible = true
	var w := Arsenal.weapon(id)
	var color := Color(w.get("color", "ffffff"))
	var length := 0.95 + (0.12 if float(w.get("damage", 1.0)) > 1.1 else 0.0)
	var width := 0.055 if float(w.get("speed", 1.0)) > 1.1 else 0.07
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.08, 0.1)
	dark.metallic = 0.9
	dark.roughness = 0.25
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.75, 0.78, 0.82)
	steel.metallic = 1.0
	steel.roughness = 0.18
	_edge_mat = StandardMaterial3D.new()
	_edge_mat.albedo_color = color
	_edge_mat.emission_enabled = true
	_edge_mat.emission = color
	_edge_mat.emission_energy_multiplier = 2.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.7, 0.55, 0.28)
	gold.metallic = 1.0
	gold.roughness = 0.3
	# grip (along +Y in pivot space), guard, blade, edges, tip
	_box(Vector3(0, -0.06, 0), Vector3(0.035, 0.2, 0.035), dark)
	_box(Vector3(0, -0.17, 0), Vector3(0.06, 0.05, 0.06), gold)
	_box(Vector3(0, 0.06, 0), Vector3(0.24 if id != "afterbell" else 0.32, 0.035, 0.06), gold)
	_box(Vector3(0, 0.08 + length * 0.5, 0), Vector3(width, length, 0.016), steel)
	_box(Vector3(width * 0.5 + 0.006, 0.08 + length * 0.5, 0), Vector3(0.012, length * 0.98, 0.012), _edge_mat)
	_box(Vector3(-width * 0.5 - 0.006, 0.08 + length * 0.5, 0), Vector3(0.012, length * 0.98, 0.012), _edge_mat)
	_box(Vector3(0, 0.08 + length * 0.5, 0.009), Vector3(width * 0.3, length * 0.8, 0.004), _edge_mat)
	var tip := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(width + 0.02, 0.14, 0.016)
	tip.mesh = pm
	tip.material_override = _edge_mat
	tip.position = Vector3(0, 0.08 + length + 0.07, 0)
	_pivot.add_child(tip)
	if id == "afterbell":
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.05
		tm.outer_radius = 0.07
		ring.mesh = tm
		ring.material_override = _edge_mat
		ring.position = Vector3(0, 0.06, 0)
		ring.rotation_degrees.x = 90
		_pivot.add_child(ring)


func _box(pos: Vector3, size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_pivot.add_child(mi)


## Brightens the edge for a moment (on each swing; brighter while
## Warbrand burns).
func pulse_glow(energy := 6.0) -> void:
	if _edge_mat == null:
		return
	_glow = energy
	_edge_mat.emission_energy_multiplier = energy


func set_burning(on: bool) -> void:
	if _edge_mat:
		_edge_mat.emission = Color(1.0, 0.45, 0.15) if on else Color(Arsenal.weapon(weapon_id).get("color", "ffffff"))


func _process(delta: float) -> void:
	if _edge_mat and _glow > 2.5:
		_glow = move_toward(_glow, 2.5, delta * 12.0)
		_edge_mat.emission_energy_multiplier = _glow


## World-space tip of the blade (for trails and sparks).
func tip_position() -> Vector3:
	return _pivot.global_transform * Vector3(0, 1.1, 0)
