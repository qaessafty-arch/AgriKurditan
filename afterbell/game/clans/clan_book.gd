class_name ClanBook
extends RefCounted
## The clan server's decisions. Every call names the account that asks, as
## the server knows it from the signed-in connection, never as the message
## says; nothing sent is believed beyond what was asked for. Each answers
## {"ok": true, ...} or {"ok": false, "why": words for the player}.
##
## A clan is changed on a copy, and the copy takes its place only once
## ClanStore has it on the disk with everything else the change touches.

const FEED_KEPT := 40
const PAGE := 30
const INVITES_MOST := 40
const REJOIN_WAIT := 3600                ## s before someone removed may ask again

var store: ClanStore
var now := func() -> int: return int(Time.get_unix_time_from_system())
## [account ids, kind, data]: what those people should be told at once.
var tell := func(_who: Array, _kind: String, _data: Dictionary) -> void: pass

var _names := {}                         ## folded name -> clan id
var _tags := {}
var _crypto := Crypto.new()


func setup(p_store: ClanStore) -> ClanBook:
	store = p_store
	for id: String in store.clans:
		_names[ClanRules.fold(store.clans[id].name)] = id
		_tags[ClanRules.fold(store.clans[id].tag)] = id
	return self


const ASKS := ["me", "browse", "view", "create", "edit", "invite", "uninvite", "answer", "apply", "admit",
	"rank", "remove", "leave", "transfer", "disband", "relate", "say", "chat", "report"]

## One request from a signed-in account.
func ask(who: String, what: String, a: Dictionary) -> Dictionary:
	if not store.accounts.has(who) or not what in ASKS:
		return _no("That cannot be asked")
	return call("_" + what, who, a)


## The account of a key, made on its first visit. `name` is what others see.
func arrive(id: String, name: String) -> bool:
	var a: Dictionary = store.accounts.get(id, {"clan": "", "made": now.call()}).duplicate(true)
	if a.get("name", "") == name:
		return true
	a.name = name
	return store.commit([["a", id, a]])


func clan_of(who: String) -> Dictionary:
	return store.clans.get(store.accounts.get(who, {}).get("clan", ""), {})


func rank_of(who: String) -> String:
	return clan_of(who).get("members", {}).get(who, {}).get("rank", "")


# --- reading ------------------------------------------------------------------

func _me(who: String, _a: Dictionary) -> Dictionary:
	var c := clan_of(who)
	var out := {"ok": true, "id": who, "name": store.accounts[who].name, "rank": rank_of(who), "clan": {}, "invites": []}
	if not c.is_empty():
		out.clan = _inside(c, out.rank)
	for id: String in store.clans:
		if store.clans[id].invites.has(who):
			out.invites.append(_outside(store.clans[id]))
	return out


## Clans by name or tag, the fullest first.
func _browse(_who: String, a: Dictionary) -> Dictionary:
	var f := ClanRules.fold(ClanRules.clean_text(a.get("text"), ClanRules.NAME_MAX))
	var found: Array = []
	for id: String in store.clans:
		var c: Dictionary = store.clans[id]
		if f == "" or ClanRules.fold(c.name).contains(f) or ClanRules.fold(c.tag).contains(f):
			found.append(c)
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return x.members.size() > y.members.size() if x.members.size() != y.members.size() else str(x.name) < str(y.name))
	return {"ok": true, "clans": found.slice(0, PAGE).map(_outside), "found": found.size()}


func _view(who: String, a: Dictionary) -> Dictionary:
	var c := _clan(a)
	if c.is_empty():
		return _no("That clan is gone")
	var out := _outside(c)
	out.asked = c.asks.has(who)
	out.invited = c.invites.has(who)
	return {"ok": true, "clan": out}


## What anyone may know of a clan.
func _outside(c: Dictionary) -> Dictionary:
	return {"id": c.id, "name": c.name, "tag": c.tag, "about": c.about, "emblem": c.emblem, "primary": c.primary,
		"secondary": c.secondary, "open": c.open, "members": c.members.size(), "made": c.made,
		"founder": store.accounts.get(c.founder, {}).get("name", "")}


