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
	"billy": {"who": "Wild goat", "size": "deep on the rock edge"}, "nanny": {"who": "Wild goat", "size": "small and narrow"},
	"ram": {"who": "Mountain sheep", "size": "blunt"}, "boar": {"who": "Wild boar", "size": "wide, dewclaws behind"},
	"fox": {"who": "Fox", "size": "small, in one line"}, "bear": {"who": "Bear", "size": "broad, with claws"},
}


## What a beginner sees in a sign, and what a sign is called.
const FAMILY := {"wolf": "Large paws", "fox": "Small paws", "bear": "Large paws", "hare": "Small feet"}
const WHAT := {"dung": "droppings", "twig": "a broken twig", "hair": "hair", "dug": "dug ground", "bed": "a place to lie", "blood": "blood"}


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
static func smells(at: Vector2, hunter: Vector2, p_wind: Vector2, keen := 1.0) -> bool:
	var to := at - hunter
	var d := to.length()
	var strength := p_wind.length()
	if strength < 0.01:
		return false      # no wind is kept here: nobody asked for one
	if d < SCENT_CLOSE:
		return true
	return d < lerpf(SCENT.x, SCENT.y, strength) * keen and to.normalized().dot(p_wind / strength) > SCENT_CONE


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


## A sign read aloud: what, how old, which way. `skill` is HuntJournal's 0 to 3
## (one more with the field book): a beginner knows the family and whether it
## is fresh, a tracker the animal and its way, a skilled one the hours, and a
## master how it was going.
static func read(sign_: Dictionary, now_h: float, season: String, skill := 3) -> Array[String]:
	var r: Dictionary = READS.get(sign_.species, READS.doe)
	var age := now_h - float(sign_.born)
	var out: Array[String] = []
	var kind := str(sign_.kind)
	if skill < 2:
		var fresh := "fresh" if age < 1.5 else ("some hours old" if age < 10.0 else "old")
		var who := str(r.who) if skill == 1 else str(FAMILY.get(sign_.species, "Hoofed animal"))
		out.append("%s: %s, %s" % [who, str(WHAT.get(kind, "tracks")), fresh])
		if skill == 1 and not kind in ["dung", "bed", "dug", "hair"]:
			out.append("Heading %s" % heading(sign_.way))
			var not_now := why_not(sign_.species, season)
			if not_now != "":
				out.append(not_now)
		return out
	match kind:
		"hair": out.append("%s hair, caught on a twig, %s" % [r.who, age_words(age)])
		"dug": out.append("%s has dug here for roots, %s" % [r.who, age_words(age)])
		"bed": out.append("%s lay here, %s" % [r.who, age_words(age)])
		"blood": out.append("Blood. A wounded %s, %s" % [str(r.who).to_lower(), age_words(age)])
		"dung": out.append("%s droppings, %s" % [r.who, age_words(age)])
		"twig": out.append("Broken twig, %s. A %s pushed through" % [age_words(age), str(r.who).to_lower()])
		_: out.append("%s tracks, %s, %s" % [r.who, r.size, age_words(age)])
	if not kind in ["dung", "bed", "dug", "hair"]:
		out.append("Heading %s%s" % [heading(sign_.way), (", running" if sign_.get("ran", false) else ", at a walk") if skill >= 3 and sign_.has("ran") else ""])
	var no := why_not(sign_.species, season)
	if no != "":
		out.append(no)
	return out


## Why this animal is left alone now; "" when it may be taken.
static func why_not(species: String, season: String) -> String:
	if species == "wolf":
		return "Wolves are left alone unless they attack"
	if species == "bear":
		return "Bears are left alone unless they attack"
	if species == "fox":
		return "Foxes are left alone, they keep the fields free of mice"
	if species == "doe" and season == "spring":
		return "Does are left alone in spring, they have young"
	if species in ["billy", "ram"] and season in ["spring", "summer"]:
		return "Mountain game is left alone until autumn"
	if species == "nanny":
		return "Wild goat nannies are left alone, the flock lives by them"
	return ""


## The deed a kill is (Reputation.DEEDS); "" for a fair one.
static func wrong(species: String, season: String, it_attacked: bool) -> String:
	if species in ["wolf", "bear"]:
		return "" if it_attacked else species
	if species in ["fox", "nanny"]:
		return species
	if species in ["billy", "ram"] and season in ["spring", "summer"]:
		return "season"
	return "doe" if species == "doe" and season == "spring" else ""
