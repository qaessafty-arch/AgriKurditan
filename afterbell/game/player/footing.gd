class_name Footing
extends RefCounted
## For the base body (women, and who wears no field clothes). A man has the
## clips' own legs (RojanMen.frame) and needs none of LOW; the recorded gaits
## were once lifted for him and come down again (`settle`). Measured with
## tests/tools/sole_height.tscn.
##
## The clips were made for legs a little shorter than our people's, so every
## one of them carried the hips low and the boots stood 1 to 4 cm in the
## ground. The hips' track is raised once, when the library is read.

## How far below the ground each clip puts the sole that carries the weight
## (m), measured on the fighter's boots. Clips not named here are left as
## they are: in the air, swimming, on a seat.
const LOW := {
	&"Idle": 0.041, &"Idle_Talking": 0.040, &"Idle_Torch": 0.040, &"Interact": 0.041, &"Dance": 0.038,
	&"Pistol_Aim_Down": 0.042, &"Pistol_Aim_Neutral": 0.042, &"Pistol_Aim_Up": 0.042, &"Pistol_Idle": 0.042,
	&"Pistol_Reload": 0.041, &"Pistol_Shoot": 0.042, &"Hit_Chest": 0.042, &"Hit_Head": 0.041,
	&"Punch_Cross": 0.045, &"Punch_Jab": 0.045, &"Sword_Idle": 0.045, &"Sword_Attack": 0.040, &"PickUp_Table": 0.036,
	&"Spell_Simple_Enter": 0.041, &"Spell_Simple_Exit": 0.041, &"Spell_Simple_Idle": 0.041, &"Spell_Simple_Shoot": 0.041,
	&"Fixing_Kneeling": 0.030, &"Walk": 0.034, &"Walk_Formal": 0.034,
	&"Crouch_Idle": 0.013, &"Crouch_Fwd": 0.012, &"Jog_Fwd": 0.012, &"Sprint": 0.012,
}


static func raise(lib: AnimationLibrary) -> AnimationLibrary:
	for n: StringName in LOW:
		if lib.has_animation(n):
			_lift(lib.get_animation(n), LOW[n])
	return lib


## How much the recorded clips hold a man above the ground, m.
const HIGH := 0.024


static func settle(a: Animation) -> Animation:
	var out := a.duplicate() as Animation      # women walk by the same clips, as they are
	_lift(out, -HIGH)
	return out


static func _lift(a: Animation, by: float) -> void:
	var root := Basis(Vector3.RIGHT, -PI / 2.0)      # as the skeleton rests: the library is z-up under its root
	var hips := -1
	for t in a.get_track_count():
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		if bone == "root" and a.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			root = Basis(a.rotation_track_interpolate(t, 0.0))
		elif bone == "pelvis" and a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			hips = t
	if hips < 0:
		return
	var up := root.inverse() * Vector3.UP * by
	for k in a.track_get_key_count(hips):
		a.track_set_key_value(hips, k, (a.track_get_key_value(hips, k) as Vector3) + up)
