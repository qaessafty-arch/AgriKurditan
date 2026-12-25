class_name Handling
extends RefCounted
## How a gun is held (concept v4, section 4): eight styles. The game picks the
## natural one for the moment; the player may ask for another with one button,
## and it stays until the button comes round to "natural" again or the moment
## no longer allows it. Pure rules; PlayerFirearm asks and RifleHold shows.
##
## `spread` and `sway` are times the gun's own, `pace` times the walk, `kick`
## times the jump of the view. First guesses, to be tuned by play.

const STYLES := {
	"low_ready": {"name": "Low ready", "spread": 1.0, "sway": 1.0, "pace": 1.05, "kick": 1.0},
	"shoulder": {"name": "Shoulder", "spread": 1.0, "sway": 1.0, "pace": 1.0, "kick": 1.0},
	"scope": {"name": "Scope", "spread": 1.0, "sway": 1.0, "pace": 0.85, "kick": 1.0},
	"hip": {"name": "Hip", "spread": 1.35, "sway": 1.0, "pace": 1.08, "kick": 0.7},
	"canted": {"name": "Canted", "spread": 0.6, "sway": 1.0, "pace": 0.95, "kick": 1.0},
	"braced": {"name": "Braced", "spread": 0.5, "sway": 0.3, "pace": 1.0, "kick": 0.6},
	"one_hand": {"name": "One hand", "spread": 1.4, "sway": 1.6, "pace": 1.0, "kick": 1.3},
	"mounted": {"name": "Mounted", "spread": 1.2, "sway": 1.3, "pace": 1.0, "kick": 1.0},
}
const NATURAL := ""
const RUNNING := 4.9          ## m/s: a shot from here on leaves from the hip
const STILL := 0.4            ## and only this slow can a gun rest on something
## Seconds before a gun just taken out can fire, by how heavy it is in the
## hands (the concept: 0.4 to 0.9).
const SWAP := {"rifle": 0.9, "shotgun": 0.8, "automatic": 0.75, "carbine": 0.65, "revolver": 0.5, "compact": 0.4}
const SWAP_LEAST := 0.45


## What the hands do when nobody says otherwise. `now`: {up, scoped, riding,
## short, speed, support}: the gun is up, through the scope, on a horse, a
## pistol, metres a second, something to rest it on.
static func natural(now: Dictionary) -> String:
	if now.get("riding", false):
		return "one_hand" if now.get("short", false) else "mounted"
	var speed := float(now.get("speed", 0.0))
	var rests: bool = now.get("support", false) and speed < STILL and not now.get("short", false)
	if now.get("scoped", false):
		return "braced" if rests else "scope"
	if not now.get("up", false):
		return "low_ready"
	if speed >= RUNNING:
		return "hip"
	return "braced" if rests else "shoulder"


## What the button goes through for this gun, natural first. In the saddle
## there is no choice: the reins have one hand.
static func choices(scope: bool, riding: bool) -> Array[String]:
	var out: Array[String] = [NATURAL]
	if not riding:
		out.append_array(["shoulder", "hip"])
		if scope:
			out.append("canted")
	return out


static func after(chosen: String, scope: bool, riding: bool) -> String:
	var c := choices(scope, riding)
	return c[(c.find(chosen) + 1) % c.size()]


## The style in use: the chosen one where the moment allows it.
static func style(chosen: String, now: Dictionary) -> String:
	var own := natural(now)
	if chosen == NATURAL or now.get("riding", false) or now.get("scoped", false):
		return own
	if chosen == "canted" and not now.get("scope", false):
		return own
	if chosen == "shoulder" and own == "braced":
		return own       # the shoulder is where it rests, too
	return chosen


static func of(id: String, what: String) -> float:
	return float((STYLES.get(id, STYLES.shoulder) as Dictionary)[what])


static func swap_time(gun: String) -> float:
	return float(SWAP.get(gun, SWAP_LEAST))
