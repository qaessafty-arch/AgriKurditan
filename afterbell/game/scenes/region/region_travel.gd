class_name RegionTravel
extends Node
## Discovery and fast travel for an open region, kept out of region.gd.
##
## Entering a named area for the first time marks it seen (toast, a little
## XP). Shrines stand in the region's "shrines" areas: touch one to attune
## it. From the map, travel to the village or any attuned shrine, unless
## something is fighting you, you are giant, swimming or climbing.

const DISCOVER_XP := 40
const ATTUNE_XP := 60
const DIM := Color(0.45, 0.45, 0.5)

var region: Node          # the Region scene (duck-typed: region_id, player, builder, hud, rig, overlay)
var shrines := {}         # area id -> {it: Interactable, glow: StandardMaterial3D}
var traveling := false


func setup(p_region: Node) -> void:
	region = p_region
	for a: String in Discovery.shrines(region.region_id):
		if region.data.areas.has(a):
			_place_shrine(a)


## Called by the region whenever the player's area changes.
func on_area(a: String) -> void:
	if a == "" or not Discovery.mark_seen(region.region_id, a):
		return
	Campaign.add_xp(DISCOVER_XP)
	region.hud.toast("Discovered: %s" % a.capitalize(), 2.2)
	Events.area_discovered.emit(region.region_id, a)


## "" when the player can fast travel now, else why not.
func blocked_reason() -> String:
	var p: Player = region.player
	if traveling:
		return "Already travelling"
	if p.dead or p.titan.is_giant():
		return "Not now"
	if p.traversal.busy():
		return "Not while swimming or climbing"
	if region.vault and region.vault.inside:
		return "Leave the vault first"
	var dir := CombatDirector.find(get_tree())
	if dir and dir.attackers() > 0:
		return "Not while enemies are on you"
	for e: Node in get_tree().get_nodes_in_group(&"enemy"):
		if e is Enemy and (e as Enemy).health > 0.0 and (e as Enemy).global_position.distance_to(p.global_position) < 14.0:
			return "Enemies are near"
	return ""


## Moves the player to a travel point ("village" or an attuned shrine).
## Returns false (with a toast) when it can't.
func fast_travel(id: String) -> bool:
	var t := Discovery.point(region.region_id, id)
	var why := blocked_reason() if not t.is_empty() else "You have not found that shrine"
	if why != "":
		region.hud.toast(why, 1.8)
		Sfx.play_ui(&"fail", -8.0)
		return false
	traveling = true
	var p: Player = region.player
	p.input_enabled = false
	if region.overlay and region.is_inside_tree():
		region.overlay.play(Color(0.05, 0.05, 0.1), 1.0)
		await region.overlay.midpoint
	var at: Vector2 = t.at
	p.teleport_to(region.builder.ground(at) + Vector3.UP * 0.2)
	p.velocity = Vector3.ZERO
	region.rig.snap()
	p.input_enabled = true
	traveling = false
	region.hud.toast("Travelled to %s" % str(t.name), 1.8)
	Campaign.save_to_disk()
	return true


func _place_shrine(a: String) -> void:
	var at: Vector3 = region.builder.area_center(a)
	var root := Node3D.new()
	root.name = "Shrine_" + a
	add_child(root)
	root.global_position = at
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.62, 0.6, 0.56)
	stone.roughness = 0.9
	var body := StaticBody3D.new()
	body.collision_layer = 1
	root.add_child(body)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.7
	bm.bottom_radius = 0.85
	bm.height = 0.35
	base.mesh = bm
	base.position.y = 0.17
	base.material_override = stone
	root.add_child(base)
	var pillar := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.38, 1.6, 0.38)
	pillar.mesh = pm
	pillar.position.y = 1.1
	pillar.material_override = stone
	root.add_child(pillar)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.6
	shape.height = 1.9
	cs.shape = shape
	cs.position.y = 0.95
	body.add_child(cs)
	var gem := MeshInstance3D.new()
	var gm := SphereMesh.new()
	gm.radius = 0.2
	gm.height = 0.4
	gem.mesh = gm
	gem.position.y = 2.15
	var glow := StandardMaterial3D.new()
	glow.emission_enabled = true
	glow.emission_energy_multiplier = 2.0
	gem.material_override = glow
	root.add_child(gem)
	var it := Interactable.create("Attune shrine", 2.0)
	root.add_child(it)
	it.position = Vector3(0, 0, 1.4)
	it.interacted.connect(func(_p: Player) -> void: attune(a))
	shrines[a] = {"it": it, "glow": glow}
	_refresh_shrine(a)


func attune(a: String) -> bool:
	if not Discovery.attune(region.region_id, a):
		return false
	Campaign.add_xp(ATTUNE_XP)
	region.hud.toast("Shrine attuned. Travel here from the map.", 2.6)
	Sfx.play_ui(&"confirm", -6.0)
	_refresh_shrine(a)
	Events.area_discovered.emit(region.region_id, a)
	Campaign.save_to_disk()
	return true


func _refresh_shrine(a: String) -> void:
	var on := Discovery.is_attuned(region.region_id, a)
	var s: Dictionary = shrines[a]
	var col: Color = region.accent if on else DIM
	(s.glow as StandardMaterial3D).albedo_color = col
	(s.glow as StandardMaterial3D).emission = col
	(s.glow as StandardMaterial3D).emission_energy_multiplier = 2.4 if on else 0.2
	(s.it as Interactable).prompt = "Shrine (attuned)" if on else "Attune shrine"
	(s.it as Interactable).enabled = not on
