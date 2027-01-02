class_name RawanduzCourt
extends Node3D
## The larger houses of Rawanduz: the Mir's court with its tower and mint, the
## mosque, the caravans' yard by the west gate, and the covered bazaar between.
## A citadel and a mint are written of; what they looked like is made up here
## from other hill courts of that time (docs/HISTORY.md).

const TIMBER := RawanduzTown.TIMBER

var town: RawanduzTown


func _init(t: RawanduzTown) -> void:
	town = t
	name = "GreatHouses"


func build() -> void:
	_court()
	_mint()
	_mosque()
	_serai()
	_bazaar()


## A walled yard with a tower, and a house of two storeys round an open hall.
func _court() -> void:
	var c := Vector3(town.COURT.x, RawanduzLand.HEAD + 4.0, town.COURT.y)
	var m := EraMason.new(self, "Court", c)
	var w := town.COURT_SIZE.x * 0.5
	var d := town.COURT_SIZE.y * 0.5
	for e: Array in [[Vector2(-w, -d), Vector2(w, -d)], [Vector2(-w, d), Vector2(-w, -d)], [Vector2(w, d), Vector2(-w, d)], [Vector2(w, -d), Vector2(w, -3.6)], [Vector2(w, 3.6), Vector2(w, d)]]:
		town.yard_wall(m, c, e[0], e[1], 4.4)
	# the house along the west side: two blocks, the open hall between, a gallery over it
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(-10.4, 1.3, s * 7.4 + 3.0), Vector3(8.4, 3.8, 7.0))
		m.box("plaster", Vector3(-10.4, 5.0, s * 7.4 + 3.0), Vector3(8.3, 3.6, 6.9))
		m.box("roof", Vector3(-10.4, 6.98, s * 7.4 + 3.0), Vector3(9.2, 0.36, 7.8))
		for k in 7:
			m.box("wood", Vector3(-10.4, 6.7, s * 7.4 + 3.0 - 3.0 + k), Vector3(9.8, 0.17, 0.17), 0.0, false, TIMBER)
		for y: float in [1.7, 5.0]:
			for z: float in [-1.7, 1.7]:
				m.box("dark", Vector3(-6.16, y, s * 7.4 + 3.0 + z), Vector3(0.12, 1.2, 0.72), 0.0, false)
				m.box("wood", Vector3(-6.10, y + 0.7, s * 7.4 + 3.0 + z), Vector3(0.14, 0.14, 1.0), 0.0, false, TIMBER)
	m.box("stone", Vector3(-14.2, 3.2, 3.0), Vector3(0.9, 7.6, 8.0))
	m.box("stone", Vector3(-10.0, 0.18, 3.0), Vector3(8.4, 0.5, 7.8))
	m.box("stone", Vector3(-5.4, 0.02, 3.0), Vector3(1.0, 0.36, 7.8))
	m.box("roof", Vector3(-10.4, 6.96, 3.0), Vector3(9.0, 0.34, 8.0))
	for z: float in [-2.2, 0.0, 2.2]:
		m.box("wood", Vector3(-6.2, 3.5, 3.0 + z), Vector3(0.3, 6.4, 0.3), 0.0, true, TIMBER)
		m.box("wood", Vector3(-6.2, 6.5, 3.0 + z), Vector3(0.36, 0.28, 1.3), 0.0, false, TIMBER)
	m.box("red_cloth", Vector3(-10.4, 0.45, 3.0), Vector3(4.8, 0.03, 5.6), 0.0, false)
	m.box("ochre_cloth", Vector3(-10.4, 0.46, 3.0), Vector3(4.2, 0.03, 5.0), 0.0, false)
	m.box("blue_cloth", Vector3(-10.4, 0.47, 3.0), Vector3(3.8, 0.03, 4.6), 0.0, false)
	for z: float in [-1.6, 0.0, 1.6]:
		m.box("ochre_cloth" if z == 0.0 else "red_cloth", Vector3(-13.3, 0.62, 3.0 + z), Vector3(0.7, 0.34, 1.3), 0.0, false)
	# the square tower over the yard's south-west corner
	m.box("stone", Vector3(-12.4, 5.2, 15.4), Vector3(6.4, 13.6, 6.4))
	m.box("roof", Vector3(-12.4, 12.1, 15.4), Vector3(7.0, 0.3, 7.0))
	for i in 12:
		var a := i / 12.0 * 4.0
		var on := fposmod(a, 1.0) * 6.0 - 3.0 + 0.5
		var q: Vector2 = [Vector2(on, -3.1), Vector2(3.1, on), Vector2(-on, 3.1), Vector2(-3.1, -on)][int(a)]
		m.box("stone", Vector3(-12.4 + q.x, 12.7, 15.4 + q.y), Vector3(0.95, 1.0, 0.95), 0.0, false)
	for q: Array in [[Vector3(-12.4, 8.6, 12.14), 0.0], [Vector3(-9.14, 8.6, 15.4), PI * 0.5], [Vector3(-9.14, 4.6, 15.4), PI * 0.5]]:
		m.box("dark", q[0], Vector3(0.6, 1.1, 0.12), q[1], false)
	# steps up to the wall over the gate
	m.stairs("stone", Vector3(13.6, 0, 16.0), Vector3(14.6, 4.3, 6.4), 1.5)
	m.done()
	var g := EraMason.new(self, "CourtGate")
	town.gateway(g, town.COURT + Vector2(w, 0), PI * 0.5, 5.8)
	g.done()
	for q: Array in [["banner", 9.0, -12.0, 0.3], ["arms_rack", 13.0, -9.0, -PI * 0.5], ["arms_rack", 13.0, -11.6, -PI * 0.5], ["field_gun", 7.0, 9.0, -1.2], ["big_jar", -5.0, -9.2, 0.0], ["big_jar", -4.2, -9.6, 1.0], ["log_seat", 4.0, -14.6, 0.0], ["trough", 8.6, 15.8, PI * 0.5]]:
		town.thing(self, q[0], town.COURT + Vector2(q[1], q[2]), q[3])
	town.spots.court = c + Vector3(9.0, 0, 0)
	town.spots.court_gate = c + Vector3(w + 4.4, 0, 0)
	town.spots.hall = c + Vector3(-4.0, 0, 3.0)
	town.spots.hall_seat = c + Vector3(-11.6, 0.45, 3.0)