## What its own members see; the applications only those who answer them.
func _inside(c: Dictionary, rank: String) -> Dictionary:
	var out := _outside(c)
	out.people = []
	for id: String in c.members:
		out.people.append({"id": id, "name": store.accounts.get(id, {}).get("name", "?"), "rank": c.members[id].rank, "since": c.members[id].since})
	out.people.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var dx := ClanRules.power(x.rank)
		var dy := ClanRules.power(y.rank)
		return dx > dy if dx != dy else str(x.name) < str(y.name))
	out.feed = c.feed.duplicate(true)
	out.allies = _those(c.allies)
	out.rivals = _those(c.rivals)
	out.asks = []
	out.invites = []
	if ClanRules.may(rank, "applications"):
		for id: String in c.asks:
			out.asks.append({"id": id, "name": store.accounts.get(id, {}).get("name", "?"), "text": c.asks[id].text})
		for id: String in c.invites:
			out.invites.append({"id": id, "name": store.accounts.get(id, {}).get("name", "?")})
	out.pacts = []
	if ClanRules.may(rank, "relations"):
		out.pacts = _those(c.pacts)
	return out


func _those(ids: Array) -> Array:
	var out: Array = []
	for id: String in ids:
		if store.clans.has(id):
			out.append(_outside(store.clans[id]))
	return out


# --- the clan itself ----------------------------------------------------------

func _create(who: String, a: Dictionary) -> Dictionary:
	if not clan_of(who).is_empty():
		return _no("Leave your clan first")
	var said := _identity(a, "")
	if not said.ok:
		return said
	var id := "c" + _crypto.generate_random_bytes(8).hex_encode()
	var c: Dictionary = said.fields
	c.merge({"id": id, "founder": who, "made": now.call(), "members": {who: {"rank": "founder", "since": now.call()}},
		"invites": {}, "asks": {}, "removed": {}, "allies": [], "rivals": [], "pacts": [], "feed": []})
	_note(c, "%s founded the clan" % _name(who))
	return _done([["c", id, c], ["a", who, _account(who, id)]] + _forget_elsewhere(who, id), c)


func _edit(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "identity")
	if c.is_empty():
		return _no("Your rank may not change the clan")
	var said := _identity(a, c.id)
	if not said.ok:
		return said
	c.merge(said.fields, true)
	_note(c, "%s changed the clan's name or look" % _name(who))
	return _done([["c", c.id, c]], c)


## Name, tag, look and the rest from a request, all checked.
func _identity(a: Dictionary, own: String) -> Dictionary:
	var name := ClanRules.clean_name(a.get("name"))
	if name == "":
		return _no("Names have %d to %d letters or digits of one alphabet, spaces and hyphens" % [ClanRules.NAME_MIN, ClanRules.NAME_MAX])
	var tag := ClanRules.clean_tag(a.get("tag"))
	if tag == "":
		return _no("Tags have %d to %d letters or digits" % [ClanRules.TAG_MIN, ClanRules.TAG_MAX])
	if _names.get(ClanRules.fold(name), own) != own:
		return _no("Another clan has that name")
	if _tags.get(ClanRules.fold(tag), own) != own:
		return _no("Another clan has that tag")
	var look := ClanRules.clean_look(a.get("emblem"), a.get("primary"), a.get("secondary"))
	if look.is_empty():
		return _no("Pick an emblem and two different colours")
	look.merge({"name": name, "tag": tag, "about": ClanRules.clean_text(a.get("about"), ClanRules.ABOUT_MAX), "open": ServiceLink.yes(a.get("open"))})
	return {"ok": true, "fields": look}


func _disband(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "disband")
	if c.is_empty():
		return _no("Only the founder may disband the clan")
	if str(a.get("name")) != c.name:
		return _no("Type the clan's name to disband it")
	var rows: Array = [["c", c.id, null]]
	for id: String in c.members:
		rows.append(["a", id, _account(id, "")])
	rows.append_array(_forget_clan(c.id))
	var people: Array = c.members.keys()
	if not store.commit(rows):
		return _no("The server could not save that")
	_names.erase(ClanRules.fold(c.name))
	_tags.erase(ClanRules.fold(c.tag))
	tell.call(people, "clan", {"text": "%s was disbanded" % c.name})
	return {"ok": true}


