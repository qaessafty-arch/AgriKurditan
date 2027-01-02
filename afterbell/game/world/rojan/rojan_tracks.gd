class_name RojanTracks
extends Node3D
## Signs on the ground that lead to an animal (concept v4, section 11): the
## prints, droppings and broken twigs of each herd's way to its grazing
## ground, and fresh prints behind every animal that walks near the player.
##
## The player notices a sign by passing close to it, crouched from further
## off. The tracking view (Q held, or the Track button) shows only what has
## been noticed, reads the nearest sign and tells the wind. It never draws a
## way from one sign to the next: that is the hunter's part.
##
## Alone only. Nothing here is saved: the ground is new each time.

signal noticed(sign_: Dictionary)
signal view_changed(on: bool)

const MOST := 1600            ## signs kept; the oldest go first
const STEP := 4.6             ## metres between two signs of a trail
const TRAIL := Vector2(170.0, 250.0)
const HARE_TRAIL := 80.0
const TRAIL_HOURS := 8.0      ## how old the far end of a trail is
const LAY_WITHIN := 430.0     ## a herd's trail is laid when the player comes this near
const STALE := 30.0           ## hours after which a sign is gone
const SEE := 6.5              ## noticed from this near, walking
const SEE_LOW := 10.0         ## and crouched or lying
const SEE_VIEW := 1.5         ## times as far with the tracking view on
const SHOW := 45.0            ## the view shows noticed signs up to here
const READ := 5.5             ## and reads one this near
const CELL := 16.0
const KINDS := ["deer", "hare", "wolf", "goat", "boar", "fox", "bear", "dung", "twig", "hair", "dug", "bed", "blood"]
const PRINT_OF := {"stag": "deer", "doe": "deer", "hare": "hare", "wolf": "wolf", "billy": "goat", "nanny": "goat", "ram": "goat", "boar": "boar", "fox": "fox", "bear": "bear"}
const PRINT_SIZE := {"deer": Vector2(0.42, 1.0), "hare": Vector2(0.3, 0.55), "wolf": Vector2(0.4, 1.1), "goat": Vector2(0.36, 0.85),
	"boar": Vector2(0.38, 0.8), "fox": Vector2(0.2, 0.8), "bear": Vector2(0.7, 1.35), "bed": Vector2(1.1, 1.5), "dug": Vector2(1.2, 1.2), "blood": Vector2(0.16, 0.14), "hair": Vector2(0.16, 0.16)}
const SOFT := ["deer", "hare", "wolf", "goat", "boar", "fox", "bear", "blood"]   ## what rain washes out
const MARKS := 60
const RING_UP := 0.62

var rojan: Rojan
var signs: Array[Dictionary] = []   ## {at, kind, species, way, born, seen, slot}
var view := false
var toggled := false                ## by the button, until pressed again
var wind := Vector2.ZERO
var reading: Array[String] = []     ## what the card says of the nearest sign
var _cells := {}                    ## Vector2i -> [sign]
var _draw := {}                     ## kind -> MultiMeshInstance3D
var _used := {}                     ## kind -> how many slots
var _free := {}                     ## kind -> [slots given back]
var _laid := {}                     ## herd or hare -> the hour it was laid
var _walked := {}                   ## animal -> where its last print is
var _marks: MultiMeshInstance3D
var _t := 0.0
var _lay_t := 0.0
var _told := false
var _worn := Vector2.ZERO           ## hours the weather has added: to what rain washes out, to the rest
var _hour := -1.0
var _tint_t := 0.0
var _trail := {}                    ## herd -> [first place read, when]: to know when a trail has been followed
var rng := RandomNumberGenerator.new()


func setup(p_rojan: Rojan) -> RojanTracks:
	rojan = p_rojan
	name = "Tracks"
	return self


func _ready() -> void:
	rng.randomize()
	for k: String in KINDS:
		_draw[k] = _batch(TrackShapes.mesh(k, PRINT_SIZE.get(k, Vector2.ONE)), MOST if k == "deer" else 700, 60.0)
		_used[k] = 0
		_free[k] = []
	_marks = _batch(TrackShapes.ring(), MARKS, SHOW + 10.0)
	_marks.multimesh.visible_instance_count = 0
	_marks.visible = false


