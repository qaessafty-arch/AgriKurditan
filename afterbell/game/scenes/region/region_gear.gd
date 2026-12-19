class_name RegionGear
extends Node3D
## Gear a land hands out, from its data's "gear" entry:
##   car: true      a Car parked beside a path near the settlement
##   sidearm: true  a crate beside it holding the sidearm, until taken
## The Kingdom of Ash, the first land, has both, so they can be tried from
## the start (Phase 4 and 6 systems, placed on the owner's request).
##
## The car is not saved: it waits at its spot each time the land loads.
## The sidearm, once taken, is owned for good (Equipment, world flags).

const SEARCH_FROM := 6.0      # metres beyond the settlement's edge
const SEARCH_TO := 34.0
const LANE := 20.0            # open ground ahead of the parked car
const LANE_STEP := 0.45       # the most the ground may rise or fall per 2 m of it
const CRATE_OFFSET := Vector3(0, 0, 3.4)   # behind the car (its +Z)

var region: Region
var car: Car
var crate: Interactable
var spot := Vector3.INF


func setup(r: Region) -> RegionGear:
	region = r
	name = "Gear"
	return self


func place() -> void:
	var g: Dictionary = region.data.get("gear", {})
	if g.is_empty():
		return
	# after the props, the gate, the rest spot and the portals are in the
	# physics space, so the car is not parked on any of them
	for i in 4:
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var found := _find_spot()
	if found.is_empty():
		push_warning("RegionGear: no clear spot for the car in %s" % region.region_id)
		return
	spot = found.at
	var yaw: float = found.yaw
	if g.get("car", false):
		car = Car.make()
		add_child(car)
		car.global_transform = Transform3D(Basis(Vector3.UP, yaw), spot + Vector3.UP * 0.6)
		car.tree_exiting.connect(_on_car_leaving)
	if g.get("sidearm", false) and not Equipment.owns(Campaign.world.flags, "sidearm"):
		_place_crate(spot + Basis(Vector3.UP, yaw) * CRATE_OFFSET, yaw)


## A flat, clear patch beside a path (else any flat, clear patch) in a ring
## round the settlement, facing along the ring. {at, yaw} or {}.
func _find_spot() -> Dictionary:
	var st: Dictionary = region.data.settlement
	var c0: Vector2 = st.center
	var rng := RandomNumberGenerator.new()
	rng.seed = int(region.data.seed) * 53 + 11
	var fallback := {}
	for i in 240:
		var a := rng.randf() * TAU
		var p := c0 + Vector2(cos(a), sin(a)) * (float(st.radius) + rng.randf_range(SEARCH_FROM, SEARCH_TO))
		if not _clear(p):
			continue
		var at := region.builder.ground(p)
		var yaw := _lane_yaw(p, a)
		if is_nan(yaw):
			continue
		var near_path := region.builder.path_distance(p)
		if near_path > 2.0 and near_path < 6.0:
			return {"at": at, "yaw": yaw}
		if fallback.is_empty():
			fallback = {"at": at, "yaw": yaw}
	return fallback


## A heading with LANE metres of gentle, open ground ahead, so the car can
## be driven straight off; NAN when there is none. Tries along the ring
## first (the road out), then the other ways round.
func _lane_yaw(p: Vector2, ring_angle: float) -> float:
	var b := region.builder
	for k in 8:
		var yaw := ring_angle + PI * 0.5 + k * PI * 0.25
		var fwd := Vector2(-sin(yaw), -cos(yaw))   # the car's -Z on the ground plane
		var ok := true
		var last := b.height_at(p.x, p.y)
		for step in range(1, int(LANE / 2.0) + 1):
			var q := p + fwd * (step * 2.0)
			var h := b.height_at(q.x, q.y)
			if absf(h - last) > LANE_STEP or h < RegionBuilder.SEA_LEVEL + 0.4:
				ok = false
				break
			last = h
		if ok and _lane_open(p, fwd, b.ground(p)):
			return yaw
	return NAN


func _lane_open(p: Vector2, fwd: Vector2, g: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.6, 1.2, LANE)
	q.shape = box
	var mid := p + fwd * (LANE * 0.5 + 2.0)
	var yaw := atan2(-fwd.x, -fwd.y)
	q.transform = Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, region.builder.height_at(mid.x, mid.y) + 1.4, mid.y))
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _clear(p: Vector2) -> bool:
	var b := region.builder
	var g := b.ground(p)
	if g.y < RegionBuilder.SEA_LEVEL + 0.4 or b.sand_weight(p.x, p.y) > 0.3:
		return false
	for x in [-1.2, 0.0, 1.2]:
		for z in [-2.4, -1.2, 0.0, 1.2, 2.4, 3.6]:
			if absf(b.height_at(p.x + x, p.y + z) - g.y) > 0.18:
				return false   # too uneven to park on (the body would scrape)
	for o: Vector2 in [Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, -3.5), Vector2(0, 3.5)]:
		if absf(b.height_at(p.x + o.x, p.y + o.y) - g.y) > 0.35:
			return false   # too steep to park on
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6.0, 1.6, 9.0)   # the car, its doors and the crate
	q.shape = box
	q.transform = Transform3D(Basis(), g + Vector3.UP * 1.5)
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _place_crate(at: Vector3, yaw: float) -> void:
	crate = Interactable.create("Take the sidearm", 1.5)
	add_child(crate)
	crate.global_transform = Transform3D(Basis(Vector3.UP, yaw), region.builder.ground(Vector2(at.x, at.z)))
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.26, 0.17)
	wood.roughness = 0.9
	var body := StaticBody3D.new()
	body.collision_layer = 1
	crate.add_child(body)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 0.55, 0.6)
	cs.shape = shape
	cs.position.y = 0.275
	body.add_child(cs)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = shape.size
	m.mesh = bm
	m.position.y = 0.275
	m.material_override = wood
	crate.add_child(m)
	crate.interacted.connect(_take_sidearm)


func _take_sidearm(_p: Player) -> void:
	if crate == null:
		return
	Equipment.grant(Campaign.world.flags, "sidearm")
	Sfx.play_at(&"gun_reload", crate.global_position + Vector3.UP * 0.5, -2.0)
	Events.toast_requested.emit("Sidearm taken. Shoot: L or B, the gamepad's Back, or the new button")
	crate.queue_free()
	crate = null
	if region.hud:
		region.hud._layout()   # the Shoot button appears
	Campaign.save_to_disk()


## The land is going (travel, or streaming out behind a driver): nobody is
## left in a seat that no longer exists.
func _on_car_leaving() -> void:
	if car and car.driver:
		car.driver.exit_vehicle(true)