# --- coming and going -----------------------------------------------------------

## By account id, or by a name only one account has.
func _invite(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "invite")
	if c.is_empty():
		return _no("Your rank may not invite")
	var them := _person(a)
	if them == "":
		return _no("No one player has that name. Ask for their player code")
	if c.members.has(them):
		return _no("They are in the clan already")
	if c.asks.has(them):
		return _join(c, them, who)
	if c.invites.size() >= INVITES_MOST and not c.invites.has(them):
		return _no("Too many invitations are waiting")
	c.invites[them] = now.call()
	c.removed.erase(them)
	var out := _done([["c", c.id, c]], c)
	if out.ok:
		tell.call([them], "invite", {"text": "%s invites you" % c.name})
	return out


func _uninvite(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "invite")
	if c.is_empty() or not c.invites.erase(str(a.get("who"))):
		return _no("No such invitation")
	return _done([["c", c.id, c]], c)


## Yes or no to an invitation.
func _answer(who: String, a: Dictionary) -> Dictionary:
	var c := _clan(a)
	if c.is_empty() or not c.invites.has(who):
		return _no("That invitation is gone")
	if ServiceLink.yes(a.get("yes")):
		return _join(c, who, "")
	c.invites.erase(who)
	return _done([["c", c.id, c]], c)


## Asks to join; an open clan takes people at once.
func _apply(who: String, a: Dictionary) -> Dictionary:
	if not clan_of(who).is_empty():
		return _no("Leave your clan first")
	var c := _clan(a)
	if c.is_empty():
		return _no("That clan is gone")
	if now.call() - int(c.removed.get(who, 0)) < REJOIN_WAIT and not c.invites.has(who):
		return _no("They removed you a short while ago. Try later")
	if c.open or c.invites.has(who):
		return _join(c, who, "")
	if c.asks.size() >= INVITES_MOST and not c.asks.has(who):
		return _no("Too many people are waiting for an answer there")
	c.asks[who] = {"text": ClanRules.clean_text(a.get("text"), 120), "at": now.call()}
	return _done([["c", c.id, c]], c)


## Yes or no to someone who asked.
func _admit(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "applications")
	var them := str(a.get("who"))
	if c.is_empty() or not c.asks.has(them):
		return _no("Nobody by that name is waiting")
	if ServiceLink.yes(a.get("yes")):
		return _join(c, them, who)
	c.asks.erase(them)
	return _done([["c", c.id, c]], c)


## `them` becomes a recruit of `c` (a copy). One clan a person, always.
func _join(c: Dictionary, them: String, by: String) -> Dictionary:
	if store.accounts[them].clan != "":
		return _no("They are in another clan" if by != "" else "Leave your clan first")
	if c.members.size() >= ClanRules.MEMBERS_MAX:
		return _no("The clan is full")
	c.members[them] = {"rank": "recruit", "since": now.call()}
	c.invites.erase(them)
	c.asks.erase(them)
	c.removed.erase(them)
	_note(c, "%s joined" % _name(them))
	return _done([["c", c.id, c], ["a", them, _account(them, c.id)]] + _forget_elsewhere(them, c.id), c)


func _leave(who: String, _a: Dictionary) -> Dictionary:
	var c := clan_of(who).duplicate(true)
	if c.is_empty():
		return _no("You are in no clan")
	if c.founder == who:
		return _no("Hand the clan over or disband it first")
	c.members.erase(who)
	_note(c, "%s left" % _name(who))
	return _done([["c", c.id, c], ["a", who, _account(who, "")]], c)


func _remove(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "remove")
	var them := str(a.get("who"))
	if c.is_empty() or not c.members.has(them) or not ClanRules.may_remove(c.members[who].rank, c.members[them].rank):
		return _no("Your rank may not remove them")
	c.members.erase(them)
	c.removed[them] = now.call()
	while c.removed.size() > INVITES_MOST:
		c.removed.erase(c.removed.keys()[0])
	_note(c, "%s was removed by %s" % [_name(them), _name(who)])
	var out := _done([["c", c.id, c], ["a", them, _account(them, "")]], c)
	if out.ok:
		tell.call([them], "clan", {"text": "You were removed from %s" % c.name})
	return out


