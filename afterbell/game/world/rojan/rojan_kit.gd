class_name RojanKit
extends RefCounted
## Shared pieces for Rojan's people: the rifle in a hand, the soldiers'
## clothing tint, and sandbag cover. Each is one function, so a real model
## (a soldier, a sandbag scan) replaces it without touching the AI or the
## player's gun (docs/ROJAN.md, Stage 2; docs/ASSETS.md, gap list).

const RIFLE := "res://assets/rojan/weapons/bolt_action_rifle_7_62/bolt_action_rifle_7_62_game.res"
## The rifle is carried at the low ready, across the chest: its middle
## this far from the chest bone (model space: +Z forward, +X the body's
## left), its muzzle along CARRY_DIR. The scan lies along X with the muzzle
## at MUZZLE_SIGN * X. Checked in screenshots (--side_view, --soldier).
const CARRY_OFFSET := Vector3(-0.05, -0.18, 0.24)
const CARRY_DIR := Vector3(0.42, -0.3, 1.0)
const MUZZLE_SIGN := 1.0

## Clothing tints by side: the ranger outfit's own texture, multiplied
## down to field colours (olive drab for the Peshmerga, dark earth for the
## Varn Militia). Flat, no rim or glow.
const CLOTH := {
	"peshmerga": Color(0.66, 0.68, 0.52),
	"militia": Color(0.46, 0.42, 0.38),
}
const SANDBAG := Color(0.36, 0.31, 0.22)

static var _rifle_mesh: Mesh
static var _cloth_cache := {}


static func rifle_mesh() -> Mesh:
	if _rifle_mesh == null and ResourceLoader.exists(RIFLE):
		_rifle_mesh = load(RIFLE) as Mesh
	return _rifle_mesh


## A BoneAttachment3D on the upper chest of `model` holding the rifle at
## the low ready. The pose is worked out from the chest bone's rest pose,
## so it is the same on the hero's skeleton and the soldiers'.
static func rifle_attachment(model: CharacterModel) -> BoneAttachment3D:
	var sk := model.skeleton
	var chest := model.bone("spine_03")
	var i := sk.find_bone(chest)
	var at := BoneAttachment3D.new()
	at.name = "RifleModel"
	at.bone_name = chest
	sk.add_child(at)
	# the skeleton's place inside the model, then the chest's rest in it
	var skel := Transform3D.IDENTITY
	var n: Node = sk
	while n and n != model:
		if n is Node3D:
			skel = (n as Node3D).transform * skel
		n = n.get_parent()
	var rest := skel * (sk.get_bone_global_rest(i) if i >= 0 else Transform3D.IDENTITY)
	var d := CARRY_DIR.normalized()
	var x := d * MUZZLE_SIGN
	var y := (Vector3.UP - d * d.dot(Vector3.UP)).normalized()
	var b := Basis(x, y, x.cross(y))
	var mesh := rifle_mesh()
	var centre := mesh.get_aabb().get_center() if mesh else Vector3.ZERO
	var want := Transform3D(b, rest.origin + CARRY_OFFSET - b * centre)
	var mi := MeshInstance3D.new()
	mi.name = "Rifle"
	mi.mesh = mesh
	mi.transform = rest.affine_inverse() * want
	at.add_child(mi)
	return at


## Retints every surface of `model` for `side`, one material per distinct
## texture, shared between soldiers of the same side.
static func dress(model: CharacterModel, side: String) -> void:
	var tint: Color = CLOTH.get(side, Color.WHITE)
	for m in model.skeleton.get_children():
		if not m is MeshInstance3D:
			continue
		var mi := m as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i) as StandardMaterial3D
			if src == null:
				continue
			var key := "%s|%d" % [side, src.get_instance_id()]
			if not _cloth_cache.has(key):
				var d := src.duplicate() as StandardMaterial3D
				d.albedo_color = src.albedo_color * tint
				d.roughness = maxf(src.roughness, 0.85)
				_cloth_cache[key] = d
			mi.set_surface_override_material(i, _cloth_cache[key])


## A low wall of sandbags `length` metres long along local X, three
## courses high and staggered, with one box collider (layer 1, so it stops
## shots and blocks sight). A placeholder until a sandbag scan is found.
static func sandbag_wall(length: float, seed_value: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Sandbags"
	body.collision_layer = 1
	body.collision_mask = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bag := SphereMesh.new()
	bag.radius = 0.5
	bag.height = 1.0
	bag.radial_segments = 12
	bag.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = SANDBAG
	mat.roughness = 1.0
	bag.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bag
	var per_row := maxi(1, int(length / 0.56))
	mm.instance_count = per_row * 3
	var k := 0
	for row in 3:
		var shift := 0.28 if row % 2 == 1 else 0.0
		for i in per_row:
			var x := -length * 0.5 + 0.28 + i * 0.56 + shift
			x = minf(x, length * 0.5 - 0.28)
			var b := Basis.from_euler(Vector3(0.0, rng.randf_range(-0.08, 0.08), rng.randf_range(-0.05, 0.05)))
			b = b * Basis.from_scale(Vector3(0.6, 0.2, 0.36))
			mm.set_instance_transform(k, Transform3D(b, Vector3(x, 0.1 + row * 0.18, 0.0)))
			var v := rng.randf_range(0.82, 1.1)
			mm.set_instance_color(k, Color(v, v, v * 0.97))
			k += 1
	mat.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.visibility_range_end = 420.0
	body.add_child(mmi)
	var shape := BoxShape3D.new()
	shape.size = Vector3(length, 0.6, 0.4)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 0.3
	body.add_child(cs)
	return body
