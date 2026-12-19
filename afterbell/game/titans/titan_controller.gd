class_name TitanController
extends Node
## The player's Titan form (Stage 4: the Stone Titan).
##
## Hold the Titan button 0.4 s with a full energy bar to rise. The rise
## takes 1.2 s: enemies slow to 0.3, a shockwave throws them back, the
## body grows to the form's scale under procedural stone armour (the
## placeholder Titan rig: the player's skeleton, see 05_TITANS.md) and the
## collision capsule and camera grow with it. While a Titan:
##   attack   heavy punch chain (3)
##   power    earthquake stomp (area, stun; costs 2 s of duration)
##   power 2  boulder throw (costs 1.5 s)
##   titan    revert on demand
## Hits drain Stability, a separate pool; health is untouched. The form
## ends when time or Stability runs out, or on demand, and never in the
## air. Breaking Stability reverts with 25% health. Then 90 s cooldown.
## Titan moves break `destructible_titan` walls; nothing else breaks.

signal transformed(form: String)
signal reverted(reason: String)       # "time" | "broken" | "manual"
signal changed

enum State { HUMAN, RISING, TITAN, REVERTING }

var player: Player
var state := State.HUMAN
var form_id := "stone"
var form: Dictionary
var time_left := 0.0
var stability := 0.0
var max_stability := 0.0
var cooldown_left := 0.0
var restricted := ""                  # set by the scene (e.g. "Not in the village")
var _hold := -1.0                     # seconds the button has been held, -1 = not held
var _t := 0.0                         # time in the current state
var _scale := 1.0
var _chain := 0
var _move := ""                       # current move id
var _move_t := 0.0
var _move_hit := false
var _move_cd := {}                    # move id -> cooldown left
var _pending_revert := ""
var _armor: Array[Node3D] = []
var _overlay: StandardMaterial3D
var _foot_up := {"foot_l": false, "foot_r": false}
var _step_gap := 0.0
## Footfalls landed while a Titan (tests and the HUD shake budget).
var footfalls := 0
## Rocks on the current stone body (0 when human).
var rock_pieces := 0
var _shape: CapsuleShape3D
var _shape_node: CollisionShape3D


func setup(p: Player, shape_node: CollisionShape3D) -> void:
	player = p
	_shape_node = shape_node
	_shape = shape_node.shape as CapsuleShape3D
	form = TitanDB.form(form_id)


# --------------------------------------------------------------------------
# queries

func is_giant() -> bool:
	return state != State.HUMAN


func is_titan() -> bool:
	return state == State.TITAN


func scale_factor() -> float:
	return _scale


## Camera distance multiplier (CameraRig reads this).
func camera_scale() -> float:
	if state == State.HUMAN:
		return 1.0
	var k := (_scale - 1.0) / maxf(0.01, float(form.scale) - 1.0)
	return lerpf(1.0, float(form.camera), clampf(k, 0.0, 1.0))


func activation_error() -> String:
	return TitanDB.activation_error(form_id, Campaign.titans, player.stats.energy, player.stats.max_energy,
		cooldown_left, restricted, is_giant(), player.is_on_floor())


func hold_fraction() -> float:
	return clampf(_hold / TitanDB.HOLD_TIME, 0.0, 1.0) if _hold >= 0.0 else 0.0


# --------------------------------------------------------------------------
# input

func press() -> void:
	if state == State.TITAN:
		request_revert("manual")
		return
	if state == State.HUMAN:
		_hold = 0.0


func release() -> void:
	_hold = -1.0


func attack() -> void:
	if state != State.TITAN:
		return
	if _move == "punch" and _move_t < float(form.moves.punch.interval) * 0.6:
		return
	if _move != "" and _move != "punch":
		return
	_chain = (_chain + 1) % int(form.moves.punch.chain) if _move == "punch" else 0
	_start_move("punch")


func stomp() -> void:
	_try_special("stomp")


