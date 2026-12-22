class_name RojanMen
extends RefCounted
## Men for Rojan: the project's only full CC0 body is a woman's, so a man is
## that rig with a man's head and neck (assets/characters/men, made from
## MakeHuman's CC0 data by tools/assets/build_heads.py), a broader cut of
## the clothes, and hands in the head's skin. Skin, eyes, brows and beard
## share one texture, so a man is two draws: cloth and skin.

const HEADS := "res://assets/characters/men/men_heads.glb"
const SKIN := "res://assets/characters/men/T_Men_Heads.png"
const NAMES := ["adult", "young", "bearded", "elder"]
const BONES := ["Head", "neck_01", "spine_03"]
## A plain spot of each head's skin (the neck's corner of its quarter of the
## texture): the hands take their colour from it.
const HAND_SPOT := Vector2(50.0 / 2048.0, 965.0 / 1024.0)
const HAND_BONES := ["hand", "thumb", "index", "middle", "ring", "pinky"]

static var _meshes := {}
static var _hands := {}
static var _skin: StandardMaterial3D


static func skin_material() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.albedo_texture = load(SKIN)
		_skin.roughness = 0.72
		_skin.metallic_specular = 0.3
	return _skin


## Swaps the base body's head for the man `who`; its hands stay, in his skin.
static func wear_head(sk: Skeleton3D, who: String) -> void:
	for part in ["Eyes", "Eyebrows"]:
		var p := sk.get_node_or_null(part)
		if p:
			sk.remove_child(p)
			p.free()
	var body := sk.get_node_or_null("Superhero_Female") as MeshInstance3D
	if body:
		body.name = "Hands"      # already cut: not trimmed again
		if not _hands.has(who):
			_hands[who] = _hands_of(sk, body, NAMES.find(who))
		body.mesh = _hands[who]
	var mi := MeshInstance3D.new()
	mi.name = "Man"
	mi.mesh = _head(who)
	var skin := Skin.new()
	for b: String in BONES:
		skin.add_named_bind(b, sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
	mi.skin = skin
	sk.add_child(mi)
	mi.skeleton = NodePath("..")


## The head's mesh with its bone weights read back from UV2.
static func _head(who: String) -> ArrayMesh:
	if _meshes.has(who):
		return _meshes[who]
	var root := (load(HEADS) as PackedScene).instantiate()
	var src := (root.get_node(who) as MeshInstance3D).mesh
	var a := src.surface_get_arrays(0)
	root.free()
	var w: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	for p in w:
		bones.append_array([0, 1, 2, 0])
		weights.append_array([p.x, p.y, maxf(0.0, 1.0 - p.x - p.y), 0.0])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for ch in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		out[ch] = a[ch]
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	m.surface_set_material(0, skin_material())
	_meshes[who] = m
	return m


## The base body cut down to its hands, a tenth larger, in the man's skin.
static func _hands_of(sk: Skeleton3D, body: MeshInstance3D, quarter: int) -> ArrayMesh:
	var keep := {}
	for b in body.skin.get_bind_count():
		var n := String(body.skin.get_bind_name(b))
		if n.is_empty():
			n = sk.get_bone_name(body.skin.get_bind_bone(b))
		for h: String in HAND_BONES:
			if n.begins_with(h):
				keep[b] = true
	var a := body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / v.size()
	var remap := {}
	var pick := PackedInt32Array()
	var idx := PackedInt32Array()
	var src: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var is_hand := func(i: int) -> bool:
		var best := 0
		for k in per:
			if weights[i * per + k] > weights[i * per + best]:
				best = k
		return keep.has(bones[i * per + best])
	for t in range(0, src.size(), 3):
		if not (is_hand.call(src[t]) or is_hand.call(src[t + 1]) or is_hand.call(src[t + 2])):
			continue
		for k in 3:
			var i := src[t + k]
			if not remap.has(i):
				remap[i] = pick.size()
				pick.append(i)
			idx.append(remap[i])
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var nv := PackedVector3Array()
	var nn := PackedVector3Array()
	var nb := PackedInt32Array()
	var nw := PackedFloat32Array()
	var uv := PackedVector2Array()
	var wrist := sk.get_bone_global_rest(sk.find_bone("hand_l")).origin
	for i in pick:
		var c := Vector3(wrist.x * signf(v[i].x), wrist.y, wrist.z)
		nv.append(c + (v[i] - c) * 1.08)
		nn.append(a[Mesh.ARRAY_NORMAL][i])
		for k in per:
			nb.append(bones[i * per + k])
			nw.append(weights[i * per + k])
		uv.append(HAND_SPOT + Vector2(quarter * 0.25, 0.0))
	out[Mesh.ARRAY_VERTEX] = nv
	out[Mesh.ARRAY_NORMAL] = nn
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_BONES] = nb
	out[Mesh.ARRAY_WEIGHTS] = nw
	out[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
	m.surface_set_material(0, skin_material())
	return m


## Recuts a jacket for a man: wider shoulders and waist, a flat chest,
## thicker arms. `v` is in the skeleton's rest pose (arms straight out).
static func broaden(v: PackedVector3Array, n: PackedVector3Array, torso: bool) -> void:
	for i in v.size():
		var p := v[i]
		if absf(p.x) > 0.17 and p.y > 1.3:          # an arm, along X
			# the sleeve is fuller; the jacket's shoulder caps lie flat on it
			var k := 1.04 if torso else lerpf(1.2, 1.08, smoothstep(0.2, 0.6, absf(p.x)))
			p.y = 1.418 + (p.y - 1.418) * k
			p.z = -0.056 + (p.z + 0.056) * k
		elif torso:
			var chest := smoothstep(1.12, 1.34, p.y) * (1.0 - smoothstep(1.44, 1.5, p.y))
			var waist := smoothstep(0.98, 1.06, p.y) * (1.0 - smoothstep(1.14, 1.26, p.y))
			p.x *= 1.0 + 0.13 * chest + 0.24 * waist
			if p.z > 0.0:
				var flat := smoothstep(1.16, 1.24, p.y) * (1.0 - smoothstep(1.38, 1.45, p.y))
				var line := 0.092 - 0.10 * absf(p.x)
				p.z = lerpf(p.z, minf(p.z, line), 0.85 * flat)
				p.z *= 1.0 + 0.10 * waist
				n[i] = n[i].lerp(Vector3(n[i].x, n[i].y * 0.3, maxf(n[i].z, 0.5)), 0.7 * flat).normalized()
			else:
				p.z *= 1.0 + 0.10 * chest + 0.14 * waist
		v[i] = p
