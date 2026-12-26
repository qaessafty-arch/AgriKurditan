class_name RojanFishing
extends Node3D
## Fishing from the stools at the ends of the Long Lake's jetties (F77).
## The player sits; the rod lies in its forked stick with the line out to a
## float. The float dips once or twice, then goes under: pull then, and the
## fish is yours. Moving gets the player up. A catch goes into the land's
## stores, where Pasture Hamlet barters for it; in co-op the host counts it
## (HomesteadActs "fish"). The rules are FishingRules.

const CAST := 7.5              ## metres out to the float
const TIP := 2.3               ## the rod's length beyond the fork
const LANDED := 2.6            ## seconds a caught fish is shown

var rojan: Rojan
var at := ""                   ## the jetty fished from; "" when standing
var state := ""                ## "", "wait", "bite", "landed"
var fish := ""
var caught := 0                ## in this game
var best := {}                 ## fish -> its heaviest, kilograms
var _spots := {}
var _t := 0.0
var _on := -1.0
var _nibbles: Array[float] = []
var _bend := 0.0
var _kit: Node3D
var _rod: Node3D
var _float: MeshInstance3D
var _line: MeshInstance3D
var _catch: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(p_rojan: Rojan) -> RojanFishing:
	rojan = p_rojan
	name = "Fishing"
	return self


func _ready() -> void:
	_rng.randomize()
	var deck := rojan.terrain.lake2_level + RojanShore.DECK
	for j: Dictionary in RojanShore.jetties():
		if not j.has("boat"):
			continue
		var s := RojanShore.stool(j)
		var dir: Vector2 = j.dir
		_spots[j.id] = {"seat": Vector3(s.x, deck - 0.02, s.y), "dir": Vector3(dir.x, 0, dir.y), "yaw": atan2(dir.x, dir.y),
			"out": Vector3(s.x, deck + 0.1, s.y) - Vector3(dir.x, 0, dir.y) * 0.9}
		var it := Interactable.create("Sit down to fish", 1.3)
		add_child(it)
		it.global_position = _spots[j.id].out
		it.interacted.connect(func(_p: Player) -> void: sit(str(j.id)))
	rojan.player.seat.used.connect(pull)
	rojan.player.seat.left.connect(_end)


func sit(id: String) -> bool:
	var s: Dictionary = _spots[id]
	if at != "" or rojan.is_down() or not rojan.player.seat.take(s.seat, s.yaw, s.out):
		return false
	at = id
	_lay_out(s)
	cast()
	rojan.hud.toast("Pull when the float goes under. Move to get up", 4.0)
	return true


## The line goes out again.
func cast() -> void:
	state = "wait"
	fish = FishingRules.which(_rng.randf())
	_t = FishingRules.wait(float(Campaign.world.hour), WorldSky.is_rainy(rojan._weather), _rng.randf())
	_nibbles.clear()
	for i in FishingRules.NIBBLES:
		if _rng.randf() < 0.7:
			_nibbles.append(_t * _rng.randf_range(0.12, 0.5))
	_on = -1.0
	if is_instance_valid(_catch):
		_catch.visible = false
	WaterFx.ring(self, _float_at(), 0.25, 1.0, 0.35)
	Sfx.play_at(&"splash", _float_at(), -20.0, 1.7)


## The action button: strike.
func pull() -> void:
	if at == "" or state == "landed" or not rojan.player.seat.settled():
		return
	_bend = 1.0
	match FishingRules.pull(fish, _on):
		"early":
			rojan.hud.toast("Too soon. The line is out again", 1.8)
			cast()
		"gone":
			rojan.hud.toast("It got away", 1.8)
			cast()
		"caught":
			_land()


func _land() -> void:
	state = "landed"
	_t = LANDED
	caught += 1
	var k := FishingRules.kilos(fish, _rng.randf())
	var record := k > float(best.get(fish, 0.0))
	best[fish] = maxf(k, float(best.get(fish, 0.0)))
	WaterFx.splash(self, _float_at(), 0.35)
	_catch.scale = Vector3.ONE * clampf(pow(k, 0.34), 0.75, 1.9)
	_catch.visible = true
	rojan.hud.toast("%s, %s kg%s" % [Lang.words(FishingRules.FISH[fish].name), str(k), ". " + Lang.words("Your heaviest yet") if record and caught > 1 else ""], 3.0)
	Events.haptic_requested.emit("medium")
	if rojan.land:
		rojan.land.act("fish")


func _process(delta: float) -> void:
	if at == "":
		return
	var seat := rojan.player.seat
	_bend = move_toward(_bend, 0.55 if state == "landed" else 0.0, delta * 1.6)
	var dip := 0.0
	match state:
		"wait":
			_t -= delta
			for n: float in _nibbles:
				dip = maxf(dip, 0.06 * maxf(0.0, 1.0 - absf(_t - n) * 4.0))
			if dip > 0.0:
				_bend = maxf(_bend, 0.12)
			if _t <= 0.0:
				state = "bite"
				_on = 0.0
				Sfx.play_at(&"splash", _float_at(), -12.0, 1.3)
				WaterFx.ring(self, _float_at(), 0.4, 0.9, 0.5)
				Events.haptic_requested.emit("light")
		"bite":
			_on += delta
			dip = 0.32
			_bend = maxf(_bend, 0.45 + 0.12 * sin(_on * 22.0))
			if _on > float(FishingRules.FISH[fish].holds) + 0.8:
				rojan.hud.toast("It got away", 1.8)
				cast()
		"landed":
			_t -= delta
			if _t <= 0.0:
				cast()
	seat.prompt = "" if not seat.settled() or state == "landed" else "Pull!" if state == "bite" else "Pull in"
	_draw_line(dip)