func boulder() -> void:
	_try_special("boulder")


func _try_special(id: String) -> void:
	if state != State.TITAN or _move != "":
		return
	if float(_move_cd.get(id, 0.0)) > 0.0:
		Events.ability_failed.emit(StringName(id), "cooldown")
		return
	var m: Dictionary = form.moves[id]
	_move_cd[id] = float(m.cooldown)
	time_left = maxf(0.5, time_left - float(m.time_cost))
	_start_move(id)


func _start_move(id: String) -> void:
	_move = id
	_move_t = 0.0
	_move_hit = false
	match id:
		"punch":
			var anims := [&"Punch_Jab", &"Punch_Cross", &"Punch_Jab"]
			player.animator.play_action(anims[_chain % anims.size()], 0.75)
			Sfx.play_at(&"whoosh_%d" % (_chain % 2), player.global_position + Vector3.UP * 4.0, 0.0, 0.55)
		"stomp":
			player.animator.play_action(&"Jump_Land", 0.55)
		"boulder":
			player.animator.play_action(&"Spell_Simple_Shoot", 0.6)
	player.lock_movement(_move_duration(id))


func _move_duration(id: String) -> float:
	match id:
		"punch":
			return float(form.moves.punch.interval)
		"stomp":
			return 0.95
		"boulder":
			return 0.8
	return 0.5


# --------------------------------------------------------------------------
# rise and revert

func activate() -> bool:
	if activation_error() != "":
		return false
	form = TitanDB.form(form_id)
	player.stats.energy = 0.0
	player.stats.changed.emit()
	state = State.RISING
	_t = 0.0
	_hold = -1.0
	max_stability = float(form.stability) * (1.0 + Campaign.stat("titan_stability"))
	stability = max_stability
	time_left = float(form.duration) * (1.0 + Campaign.stat("titan_duration")) + TitanDB.RISE_TIME
	_move_cd = {}
	_move = ""
	player.combat.cancel_attack()
	player.combat.set_guard(false)
	player.combat.set_lock(null)
	player.sword.visible = false
	_build_armor()
	Enemy.time_scale = TitanDB.ENEMY_SLOW
	Sfx.play_at(&"rumble", player.global_position, 2.0, 0.6)
	Sfx.play_at(&"portal_open", player.global_position + Vector3.UP, -2.0, 0.5)
	Events.camera_shake_requested.emit(0.5)
	var col := Color(form.glow)
	VFX.shockwave(player.get_parent(), player.global_position, col, 8.0, 0.8)
	Reactions.blast(player.global_position, 9.0, 7.0, 1.2)
	VFX.burst(player.get_parent(), player.global_position + Vector3.UP, col, 80, 8.0, 1.0)
	# The rise throws nearby enemies back.
	for c: Dictionary in PlayerCombat.candidates_for(player.get_tree(), player.team):
		var to: Vector3 = (c.pos as Vector3) - player.global_position
		to.y = 0.0
		if to.length() < 7.0 and c.id is Enemy:
			var h := Hit.make(10.0, Hit.Kind.PULSE, player, to.normalized() * 12.0, 0.8)
			h.point = c.pos
			(c.id as Node).call(&"take_hit", h)
	transformed.emit(form_id)
	changed.emit()
	return true


func request_revert(reason: String) -> void:
	if state != State.TITAN:
		return
	_pending_revert = reason


func _begin_revert(reason: String) -> void:
	state = State.REVERTING
	_t = 0.0
	_move = ""
	player.animator.stop_action()
	if reason == "broken":
		player.stats.health = minf(player.stats.health, player.stats.max_health * TitanDB.BROKEN_HEALTH)
		player.stats.changed.emit()
	Sfx.play_at(&"shard", player.global_position + Vector3.UP * 3.0, 0.0, 0.5)
	VFX.burst(player.get_parent(), player.global_position + Vector3.UP * 3.0, Color(form.color), 60, 6.0, 0.8)
	cooldown_left = float(form.cooldown) * (1.0 - clampf(Campaign.stat("titan_cooldown"), 0.0, 0.5))
	reverted.emit(reason)
	changed.emit()


