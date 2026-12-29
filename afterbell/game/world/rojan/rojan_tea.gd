class_name RojanTea
extends Node
## Sitting down to tea. Every village's table (RojanDaily) keeps two places
## free, one for the player and one for the host. The player sits, the host
## comes over and sits down too, whoever has the kettle pours, and the two
## drink and talk; moving gets the player up. Sitting with a host counts as
## meeting them. Nothing is won by it: it is hospitality, not a shop.
##
## RojanHosts owns this, so like the hosts it is single-player only.

const POUR_BY := 14.0          ## seconds after which the tea is there anyway
const HOST_SIPS := Vector2(5.0, 11.0)

var hosts: RojanHosts
var rojan: Rojan
var at := ""                   ## the village whose tea it is; "" when standing
var folk: RojanFolk
var host: RojanPerson          ## null where nobody hosts (the Old Village)
var mine: TeaGlass
var theirs: TeaGlass
var _rifle: MeshInstance3D     ## the player's, laid down by the bench
var _pour := -1.0              ## seconds until the tea is there; -1: poured
var _sip := 0.0
var _told := {}                ## places where the host has had their say


func setup(p_hosts: RojanHosts) -> RojanTea:
	hosts = p_hosts
	rojan = hosts.rojan
	name = "Tea"
	return self


func _ready() -> void:
	for id: String in ["old_village"] + RojanSettlements.HAMLET_IDS + RojanTowns.IDS:
		var f := rojan.settlements.get_node_or_null("Folk_" + id) as RojanFolk
		if f == null or f.table.is_empty():
			continue
		var it := Interactable.create("Sit down for tea", 1.0)
		it.name = "TeaSeat"
		f.add_child(it)
		it.global_position = f.table.out
		it.interacted.connect(func(_p: Player) -> void: sit(id))
	rojan.player.seat.used.connect(_drink)
	rojan.player.seat.left.connect(_end)


func sit(id: String) -> void:
	var m := rojan.mission
	var f := rojan.settlements.get_node("Folk_" + id) as RojanFolk
	if at != "" or (m and m.talking) or rojan.is_down() or not f.visible or f.frightened():
		return
	var t := f.table
	if not rojan.player.seat.take(t.seat, t.yaw, t.out):
		return
	at = id
	folk = f
	mine = TeaGlass.lay(rojan.player.model, t.glass)
	_lay_down(t)
	host = hosts.people.get(id)
	if host:
		host.go(way(t, host.global_position) + [t.host_seat], t.host_yaw, &"Sitting_Idle")
		theirs = TeaGlass.lay(host.model, t.host_glass)
	_send_for_tea()
	rojan.hud.toast("Move to get up", 2.6)
	if host == null:
		return
	while host and not host.arrived():
		await get_tree().process_frame
	if at != id or host == null or _told.has(id):
		return
	_told[id] = true
	var fresh := hosts.with(id) == RojanHosts.STRANGER
	await m.say(HostsRojan.welcome(id) if fresh else HostsRojan.over_tea())
	hosts.met(id)


## The host's way from `from` to behind the free seat, round the table's end
## when it stands between, and clear of the well and the fire.
static func way(t: Dictionary, from: Vector3) -> Array:
	var a := Vector2(from.x, from.z)
	var b := Vector2(t.host_out.x, t.host_out.z)
	var best: Array = []
	var room := -INF
	for via: Array in [[], [t.ends[0]], [t.ends[1]]]:
		var pts: Array = [a] + via + [b]
		var clear := INF
		for i in pts.size() - 1:
			clear = minf(clear, Geometry2D.get_closest_point_to_segment(t.mid, pts[i], pts[i + 1]).distance_to(t.mid) - 1.25)
			for k: Array in t.keep:
				if k[0] != t.mid and (k[0] as Vector2).distance_to(a) > 0.1:
					clear = minf(clear, Geometry2D.get_closest_point_to_segment(k[0], pts[i], pts[i + 1]).distance_to(k[0]) - float(k[1]) - 0.2)
		if clear > room + 0.3:
			room = clear
			best = via.map(func(q: Vector2) -> Vector3: return Vector3(q.x, from.y, q.y)) + [t.host_out]
		if clear >= 0.0:
			break
	return best


## A guest puts the rifle down: it lies on the ground behind the seat.
func _lay_down(t: Dictionary) -> void:
	var hold := RojanKit.hold_of(rojan.player.model)
	if hold == null or hold._rifle == null:
		return
	hold._rifle.visible = false
	_rifle = MeshInstance3D.new()
	_rifle.mesh = hold._rifle.mesh
	_rifle.material_override = hold._rifle.material_override
	rojan.add_child(_rifle)
	var c := _rifle.mesh.get_aabb().get_center()
	var b := Basis(Vector3.UP, float(t.yaw)) * Basis(Vector3.RIGHT, PI * 0.5) * hold._rifle.scale.x
	_rifle.global_transform = Transform3D(b, (t.seat as Vector3).lerp(t.out, 0.5) + Vector3.UP * 0.05 - b * c)


func _send_for_tea() -> void:
	_pour = POUR_BY
	folk.serve()


## The action button: a sip, or another glass once it is empty.
func _drink() -> void:
	if at == "" or _pour >= 0.0:
		return
	if mine.level <= 0 and mine._t >= 1.0:
		_send_for_tea()
	else:
		mine.sip()


func _process(delta: float) -> void:
	if at == "":
		return
	var seat := rojan.player.seat
	if folk.frightened() or not folk.visible:
		seat.leave()              # nobody sits through shots, or after dark
		return
	if _pour >= 0.0:
		_pour -= delta
		if _pour < 0.0 or folk.pouring():
			_pour = -1.0
			mine.pour()
			if theirs:
				theirs.pour()
			_sip = randf_range(2.0, 4.0)
	if _pour >= 0.0 or not seat.settled() or mine._t < 1.0:
		seat.prompt = ""
	else:
		seat.prompt = "Drink" if mine.level > 0 else "Another glass"
	if theirs and host.arrived():
		_sip -= delta
		if _sip <= 0.0:
			_sip = randf_range(HOST_SIPS.x, HOST_SIPS.y)
			theirs.sip()


func _end() -> void:
	at = ""
	folk = null
	for g: TeaGlass in [mine, theirs]:
		if is_instance_valid(g):
			g.queue_free()
	if is_instance_valid(_rifle):
		_rifle.queue_free()
		var hold := RojanKit.hold_of(rojan.player.model)
		if hold and is_instance_valid(hold._rifle):
			hold._rifle.visible = true
	_rifle = null
	mine = null
	theirs = null
	if is_instance_valid(host):
		host.go_home()
	host = null