# --- ranks --------------------------------------------------------------------

func _rank(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "ranks")
	var them := str(a.get("who"))
	var to: Variant = a.get("to")
	if c.is_empty() or not c.members.has(them) or typeof(to) != TYPE_STRING \
			or not ClanRules.may_rank(c.members[who].rank, c.members[them].rank, to):
		return _no("Your rank may not do that")
	var up := ClanRules.power(to) > ClanRules.power(c.members[them].rank)
	c.members[them].rank = to
	_note(c, "%s is now %s" % [_name(them), ClanRules.RANK_NAMES[to]] if up else "%s was moved down to %s" % [_name(them), ClanRules.RANK_NAMES[to]])
	return _done([["c", c.id, c]], c)


## The founder gives the clan to a member and becomes a commander.
func _transfer(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "transfer")
	var them := str(a.get("who"))
	if c.is_empty() or them == who or not c.members.has(them):
		return _no("Only the founder may hand the clan over, and only to a member")
	c.members[who].rank = "commander"
	c.members[them].rank = "founder"
	c.founder = them
	_note(c, "%s handed the clan to %s" % [_name(who), _name(them)])
	return _done([["c", c.id, c]], c)


# --- other clans ----------------------------------------------------------------

## kind: "ally" (offered; it holds once the other clan offers it back),
## "rival" (said by one side alone), or "none" (ends either).
func _relate(who: String, a: Dictionary) -> Dictionary:
	var c := _mine(who, "relations")
	var o := _clan(a)
	var kind: Variant = a.get("kind")
	if c.is_empty():
		return _no("Your rank may not speak for the clan")
	if o.is_empty() or o.id == c.id or not kind in ["ally", "rival", "none"]:
		return _no("That clan is gone")
	if kind == "rival" and c.rivals.size() >= ClanRules.RELATIONS_MAX or kind == "ally" and c.allies.size() >= ClanRules.RELATIONS_MAX:
		return _no("That is as many as a clan may have")
	var were: bool = c.allies.has(o.id)
	if kind == "ally" and were or kind == "rival" and c.rivals.has(o.id):
		return _no("That is how things stand already")
	c.rivals.erase(o.id)
	if kind == "ally":
		if c.pacts.has(o.id):
			if o.allies.size() >= ClanRules.RELATIONS_MAX:
				return _no("They have as many allies as a clan may have")
			c.pacts.erase(o.id)
			c.allies.append(o.id)
			o.allies.append(c.id)
			o.rivals.erase(c.id)
			_note(c, "Allied with %s" % o.name)
			_note(o, "Allied with %s" % c.name)
		elif not o.pacts.has(c.id):
			o.pacts.append(c.id)
			while o.pacts.size() > INVITES_MOST:
				o.pacts.pop_front()
	else:
		c.allies.erase(o.id)
		o.allies.erase(c.id)
		c.pacts.erase(o.id)
		o.pacts.erase(c.id)
		if were:
			_note(c, "The alliance with %s ended" % o.name)
			_note(o, "The alliance with %s ended" % c.name)
		if kind == "rival":
			c.rivals.append(o.id)
			_note(c, "%s is now a rival" % o.name)
	var out := _done([["c", c.id, c], ["c", o.id, o]], c)
	if out.ok:
		tell.call(o.members.keys(), "clan", {})
	return out


# --- words ----------------------------------------------------------------------

func _say(who: String, a: Dictionary) -> Dictionary:
	var c := clan_of(who)
	var text := ClanRules.clean_text(a.get("text"), ClanRules.CHAT_MAX)
	if c.is_empty() or text == "":
		return _no("Nothing was sent")
	var line := {"id": store.number + 1, "who": who, "name": _name(who), "text": text, "at": now.call()}
	if not store.commit([["m", c.id, line]]):
		return _no("The server could not save that")
	tell.call(c.members.keys(), "chat", line)
	return {"ok": true}