## The mint against the court's north wall: one vaulted room, a bench, a screw
## press, blanks and dies.
func _mint() -> void:
	var c := Vector3(town.COURT.x - 6.0, RawanduzLand.HEAD + 4.0, town.COURT.y - 14.4)
	var m := EraMason.new(self, "Mint", c)
	m.box("stone", Vector3(0, 1.0, -3.0), Vector3(8.0, 3.6, 0.7))
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * 3.7, 1.0, 0), Vector3(0.7, 3.6, 6.4))
		m.box("stone", Vector3(s * 2.4, 1.0, 3.0), Vector3(3.2, 3.6, 0.7))
	m.box("stone", Vector3(0, 2.5, 3.0), Vector3(1.8, 0.8, 0.7), 0.0, false)
	m.turned("plaster", Vector3(0, 2.7, 0), PackedVector2Array([Vector2(4.5, 0.0), Vector2(4.2, 0.7), Vector2(3.0, 1.7), Vector2(1.2, 2.3), Vector2(0.02, 2.4)]), 20, false, false, Color(0.95, 0.92, 0.88))
	m.turned("plaster", Vector3(0, 2.7, 0), PackedVector2Array([Vector2(3.9, 0.0), Vector2(2.8, 1.4), Vector2(0.02, 2.1)]), 20, true, false, Color(0.7, 0.66, 0.62))
	m.box("floor", Vector3(0, 0.0, 0), Vector3(7.0, 0.1, 5.6), 0.0, true)
	m.done()
	for q: Array in [["coin_press", -1.2, -1.0, 0.0], ["bench", 1.8, -1.9, 0.0], ["basin", 2.6, 0.8, 0.0], ["charcoal", -2.7, 1.6, 0.6]]:
		var t := town.thing(self, q[0], Vector2(c.x + q[1], c.z + q[2]), q[3])
		t.position.y = c.y + 0.05
	town.spots.mint = c + Vector3(0, 0.05, 1.0)
	town.spots.mint_door = c + Vector3(0, 0, 4.6)


