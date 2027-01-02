class_name Gaits
extends RefCounted
## How the people of Rojan walk, run and stand: recorded from real people
## (assets/characters/moves, made by tools/assets/build_moves.py). Every gait is one cycle
## in one second from the same foot, so all of them stay in step while they
## are blended; the pace then comes from the length of the stride.

const MOVES := "res://assets/characters/moves/moves.glb"
## [ground speed, clip, metres in one cycle (two steps)]
const MEN := [[0.0, &"Idle", 0.0], [1.35, &"M_Walk", 1.56], [2.05, &"M_WalkFast", 1.88], [3.3, &"M_Run", 2.46], [5.8, &"M_RunFast", 3.65], [7.2, &"M_Sprint", 4.31]]
const WOMEN := [[0.0, &"Idle", 0.0], [1.35, &"W_Walk", 1.50], [2.05, &"M_WalkFast", 1.88], [3.3, &"W_Run", 2.74], [5.8, &"M_RunFast", 3.65], [7.2, &"M_Sprint", 4.31]]
## The same paces with a wound: one leg spared, the body bent over it. A
## sprint stays a sprint; whoever can still do that forgets the pain.
const HURT := [[0.0, &"Idle", 0.0], [1.35, &"H_Walk", 1.44], [2.05, &"H_Walk", 1.44], [3.3, &"H_Run", 2.40], [5.8, &"M_RunFast", 3.65], [7.2, &"M_Sprint", 4.31]]
## Below this share of their health people limp; above the second they stop
## (apart, so that nobody flickers between the two).
const LIMPS := 0.3
const MENDED := 0.4
## Clips that take the place of the library's own. Villagers look about them
## now and then; fighters do not, or their heads would turn while they aim.
const INSTEAD := {&"Idle": &"M_Idle", &"Idle_Talking": &"M_Talk"}
const INSTEAD_VILLAGE := {&"Idle": &"M_Stand", &"Idle_Talking": &"M_Talk"}
## The library's idle under another name: its closed fingers hold a gun.
const FIST := &"Idle_Fist"
const SLOWEST := 0.45          ## cycles a second: below this the feet slide a little
const FASTEST := 2.1

static var _libs := {}


## The animation library with the recorded clips in it, made once for the
## fighters and once for the villagers.
static func library(from: AnimationLibrary, outfit: String, man := false) -> AnimationLibrary:
	var village := outfit.begins_with("villager")
	var key := [village, man]
	if _libs.has(key):
		return _libs[key]
	var lib := AnimationLibrary.new()
	_libs[key] = lib
	for n in from.get_animation_list():
		lib.add_animation(FIST if n == &"Idle" else n, from.get_animation(n))
	var scene := (load(MOVES) as PackedScene).instantiate()
	var ap := scene.get_node("AnimationPlayer") as AnimationPlayer
	for n in ap.get_animation_list():
		var a := ap.get_animation(n)
		a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(n, Footing.settle(a) if man else a)
	scene.free()
	var instead := INSTEAD_VILLAGE if village else INSTEAD
	for n: StringName in instead:
		if lib.has_animation(n):
			lib.remove_animation(n)
		lib.add_animation(n, lib.get_animation(instead[n]))
	return lib


static func of(m: CharacterModel) -> Array:
	if not FieldClothes.is_field(m.outfit):
		return []
	return WOMEN if FieldClothes.man_of(m.outfit, int(m.outfit_variant)) == "" else MEN


## Whether someone with this share of their health limps, given whether they did.
static func limping(share: float, was: bool) -> bool:
	return share > 0.0 and share < (MENDED if was else LIMPS)


## Cycles a second at `speed` while the body shows the gait of `shown`: the
## pace that makes its stride cover the ground.
static func rate(speed: float, points: Array, shown := -1.0) -> float:
	if speed < 0.15:
		return 1.0
	if shown < 0.0:
		shown = speed
	for i in range(1, points.size()):
		if shown <= float(points[i][0]) or i == points.size() - 1:
			var t := (shown - float(points[i - 1][0])) / (float(points[i][0]) - float(points[i - 1][0]))
			var stride := lerpf(points[i - 1][2], points[i][2], minf(t, 1.0))
			return clampf(speed / maxf(stride, 0.05), SLOWEST, FASTEST)
	return 1.0
