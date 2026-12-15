class_name BestiaryDB
extends RefCounted
## What Wren learns about the things she fights. Entries unlock on the
## first kill (Campaign.bestiary holds kill counts by id). Foes are enemy
## archetypes; Wardens are the chapter bosses and regional giants.

const FOES := {
	"grunt": {"name": "Hollow", "text": "A grey shape wearing a stolen face. Alone it is slow; it never comes alone."},
	"caster": {"name": "Hollow Caster", "text": "Keeps its distance and throws stolen light. Close the gap and it panics."},
	"brute": {"name": "Hollow Brute", "text": "Too heavy to stagger with a light blow. Its swings are slow and telegraphed: dodge through them."},
	"swarm": {"name": "Swarmling", "text": "Small, fast, many. A pulse or a wide swing clears a nest."},
	"stalker": {"name": "Stalker", "text": "Hides in its own shimmer and borrows voices. Strike when it uncloaks to attack."},
	"sentinel": {"name": "Sentinel", "text": "A construct rooted in place. It cannot chase; it does not need to."},
	"ash_hound": {"name": "Ash Hound", "text": "Hunts the burned fields in packs. Its leap is long but straight: step aside, not back."},
	"cinder_knight": {"name": "Cinder Knight", "text": "A knight of Ash who kept his oath after his king fell. Breaks guards with heavy blows; dodge the overhead."},
	"ember_wisp": {"name": "Ember Wisp", "text": "A cinder that remembers being a lamp. Its embers drift after you: turn and they lose you."},
}

## Regional giants that are not chapter bosses.
const REGIONAL := {
	"bronze_watchman": {"name": "The Bronze Watchman", "text": "Talos's sentry on the Aegean shore. When its hide closes, only a Titan's blow can break it."},
	"hollow_hound": {"name": "The Hollow Hound", "text": "Every hound that was ever lost and called for, walking the Echo Realm's tide steps."},
}


## Bestiary id of a chapter boss ("The Sphinx" -> "the_sphinx").
static func boss_id(boss_name: String) -> String:
	return boss_name.to_snake_case()


## Every entry in display order: foes, then wardens in chapter order,
## then regional giants. Each: {id, name, kind, text}.
static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in FOES:
		out.append({"id": id, "name": FOES[id].name, "kind": "foe", "text": FOES[id].text})
	for n in range(1, ChapterData.COUNT + 1):
		var c := ChapterData.get_chapter(n)
		var b: Dictionary = c.get("boss", {})
		if b.is_empty():
			continue
		out.append({"id": boss_id(str(b.name)), "name": str(b.name), "kind": "warden",
			"text": "%s. Met in %s." % [b.title, c.place]})
	for id: String in REGIONAL:
		out.append({"id": id, "name": REGIONAL[id].name, "kind": "warden", "text": REGIONAL[id].text})
	return out


static func is_entry(id: String) -> bool:
	for e in entries():
		if e.id == id:
			return true
	return false
