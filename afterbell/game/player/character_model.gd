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
##
## The player's hero (outfit "huntress") is one detailed model instead
## (see assets/characters/hero/CREDITS.txt). Both it and a copy of the
## animation library are imported through Godot's humanoid retargeting
## (bone maps in the same folder), so the same 43 clips drive it; its
## bones carry the humanoid profile's names, and bone() translates the
## library's names for code that looks bones up.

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
const HERO := "res://assets/characters/hero/huntress.glb"
const HERO_ANIM_LIBRARY := "res://assets/characters/hero/UAL1_Humanoid.glb"
const HERO_BONE_MAP := "res://assets/characters/hero/ual_bonemap.tres"
## The original model's own props, not used (the game draws its own blades).
const HERO_HIDDEN := ["Gun", "Knife"]
## Bones whose skin stays visible when an outfit is worn.
const VISIBLE_SKIN_BONES := ["Head", "neck_01", "hand_l", "hand_r", "thumb_01_l", "thumb_02_l", "thumb_03_l",
	"thumb_01_r", "thumb_02_r", "thumb_03_r", "index_01_l", "index_02_l", "index_03_l", "index_01_r",
	"index_02_r", "index_03_r", "middle_01_l", "middle_02_l", "middle_03_l", "middle_01_r", "middle_02_r",
	"middle_03_r", "ring_01_l", "ring_02_l", "ring_03_l", "ring_01_r", "ring_02_r", "ring_03_r",
	"pinky_01_l", "pinky_02_l", "pinky_03_l", "pinky_01_r", "pinky_02_r", "pinky_03_r"]

const LOOPING := [&"Idle", &"Walk", &"Jog_Fwd", &"Sprint", &"Jump", &"Crouch_Idle", &"Crouch_Fwd",
	&"Spell_Simple_Idle", &"Idle_Talking", &"Sitting_Idle", &"Swim_Fwd", &"Swim_Idle", &"Sword_Idle", &"Push",
	&"Fixing_Kneeling", &"Idle_Torch", &"Sitting_Talking"]

const NEAR_FADE_START := 1.35   # camera this close to the body starts the fade
const NEAR_FADE_END := 0.6      # and this close hides the body

static var _anim_cache: AnimationLibrary
static var _hero_anim_cache: AnimationLibrary
static var _hero_bones: Dictionary = {}
static var _trimmed_body_cache: Dictionary = {}
## Merged meshes and skins by look (see _merge_parts).
static var _merged_cache: Dictionary = {}

const OUTFIT_TEXTURES := {
	"shadow": "res://assets/characters/outfit_ranger/T_Ranger_2_BaseColor.png",
	"scholar": "res://assets/characters/outfit_ranger/T_Ranger_3_BaseColor.png",
	"forest": "res://assets/characters/outfit_ranger/T_Ranger_BaseColor.png",
	# the player's own colourway (forest texture, cloth recoloured crimson)
	"hero": "res://assets/characters/outfit_ranger/T_Ranger_Hero_BaseColor.png",
}

@export var outfit := "ranger"
@export var outfit_variant := "shadow"
## Whose head, in field clothes, instead of the look's own (RojanMen).
@export var head := ""
@export var hood_up := false
@export var hair := "long"
const HAIR_COLOR := Color(0.55, 0.16, 0.08)
@export var hair_color := HAIR_COLOR
## When set, replaces every surface's material (enemies, silhouettes).
@export var override_material: Material
## Who they are, for a player's own fighter (FittingRoom); null for the face
## that comes with the clothes. Only with field clothes.
var person: PersonLook
## Merges the body, outfit and hair parts into one skinned mesh with one
## surface per material and distance LODs (quality milestone E). Turn off
## only for tools that need the separate parts.
@export var merge := true

var skeleton: Skeleton3D
var anim_player: AnimationPlayer
## True for the detailed hero (humanoid bone names).
var hero := false
var _mesh_list: Array[MeshInstance3D] = []
var _body_root: Node3D

## Distance level of detail (quality milestone E), checked a few times a
## second against the active camera. Beyond shadow_range the character
## stops casting shadows; beyond throttle_range its animation is advanced
## every third frame instead of every frame. Mesh LODs are automatic.
@export var distance_lod := true
var shadow_range := 24.0
var throttle_range := 18.0
var far := false
var shadowed := true
var _lod_t := 0.0
var _cam_d := 100.0
var _faded := 0.0
var own_eyes := false          ## looked out of (FirstPerson): never faded
var _anim_acc := 0.0
var _anim_frame := 0
var _tree: AnimationMixer