func _finish_revert() -> void:
	state = State.HUMAN
	_set_scale(1.0)
	_clear_armor()
	player.sword.visible = true
	Enemy.time_scale = 1.0
	player.last_safe_position = player.global_position
	changed.emit()


func _set_scale(s: float) -> void:
	_scale = s
	player.model.scale = Vector3.ONE * s
	_shape.radius = 0.3 * s
	_shape.height = 1.72 * s
	_shape_node.position.y = 0.86 * s
	player.floor_snap_length = 0.35 * s


# --------------------------------------------------------------------------
# frame

func _physics_process(delta: float) -> void:
	if player == null:
		return
	cooldown_left = maxf(0.0, cooldown_left - delta)
	for k: String in _move_cd:
		_move_cd[k] = maxf(0.0, float(_move_cd[k]) - delta)
	if Cheats.no_cooldown:
		cooldown_left = 0.0
		for k: String in _move_cd:
			_move_cd[k] = 0.0
	match state:
		State.HUMAN:
			if _hold >= 0.0:
				_hold += delta
				if _hold >= TitanDB.HOLD_TIME:
					_hold = -1.0
					if not activate():
						Events.ability_failed.emit(&"titan", activation_error())
		State.RISING:
			_t += delta
			var k := clampf(_t / TitanDB.RISE_TIME, 0.0, 1.0)
			_set_scale(lerpf(1.0, float(form.scale), smoothstep(0.0, 1.0, k)))
			if _t >= TitanDB.RISE_TIME:
				state = State.TITAN
				Enemy.time_scale = 1.0
				Sfx.play_at(&"slam", player.global_position, 4.0, 0.5)
				Events.camera_shake_requested.emit(0.6)
				changed.emit()
		State.TITAN:
			time_left -= delta
			if Cheats.titan_forever:
				time_left = maxf(time_left, float(form.duration))
			if stability <= 0.0:
				_pending_revert = "broken"
			elif time_left <= 0.0 and _pending_revert == "":
				_pending_revert = "time"
			_update_move(delta)
			_footfalls(delta)
			# never revert in the air
			if _pending_revert != "" and player.is_on_floor() and _move == "":
				var r := _pending_revert
				_pending_revert = ""
				_begin_revert(r)
		State.REVERTING:
			_t += delta
			var k := clampf(_t / TitanDB.REVERT_TIME, 0.0, 1.0)
			_set_scale(lerpf(float(form.scale), 1.0, smoothstep(0.0, 1.0, k)))
			if _t >= TitanDB.REVERT_TIME:
				_finish_revert()


func _update_move(delta: float) -> void:
	if _move == "":
		return
	_move_t += delta
	var m: Dictionary = form.moves[_move]
	if not _move_hit and _move_t >= float(m.hit_t):
		_move_hit = true
		match _move:
			"punch":
				_do_punch(m)
			"stomp":
				_do_stomp(m)
			"boulder":
				_do_boulder(m)
	if _move_t >= _move_duration(_move):
		_move = ""


## Damage scaling shared by the moves: power-damage bonuses apply.
func _damage(base: float) -> float:
	return base * (1.0 + Campaign.stat("power_damage")) * (1.0 + Campaign.stat("titan_damage"))