func _end() -> void:
	at = ""
	state = ""
	if is_instance_valid(_kit):
		_kit.queue_free()
	_kit = null


# --- the tackle ---------------------------------------------------------------------

func _float_at() -> Vector3:
	if at == "":
		return Vector3.ZERO
	var s: Dictionary = _spots[at]
	var q: Vector3 = s.seat + (s.dir as Vector3) * CAST
	return Vector3(q.x, rojan.terrain.lake2_level + 0.02, q.z)


func _lay_out(s: Dictionary) -> void:
	_kit = Node3D.new()
	add_child(_kit)
	var w := RojanWares.new(5)
	var cane := Color("7d6539")
	var last := Vector3(0, 0, -0.95)
	for i in 9:
		var to := Vector3(0, 0, -0.95 + (TIP + 0.95) * float(i + 1) / 9.0)
		w._bar(last, to, lerpf(0.016, 0.004, float(i) / 8.0), cane * (0.9 + 0.12 * (i % 2)))
		last = to
	_rod = Node3D.new()
	_kit.add_child(_rod)
	var mi := MeshInstance3D.new()
	mi.mesh = w.small_mesh()
	_rod.add_child(mi)
	_rod.global_position = s.seat + (s.dir as Vector3) * 0.75 + Vector3.UP * 0.66
	_rod.rotation = Vector3(-0.36, s.yaw, 0)
	w = RojanWares.new(6)
	w.turned(Vector3(0, -0.05, 0), [[0.0, 0.0], [0.028, 0.03], [0.03, 0.055]], Color("d8d2c0"), 8)
	w.turned(Vector3(0, 0.005, 0), [[0.03, 0.0], [0.02, 0.05], [0.006, 0.07], [0.004, 0.15], [0.0, 0.151]], Color("a8372a"), 8)
	_float = MeshInstance3D.new()
	_float.mesh = w.small_mesh()
	_kit.add_child(_float)
	_line = MeshInstance3D.new()
	_line.mesh = ImmediateMesh.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.8, 0.82, 0.8, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_line.material_override = m
	_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kit.add_child(_line)
	_catch = MeshInstance3D.new()
	_catch.mesh = fish_mesh()
	_catch.visible = false
	_kit.add_child(_catch)


func _draw_line(dip: float) -> void:
	if _kit == null:
		return
	var s: Dictionary = _spots[at]
	_rod.rotation.x = -0.36 - (0.5 if state == "landed" else 0.0) * minf(1.0, _bend * 2.0) + _bend * 0.16
	var tip := _rod.global_transform * Vector3(0, 0, TIP)
	var end := _float_at() + Vector3(0, sin(Time.get_ticks_msec() * 0.0021) * 0.012 - dip, 0)
	if state == "landed":
		end = tip + Vector3(0, -0.75, 0) + (s.dir as Vector3).cross(Vector3.UP) * 0.05 * sin(_t * 7.0)
		_catch.global_position = end + Vector3.DOWN * 0.02
		_catch.rotation = Vector3(0, s.yaw + PI * 0.5 + sin(_t * 9.0) * 0.4, sin(_t * 15.0) * 0.16)
	_float.global_position = end
	_float.visible = state != "landed"
	var im := _line.mesh as ImmediateMesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for i in 13:
		var k := i / 12.0
		im.surface_add_vertex(tip.lerp(end, k) + Vector3.DOWN * sin(k * PI) * (0.0 if state != "wait" else 0.35))
	im.surface_end()


## A fish hanging by its mouth, head up: a body of rings, tail and fins.
static func fish_mesh() -> Mesh:
	var w := RojanWares.new(9)
	var rings := [[0.004, 0.0], [0.030, 0.035], [0.052, 0.09], [0.060, 0.15], [0.052, 0.22], [0.032, 0.30], [0.016, 0.35]]
	for i in rings.size() - 1:
		var n := 12
		for k in n:
			var pts: Array[Vector3] = []
			for e: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var r: Array = rings[e[0]]
				var a := TAU * float(e[1]) / n
				pts.append(Vector3(cos(a) * float(r[0]) * 1.25, -float(r[1]), sin(a) * float(r[0]) * 0.62))
			var side := absf(cos(TAU * (k + 0.5) / n))
			var col := Color("cfc9b0").lerp(Color("5c5f45"), 1.0 - smoothstep(0.1, 0.95, 0.5 - 0.5 * cos(TAU * (k + 0.5) / n))) * (0.92 + 0.1 * ((i + k) % 2)) * lerpf(1.0, 0.95, side)
			w._tri(pts[0], pts[1], pts[2], col)
			w._tri(pts[0], pts[2], pts[3], col)
	for t: Array in [[Vector3(0, -0.34, 0), Vector3(0.075, -0.45, 0), Vector3(0.0, -0.41, 0)], [Vector3(0, -0.34, 0), Vector3(0, -0.41, 0), Vector3(-0.075, -0.45, 0)],
			[Vector3(0.068, -0.12, 0), Vector3(0.105, -0.17, 0), Vector3(0.05, -0.23, 0)], [Vector3(-0.055, -0.2, 0), Vector3(-0.085, -0.25, 0), Vector3(-0.038, -0.27, 0)]]:
		w._tri(t[0], t[1], t[2], Color("6d5d44"))
		w._tri(t[0], t[2], t[1], Color("6d5d44"))
	return w.small_mesh()
