class_name WeaponFamily
extends RefCounted
## How each weapon family fights: its chain of strikes, the charged strike
## (hold attack), the aerial strike and the plunge. Pure data; PlayerCombat
## plays it. Values are multiplied by the blade's own damage and speed.
##
## Every move: anim, speed, hit_t, end_t (seconds at speed 1), damage,
## reach, arc (degrees), knockback, stagger, lunge, kind, tilt/flip (slash
## drawing). The animation library has one sword swing, so families differ
## by timing, reach, arc, damage and slash shape rather than unique clips.

const NAMES := {"sword": "Sword", "spear": "Spear", "axe": "Axe", "twin": "Twin blades", "staff": "Staff"}
const DESC := {
	"sword": "Balanced cuts with a wide arc.",
	"spear": "Long, narrow thrusts that outrange everything.",
	"axe": "Slow, crushing blows that break guards and poise.",
	"twin": "A fast four-cut chain with short reach.",
	"staff": "Sweeping strikes that knock foes away; every hit restores energy.",
}

static func _m(anim: StringName, speed: float, hit_t: float, end_t: float, damage: float, reach: float, arc: float,
		knockback: float, stagger: float, lunge: float, heavy: bool, tilt: float, flip: bool) -> Dictionary:
	return {"anim": anim, "speed": speed, "hit_t": hit_t, "end_t": end_t, "damage": damage, "reach": reach,
		"arc": arc, "knockback": knockback, "stagger": stagger, "lunge": lunge,
		"kind": Hit.Kind.HEAVY if heavy else Hit.Kind.LIGHT, "tilt": tilt, "flip": flip}


static func chain(family: String) -> Array:
	var S := &"Sword_Attack"
	match family:
		"spear":
			return [_m(S, 2.2, 0.18, 0.4, 15.0, 3.1, 50.0, 3.0, 0.35, 5.0, false, 0.0, false),
				_m(S, 2.3, 0.17, 0.4, 16.0, 3.1, 50.0, 3.0, 0.4, 5.2, false, 0.1, true),
				_m(S, 1.6, 0.28, 0.58, 32.0, 3.5, 70.0, 9.0, 0.9, 6.5, true, 0.0, false)]
		"axe":
			return [_m(S, 1.6, 0.26, 0.55, 22.0, 2.3, 150.0, 4.0, 0.55, 3.0, false, 0.7, false),
				_m(S, 1.5, 0.28, 0.6, 25.0, 2.3, 150.0, 4.5, 0.6, 3.2, false, -0.7, true),
				_m(S, 1.15, 0.38, 0.8, 44.0, 2.6, 180.0, 11.0, 1.2, 3.6, true, 1.5, false)]
		"twin":
			return [_m(S, 2.8, 0.14, 0.3, 10.0, 1.9, 130.0, 1.5, 0.25, 3.4, false, 0.4, false),
				_m(S, 3.0, 0.13, 0.3, 10.0, 1.9, 130.0, 1.5, 0.25, 3.4, false, -0.4, true),
				_m(S, 2.9, 0.14, 0.32, 12.0, 1.9, 140.0, 2.0, 0.3, 3.6, false, 0.9, false),
				_m(S, 2.0, 0.22, 0.48, 22.0, 2.2, 200.0, 6.0, 0.8, 3.0, true, -1.2, true)]
		"staff":
			return [_m(S, 2.0, 0.2, 0.44, 14.0, 2.6, 160.0, 5.0, 0.4, 3.0, false, 0.2, false),
				_m(S, 2.0, 0.2, 0.44, 15.0, 2.6, 160.0, 5.0, 0.45, 3.0, false, -0.2, true),
				_m(&"Spell_Simple_Shoot", 1.2, 0.26, 0.6, 28.0, 2.9, 360.0, 12.0, 1.0, 1.2, true, 0.0, false)]
		_:  # sword
			return [_m(S, 2.1, 0.2, 0.42, 16.0, 2.2, 140.0, 2.5, 0.35, 3.6, false, 0.5, false),
				_m(S, 2.4, 0.18, 0.4, 18.0, 2.2, 140.0, 2.5, 0.4, 3.8, false, -0.5, true),
				_m(S, 1.55, 0.3, 0.6, 30.0, 2.5, 170.0, 8.0, 0.9, 4.2, true, 1.3, false)]


## Fourth Verse: a spinning cleave added to the end of any chain.
static func finisher() -> Dictionary:
	return _m(&"Spell_Simple_Shoot", 1.15, 0.24, 0.58, 38.0, 2.9, 360.0, 10.0, 1.0, 1.5, true, 0.0, false)


## Released after holding attack. damage is scaled by the charge (see
## PlayerCombat.charge_multiplier).
static func charged(family: String) -> Dictionary:
	match family:
		"spear":
			return _m(&"Sword_Attack", 1.4, 0.24, 0.55, 34.0, 4.6, 40.0, 12.0, 1.2, 11.0, true, 0.0, false)
		"axe":
			return _m(&"Sword_Attack", 1.0, 0.34, 0.75, 52.0, 2.9, 200.0, 14.0, 1.6, 2.5, true, 1.6, false)
		"twin":
			return _m(&"Spell_Simple_Shoot", 1.3, 0.22, 0.55, 30.0, 2.6, 360.0, 8.0, 1.0, 6.0, true, 0.0, false)
		"staff":
			return _m(&"Spell_Simple_Shoot", 1.0, 0.3, 0.7, 34.0, 3.6, 360.0, 16.0, 1.3, 0.5, true, 0.0, false)
		"fists":
			return _m(&"Spell_Simple_Shoot", 1.0, 0.26, 0.6, 30.0, 2.3, 90.0, 11.0, 1.1, 3.0, true, 0.0, false)
		_:
			return _m(&"Sword_Attack", 1.2, 0.28, 0.62, 40.0, 3.0, 200.0, 11.0, 1.3, 6.0, true, 1.4, false)


## One aerial strike (twice per jump). Lunge is applied horizontally and
## the player hangs briefly in the air.
static func air(family: String) -> Dictionary:
	var reach := 3.0 if family == "spear" else (2.4 if family == "staff" else 2.1)
	var anim := &"Punch_Cross" if family == "fists" else &"Sword_Attack"
	return _m(anim, 2.2, 0.16, 0.36, 14.0 if family != "axe" else 18.0, reach, 160.0, 3.0, 0.45, 2.0, false, 0.9, false)


## Dive straight down and strike everything around the landing point.
static func plunge(family: String) -> Dictionary:
	var m := _m(&"Spell_Simple_Shoot", 1.0, 0.0, 0.35, 28.0 if family != "axe" else 36.0, 2.8, 360.0, 9.0, 1.0, 0.0, true, 0.0, false)
	m["plunge"] = true
	return m