func _do_punch(m: Dictionary) -> void:
	var origin := player.global_position
	var fwd := player.facing
	var reach := float(m.reach) * _scale / float(form.scale) + 0.6 * _scale
	var landed := false
	for c: Dictionary in PlayerCombat.candidates_for(player.get_tree(), player.team):
		var to: Vector3 = (c.pos as Vector3) - origin
		to.y = 0.0
		var d := to.length() - float(c.radius)
		if d > reach:
			continue
		if to.length() > 0.2 and rad_to_deg(fwd.angle_to(to.normalized())) > float(m.arc) * 0.5:
			continue
		var h := Hit.make(_damage(float(m.damage)) * (1.4 if _chain == 2 else 1.0), Hit.Kind.HEAVY, player,
			to.normalized() * float(m.knockback), float(m.stagger))
		h.point = (c.pos as Vector3) + Vector3.UP * 1.0
		if (c.id as Node).call(&"take_hit", h):
			landed = true
			player.combat.landed_hit.emit(c.id, h)
	for w: Node in player.get_tree().get_nodes_in_group(TitanWall.GROUP):
		var tw := w as TitanWall
		var to := tw.center() - origin
		to.y = 0.0
		if to.length() - tw.reach_radius() <= reach and rad_to_deg(fwd.angle_to(to.normalized())) < 75.0:
			tw.smash(origin)
			landed = true
	var at := origin + fwd * reach * 0.8 + Vector3.UP * 2.0
	if landed:
		Sfx.play_at(&"hit_heavy", at, 2.0, 0.6)
		Events.camera_shake_requested.emit(0.35)
	VFX.burst(player.get_parent(), at, Color(form.color), 18, 4.0, 0.4)


func _do_stomp(m: Dictionary) -> void:
	var origin := player.global_position
	var r := float(m.radius)
	for c: Dictionary in PlayerCombat.candidates_for(player.get_tree(), player.team):
		var to: Vector3 = (c.pos as Vector3) - origin
		to.y = 0.0
		if to.length() - float(c.radius) > r:
			continue
		var fall := 1.0 - clampf(to.length() / r, 0.0, 1.0) * 0.5
		var h := Hit.make(_damage(float(m.damage)) * fall, Hit.Kind.HEAVY, player,
			(to.normalized() if to.length() > 0.1 else player.facing) * float(m.knockback), 1.0)
		h.status = {"stun": float(m.stun)}
		h.point = (c.pos as Vector3) + Vector3.UP
		if (c.id as Node).call(&"take_hit", h):
			player.combat.landed_hit.emit(c.id, h)
	for w: Node in player.get_tree().get_nodes_in_group(TitanWall.GROUP):
		var tw := w as TitanWall
		var to := tw.center() - origin
		to.y = 0.0
		if to.length() - tw.reach_radius() <= r:
			tw.smash(origin)
	var col := Color(form.glow)
	VFX.shockwave(player.get_parent(), origin + Vector3.UP * 0.1, col, r, 0.6)
	Reactions.blast(origin, r + 1.5, 10.0)
	VFX.burst(player.get_parent(), origin + Vector3.UP * 0.5, Color(form.color), 70, 9.0, 0.8)
	Sfx.play_at(&"slam", origin, 4.0, 0.45)
	Sfx.play_at(&"rumble", origin, 2.0, 0.7)
	Events.camera_shake_requested.emit(0.8)
	Events.haptic_requested.emit("heavy")


func _do_boulder(m: Dictionary) -> void:
	var from := player.global_position + Vector3.UP * 1.6 * _scale + player.facing * 1.2 * _scale
	var aim := player.facing
	var lock := player.combat.lock_target
	if lock and is_instance_valid(lock):
		aim = ((lock.global_position + Vector3.UP) - from).normalized()
	var b := TitanBoulder.create(self, aim * float(m.speed), _damage(float(m.damage)), float(m.radius), float(m.range))
	player.get_parent().add_child(b)
	b.global_position = from
	Sfx.play_at(&"whoosh_1", from, 2.0, 0.45)


# --------------------------------------------------------------------------
# damage

