class_name WaterVolume
extends Area3D
## Swimmable water: a box whose top face is the surface. The player swims
## once the water is chest deep (Player.traversal reads `surface`).

var surface := 0.0
## The open sea moves with the swell (SeaWaves); a cistern is still.
var waves := false
## Ground height function for the swell's shallows (sea only).
var ground_at: Callable


## Surface offset from the swell at a point (0 for still water).
func wave_at(at: Vector3) -> float:
	if not waves:
		return 0.0
	var depth := surface - (float(ground_at.call(at.x, at.z)) if ground_at.is_valid() else -7.0)
	return SeaWaves.height(at.x, at.z, SeaWaves.amplitude(depth, Weather.wetness))


## A box of water `size` wide/deep, its top at `center.y + size.y / 2`.
static func make(center: Vector3, size: Vector3, visible_surface := true, color := Color(0.2, 0.32, 0.4, 0.7)) -> WaterVolume:
	var w := WaterVolume.new()
	w.position = center
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	w.add_child(cs)
	w.set_meta("size", size)
	if visible_surface:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(size.x, size.z)
		mi.mesh = pm
		mi.position.y = size.y * 0.5 - 0.02
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic = 0.2
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi)
	return w


func _init() -> void:
	collision_layer = 0
	collision_mask = 2 | 4 | PhysicsProp.PROP_LAYER   # the player, creatures, loose props
	monitoring = true
	monitorable = false


func _ready() -> void:
	add_to_group(&"water_volume")
	surface = global_position.y + (get_meta("size", Vector3.ONE) as Vector3).y * 0.5
	body_entered.connect(_on_body_entered)
	body_exited.connect(func(b: Node3D) -> void:
		if b is Player:
			(b as Player).traversal.leave_water(self)
		elif b.has_method(&"leave_water"):
			b.call(&"leave_water", self))


func _on_body_entered(b: Node3D) -> void:
	if not b is Player:
		if b.has_method(&"enter_water"):
			b.call(&"enter_water", self)   # props and creatures splash for themselves
		return
	var p := b as Player
	p.traversal.enter_water(self)
	# Still water splashes here; the sea makes its own (RegionOcean), with
	# the swell's height.
	if not waves and absf(p.velocity.y) + Vector2(p.velocity.x, p.velocity.z).length() > 1.5:
		WaterFx.splash(get_parent(), Vector3(p.global_position.x, surface, p.global_position.z), p.bulk())