func _mosque() -> void:
	var c := town.at(town.MOSQUE)
	var m := EraMason.new(self, "Mosque", c)
	const W := 13.0
	const D := 8.0
	const H := 4.4
	m.box("stone", Vector3(0, H * 0.5 - 0.6, -D * 0.5), Vector3(W, H + 1.2, 0.8))
	for s: float in [-1.0, 1.0]:
		m.box("stone", Vector3(s * W * 0.5, H * 0.5 - 0.6, 0), Vector3(0.8, H + 1.2, D))
		m.box("stone", Vector3(s * (W * 0.25 + 0.55), H * 0.5 - 0.6, D * 0.5), Vector3(W * 0.5 - 1.1, H + 1.2, 0.8))
	m.box("stone", Vector3(0, H - 0.6, D * 0.5), Vector3(2.4, 1.2, 0.8))
	m.box("roof", Vector3(0, H + 0.2, 1.6), Vector3(W + 0.8, 0.4, D + 4.2))
	for i in 12:
		m.box("wood", Vector3(-W * 0.5 + 0.6 + i * (W - 1.2) / 11.0, H - 0.1, 1.6), Vector3(0.18, 0.2, D + 4.6), 0.0, false, TIMBER)
	for i in 5:                                     # a porch of posts before the door
		m.box("wood", Vector3(-5.6 + i * 2.8, H * 0.5, D * 0.5 + 3.2), Vector3(0.26, H, 0.26), 0.0, true, TIMBER)
		m.box("wood", Vector3(-5.6 + i * 2.8, H - 0.35, D * 0.5 + 3.2), Vector3(1.0, 0.24, 0.30), 0.0, false, TIMBER)
	for x: float in [-3.0, 3.0]:
		m.box("wood", Vector3(x, H * 0.5, 0), Vector3(0.28, H, 0.28), 0.0, true, TIMBER)
	m.turned("plaster", Vector3(-1.0, 0.0, D * 0.5 - 0.42), PackedVector2Array([Vector2(0.7, 0.0), Vector2(0.7, 1.9), Vector2(0.4, 2.4), Vector2(0.05, 2.6)]), 12, true, false, Color.WHITE, -PI, 0.0)
	m.box("plaster", Vector3(0, 0.02, 1.6), Vector3(W - 0.8, 0.08, D + 3.4), 0.0, false, Color(0.85, 0.82, 0.78))
	for i in 6:
		m.box("felt" if i % 2 == 0 else "blue_cloth", Vector3(-4.6 + i * 1.8, 0.08, -0.4), Vector3(1.4, 0.03, 5.6), 0.0, false)
	# a round minaret with a gallery of wood
	var t := Vector3(W * 0.5 - 1.0, 0, -D * 0.5 - 1.6)
	m.turned("stone", t - Vector3(0, 1.2, 0), PackedVector2Array([Vector2(1.5, 0.0), Vector2(1.4, 5.0), Vector2(1.1, 5.4), Vector2(1.0, 12.4), Vector2(1.5, 12.8), Vector2(1.5, 13.1), Vector2(0.02, 13.12)]), 16, false, true)
	m.turned("stone", t + Vector3(0, 11.9, 0), PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.62, 2.2), Vector2(0.85, 2.3), Vector2(0.02, 3.7)]), 14)
	m.done()
	town.spots.mosque = c + Vector3(0, 0, D * 0.5 + 5.4)


