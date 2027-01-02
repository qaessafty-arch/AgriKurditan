class_name BladeMoves
extends RefCounted
## The sabre's moves, cut out of the two sword clips the animation library has
## (CC0, docs/ASSETS.md), so nothing had to be added to the game: the swing
## itself, the same arm brought back up from below, the slow full blow, the
## thrust that a straight punch becomes with steel in the fist, and the shield
## held out. Each is a clip of its own, added to the library once.

const FPS := 30.0
## name -> [clip, from, to, seconds it lasts, seconds held at the start]
const CUTS := {
	&"Blade_Ready": ["Sword_Idle", 0.0, 1.66, 2.2, 0.0],
	&"Blade_Cut": ["Sword_Attack", 0.20, 0.98, 0.62, 0.0],
	&"Blade_Back": ["Sword_Attack", 0.60, 0.24, 0.40, 0.0],
	&"Blade_Down": ["Sword_Attack", 0.26, 1.12, 0.74, 0.0],
	&"Blade_Full": ["Sword_Attack", 0.10, 1.20, 0.90, 0.0],
	&"Blade_Thrust": ["Punch_Cross", 0.18, 0.86, 0.60, 0.0],
	# the arm goes up and waits there: what is seen of a blow before it falls
	&"Blade_Raise": ["Sword_Attack", 0.02, 0.27, 0.26, 2.0],
	&"Blade_Draw_Back": ["Punch_Cross", 0.02, 0.22, 0.24, 2.0],
	&"Blade_Fall": ["Sword_Attack", 0.27, 1.05, 0.66, 0.0],
	&"Blade_Push": ["Punch_Cross", 0.22, 0.90, 0.56, 0.0],
	&"Blade_Guard": ["Spell_Simple_Idle", 1.20, 1.90, 1.40, 0.0],
}
## The clips were made for bare legs. Under a long robe the stride is taken in
## by this much, and the hips come up with it, or the knees part the cloth.
const STRIDE := 0.55
const LEGS := ["thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r"]


## Adds the moves to `lib`, which every character shares.
static func library(lib: AnimationLibrary) -> AnimationLibrary:
	if lib.has_animation(&"Blade_Cut"):
		return lib
	for id: StringName in CUTS:
		var c: Array = CUTS[id]
		var a := _cut(lib.get_animation(&"Idle"), lib.get_animation(StringName(c[0])), c[1], c[2], c[3], c[4])
		if id == &"Blade_Guard":
			_there_and_back(a)
		elif id == &"Blade_Ready":
			a.loop_mode = Animation.LOOP_LINEAR
		lib.add_animation(id, a)
	return lib


## `from` to `to` of a clip (backwards too) as a clip `time` long, and its last
## pose held for `rest` more.
static func _cut(easy: Animation, src: Animation, from: float, to: float, time: float, rest: float) -> Animation:
	var out := Animation.new()
	out.length = time + rest
	var n := maxi(2, ceili(time * FPS))
	for t in src.get_track_count():
		var kind := src.track_get_type(t)
		if not kind in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D]:
			continue
		var k := out.add_track(kind)
		out.track_set_path(k, src.track_get_path(t))
		var bone := String(src.track_get_path(t)).get_slice(":", 1)
		var calm := easy.find_track(src.track_get_path(t), kind) if LEGS.has(bone) or (bone == "pelvis" and kind == Animation.TYPE_POSITION_3D) else -1
		var still := src.track_get_key_count(t) < 2
		for i in (1 if still else n + 1):
			var at := time * i / n
			var was := lerpf(from, to, float(i) / n)
			match kind:
				Animation.TYPE_POSITION_3D:
					var p := src.position_track_interpolate(t, was)
					out.position_track_insert_key(k, at, p if calm < 0 else p.lerp(easy.position_track_interpolate(calm, 0.0), STRIDE))
				Animation.TYPE_ROTATION_3D:
					var r := src.rotation_track_interpolate(t, was)
					out.rotation_track_insert_key(k, at, r if calm < 0 else r.slerp(easy.rotation_track_interpolate(calm, 0.0), STRIDE))
				Animation.TYPE_SCALE_3D:
					out.scale_track_insert_key(k, at, src.scale_track_interpolate(t, was))
	return out


static func _there_and_back(a: Animation) -> void:
	a.loop_mode = Animation.LOOP_PINGPONG