func _batch(mesh: Mesh, most: int, _far: float) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = most
	mm.visible_instance_count = 0
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -RojanTerrain.HALF, Vector3.ONE * RojanTerrain.SIZE)
	add_child(mi)
	return mi


static func now_hours() -> float:
	return float(Campaign.world.day) * 24.0 + float(Campaign.world.hour)


func _exit_tree() -> void:
	RojanAnimal.wind = Vector2.ZERO


# --- laying -----------------------------------------------------------------

func _process(delta: float) -> void:
	if rojan.player == null or rojan.building:
		return
	_t -= delta
	_lay_t -= delta
	var held := rojan.player.input_enabled and rojan.player.tracking_held() and not rojan.mission.talking
	if not rojan.player.input_enabled:
		toggled = false
	_set_view((held or toggled) and rojan.player.vehicle == null)
	if _lay_t <= 0.0:
		_lay_t = 0.5
		wind = Hunting.wind(int(Campaign.world.day), float(Campaign.world.hour), rojan._weather)
		RojanAnimal.wind = wind
		_weather_them()
		_lay_near()
	if _t <= 0.0:
		_t = 0.15
		_follow_walkers()
		_notice()
		if view:
			_show_marks()


## The weather wears the signs: rain washes prints away, and lying snow
## keeps them (WildAir.wear). Those about are paled as they go.
func _weather_them() -> void:
	var now := now_hours()
	if _hour >= 0.0 and now > _hour and now - _hour < 2.0:
		_worn += Vector2(WildAir.wear("deer") - 1.0, WildAir.wear("twig") - 1.0) * (now - _hour)
	_hour = now
	_tint_t -= 0.5
	if _tint_t <= 0.0:
		_tint_t = 3.0
		for s: Dictionary in near(_flat(rojan.player.global_position), SHOW):
			_tint(s, now)


## How old a sign looks: its hours, and what the weather did to it.
func looks(s: Dictionary, now: float) -> float:
	var w: Vector2 = _worn - s.get("worn", Vector2.ZERO)
	return now - float(s.born) + (w.x if s.kind in SOFT else w.y)


func _tint(s: Dictionary, now: float) -> void:
	var left := clampf(1.0 - looks(s, now) / STALE * 1.6, 0.22, 1.0) * float(s.get("clear", 1.0))
	(_draw[s.kind] as MultiMeshInstance3D).multimesh.set_instance_color(s.slot, Color(1, 1, 1, left))


## One herd's trail at a time, as the player comes near its ground.
func _lay_near() -> void:
	var p := _flat(rojan.player.global_position)
	var now := now_hours()
	for a in rojan.wildlife.animals:
		if not is_instance_valid(a) or not a.is_alive():
			continue
		var id := a.herd if a.herd != "" else String(a.name)
		var d := _flat(a.global_position).distance_to(p)
		if d > LAY_WITHIN or (_laid.has(id) and (now - float(_laid[id]) < STALE or d < 250.0)):
			continue
		_laid[id] = now
		lay_trail(a, now)
		return


## The way `a` and its herd came: from some way off to where they are, older
## the further back, winding as animals go. Not through deep water.
func lay_trail(a: RojanAnimal, now: float) -> void:
	var end := _flat(a.global_position)
	var long := HARE_TRAIL if a.species == "hare" else rng.randf_range(TRAIL.x, TRAIL.y)
	var back := rng.randf() * TAU
	# of four ways back the one nearest the player's side: a trail is there to be met
	var to_player := (_flat(rojan.player.global_position) - end).angle()
	for i in 4:
		var other := rng.randf() * TAU
		if absf(angle_difference(other, to_player)) < absf(angle_difference(back, to_player)):
			back = other
	var at := end
	var bend := rng.randf_range(-0.5, 0.5)
	var n := int(long / STEP)
	for i in n:
		back += bend * 0.12 + rng.randf_range(-0.22, 0.22)
		if rng.randf() < 0.1:
			bend = rng.randf_range(-0.5, 0.5)
		var next := at + Vector2.from_angle(back) * STEP
		if not rojan.terrain.inside(next):
			return
		if rojan.terrain.river_distance(next) > 5.0:
			var who := a.species
			if a.herd.begins_with("herd"):
				who = "stag" if rng.randf() < 0.3 else "doe"
			var kind := str(PRINT_OF[who])
			if i == 2 and a.def.get("digs", false):
				kind = "dug"
			elif i == 1 and who != "fox" and who != "hare":
				kind = "bed"
			elif i % 9 == 5:
				kind = "dung"
			elif i % 13 == 8 and who != "hare":
				kind = "hair"
			elif i % 11 == 7 and who != "hare":
				kind = "twig"
			put(next + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.0, 0.7), kind, who, (at - next).normalized(), now - 0.3 - TRAIL_HOURS * float(i) / n, a.herd if a.herd != "" else String(a.name))
		at = next


## Prints behind the animals that walk near the player now.
func _follow_walkers() -> void:
	var now := now_hours()
	for a in rojan.wildlife.animals:
		if not is_instance_valid(a) or not a.is_alive() or not a.can_process():
			continue
		var at := _flat(a.global_position)
		if not _walked.has(a):
			_walked[a] = at
		elif at.distance_to(_walked[a]) > STEP:
			put(at, "blood" if a.bleeding > 0.0 and rng.randf() < 0.5 else str(PRINT_OF[a.species]), a.species, (at - (_walked[a] as Vector2)).normalized(), now, a.herd if a.herd != "" else String(a.name), a.state == RojanAnimal.State.FLEE)
			_walked[a] = at
		elif a.activity == "feed" and a.def.get("digs", false) and a.state == RojanAnimal.State.GRAZE and rng.randf() < 0.004:
			put(at, "dug", a.species, Vector2(a.facing.x, a.facing.z), now, a.herd)
	for a: Variant in _walked.keys():
		if not is_instance_valid(a):
			_walked.erase(a)


## One sign on the ground.
func put(at: Vector2, kind: String, species: String, way: Vector2, born: float, of := "", ran := false) -> void:
	var clear := 1.0
	if kind in SOFT and kind != "blood":
		var g := rojan.terrain.ground(at)
		var steep := 1.0 - rojan.terrain.normal(at.x, at.y).y
		clear = WildAir.print_in(steep * 2.2, g.y, rojan.terrain.river_distance(at), WildAir.snow, WorldSky.is_rainy(WildAir.weather))
		if clear <= 0.05:
			return                      # bare rock takes no print
	while signs.size() >= MOST:
		_drop(signs[0])
	var slot := -1
	var mm: MultiMesh = (_draw[kind] as MultiMeshInstance3D).multimesh
	if not (_free[kind] as Array).is_empty():
		slot = (_free[kind] as Array).pop_back()
	elif int(_used[kind]) < mm.instance_count:
		slot = _used[kind]
		_used[kind] = slot + 1
		mm.visible_instance_count = slot + 1
	else:
		return
	var s := {"at": rojan.terrain.ground(at), "kind": kind, "species": species, "way": way, "born": born, "seen": false, "slot": slot, "of": of, "ran": ran, "clear": clear, "worn": _worn, "told": false}
	mm.set_instance_transform(slot, _lying(at, way, {"stag": 1.25, "ram": 1.15, "nanny": 0.85}.get(species, 1.0)))
	_tint(s, now_hours())
	signs.append(s)
	var cell := _cell(at)
	if not _cells.has(cell):
		_cells[cell] = []
	(_cells[cell] as Array).append(s)


func _drop(s: Dictionary) -> void:
	signs.erase(s)
	(_cells.get(_cell(_flat(s.at)), []) as Array).erase(s)
	((_draw[s.kind] as MultiMeshInstance3D).multimesh).set_instance_transform(s.slot, Transform3D(Basis().scaled(Vector3.ONE * 0.0001), Vector3.DOWN * 900.0))
	(_free[s.kind] as Array).append(s.slot)


## Laid along `way` on the slope of the ground there.
func _lying(at: Vector2, way: Vector2, size := 1.0) -> Transform3D:
	var t := rojan.terrain
	var h := t.height(at.x, at.y)
	var up := Vector3(h - t.height(at.x + 0.6, at.y), 0.6, h - t.height(at.x, at.y + 0.6)).normalized()
	var fwd := Vector3(way.x, 0.0, way.y)
	var right := fwd.cross(up).normalized()
	fwd = up.cross(right).normalized()
	return Transform3D(Basis(right, up, -fwd).scaled(Vector3.ONE * size), Vector3(at.x, h, at.y) + up * 0.035)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))


## The signs within `reach` of `p`.
func near(p: Vector2, reach: float) -> Array:
	var out: Array = []
	var r := ceili(reach / CELL)
	var c := _cell(p)
	for x in range(c.x - r, c.x + r + 1):
		for y in range(c.y - r, c.y + r + 1):
			for s: Dictionary in _cells.get(Vector2i(x, y), []):
				if _flat(s.at).distance_to(p) <= reach:
					out.append(s)
	return out


# --- noticing and reading ------------------------------------------------------

## How near a sign must be to catch this player's eye now; 0 on the run.
func reach_now() -> float:
	var pl := rojan.player
	if pl.vehicle or not pl.is_alive() or Vector2(pl.velocity.x, pl.velocity.z).length() > 5.2:
		return 0.0
	return (SEE_LOW if pl.crouching else SEE) * (SEE_VIEW if view else 1.0)


func _notice() -> void:
	var reach := reach_now()
	var p := _flat(rojan.player.global_position)
	var now := now_hours()
	reading = []
	var best := READ
	for s: Dictionary in near(p, maxf(reach, READ)):
		if looks(s, now) > STALE:
			_drop(s)
			continue
		var d := _flat(s.at).distance_to(p)
		if not s.seen and d <= reach:
			s.seen = true
			noticed.emit(s)
			if not _told:
				_told = true
				rojan.hud.toast("You notice tracks. %s to read them" % ("Tap Track" if Settings.touch_controls_visible() else "Hold %s" % KeyBinds.word(InputActions.TRACK)), 4.0)
		if view and s.seen and d < best:
			best = d
			reading = Hunting.read(s, now, str(rojan.land_now.get("name", "spring")), journal().skill() + (1 if has_book() else 0))
			_learn(s, now)


func journal() -> HuntJournal:
	return rojan.wildlife.journal


## The field book in the pack: prints drawn to compare with, and a measure.
func has_book() -> bool:
	return rojan.pack != null and rojan.pack.stores and rojan.pack.pack.count("field_book") > 0


## A sign read for the first time teaches; where they drink, lie or den is
## kept in the journal, and the trail is remembered until its maker is seen.
func _learn(s: Dictionary, now: float) -> void:
	if s.told:
		return
	s.told = true
	journal().read_sign(s.species, s.kind)
	var at := _flat(s.at)
	if s.kind == "bed":
		journal().place("den" if s.species in ["wolf", "fox", "bear"] else "bed", s.species, at)
	elif rojan.terrain.river_distance(at) < 12.0 or absf(RojanLake.off(at)) < 12.0:
		journal().place("water", s.species, at)
	if s.of != "" and not _trail.has(s.of):
		_trail[s.of] = [at, now]


## The animal is in sight: was it found by its tracks? (RojanGlasses tells.)
func seen_one(a: RojanAnimal) -> void:
	var id := a.herd if a.herd != "" else String(a.name)
	if _trail.has(id):
		var t: Array = _trail[id]
		_trail.erase(id)
		if now_hours() - float(t[1]) < 12.0:
			journal().found(a.species, (t[0] as Vector2).distance_to(_flat(a.global_position)))


func toggle() -> void:
	toggled = not toggled


func _set_view(on: bool) -> void:
	if on == view:
		return
	view = on
	_marks.visible = on
	if on:
		_notice()
		_show_marks()
	view_changed.emit(on)


## A small pale ring over each sign already noticed, just above the grass that
## would hide it, fainter further off. Nothing joins one to the next.
func _show_marks() -> void:
	var mm := _marks.multimesh
	var p := _flat(rojan.player.global_position)
	var n := 0
	for s: Dictionary in near(p, SHOW):
		if not s.seen or n >= MARKS:
			continue
		var at := _flat(s.at)
		var d := at.distance_to(p)
		mm.set_instance_transform(n, Transform3D(Basis().scaled(Vector3.ONE * (1.0 + d * 0.03)), (s.at as Vector3) + Vector3.UP * RING_UP))
		mm.set_instance_color(n, Color(UITheme.INFO, 0.8 * smoothstep(1.2, 3.0, d) * (1.0 - smoothstep(SHOW * 0.4, SHOW, d))))
		n += 1
	mm.visible_instance_count = n