## The caravans' yard: stalls round it, mules, bales.
func _serai() -> void:
	var c := town.at(town.SERAI)
	var m := EraMason.new(self, "Serai", c)
	for e: Array in [[Vector2(-10, -8), Vector2(-3, -8)], [Vector2(3, -8), Vector2(10, -8)], [Vector2(-10, 8), Vector2(-10, -8)], [Vector2(10, 8), Vector2(-10, 8)], [Vector2(10, -8), Vector2(10, 8)]]:
		town.yard_wall(m, c, e[0], e[1], 3.0)
	for i in 6:
		m.box("wood", Vector3(-9.0 + i * 3.6, 1.3, 4.2), Vector3(0.24, 3.2, 0.24), 0.0, true, TIMBER)
	m.box("roof", Vector3(0, 3.05, 6.0), Vector3(19.6, 0.3, 4.4))
	m.done()
	for q: Array in [["hay", -7.6, 6.0, 0.4], ["trough", 0.0, 6.4, 0.0], ["mule_pack", 5.0, -3.0, 0.4], ["mule_pack", 6.6, -2.0, 1.4], ["wool", -6.0, -4.0, 0.0], ["grain_sack", 7.6, 1.0, 0.0], ["grain_sack", 8.0, 1.8, 0.6], ["baggage", -6.8, 0.6, 1.2], ["cart", 2.4, 0.4, 0.8]]:
		town.thing(self, q[0], town.SERAI + Vector2(q[1], q[2]), q[3])
	town.spots.serai = c + Vector3(0, 0, -4.0)


## Stalls down both sides of the high street below the crossing, poles and
## matting over it: a smith, a saddler, a dyer, copper, grain, a tea man.
func _bazaar() -> void:
	var a := RawanduzLand.HIGH_STREET[0] + Vector2(12, -2.6)
	var b := RawanduzLand.HIGH_STREET[2] + Vector2(-5, 2.0)
	var dir := (b - a).normalized()
	var out := Vector2(-dir.y, dir.x)
	var yaw := atan2(dir.x, dir.y)
	var m := EraMason.new(self, "Bazaar")
	var n := 8
	var step := a.distance_to(b) / n
	for i in n:
		var mid := a + dir * step * (i + 0.5)
		for s: float in [-1.0, 1.0]:
			var p := mid + out * s * 2.3
			var y := town.land.height(p.x, p.y)
			m.box("wood", Vector3(p.x, y + 1.5, p.y), Vector3(0.18, 3.2, 0.18), yaw, true, TIMBER)
			# the counter: a clay bench before each shop
			var q := mid + dir * step * 0.5 + out * s * 2.55
			m.box("plaster", Vector3(q.x, town.land.height(q.x, q.y) + 0.3, q.y), Vector3(0.9, 0.7, step * 0.62), yaw, true)
		var h := town.land.height(mid.x, mid.y)
		m.box("wood", Vector3(mid.x, h + 3.0, mid.y), Vector3(5.6, 0.16, 0.16), yaw, false, TIMBER)
		if i % 3 != 2:                               # light falls in through the gaps
			m.box("straw", Vector3(mid.x + dir.x * step * 0.5, h + 3.14, mid.y + dir.y * step * 0.5), Vector3(5.4, 0.06, step * 0.9), yaw, false, Color.WHITE, Vector2(0, 0.03 * sin(i * 2.0)))
	m.done()
	var goods := ["copper_pot", "basket_of_apples", "saddle_bag", "grain_sack", "dyed_wool", "water_jar", "halter", "copper_pot", "basket", "quilts", "dyed_wool", "big_jar", "bundle", "powder_flask", "copper_pot", "grain_sack"]
	for i in goods.size():
		var s := -1.0 if i % 2 == 0 else 1.0
		var on := a + dir * step * (i / 2 + 0.5 + 0.5 + 0.18 * sin(i * 3.0)) + out * s * 2.55
		town.thing(self, goods[i], on, i * 1.3, 0.8, 0.64)
	town.spots.bazaar = town.at((a + b) * 0.5)
	town.spots.saddler = town.at(a + dir * step * 3.0 + out * 1.4)
	town.spots.dyer = town.at(a + dir * step * 5.0 - out * 1.4)