func _ready() -> void:
	build()
	shadow_range = Settings.quality_value(18.0, 24.0, 32.0, 45.0)
	throttle_range = Settings.quality_value(14.0, 18.0, 26.0)
	_lod_t = randf() * 0.25


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	_lod_t -= delta
	if _lod_t <= 0.0 and cam:
		_lod_t = 0.25
		_cam_d = cam.global_position.distance_to(global_position)
		if distance_lod:
			apply_distance(_cam_d)
	# Near-camera fade: a camera pushed into someone by a wall would fill
	# the screen with the inside of their head. Checked every frame only
	# when the camera is already close.
	if cam and (_cam_d < 3.5 or _faded > 0.0):
		# distance to the body's centre line, feet to crown
		var cp := cam.global_position
		var y := clampf(cp.y - global_position.y, 0.3, 1.7)
		var d := cp.distance_to(Vector3(global_position.x, global_position.y + y, global_position.z))
		set_near_fade(clampf((NEAR_FADE_START - d) / (NEAR_FADE_START - NEAR_FADE_END), 0.0, 1.0))
	if not distance_lod:
		return
	if far and _tree:
		_anim_acc += delta
		_anim_frame += 1
		if _anim_frame >= 3:
			_tree.advance(_anim_acc)
			_anim_acc = 0.0
			_anim_frame = 0


## Fades the body (0 = solid, 1 = gone) when the camera is inside it.
## The skin and outfit materials are opaque (alpha would cost a sorted
## pass for every character), so past the halfway mark the body is simply
## hidden; below it, it stays solid.
func set_near_fade(f: float) -> void:
	if own_eyes:
		f = 0.0
	if absf(f - _faded) < 0.02 and not (f == 0.0 and _faded != 0.0):
		return
	_faded = f
	if skeleton == null:
		return
	for m in meshes():
		m.visible = f < 0.5
	for m in skeleton.get_children():
		if m is BoneAttachment3D:
			(m as Node3D).visible = f < 0.5


## Sets shadow casting and animation rate for a camera distance.
func apply_distance(d: float) -> void:
	var want_shadow := d < shadow_range
	if want_shadow != shadowed:
		shadowed = want_shadow
		for m in meshes():
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadowed \
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var want_far := d > throttle_range
	if want_far == far:
		return
	if _tree == null:
		for c in _body_root.get_children():
			if c is AnimationTree:
				_tree = c
		if _tree == null:
			_tree = anim_player
	far = want_far
	_anim_acc = 0.0
	_anim_frame = 0
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if far \
			else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE


func build() -> void:
	if _body_root:
		return
	if outfit == "huntress":
		_build_hero()
		return
	_body_root = (load(BODY) as PackedScene).instantiate()
	_body_root.name = "Rig"
	add_child(_body_root)
	skeleton = _body_root.get_node("Armature/Skeleton3D")
	if FieldClothes.is_field(outfit):
		_build_field()
	elif OUTFITS.has(outfit):
		var parts := _attach_parts(OUTFITS[outfit])
		_apply_outfit_variant(parts)
		_trim_body()
	if HAIR.has(hair) and not hood_up:
		for m in _attach_parts(HAIR[hair]):
			_tint_hair(m)
	if merge and skeleton.get_child_count() > 1:
		_merge_parts()
		if FieldClothes.is_field(outfit) and PersonFace.of(skeleton) == null:
			PersonFace.give(self)
	for m in skeleton.get_children():
		if m is MeshInstance3D:
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if override_material:
				(m as MeshInstance3D).material_override = override_material
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	_body_root.add_child(anim_player)
	anim_player.add_animation_library(&"", anim_library())


