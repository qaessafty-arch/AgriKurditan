class_name Blade
extends RefCounted
## What a sabre and a shield do in the player's hands (PlayerCombat.arms):
## the same kind of numbers as its ATTACKS for the fists, with the breath each
## blow costs. A light blow is what a shield is made to stop; the full blow,
## held and let go, beats the shield down, and is slow enough to be answered.
## Pure data: BladeMoves makes the clips, PlayerArms puts them in the hands.

const SABRE := {
	"chain": [
		{"anim": &"Blade_Cut", "speed": 1.2, "hit_t": 0.17, "end_t": 0.40, "damage": 17.0, "reach": 1.95, "arc": 110.0, "knockback": 1.6, "stagger": 0.38, "lunge": 3.4, "cost": 9.0, "kind": Hit.Kind.LIGHT},
		{"anim": &"Blade_Back", "speed": 1.05, "hit_t": 0.19, "end_t": 0.36, "damage": 15.0, "reach": 1.95, "arc": 120.0, "knockback": 1.6, "stagger": 0.38, "lunge": 2.8, "cost": 9.0, "kind": Hit.Kind.LIGHT},
		{"anim": &"Blade_Down", "speed": 1.1, "hit_t": 0.19, "end_t": 0.56, "damage": 24.0, "reach": 2.05, "arc": 90.0, "knockback": 4.0, "stagger": 0.55, "lunge": 3.8, "cost": 12.0, "kind": Hit.Kind.LIGHT},
	],
	"charged": {"anim": &"Blade_Fall", "speed": 1.05, "hit_t": 0.17, "end_t": 0.62, "damage": 34.0, "reach": 2.2, "arc": 130.0, "knockback": 6.0, "stagger": 0.9, "lunge": 4.6, "cost": 20.0, "kind": Hit.Kind.HEAVY},
	"air": {"anim": &"Blade_Fall", "speed": 1.2, "hit_t": 0.16, "end_t": 0.45, "damage": 20.0, "reach": 2.0, "arc": 120.0, "knockback": 3.0, "stagger": 0.5, "lunge": 1.6, "cost": 12.0, "kind": Hit.Kind.LIGHT},
	"ready": &"Blade_Ready",
	"raise": &"Blade_Raise",
	"guard": &"Blade_Guard",
	"hand": "sabre",
	"arm": "shield",
	"parry": 0.24,           # a shield forgives a little more than a bare arm
}
## The sticks two friends cross at practice: the same moves, and no wound.
const STICK := {"hand": "practice_stick", "arm": "shield", "of": "sabre", "damage": 0.75}


## The arms by name: "sabre" or "stick".
static func named(what: String) -> Dictionary:
	if what != "stick":
		return SABRE
	var out := SABRE.duplicate(true)
	out.hand = STICK.hand
	for a: Dictionary in out.chain + [out.charged, out.air]:
		a.damage *= float(STICK.damage)
	return out
