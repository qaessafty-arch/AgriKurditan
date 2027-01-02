class_name EraYard
extends Node3D
## Fills the yards of a place with what people have about them: against the
## walls, before the doors, in the open. Everything within a patch is one mesh
## (EraMason.thing), so that a full yard costs little more to draw than one jar.

const PATCH := 44.0
## name -> [room it needs, solid height (0: walk over it)]
const NEEDS := {
	"dung_fuel": [0.6, 0.8], "firewood": [0.6, 0.6], "big_jar": [0.45, 1.0], "water_jar": [0.25, 0.0], "basket": [0.3, 0.0], "basket_of_apples": [0.3, 0.0],
	"broom": [0.2, 0.0], "forks": [0.35, 0.0], "hen_house": [0.6, 0.6], "trough": [0.9, 0.5], "chopping_block": [0.6, 0.0], "airing": [1.1, 0.0], "washing": [1.8, 0.0],
	"churn": [0.9, 0.0], "cooking": [0.8, 0.0], "grinding": [0.9, 0.0], "bread_board": [0.7, 0.0], "wool": [0.7, 0.0], "stone_heap_low": [0.7, 0.4], "timber_pile": [1.4, 0.5],
	"cart": [1.7, 1.0], "plough": [1.2, 0.0], "tether": [0.9, 0.0], "grain_sack": [0.35, 0.0], "copper_pot": [0.35, 0.0], "millstone": [0.4, 0.0], "straw_bundle": [0.3, 0.0],
	"sitting_rug": [1.5, 0.0], "stacked_arms": [0.7, 0.0], "baggage": [1.5, 0.9], "drums": [0.8, 0.0], "hung_skins": [1.1, 0.0], "hay": [1.2, 1.0], "log_seat": [0.9, 0.0], "basin": [0.35, 0.0], "ladle": [0.3, 0.0], "quilts": [0.6, 0.0], "powder_keg": [0.3, 0.0], "tent": [1.7, 1.6], "black_tent": [2.4, 1.6], "water_skin": [0.35, 0.0], "arms_rack": [0.8, 0.0], "saddle_bag": [0.4, 0.0], "bundle": [0.35, 0.0], "loom": [1.0, 0.0], "cradle": [0.6, 0.0], "arrow_sheaves": [0.6, 0.0],
}
const WALL := ["dung_fuel", "firewood", "big_jar", "big_jar", "water_jar", "basket", "broom", "forks", "grain_sack", "firewood", "copper_pot", "basket_of_apples", "straw_bundle", "stone_heap_low"]
const OPEN := ["chopping_block", "airing", "churn", "grinding", "bread_board", "wool", "tether", "hen_house", "trough", "washing", "cooking", "timber_pile", "sitting_rug"]

var land: EraLand
var wear: EraWear
var _patches := {}
var _body: StaticBody3D
var count := 0


## How far a phone draws what lies about; less where houses stand before it.
var phone_reach := 52.0


func _init(l: EraLand, w: EraWear, called := "Yards") -> void:
	land = l
	wear = w
	name = called
	_body = StaticBody3D.new()
	_body.name = "Body"
	add_child(_body)


## One thing at `p`, if there is room. `sure` puts it whatever is there.
func put(kind: String, p: Vector2, yaw := 0.0, size := 1.0, sure := false) -> bool:
	var need: Array = NEEDS[kind]
	var r: float = need[0] * size
	if not sure and not wear.room(p, r * 0.8):
		return false
	var key := Vector2i(floori(p.x / PATCH), floori(p.y / PATCH))
	if not _patches.has(key):
		var m := EraMason.new(self, "Patch")
		m.seen = Settings.phone_value(phone_reach, Settings.quality_value(60.0, 95.0, 130.0, 170.0)) + PATCH * 0.7
		m.root.position = Vector3((key.x + 0.5) * PATCH, 0, (key.y + 0.5) * PATCH)      # the distance is measured to it
		m.root.position.y = land.height(m.root.position.x, m.root.position.z)
		_patches[key] = m
	var here: EraMason = _patches[key]
	here.thing(kind, Vector3(p.x, land.height(p.x, p.y) - 0.015, p.y) - here.root.position, yaw, size)
	wear.keep(p, r)
	wear.spot(p, r + 0.9, 1, 0.55)
	if kind in ["hay", "straw_bundle", "tether", "trough", "hen_house", "forks"]:
		wear.spot(p, r + 1.6, 2, 0.8)
	if float(need[1]) > 0.0:
		var s := CylinderShape3D.new()
		s.radius = r * 0.62
		s.height = float(need[1]) * size
		var cs := CollisionShape3D.new()
		cs.shape = s
		cs.position = Vector3(p.x, land.height(p.x, p.y) + s.height * 0.5, p.y)
		_body.add_child(cs)
	count += 1
	return true


## The front of a house `size` wide and deep at `at`, turned by `yaw`; its
## door is at `door`. `full`, 0 .. 1: how much they own.
func house(at: Vector2, size: Vector2, yaw: float, door: Vector2, number: int, full := 0.7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 131 + 7
	var out := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(cos(yaw), -sin(yaw))
	var d := (door - at).dot(side)
	wear.line(door, door + out * 2.6, 1.0, 0, 0.75)
	wear.keep(door + out * 1.0, 0.75)
	var x := -size.x * 0.5 + 0.45
	while x < size.x * 0.5 - 0.3:
		if absf(x - d) > 0.95 and rng.randf() < full * 0.75:
			var kind: String = WALL[rng.randi() % WALL.size()]
			put(kind, at + side * x + out * (size.y * 0.5 + 0.30 + float(NEEDS[kind][0]) * 0.75), yaw + (0.0 if kind in ["broom", "forks"] else rng.randf_range(-0.5, 0.5)), rng.randf_range(0.88, 1.1))
			x += float(NEEDS[kind][0]) * 1.5
		x += 0.45
	for i in 2:
		if rng.randf() < full * 0.8:
			var kind: String = OPEN[rng.randi() % OPEN.size()]
			var p := at + side * (d + (2.3 + rng.randf()) * (1.0 if i == 0 else -1.0)) + out * (size.y * 0.5 + rng.randf_range(2.2, 3.6))
			put(kind, p, yaw + rng.randf_range(-0.6, 0.6))


## `n` of `kinds` strewn between `r0` and `r1` metres of `middle`.
func strew(kinds: Array, middle: Vector2, r0: float, r1: float, n: int, number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	for i in n:
		for tries in 6:
			var p := middle + Vector2.from_angle(rng.randf() * TAU) * lerpf(r0, r1, sqrt(rng.randf()))
			if put(kinds[i % kinds.size()], p, rng.randf() * TAU, rng.randf_range(0.9, 1.1)):
				break


func done() -> void:
	if OS.has_feature("editor"):
		print_verbose("%s: %d things" % [name, count])
	for key: Vector2i in _patches:
		var m: EraMason = _patches[key]
		m.done()
		(m.root.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Settings.as_phone else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_patches.clear()