## Field clothes (Rojan): outfit is the side, outfit_variant the look's
## number. A look already merged is used as it is, without cutting it again.
func _build_field() -> void:
	hair = ""
	hood_up = false
	if person.is_man(outfit, int(outfit_variant)) if person else FieldClothes.man_of(outfit, int(outfit_variant)) != "":
		RojanMen.frame(skeleton)
	if merge and (_merged_cache.has(_look_key()) or _pending.has(_look_key())):
		for c in skeleton.get_children():
			if c is MeshInstance3D:
				skeleton.remove_child(c)
				c.free()
		if _pending.has(_look_key()):
			_settle(_look_key(), true)
		_add_merged(_look_key())
		PersonFace.give(self)
		return
	FieldClothes.wear(skeleton, outfit, int(outfit_variant), head, person)
	_trim_body()


## The detailed hero: one imported model, its own skinned meshes, the
## retargeted library. Not merged (it is already a few surfaces).
func _build_hero() -> void:
	hero = true
	_body_root = (load(HERO) as PackedScene).instantiate()
	_body_root.name = "Rig"
	add_child(_body_root)
	skeleton = _body_root.get_node("%GeneralSkeleton")
	var own := _body_root.get_node_or_null("AnimationPlayer")
	if own:
		_body_root.remove_child(own)
		own.free()             # the model's own showcase take
	for m: MeshInstance3D in _body_root.find_children("*", "MeshInstance3D", true, false):
		var drop := false
		for h: String in HERO_HIDDEN:
			drop = drop or String(m.name).begins_with(h)
		if drop:
			m.get_parent().remove_child(m)
			m.free()
			continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if override_material:
			m.material_override = override_material
	anim_player = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	_body_root.add_child(anim_player)
	anim_player.add_animation_library(&"", anim_library())


## Every drawn mesh of the character (the merged body, or the hero's parts).
func meshes() -> Array[MeshInstance3D]:
	_mesh_list.assign(_mesh_list.filter(func(m: MeshInstance3D) -> bool: return is_instance_valid(m)))   # filter() gives an untyped Array
	if _mesh_list.is_empty() and _body_root:
		for m: MeshInstance3D in _body_root.find_children("*", "MeshInstance3D", true, false):
			if not String(m.name).begins_with("StoneBody"):
				_mesh_list.append(m)
	return _mesh_list


## This character's name for a bone of the animation library's skeleton
## ("hand_r", "spine_03", "ball_l"...): the same name, or the humanoid
## profile's for the hero ("RightHand", "UpperChest", "LeftToes").
func bone(library_name: String) -> String:
	if not hero:
		return library_name
	if _hero_bones.is_empty():
		var bm: BoneMap = load(HERO_BONE_MAP)
		for i in bm.profile.bone_size:
			var pn := bm.profile.get_bone_name(i)
			var ln := String(bm.get_skeleton_bone_name(pn))
			if ln != "":
				_hero_bones[ln] = String(pn)
	return _hero_bones.get(library_name, library_name)


## The clips for this character's skeleton.
func anim_library() -> AnimationLibrary:
	if hero:
		return hero_animation_library()
	return Stance.relaxed(animation_library(), skeleton) if FieldClothes.is_field(outfit) else animation_library()


## The library retargeted to the humanoid profile (the hero's), loaded once.
static func hero_animation_library() -> AnimationLibrary:
	if _hero_anim_cache:
		return _hero_anim_cache
	_hero_anim_cache = _library_from(HERO_ANIM_LIBRARY)
	return _hero_anim_cache


## Replaces the separate part meshes (13 draw calls for a hooded ranger)
## with one mesh that has a surface per material (4 or 5 draw calls), and
## adds LODs so characters far from the camera draw fewer triangles. Every
## part is skinned to the same skeleton by bone name, so the binds are
## merged by name and bind pose. The result is cached per look, so a crowd
## of identical hollows pays the cost once.
func _merge_parts() -> void:
	var parts: Array[MeshInstance3D] = []
	for c in skeleton.get_children():
		if c is MeshInstance3D:
			parts.append(c)
	if parts.size() < 2:
		return
	var key := _look_key()
	if _pending.has(key):
		_settle(key, true)
	if not _merged_cache.has(key):
		_merged_cache[key] = _build_merged(parts)
	for p in parts:
		skeleton.remove_child(p)
		p.free()
	_add_merged(key)


func _add_merged(key: String) -> void:
	var entry: Array = _merged_cache[key]
	var mi := MeshInstance3D.new()
	mi.name = "Merged"
	mi.mesh = entry[0]
	mi.skin = entry[1]
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")


