class_name RegionBorders
extends Node
## The borders of a land on the continent (Continent). Walk or swim over
## one and you go on into the land beyond: it loads, behind a short fade,
## with you at the same place on the continent, facing the same way. A
## sealed land (its chapter not reached) is closed by a ward across its
## pass, and the border pushes you back. In co-op only the host crosses;
## the others follow to where the host crossed. Out of co-op the next land
## is streamed in place (RegionStreamer, Region.switch_land): no fade.

const CROSS_FADE := 0.6
const WARD_HEIGHT := 9.0

var region: Node          # the Region scene (duck-typed: region_id, player, builder, hud, rig, overlay)
var crossing := false
var load_scene := true    # tests turn this off to stop short of the scene change
var wards := {}           # realm id -> MeshInstance3D across its pass
var _toast_cd := 0.0
var _heralded := ""       # the land last named as you neared its border


func setup(p_region: Node) -> void:
	region = p_region
	for ps: Dictionary in region.builder.passes:
		if not RegionData.is_unlocked(str(ps.to)):
			_place_ward(ps)


## A wall of light across a sealed pass, in the sealed land's colour.
func _place_ward(ps: Dictionary) -> void:
	var to := str(ps.to)
	var dir: Vector2 = ps.dir
	var at: Vector2 = ps.edge - dir * 2.0
	var g: Vector3 = region.builder.ground(at)
	var width := (Continent.PASS_HALF + 10.0) * 2.0
	var mi := MeshInstance3D.new()
	mi.name = "Ward_" + to
	var q := QuadMesh.new()
	q.size = Vector2(width, WARD_HEIGHT)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	var col := DimensionStyles.accent(StringName(RegionData.region(to).dim))
	m.albedo_color = Color(col, 0.28)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.6
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	region.add_child(mi)
	mi.global_position = Vector3(g.x, g.y + WARD_HEIGHT * 0.5 - 1.0, g.z)
	mi.look_at(mi.global_position + Vector3(dir.x, 0, dir.y))
	var body := StaticBody3D.new()
	body.name = "WardWall"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(width, WARD_HEIGHT + 4.0, 0.6)
	cs.shape = bs
	body.add_child(cs)
	mi.add_child(body)
	wards[to] = mi


## "" when the player may go on into `to` now, else why not.
func blocked(to: String) -> String:
	var p: Player = region.player
	if not RegionData.is_unlocked(to):
		return "The way to %s is sealed for now" % RegionData.region(to).get("name", "that land")
	if Net.is_client():
		return "The host leads the way between lands"
	if p.dead or p.titan.is_giant():
		return "Not now"
	return ""


func _physics_process(delta: float) -> void:
	_toast_cd = maxf(0.0, _toast_cd - delta)
	var p: Player = region.player if region else null
	if p == null or crossing:
		return
	# underground (the Ash vault's halls lie past the western border) the
	# borders of the land above do not apply
	if region.vault and region.vault.inside:
		return
	var here := Vector2(p.global_position.x, p.global_position.z)
	var to := Continent.across(region.region_id, here)
	if to == "":
		_herald(here)
		return
	var why := blocked(to)
	if why == "":
		cross(to)
		return
	# back over the border, outward speed spent
	var dir: Vector2 = (Continent.offset(to) - Continent.offset(region.region_id)).normalized()
	var lim := Continent.HALF - 0.5
	var back := here
	if absf(dir.x) > 0.5:
		back.x = clampf(back.x, -lim, lim)
	else:
		back.y = clampf(back.y, -lim, lim)
	p.global_position = Vector3(back.x, p.global_position.y, back.y)
	var out := Vector3(dir.x, 0, dir.y)
	var vo := p.velocity.dot(out)
	if vo > 0.0:
		p.velocity -= out * vo
	if _toast_cd <= 0.0:
		_toast_cd = 2.5
		region.hud.toast(why, 2.2)


## Names the land ahead once as you walk the last stretch of a pass.
func _herald(here: Vector2) -> void:
	var near := ""
	for ps: Dictionary in region.builder.passes:
		var e: Vector2 = ps.edge
		if here.distance_to(e) < 22.0:
			near = str(ps.to)
	if near != "" and near != _heralded:
		var d := RegionData.region(near)
		var open := RegionData.is_unlocked(near)
		region.hud.toast(("Ahead: %s" if open else "%s lies sealed beyond the ward") % d.get("name", near), 2.6)
	_heralded = near


## Goes on into the land across the border: streamed in place when we
## can (no reload, no fade); with the old fade and reload in co-op.
func cross(to: String) -> void:
	crossing = true
	if region.streamer and not Net.active():
		region.streamer.complete(to)
		var got: Array = region.streamer.take()
		region.switch_land(to, got[0], got[1])
		return
	var p: Player = region.player
	p.input_enabled = false
	Region.arrive_at = p.global_position + Vector3(Continent.offset(region.region_id).x, 0, Continent.offset(region.region_id).y)
	Region.arrive_facing = p.facing
	Region.arrive_yaw = region.rig.yaw
	Region.arrive_from = ""
	Region.region_override = to
	Campaign.save_to_disk()
	if Net.is_host():
		Net.go_region(to, Region.arrive_at)
	if not load_scene:
		return
	region.overlay.play(DimensionStyles.accent(StringName(RegionData.region(to).dim)), CROSS_FADE)
	await region.overlay.midpoint
	SceneLoader.go(Region.SCENE_PATH)


## Where a crossing from continent point `world` arrives in realm `id`: the
## same place, a few metres in from the border so it does not cross back.
static func arrival_point(id: String, world: Vector3) -> Vector2:
	var p := Vector2(world.x, world.z) - Continent.offset(id)
	var lim := Continent.HALF - 4.0
	return Vector2(clampf(p.x, -lim, lim), clampf(p.y, -lim, lim))
