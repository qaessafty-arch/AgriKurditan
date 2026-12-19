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
## The hero's humanoid hand bones sit a quarter turn about their own Y
## from the library's (measured in the same pose: right +90 deg, left
## -90 deg), so the same grip goes through that turn.
const HERO_RIGHT_HAND := Basis(Vector3.UP, PI / 2.0)
const HERO_LEFT_HAND := Basis(Vector3.UP, -PI / 2.0)

var weapon_id := ""
var model: CharacterModel
## The grip for the rig: the library's hand, or the hero's (humanoid axes).
var blade_rot := BLADE_ROT
var blade_offset := BLADE_OFFSET
var hand_frame := Basis.IDENTITY
var offhand_frame := Basis.IDENTITY
var _pivot: Node3D
var _edge_mat: StandardMaterial3D
var _glow := 1.0
var _offhand: BoneAttachment3D


static func attach(model: CharacterModel) -> Sword:
	var s := Sword.new()
	s.name = "Sword"
	s.bone_name = model.bone("hand_r")
	s.model = model
	if model.hero:
		s.hand_frame = HERO_RIGHT_HAND
		s.offhand_frame = HERO_LEFT_HAND
	model.skeleton.add_child(s)
	return s


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.transform = _grip(hand_frame)
	add_child(_pivot)
	visible = false


func set_weapon(id: String) -> void:
	weapon_id = id
	for c in _pivot.get_children():
		c.queue_free()
	if id == "":
		visible = false
		if _offhand:
			_offhand.queue_free()
			_offhand = null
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
	var fam := Arsenal.family(id)
	if _offhand:
		_offhand.queue_free()
		_offhand = null
	if fam != "sword":
		_build_family(fam, color, dark, steel, gold)
		return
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


## Spear, axe, staff and twin blades: distinct silhouettes from primitives.
func _build_family(fam: String, color: Color, dark: Material, steel: Material, gold: Material) -> void:
	match fam:
		"spear":
			_box(Vector3(0, 0.35, 0), Vector3(0.035, 1.7, 0.035), dark)
			_box(Vector3(0, 1.18, 0), Vector3(0.09, 0.04, 0.05), gold)
			_tip(Vector3(0, 1.36, 0), Vector3(0.09, 0.32, 0.02), steel)
			_box(Vector3(0, 1.32, 0.012), Vector3(0.02, 0.24, 0.006), _edge_mat)
		"axe":
			_box(Vector3(0, 0.3, 0), Vector3(0.04, 1.05, 0.04), dark)
			_box(Vector3(0.14, 0.72, 0), Vector3(0.24, 0.26, 0.03), steel)
			_box(Vector3(0.265, 0.72, 0), Vector3(0.02, 0.3, 0.034), _edge_mat)
			_box(Vector3(-0.06, 0.72, 0), Vector3(0.08, 0.1, 0.05), gold)
		"staff":
			_box(Vector3(0, 0.3, 0), Vector3(0.04, 1.6, 0.04), dark)
			_box(Vector3(0, 1.08, 0), Vector3(0.07, 0.06, 0.07), gold)
			var orb := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.09
			sm.height = 0.18
			orb.mesh = sm
			orb.material_override = _edge_mat
			orb.position = Vector3(0, 1.2, 0)
			_pivot.add_child(orb)
		"twin":
			_short_blade(_pivot, steel, gold, dark)
			_offhand = BoneAttachment3D.new()
			_offhand.bone_name = model.bone("hand_l") if model else "hand_l"
			get_parent().add_child(_offhand)
			var p2 := Node3D.new()
			p2.transform = _grip(offhand_frame)
			_offhand.add_child(p2)
			_short_blade(p2, steel, gold, dark)


## The blade's place on a hand bone whose axes are `frame` from the library's.
func _grip(frame: Basis) -> Transform3D:
	var r := Basis.from_euler(blade_rot * PI / 180.0)
	return Transform3D(frame * r, frame * blade_offset)


func _short_blade(parent: Node3D, steel: Material, gold: Material, dark: Material) -> void:
	for spec: Array in [[Vector3(0, -0.04, 0), Vector3(0.03, 0.16, 0.03), dark], [Vector3(0, 0.05, 0), Vector3(0.16, 0.03, 0.05), gold],
			[Vector3(0, 0.4, 0), Vector3(0.05, 0.66, 0.014), steel], [Vector3(0.031, 0.4, 0), Vector3(0.01, 0.64, 0.012), _edge_mat],
			[Vector3(-0.031, 0.4, 0), Vector3(0.01, 0.64, 0.012), _edge_mat]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = spec[1]
		mi.mesh = b
		mi.material_override = spec[2]
		mi.position = spec[0]
		parent.add_child(mi)


func _tip(pos: Vector3, size: Vector3, mat: Material) -> void:
	var tip := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	tip.mesh = pm
	tip.material_override = mat
	tip.position = pos
	_pivot.add_child(tip)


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


## The blade is alight (Warbrand): its swings set dry ground on fire.
var burning := false


func set_burning(on: bool) -> void:
	burning = on
	if _edge_mat:
		_edge_mat.emission = Color(1.0, 0.45, 0.15) if on else Color(Arsenal.weapon(weapon_id).get("color", "ffffff"))


func _process(delta: float) -> void:
	if _edge_mat and _glow > 2.5:
		_glow = move_toward(_glow, 2.5, delta * 12.0)
		_edge_mat.emission_energy_multiplier = _glow


## World-space tip of the blade (for trails and sparks).
func tip_position() -> Vector3:
	return _pivot.global_transform * Vector3(0, 1.1, 0)


## World-space point on the blade just above the guard (the trail's inner edge).
func base_position() -> Vector3:
	return _pivot.global_transform * Vector3(0, 0.3, 0)