## Called by the player's take_hit while giant.
func absorb(hit: Hit) -> bool:
	if state == State.REVERTING:
		return false
	var dmg := 0.0 if Cheats.god else TitanDB.stability_damage(form_id, hit.amount)
	stability = maxf(0.0, stability - dmg)
	Sfx.play_at(&"hit_heavy", player.global_position + Vector3.UP * 3.0, -2.0, 0.5)
	Events.damage_number.emit(player.global_position + Vector3.UP * 5.0, dmg, false, Color(0.85, 0.75, 0.6))
	changed.emit()
	return true


# --------------------------------------------------------------------------
# Stone body: rocks from the nature kit on the player's bones, a rock skin
# over the body between them, and molten seams. Each entry: bone ->
# list of [rock mesh 0..2, size, offset, rotation in degrees].

const ROCKS := [
	"res://assets/nature/Rock_Medium_1.gltf",
	"res://assets/nature/Rock_Medium_2.gltf",
	"res://assets/nature/Rock_Medium_3.gltf",
]
const BODY_ROCKS := {
	"spine_03": [[0, Vector3(0.46, 0.34, 0.26), Vector3(0, 0.08, 0.07), Vector3(0, 0, 0)],
		[1, Vector3(0.56, 0.44, 0.34), Vector3(0, 0.16, -0.12), Vector3(-12, 30, 0)],
		[2, Vector3(0.3, 0.26, 0.3), Vector3(0.24, 0.26, -0.02), Vector3(0, 60, 15)],
		[2, Vector3(0.3, 0.26, 0.3), Vector3(-0.24, 0.26, -0.02), Vector3(0, -40, -15)]],
	"spine_01": [[1, Vector3(0.4, 0.26, 0.28), Vector3(0, 0.06, 0.01), Vector3(0, 90, 0)]],
	"pelvis": [[0, Vector3(0.44, 0.24, 0.32), Vector3(0, 0, 0), Vector3(0, 20, 0)]],
	"Head": [[2, Vector3(0.28, 0.24, 0.3), Vector3(0, 0.14, 0.0), Vector3(0, 15, 0)],
		[0, Vector3(0.3, 0.08, 0.12), Vector3(0, 0.12, 0.12), Vector3(0, 0, 0)]],
	"upperarm_l": [[1, Vector3(0.2, 0.3, 0.2), Vector3(0, 0.13, 0), Vector3(0, 30, 0)]],
	"upperarm_r": [[1, Vector3(0.2, 0.3, 0.2), Vector3(0, 0.13, 0), Vector3(0, -30, 0)]],
	"lowerarm_l": [[2, Vector3(0.19, 0.27, 0.19), Vector3(0, 0.13, 0), Vector3(0, 70, 0)]],
	"lowerarm_r": [[2, Vector3(0.19, 0.27, 0.19), Vector3(0, 0.13, 0), Vector3(0, -70, 0)]],
	"hand_l": [[0, Vector3(0.2, 0.18, 0.2), Vector3(0, 0.07, 0), Vector3(0, 0, 20)]],
	"hand_r": [[0, Vector3(0.2, 0.18, 0.2), Vector3(0, 0.07, 0), Vector3(0, 0, -20)]],
	"thigh_l": [[1, Vector3(0.22, 0.36, 0.22), Vector3(0, 0.18, 0), Vector3(0, 40, 0)]],
	"thigh_r": [[1, Vector3(0.22, 0.36, 0.22), Vector3(0, 0.18, 0), Vector3(0, -40, 0)]],
	"calf_l": [[2, Vector3(0.18, 0.34, 0.18), Vector3(0, 0.17, 0), Vector3(0, 10, 0)]],
	"calf_r": [[2, Vector3(0.18, 0.34, 0.18), Vector3(0, 0.17, 0), Vector3(0, -10, 0)]],
	"foot_l": [[0, Vector3(0.17, 0.12, 0.26), Vector3(0, 0.02, 0.06), Vector3(0, 0, 0)]],
	"foot_r": [[0, Vector3(0.17, 0.12, 0.26), Vector3(0, 0.02, 0.06), Vector3(0, 0, 0)]],
}
## Molten seams: bone -> [size, offset].
const SEAMS := {
	"spine_03": [Vector3(0.022, 0.16, 0.02), Vector3(0.05, 0.1, 0.205)],
	"Head": [Vector3(0.16, 0.025, 0.02), Vector3(0, 0.1, 0.165)],
	"spine_01": [Vector3(0.16, 0.018, 0.02), Vector3(0, 0.06, 0.155)],
}

