class_name Breakable
extends StaticBody3D
## A prop the player can smash (urns in ruins). It joins the combatant
## group on the enemy team so player attacks hit it; enemies never target
## it. Breaking it is permanent: its id goes into Campaign.world.destroyed.

signal broken(b: Breakable)

var id := ""
var team: StringName = &"enemy"
var health := 1.0
var drop := ""                  # quest item it gives when broken
var _alive := true
var _mesh: MeshInstance3D


static func urn(p_id: String, p_drop: String) -> Breakable:
	var b := Breakable.new()
	b.id = p_id
	b.name = "Urn_" + p_id
	b.drop = p_drop
	b.collision_layer = 1
	b.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.38
	sh.height = 1.0
	cs.shape = sh
	cs.position.y = 0.5
	b.add_child(cs)
	var mi := MeshInstance3D.new()
	var kit := MeshKit.new()
	kit.cylinder(&"clay", Vector3.ZERO, 0.22, 0.4, 0.45, 14)
	kit.cylinder(&"clay", Vector3(0, 0.45, 0), 0.4, 0.18, 0.4, 14)
	kit.cylinder(&"band", Vector3(0, 0.52, 0), 0.39, 0.37, 0.08, 14, false)
	kit.cylinder(&"clay", Vector3(0, 0.85, 0), 0.14, 0.2, 0.15, 14)
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.72, 0.38, 0.2)
	clay.roughness = 0.85
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.08, 0.06, 0.05)
	mi.mesh = kit.commit({&"clay": clay, &"band": band})
	b.add_child(mi)
	b._mesh = mi
	return b


## A singing crystal (Echo Realm): same rules as an urn, glassy look.
static func crystal(p_id: String, p_drop: String) -> Breakable:
	var b := urn(p_id, p_drop)
	b.name = "Crystal_" + p_id
	b._mesh.queue_free()
	var mi := MeshInstance3D.new()
	var kit := MeshKit.new()
	kit.cylinder(&"glass", Vector3.ZERO, 0.32, 0.04, 1.3, 6)
	kit.cylinder(&"glass", Vector3(0.28, 0, 0.1), 0.2, 0.03, 0.8, 5)
	kit.cylinder(&"glass", Vector3(-0.22, 0, -0.14), 0.18, 0.03, 0.7, 5)
	var glass := DimensionBuilder._glow(Color(0.6, 0.75, 1.0), 1.6)
	mi.mesh = kit.commit({&"glass": glass})
	b.add_child(mi)
	b._mesh = mi
	return b


func _ready() -> void:
	add_to_group(PlayerCombat.COMBATANT_GROUP)


func is_alive() -> bool:
	return _alive


func combat_candidate() -> Dictionary:
	return {"pos": global_position, "radius": 0.4}


func take_hit(hit: Hit) -> bool:
	if not _alive:
		return false
	health -= hit.amount
	if health > 0.0:
		return true
	_alive = false
	remove_from_group(PlayerCombat.COMBATANT_GROUP)
	Campaign.destroy_prop(id)
	Sfx.play_at(&"slam", global_position + Vector3.UP * 0.5, -8.0, 1.6)
	VFX.burst(get_parent(), global_position + Vector3.UP * 0.5, Color(0.72, 0.38, 0.2), 26, 3.0, 0.5)
	broken.emit(self)
	queue_free()
	return true