func _look_key() -> String:
	if FieldClothes.is_field(outfit):
		return "%s|%s" % [outfit, outfit_variant] + ("|" + head if head != "" else "") + ("|" + person.code() if person and not person.plain() else "")
	return "%s|%s|%s|%s|%s" % [outfit, outfit_variant, hood_up, hair, hair_color.to_html()]


func _build_merged(parts: Array[MeshInstance3D]) -> Array:
	var src := _merge_source(parts)
	(src[0] as ImporterMesh).generate_lods(60.0, 25.0, [])
	return _merge_finish(src)


## Looks being merged ahead of need: key -> [worker task, ImporterMesh, binds].
static var _pending: Dictionary = {}


## Starts building a look's merged mesh before any character wears it: the
## parts are read here, the slow LOD reduction runs on a worker thread, and
## the first character of that look later finds it ready (see settle_prewarm).
## Used while a neighbouring land streams in, so its villagers appear
## without a stall.
static func prewarm(p_outfit: String, variant: String, p_hair: String, p_hair_color: Color, hood := false, p_head := "", who: PersonLook = null) -> void:
	var m := CharacterModel.new()
	m.head = p_head
	m.outfit = p_outfit
	m.outfit_variant = variant
	m.hair = p_hair
	m.hair_color = p_hair_color
	m.hood_up = hood
	m.person = who
	var key := m._look_key()
	if _merged_cache.has(key) or _pending.has(key):
		m.free()
		return
	m.merge = false
	m.build()
	var parts: Array[MeshInstance3D] = []
	for c in m.skeleton.get_children():
		if c is MeshInstance3D:
			parts.append(c)
	if parts.size() >= 2:
		var src := m._merge_source(parts)
		var im: ImporterMesh = src[0]
		var tid := WorkerThreadPool.add_task(im.generate_lods.bind(60.0, 25.0, []), false, "look lods")
		_pending[key] = [tid, im, src[1]]
	m.free()


## True once every look started by prewarm has finished on its worker; the
## finished ones are stored for use. Never blocks.
static func settle_prewarm() -> bool:
	for key: String in _pending.keys():
		_settle(key, false)
	return _pending.is_empty()


static func _settle(key: String, wait: bool) -> void:
	var e: Array = _pending[key]
	if not wait and not WorkerThreadPool.is_task_completed(e[0]):
		return
	WorkerThreadPool.wait_for_task_completion(e[0])
	_pending.erase(key)
	_merged_cache[key] = _merge_finish([e[1], e[2]])


## The merged surfaces (no LODs yet) and binds of a set of skinned parts.
func _merge_source(parts: Array[MeshInstance3D]) -> Array:
	var binds: Array = []
	var bind_index := {}
	var groups := {}
	var order: Array = []
	for p in parts:
		if not p.visible or p.skin == null:
			continue
		var sk := p.skin
		var remap := PackedInt32Array()
		for b in sk.get_bind_count():
			var bname := String(sk.get_bind_name(b))
			if bname.is_empty():
				bname = skeleton.get_bone_name(sk.get_bind_bone(b))
			var pose := sk.get_bind_pose(b)
			# the head has binds of its own, so it can stand aside (PersonFace)
			var k := bname + str(pose) + ("head" if p.name == &"Man" else "")
			if not bind_index.has(k):
				bind_index[k] = binds.size()
				binds.append([bname, pose, p.name == &"Man"])
			remap.append(bind_index[k])
		for s in p.mesh.get_surface_count():
			var mat := p.get_active_material(s)
			if not groups.has(mat):
				groups[mat] = []
				order.append(mat)
			(groups[mat] as Array).append([p.mesh.surface_get_arrays(s), remap])
	var im := ImporterMesh.new()
	for mat: Material in order:
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, _concat(groups[mat]), [], {}, mat)
	return [im, binds]


static func _merge_finish(src: Array) -> Array:
	var im: ImporterMesh = src[0]
	var binds: Array = src[1]
	var lods := PackedInt32Array()
	for i in im.get_surface_count():
		lods.append(im.get_surface_lod_count(i))
	var skin := Skin.new()
	for b in binds:
		skin.add_named_bind(b[0], b[1])
	# the same person with their own head shrunk to nothing inside the neck
	var aside := Skin.new()
	for b in binds:
		aside.add_named_bind(b[0], Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3.ZERO) if b[2] else b[1])
	return [im.get_mesh(), skin, lods, aside]


