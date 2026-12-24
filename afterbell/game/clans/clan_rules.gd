class_name ClanRules
extends RefCounted
## What a clan may be called, who in it may do what, and nothing else. Pure:
## the clan server decides with it (ClanBook) and the screens only read it to
## know which buttons to show. A button shown wrongly still does nothing.

## Lowest first; a rank's place in the list is its power.
const RANKS := ["recruit", "member", "veteran", "officer", "commander", "founder"]
const RANK_NAMES := {"recruit": "Recruit", "member": "Member", "veteran": "Veteran",
	"officer": "Officer", "commander": "Commander", "founder": "Founder"}

## What needs asking for, and the lowest rank that has it.
const NEEDS := {
	"chat": "recruit", "invite": "officer", "applications": "officer",
	"ranks": "commander", "remove": "commander", "identity": "commander",
	"relations": "commander", "transfer": "founder", "disband": "founder",
}

const NAME_MIN := 3
const NAME_MAX := 24
const TAG_MIN := 2
const TAG_MAX := 5
const ABOUT_MAX := 240
const CHAT_MAX := 200
const MEMBERS_MAX := 50
const RELATIONS_MAX := 10
const EMBLEMS := ["peak", "sun", "eagle", "horse", "oak", "river", "tower", "star"]
const COLORS := ["1f5fc4", "2f6b46", "8a3a2f", "b98a2e", "4c5563", "6f7d45", "7a4a78", "d9dde2", "15181d"]
## Names that would pass for the game's own people.
const RESERVED := ["admin", "administrator", "moderator", "system", "server", "support", "nullmethology", "nullmythology", "official", "developer"]


static func power(rank: String) -> int:
	return RANKS.find(rank)


static func may(rank: String, what: String) -> bool:
	return RANKS.has(rank) and NEEDS.has(what) and power(rank) >= power(NEEDS[what])


## Whether `rank` may move someone from `was` to `to`: only people below it,
## and never up to its own rank or past it.
static func may_rank(rank: String, was: String, to: String) -> bool:
	return may(rank, "ranks") and RANKS.has(was) and RANKS.has(to) and was != to \
		and power(was) < power(rank) and power(to) < power(rank)


static func may_remove(rank: String, whose: String) -> bool:
	return may(rank, "remove") and RANKS.has(whose) and power(whose) < power(rank)


# --- names ------------------------------------------------------------------

## 1 for a Latin letter, 2 for one of the Arabic script, 3 for a digit, 0 for
## anything else. Kurdish is written in both scripts.
static func _script(c: int) -> int:
	if (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or (c >= 0xC0 and c <= 0x17F and c != 0xD7 and c != 0xF7):
		return 1
	if (c >= 0x620 and c <= 0x64A and c != 0x640) or (c >= 0x671 and c <= 0x6D3) or c == 0x6D5:
		return 2
	return 3 if c >= 48 and c <= 57 else 0


## The name with its spaces tidied, or "" when it may not be used: letters of
## one script (a mixture can pass for another clan's name), digits, single
## spaces and hyphens.
static func clean_name(raw: Variant) -> String:
	if typeof(raw) != TYPE_STRING or (raw as String).length() > 100:
		return ""
	var s := " ".join((raw as String).strip_edges().split(" ", false))
	if s.length() < NAME_MIN or s.length() > NAME_MAX:
		return ""
	var kind := 0
	for ch in s:
		var k := _script(ch.unicode_at(0))
		if k == 0 and ch != " " and ch != "-":
			return ""
		if k == 1 or k == 2:
			if kind != 0 and kind != k:
				return ""
			kind = k
	if kind == 0:
		return ""
	var f := fold(s)
	for r: String in RESERVED:
		if f.contains(fold(r)):
			return ""
	return s


## The tag in capitals, or "": two to five letters or digits, no spaces.
static func clean_tag(raw: Variant) -> String:
	if typeof(raw) != TYPE_STRING or (raw as String).length() > 20:
		return ""
	var s := (raw as String).strip_edges().to_upper()
	if s.length() < TAG_MIN or s.length() > TAG_MAX:
		return ""
	var kind := 0
	for ch in s:
		var k := _script(ch.unicode_at(0))
		if k == 0 or (k != 3 and kind != 0 and kind != k):
			return ""
		if k != 3:
			kind = k
	return s if kind != 0 and not fold(s) in ["admin", "mod", "dev"] else ""


const _ALIKE := {
	"à": "a", "á": "a", "â": "a", "ã": "a", "ä": "a", "å": "a", "ç": "c", "è": "e", "é": "e", "ê": "e", "ë": "e",
	"ì": "i", "í": "i", "î": "i", "ï": "i", "ı": "i", "ñ": "n", "ò": "o", "ó": "o", "ô": "o", "õ": "o", "ö": "o",
	"ù": "u", "ú": "u", "û": "u", "ü": "u", "ş": "s", "š": "s", "ğ": "g", "ž": "z", "0": "o", "1": "i", "l": "i", "5": "s", "3": "e",
	"ي": "ی", "ى": "ی", "ك": "ک", "ه": "ە", "ة": "ە", "أ": "ا", "إ": "ا", "آ": "ا",
}


## What two names are compared by, so "Çiya", "ciya" and "C1 YA" are one.
static func fold(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		if ch != " " and ch != "-":
			out += str(_ALIKE.get(ch, ch))
	return out


## Free text (a description, a chat line): one line, no control or
## direction-changing characters, cut to `most`.
static func clean_text(raw: Variant, most: int) -> String:
	if typeof(raw) != TYPE_STRING:
		return ""
	var out := ""
	for ch in (raw as String).left(most * 2):
		var c := ch.unicode_at(0)
		if c < 32 or c == 127:
			out += " "
		elif not ((c >= 0x80 and c < 0xA0) or (c >= 0x202A and c <= 0x202E) or (c >= 0x2066 and c <= 0x2069) or c == 0xFEFF):
			out += ch
	return out.strip_edges().left(most)


## {emblem, primary, secondary} when all three are ones the game has, else {}.
static func clean_look(emblem: Variant, primary: Variant, secondary: Variant) -> Dictionary:
	if not emblem in EMBLEMS or not primary in COLORS or not secondary in COLORS or primary == secondary:
		return {}
	return {"emblem": emblem, "primary": primary, "secondary": secondary}
