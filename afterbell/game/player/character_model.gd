class_name CharacterModel
extends Node3D
## A skinned 3D character assembled from modular CC0 parts that share one
## 65-bone humanoid skeleton (Quaternius Universal Base Characters,
## Modular Outfits and Universal Animation Library):
##   base body (head, eyes, hands) + outfit pieces + hairstyle.
## Animations from the shared library are retargeted by path, because every
## part uses identical bone names.
##
## Body triangles that are hidden under clothing are removed once at load
## (by dominant bone weight), which prevents skin poking through cloth when
## limbs bend and saves fill rate.

const BODY := "res://assets/characters/body/Superhero_Female_FullBody.gltf"
const OUTFITS := {
	"ranger": "res://assets/characters/outfit_ranger/Female_Ranger.gltf",
}
const HAIR := {
	"long": "res://assets/characters/hair/Hair_Long.gltf",
	"buns": "res://assets/characters/hair/Hair_Buns.gltf",
	"parted": "res://assets/characters/hair/Hair_SimpleParted.gltf",
}
const ANIM_LIBRARY := "res://assets/characters/anim/UAL1_Standard.glb"
## Bones whose skin stays visible when an outfit is worn.
const VISIBLE_SKIN_BONES := ["Head", "neck_01", "hand_l", "hand_r", "thumb_01_l", "thumb_02_l", "thumb_03_l",
	"thumb_01_r", "thumb_02_r", "thumb_03_r", "index_01_l", "index_02_l", "index_03_l", "index_01_r",
	"index_02_r", "index_03_r", "middle_01_l", "middle_02_l", "middle_03_l", "middle_01_r", "middle_02_r",
	"middle_03_r", "ring_01_l", "ring_02_l", "ring_03_l", "ring_01_r", "ring_02_r", "ring_03_r",
	"pinky_01_l", "pinky_02_l", "pinky_03_l", "pinky_01_r", "pinky_02_r", "pinky_03_r"]

const LOOPING := [&"Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Jump", &"Crouch_Idle", &"Crouch_Fwd",
	&"Spell_Simple_Idle", &"Idle_Talking", &"Sitting_Idle", &"Swim_Fwd", &"Swim_Idle", &"Sword_Idle", &"Push"]

static var _anim_cache: AnimationLibrary
static var _trimmed_body_cache: Dictionary = {}

const OUTFIT_TEXTURES := {
	"shadow": "res://assets/characters/outfit_ranger/T_Ranger_2_BaseColor.png",
	"scholar": "res://assets/characters/outfit_ranger/T_Ranger_3_BaseColor.png",
	"forest": "res://assets/characters/outfit_ranger/T_Ranger_BaseColor.png",
}

@export var outfit := "ranger"
@export var outfit_variant := "shadow"
@export var hood_up := false
@export var hair := "long"
@export var hair_color := Color(0.55, 0.16, 0.08)
## When set, replaces every surface's material (enemies, silhouettes).
@export var override_material: Material

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
var _body_root: Node3D


func _ready() -> void:
	build()


func build() -> void:
	if _body_root:
		return
	_body_root = (load(BODY) as PackedScene).instantiate()
	_body_root.name = "Rig"
	add_child(_body_root)
	skeleton = _body_root.get_node("Armature/Skeleton3D")
	if OUTFITS.has(outfit):
		var parts := _attach_parts(OUTFITS[outfit])
		_apply_outfit_variant(parts)
		_trim_body()
	if HAIR.has(hair) and not hood_up:
		for m in _attach_parts(HAIR[hair]):
			_tint_hair(m)
	for m in skeleton.get_children():
		if m is MeshInstance3D:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if override_material:
				(m as MeshInstance3D).material_override = override_material
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	_body_root.add_child(anim_player)
	anim_player.add_animation_library(&"", animation_library())


## Moves the skinned meshes of another part scene onto our skeleton.
func _attach_parts(path: String) -> Array[MeshInstance3D]:
	var part := (load(path) as PackedScene).instantiate()
	var src := part.get_node("Armature/Skeleton3D")
	var out: Array[MeshInstance3D] = []
	for c in src.get_children():
		if c is MeshInstance3D:
			var m := c as MeshInstance3D
			m.owner = null
			src.remove_child(m)
			skeleton.add_child(m)
			m.skeleton = NodePath("..")
			out.append(m)
	part.free()
	return out


func _apply_outfit_variant(parts: Array[MeshInstance3D]) -> void:
	var tex: Texture2D = load(OUTFIT_TEXTURES.get(outfit_variant, OUTFIT_TEXTURES["shadow"]))
	var mat: StandardMaterial3D
	for m in parts:
		if m.name.contains("Hood"):
			m.visible = hood_up
		var base := m.get_active_material(0)
		if base is StandardMaterial3D:
			if mat == null:
				mat = (base as StandardMaterial3D).duplicate() as StandardMaterial3D
				mat.albedo_texture = tex
			m.set_surface_override_material(0, mat)


func _tint_hair(m: MeshInstance3D) -> void:
	var mat := m.get_active_material(0)
	if mat is StandardMaterial3D:
		var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
		dup.albedo_color = hair_color.lightened(0.25)
		m.set_surface_override_material(0, dup)


func _trim_body() -> void:
	var body := skeleton.get_node_or_null("Superhero_Female") as MeshInstance3D
	if body == null:
		return
	var key := String(BODY)
	if not _trimmed_body_cache.has(key):
		_trimmed_body_cache[key] = _build_trimmed(body.mesh as ArrayMesh)
	body.mesh = _trimmed_body_cache[key]


func _build_trimmed(src: ArrayMesh) -> ArrayMesh:
	var keep_bones := {}
	for b in VISIBLE_SKIN_BONES:
		var i := skeleton.find_bone(b)
		if i >= 0:
			keep_bones[i] = true
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var per := bones.size() / (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var keep_vertex := PackedByteArray()
		keep_vertex.resize(bones.size() / per)
		for v in keep_vertex.size():
			var best := 0
			var bw := -1.0
			for k in per:
				if weights[v * per + k] > bw:
					bw = weights[v * per + k]
					best = bones[v * per + k]
			keep_vertex[v] = 1 if keep_bones.has(best) else 0
		var new_idx := PackedInt32Array()
		for t in range(0, idx.size(), 3):
			if keep_vertex[idx[t]] or keep_vertex[idx[t + 1]] or keep_vertex[idx[t + 2]]:
				new_idx.append_array([idx[t], idx[t + 1], idx[t + 2]])
		arrays[Mesh.ARRAY_INDEX] = new_idx
		for ch in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]:
			arrays[ch] = null  # unused glTF extras; their packed format would need extra flags
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(s, src.surface_get_material(s))
	return out


## The shared animation library, loaded once. Godot's glTF importer strips
## the "_Loop" suffix and sets looping itself; the list below re-asserts it
## so behaviour does not depend on importer details.
static func animation_library() -> AnimationLibrary:
	if _anim_cache:
		return _anim_cache
	var scene := (load(ANIM_LIBRARY) as PackedScene).instantiate()
	var ap := scene.get_node("AnimationPlayer") as AnimationPlayer
	var lib := AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a := ap.get_animation(n).duplicate() as Animation
		if n in LOOPING:
			a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(n, a)
	scene.free()
	_anim_cache = lib
	return lib


func bone_global_position(bone: String) -> Vector3:
	var i := skeleton.find_bone(bone)
	if i < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