func _chat(who: String, _a: Dictionary) -> Dictionary:
	var c := clan_of(who)
	return _no("You are in no clan") if c.is_empty() else {"ok": true, "lines": store.chat.get(c.id, []).duplicate(true)}


## A chat line of the asker's own clan, or a clan's name or description, kept
## with its words for whoever runs the server.
func _report(who: String, a: Dictionary) -> Dictionary:
	var about := {}
	if a.has("line"):
		for l: Dictionary in store.chat.get(clan_of(who).get("id", ""), []):
			if typeof(a.line) in [TYPE_INT, TYPE_FLOAT] and int(l.id) == int(a.line):
				about = {"kind": "chat", "who": l.who, "name": l.name, "text": l.text}
	else:
		var c := _clan(a)
		if not c.is_empty():
			about = {"kind": "clan", "who": c.founder, "name": c.name, "text": c.about}
	if about.is_empty():
		return _no("That is no longer there")
	about.merge({"by": who, "at": now.call()})
	for r: Dictionary in store.reports:
		if r.by == who and r.who == about.who and r.text == about.text:
			return {"ok": true}
	return {"ok": true} if store.commit([["r", about]]) else _no("The server could not save that")


# --- parts ----------------------------------------------------------------------

func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why}


func _name(who: String) -> String:
	return str(store.accounts.get(who, {}).get("name", "?"))


## A copy of the asker's clan if their rank has `what`, else {}.
func _mine(who: String, what: String) -> Dictionary:
	return clan_of(who).duplicate(true) if ClanRules.may(rank_of(who), what) else {}


## A copy of the clan a request names, else {}.
func _clan(a: Dictionary) -> Dictionary:
	var id: Variant = a.get("clan")
	return store.clans[id].duplicate(true) if typeof(id) == TYPE_STRING and store.clans.has(id) else {}


func _person(a: Dictionary) -> String:
	var v: Variant = a.get("who")
	if typeof(v) != TYPE_STRING:
		return ""
	if store.accounts.has(v):
		return v
	var found := ""
	for id: String in store.accounts:
		if (store.accounts[id].name as String).to_lower() == (v as String).strip_edges().to_lower():
			if found != "":
				return ""
			found = id
	return found


func _account(who: String, clan: String) -> Dictionary:
	var a: Dictionary = store.accounts[who].duplicate(true)
	a.clan = clan
	return a


## Rows that take `who`'s other applications and invitations back.
func _forget_elsewhere(who: String, but: String) -> Array:
	var rows: Array = []
	for id: String in store.clans:
		var c: Dictionary = store.clans[id]
		if id != but and (c.asks.has(who) or c.invites.has(who)):
			c = c.duplicate(true)
			c.asks.erase(who)
			c.invites.erase(who)
			rows.append(["c", id, c])
	return rows


func _forget_clan(gone: String) -> Array:
	var rows: Array = []
	for id: String in store.clans:
		var c: Dictionary = store.clans[id]
		if id != gone and (c.allies.has(gone) or c.rivals.has(gone) or c.pacts.has(gone)):
			c = c.duplicate(true)
			for k: String in ["allies", "rivals", "pacts"]:
				c[k].erase(gone)
			rows.append(["c", id, c])
	return rows


func _note(c: Dictionary, text: String) -> void:
	c.feed.append({"at": now.call(), "text": text})
	while c.feed.size() > FEED_KEPT:
		c.feed.pop_front()


func _done(rows: Array, c: Dictionary) -> Dictionary:
	var old: Dictionary = store.clans.get(c.id, {})
	if not store.commit(rows):
		return _no("The server could not save that")
	if not old.is_empty():
		_names.erase(ClanRules.fold(old.name))
		_tags.erase(ClanRules.fold(old.tag))
	_names[ClanRules.fold(c.name)] = c.id
	_tags[ClanRules.fold(c.tag)] = c.id
	tell.call(c.members.keys(), "clan", {})
	return {"ok": true, "clan": c.id}
