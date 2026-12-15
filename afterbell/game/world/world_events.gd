class_name WorldEvents
extends RefCounted
## Offline world events in open regions. Pure rules: which events a region
## has on a given day comes from the region's seed and the day number, so it
## is the same on every device and after every reload, and no network is
## involved. The region scene runs them; this class decides and remembers.
##
##   incursion   Daytime. A hollow war band gathers in a wild area for three
##               hours. Clear it in time for a reward.
##   starfall    Night. A fallen star lands in a wild area and stays until
##               dawn, watched by two hollows. Touch it to claim it.
##   toll_night  Every fifth night. Hollows have 40 % more health and give
##               double experience until dawn.
##
## Outcomes are kept in Campaign.world.flags as "ev_<id>" = day, one key per
## event, so the save does not grow with play time.

const INCURSION_CHANCE := 0.6
const STARFALL_CHANCE := 0.45
const TOLL_EVERY := 5
const INCURSION_HOURS := 3.0
const TOLL_HEALTH := 1.4
const TOLL_XP := 2.0

const INFO := {
	"incursion": {"name": "Hollow Incursion", "start": "A hollow war band gathers at %s!",
		"objective": "Break the war band at %s (%d left)", "win": "The war band is broken.",
		"lose": "The war band scattered into the hills.",
		"reward": {"xp": 160, "essence": 12, "item": "rare"}},
	"starfall": {"name": "Starfall", "start": "A star has fallen near %s.",
		"objective": "Claim the fallen star at %s before dawn", "win": "The star's light is yours.",
		"lose": "The fallen star faded with the dawn.",
		"reward": {"xp": 120, "essence": 20, "item": "epic"}},
	"toll_night": {"name": "Toll Night", "start": "The bell tolls: hollows are stronger tonight, and worth twice as much.",
		"objective": "", "win": "", "lose": "", "reward": {}},
}


## Wild areas an event may use: every area except waystones and areas that
## hold a story boss or miniboss.
static func wild_areas(region: Dictionary) -> Array[String]:
	var skip := {}
	for p: Dictionary in region.get("portals", []):
		skip[p.area] = true
	var col: Dictionary = region.get("colossus", {})
	if not col.is_empty():
		skip[col.area] = true
	for m: Dictionary in region.get("minibosses", []):
		skip[m.get("area", "")] = true
	var out: Array[String] = []
	for id: String in region.get("areas", {}):
		if not skip.has(id):
			out.append(id)
	out.sort()
	return out


## The events of `day` in a region:
## [{id, start: hour, end: hour (may pass 24), area}]
static func schedule(region: Dictionary, day: int) -> Array:
	var out: Array = []
	var areas := wild_areas(region)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(region.get("seed", 0)), day, "events"])
	if areas.is_empty():
		return out
	if rng.randf() < INCURSION_CHANCE:
		var h := float(rng.randi_range(9, 15))
		out.append({"id": "incursion", "start": h, "end": h + INCURSION_HOURS, "area": areas[rng.randi() % areas.size()]})
	var toll := day % TOLL_EVERY == 0
	if toll:
		out.append({"id": "toll_night", "start": 20.0, "end": 29.0, "area": ""})
	# A starfall never shares a night with the toll, so nights stay readable.
	var star_roll := rng.randf()
	var star_area: String = areas[rng.randi() % areas.size()]
	if not toll and star_roll < STARFALL_CHANCE:
		out.append({"id": "starfall", "start": 21.0, "end": 29.0, "area": star_area})
	return out


## The event of this kind that is running at (day, hour), or {}. Night
## events that started the day before still count after midnight.
static func active(region: Dictionary, day: int, hour: float, id: String) -> Dictionary:
	for d in [day, day - 1]:
		if d < 1:
			continue
		var h := hour + (24.0 if d == day - 1 else 0.0)
		for ev: Dictionary in schedule(region, d):
			if ev.id == id and h >= float(ev.start) and h < float(ev.end):
				var e := ev.duplicate()
				e.day = d
				return e
	return {}


## True once the event of that day has been won or lost.
static func resolved(flags: Dictionary, ev: Dictionary) -> bool:
	return int(flags.get("ev_" + str(ev.id), 0)) == int(ev.day)


static func resolve(flags: Dictionary, ev: Dictionary) -> void:
	flags["ev_" + str(ev.id)] = int(ev.day)


static func title(id: String) -> String:
	return str(INFO.get(id, {}).get("name", id))


static func area_name(area: String) -> String:
	return "the " + area.capitalize().to_lower() if area != "" else ""