## Puts the moving head `who` in the place of the merged one, or takes it away
## again (PersonFace). Returns the head's mesh, null when away.
func own_head(who: String, on: bool) -> MeshInstance3D:
	var body := skeleton.get_node_or_null("Merged") as MeshInstance3D
	var man := skeleton.get_node_or_null("Man") as MeshInstance3D
	if body == null or on == (man != null):
		return man
	var entry: Array = _merged_cache[_look_key()]
	body.skin = entry[3] if on else entry[1]
	_mesh_list.clear()
	if not on:
		skeleton.remove_child(man)
		man.queue_free()
		return null
	man = FaceKit.add_head(skeleton, person) if person and person.face > 0 else RojanMen.add_head(skeleton, who)
	man.cast_shadow = body.cast_shadow
	man.material_override = body.material_override
	man.visible = body.visible
	man.layers = body.layers
	return man


## LOD levels per surface of this character's merged mesh (tests, report).
func merged_lod_counts() -> PackedInt32Array:
	for k: String in _merged_cache:
		var e: Array = _merged_cache[k]
		for m in skeleton.get_children():
			if m is MeshInstance3D and (m as MeshInstance3D).mesh == e[0]:
				return e[2]
	return PackedInt32Array()


## Concatenates part surfaces that share a material. Channels some parts
## lack are filled with neutral values; per-part extras (UV2, custom) are
## dropped unless every part has them.
static func _concat(list: Array) -> Array:
	var has_color := false
	var has_uv2 := true
	for item in list:
		var a: Array = item[0]
		has_color = has_color or a[Mesh.ARRAY_COLOR] != null
		has_uv2 = has_uv2 and a[Mesh.ARRAY_TEX_UV2] != null
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()
	for item in list:
		var a: Array = item[0]
		var remap: PackedInt32Array = item[1]
		var base := verts.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n := v.size()
		verts.append_array(v)
		normals.append_array(a[Mesh.ARRAY_NORMAL])
		if a[Mesh.ARRAY_TANGENT] != null:
			tangents.append_array(a[Mesh.ARRAY_TANGENT])
		else:
			var t := PackedFloat32Array([1.0, 0.0, 0.0, 1.0])
			for i in n:
				tangents.append_array(t)
		if has_color:
			if a[Mesh.ARRAY_COLOR] != null:
				colors.append_array(a[Mesh.ARRAY_COLOR])
			else:
				var c := PackedColorArray()
				c.resize(n)
				c.fill(Color.WHITE)
				colors.append_array(c)
		if a[Mesh.ARRAY_TEX_UV] != null:
			uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		else:
			var z := PackedVector2Array()
			z.resize(n)
			uvs.append_array(z)
		if has_uv2:
			uv2s.append_array(a[Mesh.ARRAY_TEX_UV2])
		var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var nb := b.size()
		var off := bones.size()
		bones.resize(off + nb)
		for i in nb:
			bones[off + i] = remap[b[i]]
		weights.append_array(a[Mesh.ARRAY_WEIGHTS])
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var ni := idx.size()
		var io := indices.size()
		indices.resize(io + ni)
		for i in ni:
			indices[io + i] = idx[i] + base
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TANGENT] = tangents
	if has_color:
		out[Mesh.ARRAY_COLOR] = colors
	out[Mesh.ARRAY_TEX_UV] = uvs
	if has_uv2:
		out[Mesh.ARRAY_TEX_UV2] = uv2s
	out[Mesh.ARRAY_BONES] = bones
	out[Mesh.ARRAY_WEIGHTS] = weights
	out[Mesh.ARRAY_INDEX] = indices
	return out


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
	_anim_cache = Footing.raise(_library_from(ANIM_LIBRARY))
	return _anim_cache


static func _library_from(path: String) -> AnimationLibrary:
	var scene := (load(path) as PackedScene).instantiate()
	var ap := scene.get_node("AnimationPlayer") as AnimationPlayer
	var lib := AnimationLibrary.new()
	for n in ap.get_animation_list():
		var a := ap.get_animation(n).duplicate() as Animation
		if n in LOOPING:
			a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(n, a)
	scene.free()
	return lib


func bone_global_position(library_bone: String) -> Vector3:
	var i := skeleton.find_bone(bone(library_bone))
	if i < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin
