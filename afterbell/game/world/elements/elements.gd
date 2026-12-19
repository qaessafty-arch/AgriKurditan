class_name Elements
extends Node3D
## Fire, water, heat and cold on the land you stand in: a 2 m grid over the
## land's square, stepped four times a second.
##
## Every cell has fuel (grass, brush and the trees standing in it; none on
## rock, sand, roads, stone floors or water), its own dampness (snow, a
## marsh, the shore) and heat. Fire is lit by a burning blade, lightning,
## a fire beast's bite or anything that calls Elements.ignite_at. A burning
## cell eats its fuel and heats its neighbours: more downwind and uphill,
## less when they are damp. Heat past a cell's ignition point (higher the
## wetter it is) lights it. Burnt out, the ground is scorched black, the
## grass is gone and the trees stand charred.
##
## Rain douses fire (the global Weather.wetness) and hisses to steam; fire
## stops at water and bare ground. Heat melts the snow cover round a fire;
## in frost, wet ground freezes in the hollows into slippery ice, which
## heat thaws again. A hearth (the waycamps' fires) burns for ever inside
## its ring of stones and warms the ground round it.
##
## The ground's look follows through one small texture the terrain shader
## reads (R scorch, G snow melted, B ice); footsteps follow through
## ground_kind. Standing in flames burns: the player, enemies and beasts.
## In co-op the host runs all of this. Twice a second it sends what
## changed: the rows of the ground texture and the burning cells
## (net_delta, Net.send_elements). Clients only draw what they are sent,
## burn their own player in it, and ask the host to light a fire
## (Net.request_ignite).

const CELL := 2.0
const TICK := 0.25
## Fuel units: open grass is about 1; each tree standing in a cell adds this.
const TREE_FUEL := 2.5
## Fuel burnt per second by a cell burning at full strength.
const BURN_RATE := 0.3
## Heat a full fire gives each neighbour per second (before wind and slope).
const SPREAD := 0.9
## A dry cell lights at this much heat; dampness raises it (see _threshold).
const IGNITE := 1.0
## How fast rain (wetness 1) knocks a fire down, per second.
const DOUSE := 1.2
## Damage per second to anything standing in full flames.
const BURN_DPS := 9.0
## Cells within this many cells of a fire lose their snow / ice.
const MELT_RADIUS := 2
## Most flame billboards drawn at once (the rest burn unseen).
const MAX_FLAMES := 220

enum { LAND, WATER, BARE, LAVA }

## Lava: heat it gives each neighbour per second, and burn per second to
## whoever wades in. Water crusts it; dry, it remelts over this many seconds.
const LAVA_HEAT := 1.4
const LAVA_DPS := 30.0
const LAVA_REMELT := 25.0

static var current: Elements

var region: Node                 # the Region (duck-typed: builder, player, data, hour())
var builder: RegionBuilder
var n := 0                       # cells per side
var half := 0.0
var kind := PackedByteArray()
var fuel := PackedFloat32Array()
var damp := PackedFloat32Array()
var heat := PackedFloat32Array()
var fire := PackedFloat32Array()    # 0..1, burning strength
var scorch := PackedFloat32Array()
var melt := PackedFloat32Array()
var ice := PackedFloat32Array()
var hollow := PackedByteArray()     # 1 where water gathers (and can freeze)
var crust := PackedFloat32Array()   # lava cooled to rock by water, 0..1
var lava: Array[int] = []           # the lava cells
var slope_h := PackedFloat32Array() # cell heights, for uphill spread
var burning := {}                   # cell -> true
var warm := {}                      # cells holding heat but not burning
var hearths: Array[int] = []        # cells that burn for ever
var _hearth_at := {}                # hearth cell -> its fire pit (land XZ)
## Foliage instances by cell: [MultiMesh, index, is_tree].
var _plants := {}
var _img: Image
var _tex := ImageTexture.new()
var _dirty := false
var _acc := 0.0
var _steam_cd := 0.0
var _flames: MultiMeshInstance3D
var _smoke: MultiMeshInstance3D
var _light: OmniLight3D
## The player's lingering burn (seconds) after stepping out of the flames.
var player_burn := 0.0
## Counters for tests and the profile.
var cells_burnt := 0
var steam_puffs := 0


## `spread_out`: build the grid over several frames (walking into a land),
## not all at once (a land loaded behind the loading screen).
func setup(p_region: Node, spread_out := false) -> Elements:
	region = p_region
	builder = region.builder
	name = "Elements"
	_spread = spread_out
	return self


var _spread := false
var _build: Array[Callable] = []
## True once the grid is built and the elements run.
var ready_done := false


func _ready() -> void:
	current = self
	_build = _grid_steps()
	_build.pop_front().call()        # sizes the grid and its texture
	if not _spread:
		while not _build.is_empty():
			_build.pop_front().call()
	_build_fx()
	# a burning blade's swings light the ground in front of the swing
	var pl: Player = region.player
	if pl and pl.combat:
		pl.combat.attacked.connect(_on_swing)
	for m: ShaderMaterial in [builder.terrain_material, builder.lava_material]:
		if m:
			m.set_shader_parameter("elements_map", _tex)
			m.set_shader_parameter("elements_size", float(n) * CELL)


func _exit_tree() -> void:
	if current == self:
		current = null


# --------------------------------------------------------------------------
# the grid

func index(p: Vector2) -> int:
	var x := int(floor((p.x + half) / CELL))
	var z := int(floor((p.y + half) / CELL))
	if x < 0 or z < 0 or x >= n or z >= n:
		return -1
	return z * n + x


func center(i: int) -> Vector2:
	return Vector2((i % n + 0.5) * CELL - half, (i / n + 0.5) * CELL - half)


## The whole grid at once (tests, tools).
func _build_grid() -> void:
	for st: Callable in _grid_steps():
		st.call()


func _grid_steps() -> Array[Callable]:
	var steps: Array[Callable] = [_grid_begin]
	var rows := 10
	var total := int(ceil(float(builder.data.size) / CELL))
	for r in range(0, total, rows):
		steps.append(_grid_rows.bind(r, mini(r + rows, total)))
	steps.append(_grid_hollows)
	steps.append(_grid_plants)
	steps.append(_grid_finish)
	return steps


func _grid_begin() -> void:
	half = float(builder.data.size) * 0.5
	n = int(ceil(half * 2.0 / CELL))
	var count := n * n
	for a: PackedFloat32Array in [fuel, damp, heat, fire, scorch, melt, ice, slope_h, crust]:
		a.resize(count)
		a.fill(0.0)
	kind.resize(count)
	kind.fill(BARE)                  # nothing burns until its row is read
	hollow.resize(count)
	hollow.fill(0)
	_img = Image.create(n, n, false, Image.FORMAT_RGBA8)
	_tex.set_image(_img)



func _grid_rows(from: int, to: int) -> void:
	var d: Dictionary = builder.data
	var snow := float(d.get("snow", 0.0))
	var flora := str(d.get("flora", d.get("kit", "")))
	var st: Dictionary = d.settlement
	var wild := str(d.get("kit", "")) == "wild"
	for i in range(from * n, to * n):
		var c := center(i)
		var h := builder.height_at(c.x, c.y)
		slope_h[i] = h
		var k := LAND
		var molten := false
		for lv: Array in d.get("lava", []):
			molten = molten or c.distance_to(lv[0]) < float(lv[1])
		if molten:
			k = LAVA
			lava.append(i)
		elif h < RegionBuilder.SEA_LEVEL + 0.25:
			k = WATER
		elif builder.pond_at(c) >= 0:
			k = BARE                                # ice on a frozen lake
		elif builder.path_distance(c) < 1.4 or builder.sand_weight(c.x, c.y) > 0.5:
			k = BARE
		elif not wild and c.distance_to(st.center) < float(st.radius):
			k = BARE                                # the village's paved square
		else:
			var gx := Vector2(builder.height_at(c.x + 1.0, c.y) - builder.height_at(c.x - 1.0, c.y),
				builder.height_at(c.x, c.y + 1.0) - builder.height_at(c.x, c.y - 1.0))
			if gx.length() > 1.4:                  # a rock face, nothing grows on it
				k = BARE
		kind[i] = k
		if k == LAND:
			fuel[i] = 0.8 + 0.4 * (0.5 + 0.5 * builder.detail.get_noise_2d(c.x * 0.3, c.y * 0.3))
			if builder.is_burned(c):
				fuel[i] = 0.15                      # the old fire took most of it
				scorch[i] = 0.35
		damp[i] = clampf(snow, 0.0, 1.0)
		if flora == "fen":
			damp[i] = maxf(damp[i], 0.55)
		if k == LAND and h < RegionBuilder.SEA_LEVEL + 1.2:
			damp[i] = maxf(damp[i], 0.5)            # spray off the sea


## Hollows: lower than the ground round them, where rain pools.
func _grid_hollows() -> void:
	for i in kind.size():
		if kind[i] != LAND:
			continue
		var x := i % n
		var z := i / n
		if x < 3 or z < 3 or x >= n - 3 or z >= n - 3:
			continue
		var around := (slope_h[i - 3] + slope_h[i + 3] + slope_h[i - 3 * n] + slope_h[i + 3 * n]) * 0.25
		if slope_h[i] < around - 0.12:
			hollow[i] = 1


## Trees add fuel; every plant is known by its cell, so fire can take it.
func _grid_plants() -> void:
	for k: String in builder.foliage_xforms:
		if k.begins_with("Rock") or k.begins_with("Pebble"):
			continue
		var tree := k.contains("Tree") or k.contains("Pine")
		var xs: Array = builder.foliage_xforms[k]
		var cell := 40.0 if k.begins_with("Grass") else 400.0
		# the same split Foliage.scatter made, to find each instance again
		var counts := {}
		for t: Transform3D in xs:
			var key := Vector2i(floori(t.origin.x / cell + 0.5), floori(t.origin.z / cell + 0.5))
			var at := int(counts.get(key, 0))
			counts[key] = at + 1
			var mmi := builder.veg_node().get_node_or_null("%s_%d_%d" % [k, key.x, key.y]) as MultiMeshInstance3D if builder.veg_node() else null
			var i := index(Vector2(t.origin.x, t.origin.z))
			if i < 0:
				continue
			if tree and kind[i] == LAND:
				fuel[i] += TREE_FUEL
			if mmi:
				if not _plants.has(i):
					_plants[i] = []
				(_plants[i] as Array).append([mmi.multimesh, at, tree])


func _grid_finish() -> void:
	var d: Dictionary = builder.data
	var count := kind.size()
	# hearths: the waycamp's fire, ringed by stones it never leaps
	if str(d.get("kit", "")) == "wild":
		var hc := index(d.agora)
		if hc >= 0:
			hearths.append(hc)
			_hearth_at[hc] = d.agora
			for dz in range(-2, 3):
				for dx in range(-2, 3):
					var j := hc + dz * n + dx
					if j >= 0 and j < count:
						kind[j] = BARE
						fuel[j] = 0.0
			fire[hc] = 1.0
			burning[hc] = true
	ready_done = true
	_dirty = true
	_upload()
	_net_base = _img.get_data()     # the land as built, the same on every machine
	_net_sent = _net_base
	if Net.is_client():
		Net.request_elements()      # the fire as the host has it now


func _threshold(i: int, wet: float) -> float:
	var m := maxf(damp[i], wet)
	if melt[i] > 0.5:
		m *= 0.4          # the snow is gone here; the ground beneath is drier
	return IGNITE + 3.0 * m


# --------------------------------------------------------------------------
# lighting and putting out

## Sets the ground alight at `pos` (world), if there is anything to burn
## and it is dry enough for `power` (1 = a torch, 3 = lightning). True when
## it caught.
static func ignite_at(pos: Vector3, power := 1.0) -> bool:
	if current == null or not is_instance_valid(current):
		return false
	return current.ignite(current.to_land(pos), power)


## Water poured on the ground at `pos` (world) within `radius` metres: puts
## out the fire there with a hiss of steam. True when it met fire.
static func douse_at(pos: Vector3, radius := 2.0) -> bool:
	if current == null or not is_instance_valid(current):
		return false
	return current.douse(current.to_land(pos), radius)


func to_land(pos: Vector3) -> Vector2:
	var l := builder.root.global_transform.affine_inverse() * pos if builder.root and builder.root.is_inside_tree() else pos
	return Vector2(l.x, l.z)


func ignite(p: Vector2, power := 1.0) -> bool:
	var i := index(p)
	if i < 0 or kind[i] != LAND or fuel[i] <= 0.05 or fire[i] > 0.0:
		return false
	if Net.is_client():
		# the host's fire: ask, and draw it when the host's grid comes back
		if scorch[i] < 0.999:
			Net.request_ignite(p, power)
		return false
	heat[i] += power * 2.0
	if heat[i] < _threshold(i, Weather.wetness):
		warm[i] = true
		return false
	_light_cell(i, 0.35)
	return true


func douse(p: Vector2, radius: float) -> bool:
	var hit := false
	var r := int(ceil(radius / CELL))
	var c := index(p)
	if c < 0:
		return false
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var j := c + dz * n + dx
			if j < 0 or j >= fire.size() or hearths.has(j):
				continue
			if kind[j] == LAVA:
				crust[j] = 1.0
				_dirty = true
				_steam(center(j), true)
				hit = true
				continue
			if fire[j] > 0.0:
				_put_out(j, true)
				hit = true
			heat[j] = 0.0
			damp[j] = maxf(damp[j], 0.6)
	return hit


func _on_swing(_idx: int) -> void:
	var pl: Player = region.player
	if pl and pl.sword and pl.sword.burning:
		ignite_at(pl.global_position + pl.facing * 1.6, 1.2)


func _light_cell(i: int, strength: float) -> void:
	fire[i] = maxf(fire[i], strength)
	burning[i] = true
	warm.erase(i)


func _put_out(i: int, steam: bool) -> void:
	fire[i] = 0.0
	heat[i] = 0.0
	burning.erase(i)
	if steam:
		_steam(center(i))


func _steam(p: Vector2, big := false) -> void:
	if _steam_cd > 0.0 and not big:
		return
	_steam_cd = 0.35
	steam_puffs += 1
	var g := builder.ground(p) + (builder.root.global_position if builder.root else Vector3.ZERO)
	VFX.dust(get_parent(), g + Vector3.UP * 0.4, 2.4 if big else 1.4, Color(0.92, 0.93, 0.95))


# --------------------------------------------------------------------------
# the step

func _physics_process(delta: float) -> void:
	if not _build.is_empty():
		_build.pop_front().call()    # still reading the land, a slice a frame
		return
	_steam_cd = maxf(0.0, _steam_cd - delta)
	_acc += delta
	if _acc < TICK:
		return
	_acc -= TICK
	if Net.is_client():
		_client_step(TICK)
	else:
		step(TICK)


## A co-op client: the host steps the fire; here it only burns our own
## player and is drawn.
func _client_step(dt: float) -> void:
	_hurt(dt)
	_draw_fire()
	_upload_cd -= dt
	if _dirty and _upload_cd <= 0.0:
		_upload()


## One step of the simulation, `dt` seconds of it (tests call this).
func step(dt: float) -> void:
	var wet := Weather.wetness
	var wind := Foliage.wind()
	var wdir: Vector2 = Region.WIND_DIR.normalized()
	var temp := air_temperature()
	var lit: Array[int] = []
	for i: int in burning.keys():
		if hearths.has(i):
			_warm_round(i, 3)   # the camp's fire thaws the ground round its ring
			continue
		# rain knocks it down; a fire on the shore meets the sea
		var f := fire[i] - wet * DOUSE * dt
		if f <= 0.0:
			_put_out(i, true)
			continue
		f = minf(1.0, f + 0.9 * (1.0 - wet) * dt)   # rain holds it down
		fire[i] = f
		fuel[i] -= BURN_RATE * f * dt
		if fuel[i] <= 0.0:
			fuel[i] = 0.0
			burning.erase(i)
			fire[i] = 0.0
			scorch[i] = 1.0
			cells_burnt += 1
			_char_plants(i)
			_dirty = true
			continue
		if scorch[i] < 0.5 * f:
			scorch[i] = 0.5 * f
			_dirty = true
		_warm_round(i, MELT_RADIUS)
		var x := i % n
		var z := i / n
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dz == 0:
					continue
				var xx := x + dx
				var zz := z + dz
				if xx < 0 or zz < 0 or xx >= n or zz >= n:
					continue
				var j := zz * n + xx
				if kind[j] == WATER and f > 0.6:
					_steam(center(j))
				if kind[j] != LAND or fuel[j] <= 0.05 or fire[j] > 0.0:
					continue
				var dir := Vector2(dx, dz).normalized()
				# downwind it races, upwind it creeps; uphill it climbs faster
				var w := clampf(1.0 + wind * 0.9 * dir.dot(wdir), 0.15, 3.5)
				var up := clampf(1.0 + (slope_h[j] - slope_h[i]) / CELL * 1.5, 0.4, 2.5)
				var diag := 0.7 if dx != 0 and dz != 0 else 1.0
				heat[j] += f * SPREAD * w * up * diag * dt
				if heat[j] >= _threshold(j, wet):
					lit.append(j)
				else:
					warm[j] = true
	_lava_step(dt, wet, lit)
	for j in lit:
		_light_cell(j, 0.25)
	# heat bleeds away where nothing burns
	for j: int in warm.keys():
		heat[j] *= pow(0.55, dt)
		if heat[j] < 0.02:
			heat[j] = 0.0
			warm.erase(j)
	_freeze(temp, wet, dt)
	_hurt(dt)
	_draw_fire()
	_upload_cd -= dt
	if _dirty and _upload_cd <= 0.0:
		_upload()


## Lava heats what lies next to it (and may light it); rain on it hisses
## to steam and crusts it over, and dry, the crust slowly melts away.
func _lava_step(dt: float, wet: float, lit: Array[int]) -> void:
	if lava.is_empty():
		return
	var raining := wet > 0.3
	for i in lava:
		var before := crust[i]
		if raining:
			crust[i] = minf(1.0, crust[i] + wet * dt / 3.0)
		else:
			crust[i] = maxf(0.0, crust[i] - dt / LAVA_REMELT)
		if absf(crust[i] - before) > 0.0:
			_dirty = true
		var hot := 1.0 - crust[i]
		if hot <= 0.05:
			continue
		_warm_round(i, 1)
		var x := i % n
		var z := i / n
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				var xx := x + dx
				var zz := z + dz
				if xx < 0 or zz < 0 or xx >= n or zz >= n:
					continue
				var j := zz * n + xx
				if kind[j] != LAND or fuel[j] <= 0.05 or fire[j] > 0.0:
					continue
				heat[j] += LAVA_HEAT * hot * dt
				if heat[j] >= _threshold(j, wet):
					lit.append(j)
				else:
					warm[j] = true
	if raining:
		var i: int = lava[randi() % lava.size()]
		if crust[i] < 0.95:
			_steam(center(i))    # rain on molten rock


## True where the lava at `p` (land XZ) is molten, not crusted over.
func molten_at(p: Vector2) -> bool:
	var i := index(p)
	return i >= 0 and kind[i] == LAVA and crust[i] < 0.6


## Heat round a fire: the snow and ice within `r` cells melt.
func _warm_round(i: int, r: int) -> void:
	var x := i % n
	var z := i / n
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var xx := x + dx
			var zz := z + dz
			if xx < 0 or zz < 0 or xx >= n or zz >= n:
				continue
			var j := zz * n + xx
			if melt[j] < 1.0 and damp[j] > 0.0 and float(builder.data.get("snow", 0.0)) > 0.0:
				melt[j] = 1.0
				_dirty = true
			if ice[j] > 0.0:
				ice[j] = 0.0
				_dirty = true


## Air temperature here now, in degrees: the land's own (a snowy land is
## below freezing), colder at night.
func air_temperature() -> float:
	var d: Dictionary = builder.data
	var snow := float(d.get("snow", 0.0))
	var base := 16.0
	if d.has("temp"):
		base = float(d.temp)
	elif snow > 0.0:
		base = 2.0 - 10.0 * snow
	else:
		base = float({"ash": 19.0, "echo": 9.0}.get(str(d.get("dim", "")), 16.0))
	var h: float = region.hour() if region and region.has_method("hour") else 12.0
	var day := clampf(sin((h - 6.0) / 24.0 * TAU), -1.0, 1.0)
	return base + day * 4.5


## Below freezing, water lying in the hollows turns to ice; above, it thaws.
func _freeze(temp: float, wet: float, dt: float) -> void:
	var want := 1.0 if temp < 0.0 and wet > 0.25 else 0.0
	var rate := dt / 6.0      # a hollow freezes over in some seconds
	for i in hollow.size():
		if hollow[i] == 0 or kind[i] != LAND or fire[i] > 0.0:
			continue
		var v := move_toward(ice[i], want, rate)
		if v != ice[i]:
			ice[i] = v
			_dirty = true


## The flames hurt whatever stands in them.
func _hurt(dt: float) -> void:
	var p: Player = region.player
	if p and not p.dead:
		var i := index(to_land(p.global_position))
		var f := fire[i] if i >= 0 and not hearths.has(i) else 0.0
		var lp := to_land(p.global_position)
		var near_ground := absf(p.global_position.y - builder.height_at(lp.x, lp.y)) < 1.2
		if f > 0.3 and near_ground:
			player_burn = 1.5
		if near_ground and molten_at(lp):
			player_burn = 2.0
			p.stats.damage(LAVA_DPS * dt, true)
		if p.traversal.swimming or Weather.wetness > 0.6:
			if player_burn > 0.0:
				_steam(to_land(p.global_position))
			player_burn = 0.0
		if player_burn > 0.0:
			player_burn -= dt
			p.stats.damage(BURN_DPS * dt * maxf(f, 0.5), true)
	if Net.is_client():
		return    # the host's flames burn the host's enemies and beasts
	for e: Node in get_tree().get_nodes_in_group(&"combatant"):
		if e == p or not (e is Node3D) or not e.has_method("take_hit"):
			continue
		if e.is_in_group(&"net_player"):
			continue  # each player burns on their own machine
		var i := index(to_land((e as Node3D).global_position))
		if i >= 0 and fire[i] > 0.3 and not hearths.has(i):
			# no source: flames are nobody's blow, nothing turns to chase them
			var h := Hit.make(BURN_DPS * dt * fire[i], Hit.Kind.LIGHT, null, Vector3.ZERO, 0.0)
			h.point = (e as Node3D).global_position
			e.take_hit(h)


## A burnt-out cell: its grass and brush are gone, its trees stand black.
func _char_plants(i: int) -> void:
	for pl: Array in _plants.get(i, []):
		var mm: MultiMesh = pl[0]
		var k: int = pl[1]
		if k >= mm.instance_count:
			continue
		if pl[2]:
			mm.set_instance_custom_data(k, Color(0.16, 0.14, 0.13, 1.0))
		else:
			var t := mm.get_instance_transform(k)
			mm.set_instance_transform(k, Transform3D(t.basis.scaled(Vector3.ONE * 0.001), t.origin))
	_plants.erase(i)


var _upload_cd := 0.0


func _upload() -> void:
	_dirty = false
	_upload_cd = 0.5    # the ground's look changes slowly; twice a second will do
	for i in fire.size():
		_img.set_pixel(i % n, i / n, Color(scorch[i], melt[i], ice[i], crust[i]))
	# the drawn pool runs past its last lava cell: carry the crust a cell
	# further, so the texture's blending doesn't leave a molten rim
	for i in lava:
		for j in [i - 1, i + 1, i - n, i + n, i - n - 1, i - n + 1, i + n - 1, i + n + 1]:
			if j >= 0 and j < fire.size() and kind[j] != LAVA:
				var px := _img.get_pixel(j % n, j / n)
				px.a = maxf(px.a, crust[i])
				_img.set_pixel(j % n, j / n, px)
	_tex.update(_img)
	_lava_glow()


## Each pool's glow follows how much of it is still molten: a crusted
## pool barely lights the rocks around it.
func _lava_glow() -> void:
	var pools: Array = builder.data.get("lava", [])
	var glows: Array[OmniLight3D] = builder.lava_glows
	for k in mini(pools.size(), glows.size()):
		if not is_instance_valid(glows[k]):
			continue
		var sum := 0.0
		var count := 0
		for i in lava:
			if center(i).distance_to(pools[k][0]) < float(pools[k][1]):
				sum += crust[i]
				count += 1
		var hot := 1.0 - (sum / count if count > 0 else 0.0)
		glows[k].light_energy = 0.12 + 1.28 * hot


# --------------------------------------------------------------------------
# the look: flame billboards, a pall of smoke and the light of the fire

func _build_fx() -> void:
	var sh := preload("res://shaders/flame.gdshader")
	_flames = _fx_layer("Flames", sh, Vector2(1.7, 2.4), 0.0)
	_smoke = _fx_layer("Smoke", sh, Vector2(4.5, 4.5), 1.0)
	_light = OmniLight3D.new()
	_light.name = "FireLight"
	_light.light_color = Color(1.0, 0.55, 0.22)
	_light.omni_range = 18.0
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	_draw_fire()


func _fx_layer(nm: String, sh: Shader, size: Vector2, smoke: float) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = size
	q.center_offset = Vector3(0, size.y * 0.5, 0)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("smoke", smoke)
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = MAX_FLAMES
	mm.visible_instance_count = 0
	var mmi := MultiMeshInstance3D.new()
	mmi.name = nm
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


func _draw_fire() -> void:
	if _flames == null:
		return
	var off := builder.root.global_position if builder.root and builder.root.is_inside_tree() else Vector3.ZERO
	var fm := _flames.multimesh
	var sm := _smoke.multimesh
	var k := 0
	var sum := Vector3.ZERO
	var total := 0.0
	for i: int in burning:
		if k >= MAX_FLAMES:
			break
		var c := center(i)
		var f := fire[i]
		var jit := Vector2(sin(i * 12.9898), cos(i * 78.233)) * 0.5
		if _hearth_at.has(i):
			c = _hearth_at[i]
			jit = Vector2.ZERO
		var g := Vector3(c.x + jit.x, builder.height_at(c.x + jit.x, c.y + jit.y) - 0.1, c.y + jit.y) + off
		var s := lerpf(0.45, 1.25, f) * (1.8 if fuel[i] > TREE_FUEL else 1.0)
		var phase := fmod(i * 0.618, 1.0)
		fm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * s), g))
		fm.set_instance_custom_data(k, Color(f, phase, 0, 1))
		sm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.7, 1.4, f)), g + Vector3.UP * 2.2 * s))
		sm.set_instance_custom_data(k, Color(f, phase, 0, 1))
		sum += g * f
		total += f
		k += 1
	fm.visible_instance_count = k
	sm.visible_instance_count = k
	if total > 0.0:
		_light.global_position = sum / total + Vector3.UP * 2.0
		_light.light_energy = clampf(total * 0.2, 0.5, 1.8)
		_light.omni_range = clampf(8.0 + sqrt(total) * 2.0, 8.0, 20.0)
	else:
		_light.light_energy = 0.0


# --------------------------------------------------------------------------
# what the feet feel

## What the ground is at `pos` as the elements have left it: &"ice" where
## a hollow froze, &"ash" where fire went, &"mud" where snow melted; &""
## when the elements have not changed it (the land's own kind stands).
func ground_kind(pos: Vector3) -> StringName:
	var lp := to_land(pos)
	var i := index(lp)
	if i < 0 or kind[i] != LAND:
		return &""
	if absf(pos.y - builder.height_at(lp.x, lp.y)) > 0.3:
		return &""
	if ice[i] > 0.5:
		return &"ice"
	if scorch[i] > 0.6:
		return &"ash"
	if melt[i] > 0.5:
		return &"mud"
	return &""


func burning_count() -> int:
	return burning.size() - hearths.size()


# --------------------------------------------------------------------------
# co-op: the host's fire, sent to the clients

var _net_base := PackedByteArray()    # the ground texture as built
var _net_sent := PackedByteArray()    # ... as last sent to everyone
var _net_fires := PackedByteArray()


## Host: what changed since the last call, as [rows (zstd), raw size,
## fires], or [] when nothing did.
func net_delta() -> Array:
	if _dirty:
		_upload()
	var rows := _rows_unlike(_net_sent)
	var fires := _fire_bytes()
	if rows.is_empty() and fires == _net_fires:
		return []
	_net_sent = _img.get_data()
	_net_fires = fires
	return _net_pack(rows, fires)


## Host: everything that differs from the land as built, for a client
## arriving (or catching up).
func net_full() -> Array:
	if _dirty:
		_upload()
	return _net_pack(_rows_unlike(_net_base), _fire_bytes())


func _net_pack(rows: PackedByteArray, fires: PackedByteArray) -> Array:
	return [rows.compress(FileAccess.COMPRESSION_ZSTD), rows.size(), fires]


## The texture's rows unlike `ref`: [u16 row, n RGBA8 pixels] each.
func _rows_unlike(ref: PackedByteArray) -> PackedByteArray:
	var data := _img.get_data()
	var w := n * 4
	var out := PackedByteArray()
	var head := PackedByteArray()
	head.resize(2)
	for z in n:
		var row := data.slice(z * w, (z + 1) * w)
		if ref.size() == data.size() and row == ref.slice(z * w, (z + 1) * w):
			continue
		head.encode_u16(0, z)
		out.append_array(head)
		out.append_array(row)
	return out


## Every burning cell: [u16 cell, u8 strength] each.
func _fire_bytes() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(burning.size() * 3)
	var o := 0
	for i: int in burning:
		b.encode_u16(o, i)
		b[o + 2] = clampi(ceili(fire[i] * 255.0), 1, 255)
		o += 3
	return b


## Client: the host's grid. The ground rows are taken as sent; the cells
## burning are exactly the ones listed. Burnt-out cells char their plants,
## put-out ones steam, and newly crusted lava hisses.
func net_apply(land: String, rows_z: PackedByteArray, raw: int, fires: PackedByteArray) -> void:
	if not ready_done or land != str(region.get(&"region_id")) or n * n > 65536:
		return
	var w := n * 4
	if raw < 0 or raw > n * (w + 2) or raw % (w + 2) != 0 or fires.size() % 3 != 0:
		return
	var rows := rows_z.decompress(raw, FileAccess.COMPRESSION_ZSTD) if raw > 0 else PackedByteArray()
	if rows.size() != raw:
		return
	var hiss := -1
	for o in range(0, raw, w + 2):
		var z := rows.decode_u16(o)
		if z >= n:
			continue
		for x in n:
			var i := z * n + x
			var b := o + 2 + x * 4
			var sc := rows[b] / 255.0
			if sc >= 0.999 and scorch[i] < 0.999 and kind[i] == LAND:
				cells_burnt += 1       # burnt out on the host
				_char_plants(i)
			scorch[i] = sc
			melt[i] = rows[b + 1] / 255.0
			ice[i] = rows[b + 2] / 255.0
			if kind[i] == LAVA:
				var c := rows[b + 3] / 255.0
				if c > crust[i] + 0.3:
					hiss = i
				crust[i] = c
	if hiss >= 0:
		_steam(center(hiss), true)
	var now := {}
	for o in range(0, fires.size(), 3):
		var i := fires.decode_u16(o)
		if i >= fire.size():
			continue
		now[i] = true
		fire[i] = fires[o + 2] / 255.0
	for i: int in burning:
		if not now.has(i):
			fire[i] = 0.0
			if scorch[i] < 0.999:
				_steam(center(i))      # put out, not burnt out
	burning = now
	_dirty = true
