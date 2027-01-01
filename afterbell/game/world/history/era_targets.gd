class_name EraTargets
extends Node3D
## Tins on a wall to learn to shoot at: a step of a chapter ("shoot") in which
## the player has a rifle in their hands and nobody is in front of it. A tin
## is down when a round, and nothing else, has thrown it off its place.

signal struck(id: String)

const TIN := 1.7               ## larger than a tin is: it is seen over 16 metres, on a phone

var scene: EraScene
var beat := {}
var up := {}                   ## id -> RigidBody3D still standing
var _from := {}


func setup(p_scene: EraScene, p_beat: Dictionary, down: Array) -> EraTargets:
	scene = p_scene
	beat = p_beat
	name = "Targets"
	for m: Dictionary in beat.marks:
		if not down.has(m.id):
			up[m.id] = null
	return self


func _ready() -> void:
	var p := scene.player
	RojanSoldier.terrain = null
	scene.arms.take(str(beat.get("with", "carbine")), int(beat.get("rounds", 0)))
	scene.hud.set_rifle(true, p.firearm.has_scope())
	scene.hud.weapon_card.set_gun(p.firearm.gun.id)
	var marks := RojanAim.new().setup(p, scene.rig.camera)
	marks.no_score = true
	add_child(marks)
	for m: Dictionary in beat.marks:
		if up.has(m.id):
			up[m.id] = _tin(scene.place.spot(m.at) + Vector3.UP * float(m.get("up", 0.0)))


func _tin(at: Vector3) -> RigidBody3D:
	# on what stands there, not on what the land says
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.0, at + Vector3.DOWN * 1.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		at = hit.position
	var b := RigidBody3D.new()
	b.mass = 0.4
	b.collision_layer = 1
	b.collision_mask = 1
	b.sleeping = true
	var cs := CollisionShape3D.new()
	var s := CylinderShape3D.new()
	s.radius = 0.042 * TIN * 1.35
	s.height = 0.115 * TIN
	cs.shape = s
	cs.position.y = s.height * 0.5
	b.add_child(cs)
	var t := EraThings.make("tin", 70.0)
	t.scale = Vector3.ONE * TIN
	b.add_child(t)
	b.position = at + Vector3.UP * 0.01
	add_child(b)
	return b


func _physics_process(_delta: float) -> void:
	for id: String in up.keys():
		var b: RigidBody3D = up[id]
		if not _from.has(id):
			_from[id] = b.global_position
			continue
		if b.linear_velocity.length() > 2.0 or b.global_position.distance_to(_from[id]) > 0.25:
			up.erase(id)
			Sfx.play_at(&"impact_metal", b.global_position, -2.0, randf_range(1.3, 1.6))
			struck.emit(id)
	var f := scene.player.firearm
	if f.gun and f.gun.ammo == 0 and f.pouch is Cartridges and (f.pouch as Cartridges).left == 0 and not up.is_empty():
		(f.pouch as Cartridges).left = 10
		scene.hud.toast("Ten more. Breathe out, and then press", 3.0)


func end() -> void:
	scene.arms.put_down()
	scene.hud.set_rifle(false)
	queue_free()
