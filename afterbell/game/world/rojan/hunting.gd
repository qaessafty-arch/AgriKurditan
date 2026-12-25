class_name Hunting
extends RefCounted
## The rules of the hunt (concept v4, section 11): where the wind blows and
## whom it warns, what a hunter may take and when, and how a sign on the
## ground is read. Pure functions: RojanTracks lays the signs, RojanAnimal
## smells, RojanCommander turns a careless kill into reputation.
##
## The rules are the game's own, plain enough to be told in a line; they are
## not any real country's hunting law.

const WINDS := ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"]
## How long the wind keeps a direction before it has turned to the next.
const TURN_HOURS := 5.0
## How far the scent of a hunter carries, in the lightest and the strongest wind.
const SCENT := Vector2(45.0, 130.0)
## How narrow the scent lies along the wind (cosine to its middle).
const SCENT_CONE := 0.86
## Within this a hunter is smelled whatever the wind does.
const SCENT_CLOSE := 9.0
const CALM := 0.12

## species -> how it reads on the ground and in a line of text.
const READS := {
	"stag": {"who": "Stag", "size": "heavy"}, "doe": {"who": "Doe", "size": "light"},
	"hare": {"who": "Hare", "size": "small"}, "wolf": {"who": "Wolf", "size": "long stride"},
}


## The wind at a day and hour: which way it blows (x east, y south, as on the
## map) times how strong it is, 0..1. The same for everyone at the same time.
static func wind(day: int, hour: float, weather := "clear") -> Vector2:
	var t := (float(day) * 24.0 + hour) / TURN_HOURS
	var i := floori(t)
	var angle := lerp_angle(_angle(i), _angle(i + 1), smoothstep(0.6, 1.0, t - i))
	return Vector2.from_angle(angle) * clampf(WorldSky.wind_for(weather) * 0.3, CALM, 1.0)


static func _angle(i: int) -> float:
	return float(rand_from_seed(i * 7919 + 17)[0] % 3600) / 3600.0 * TAU


## Whether an animal at `at` smells a hunter at `hunter`.
static func smells(at: Vector2, hunter: Vector2, p_wind: Vector2) -> bool:
	var to := at - hunter
	var d := to.length()
	var strength := p_wind.length()
	if strength < 0.01:
		return false      # no wind is kept here: nobody asked for one
	if d < SCENT_CLOSE:
		return true
	return d < lerpf(SCENT.x, SCENT.y, strength) and to.normalized().dot(p_wind / strength) > SCENT_CONE


## A direction on the map as a word: "north-east".
static func heading(dir: Vector2) -> String:
	return WINDS[posmod(roundi((dir.angle() + PI * 0.5) / (TAU / 8.0)), 8)]


## A wind is named for where it comes from.
static func wind_words(p_wind: Vector2) -> String:
	var how := "Light wind" if p_wind.length() < 0.35 else ("Steady wind" if p_wind.length() < 0.6 else "Strong wind")
	return "%s from the %s" % [how, heading(-p_wind)]


static func age_words(hours: float) -> String:
	if hours < 0.4:
		return "only minutes old"
	if hours < 1.5:
		return "about an hour old"
	if hours < 14.0:
		return "about %d hours old" % roundi(hours)
	return "a day old or more"


## A sign read aloud: what, how old, which way.
static func read(sign_: Dictionary, now_h: float, season: String) -> Array[String]:
	var r: Dictionary = READS.get(sign_.species, READS.doe)
	var age := now_h - float(sign_.born)
	var out: Array[String] = []
	match str(sign_.kind):
		"dung": out.append("%s droppings, %s" % [r.who, age_words(age)])
		"twig": out.append("Broken twig, %s. A %s pushed through" % [age_words(age), str(r.who).to_lower()])
		_: out.append("%s tracks, %s, %s" % [r.who, r.size, age_words(age)])
	if str(sign_.kind) != "dung":
		out.append("Heading %s" % heading(sign_.way))
	var no := why_not(sign_.species, season)
	if no != "":
		out.append(no)
	return out


## Why this animal is left alone now; "" when it may be taken.
static func why_not(species: String, season: String) -> String:
	if species == "wolf":
		return "Wolves are left alone unless they attack"
	if species == "doe" and season == "spring":
		return "Does are left alone in spring, they have young"
	return ""


## The deed a kill is (Reputation.DEEDS); "" for a fair one.
static func wrong(species: String, season: String, it_attacked: bool) -> String:
	if species == "wolf":
		return "" if it_attacked else "wolf"
	return "doe" if species == "doe" and season == "spring" else ""