static var _rock_meshes: Array[Mesh] = []


## The nature kit's rock meshes, loaded once.
static func rock_meshes() -> Array[Mesh]:
	if _rock_meshes.is_empty():
		for path: String in ROCKS:
			var scene := (load(path) as PackedScene).instantiate()
			for n in scene.find_children("*", "MeshInstance3D", true, false):
				_rock_meshes.append((n as MeshInstance3D).mesh)
				break
			scene.free()
	return _rock_meshes


## Rock-textured stone tinted for the form (shared by the rocks and the skin).
func _stone_material(tint: Color, uv: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/materials/rock/rock_color.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load("res://assets/materials/rock/rock_normalgl.jpg")
	m.normal_scale = 1.4
	m.roughness_texture = load("res://assets/materials/rock/rock_roughness.jpg")
	m.ao_enabled = true
	m.ao_texture = load("res://assets/materials/rock/rock_ambientocclusion.jpg")
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * uv
	return m


func _build_armor() -> void:
	_clear_armor()
	var sk := player.model.skeleton
	var stone := _stone_material(Color(form.color).lightened(0.45), 2.2)
	var glow := DimensionBuilder._glow(Color(form.glow), 3.0)
	var mi := MeshInstance3D.new()
	mi.name = "StoneBody"
	var built := build_body_mesh(sk, stone, glow, player.model)
	mi.mesh = built[0]
	mi.skin = built[1]
	rock_pieces = int(built[2])
	sk.add_child(mi)
	mi.skeleton = mi.get_path_to(sk)
	_armor.append(mi)
	# Stone skin over the body between the rocks: the same rock texture,
	# drawn as an overlay so the cloth and skin read as stone.
	_overlay = _stone_material(Color(form.color).lightened(0.2), 4.0)
	for c in player.model.meshes():
		c.material_overlay = _overlay


## All the body's rocks and seams baked into one skinned mesh: every
## vertex is weighted fully to its bone, so the rocks ride the skeleton
## like attachments but draw in two calls (stone and glow) instead of one
## per rock. Returns [ArrayMesh, Skin, rock count].
static func build_body_mesh(sk: Skeleton3D, stone: Material, glow: Material, model: CharacterModel = null) -> Array:
	var skin := Skin.new()
	var rock_st := SurfaceTool.new()
	rock_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow_st := SurfaceTool.new()
	glow_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meshes := rock_meshes()
	var count := 0
	for bone: String in BODY_ROCKS:
		var own := model.bone(bone) if model else bone   # the hero's humanoid names
		var b := sk.find_bone(own)
		if b < 0:
			continue
		var rest := sk.get_bone_global_rest(b)
		var bind := skin.get_bind_count()
		skin.add_named_bind(own, rest.affine_inverse())
		for spec: Array in BODY_ROCKS[bone]:
			var mesh: Mesh = meshes[int(spec[0]) % meshes.size()]
			var aabb := mesh.get_aabb()
			var size: Vector3 = (spec[1] as Vector3) * 1.2
			var k := Vector3(size.x / maxf(aabb.size.x, 0.001), size.y / maxf(aabb.size.y, 0.001), size.z / maxf(aabb.size.z, 0.001))
			var r: Vector3 = spec[3]
			var local := Transform3D(Basis.from_euler(Vector3(deg_to_rad(r.x), deg_to_rad(r.y), deg_to_rad(r.z))), spec[2]) \
					* Transform3D(Basis.from_scale(k), -(aabb.get_center() * k))
			_append(rock_st, mesh, rest * local, bind)
			count += 1
		if SEAMS.has(bone):
			var bm := BoxMesh.new()
			bm.size = SEAMS[bone][0]
			_append(glow_st, bm, rest * Transform3D(Basis(), SEAMS[bone][1]), bind)
	rock_st.generate_tangents()
	var out := rock_st.commit()
	out.surface_set_material(0, stone)
	glow_st.commit(out)
	out.surface_set_material(1, glow)
	return [out, skin, count]


## Appends surface 0 of `mesh`, moved by `xf` (skeleton space), weighted
## fully to skin bind `bind`.
static func _append(st: SurfaceTool, mesh: Mesh, xf: Transform3D, bind: int) -> void:
	var a := mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uvs = a[Mesh.ARRAY_TEX_UV]
	var idx = a[Mesh.ARRAY_INDEX]
	var nb := xf.basis.inverse().transposed()
	var bones := PackedInt32Array([bind, 0, 0, 0])
	var weights := PackedFloat32Array([1.0, 0.0, 0.0, 0.0])
	var order: PackedInt32Array = idx if idx != null and (idx as PackedInt32Array).size() > 0 else PackedInt32Array(range(verts.size()))
	for i in order:
		st.set_normal((nb * norms[i]).normalized())
		if uvs != null and (uvs as PackedVector2Array).size() > i:
			st.set_uv((uvs as PackedVector2Array)[i])
		st.set_bones(bones)
		st.set_weights(weights)
		st.add_vertex(xf * verts[i])


# --------------------------------------------------------------------------
# heavy gait

const FOOT_LIFT := 0.22      # a foot this far above the ground (x scale) is up
const FOOT_DOWN := 0.1       # and this close has landed
const STEP_MIN_GAP := 0.22   # seconds between two footfalls


## Watches both feet; when a lifted foot comes down while walking, the
## ground answers: a short camera shake, a ring of dust and a thud.
func _footfalls(delta: float) -> void:
	_step_gap = maxf(0.0, _step_gap - delta)
	var sk := player.model.skeleton
	if sk == null or not player.is_on_floor():
		return
	var moving := Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	for foot: String in _foot_up:
		var b := sk.find_bone(player.model.bone(foot))
		if b < 0:
			continue
		var pos := sk.global_transform * sk.get_bone_global_pose(b).origin
		var h := (pos.y - player.global_position.y) / maxf(_scale, 0.01)
		if h > FOOT_LIFT:
			_foot_up[foot] = true
		elif h < FOOT_DOWN and _foot_up[foot]:
			_foot_up[foot] = false
			if moving and _step_gap <= 0.0:
				_step_gap = STEP_MIN_GAP
				footfall(Vector3(pos.x, player.global_position.y, pos.z))


## One heavy step at `pos`.
func footfall(pos: Vector3) -> void:
	footfalls += 1
	Events.camera_shake_requested.emit(0.22)
	Sfx.play_at(StringName("step_%d" % (footfalls % 4)), pos, 4.0, 0.45)
	Sfx.play_at(&"slam", pos, -10.0, 0.7)
	VFX.dust(player.get_parent(), pos, 0.6 * _scale)
	Reactions.footfall(pos, clampf(_scale / 3.0, 0.5, 1.5))


func _clear_armor() -> void:
	rock_pieces = 0
	for a in _armor:
		if is_instance_valid(a):
			a.queue_free()
	_armor.clear()
	if player and player.model and player.model.skeleton:
		for c in player.model.meshes():
			c.material_overlay = null


## Enemy.time_scale is static: never leave the world slowed when the scene
## goes away mid-rise.
func _exit_tree() -> void:
	if state == State.RISING:
		Enemy.time_scale = 1.0
