class_name ClanPages
extends RefCounted
## What each tab of the clans screen holds, built from what the server last
## said (ClanClient.me). A button is shown when ClanRules lets the player's
## rank do it; the server decides again when it is pressed.

var panel: ClansPanel


func setup(p: ClansPanel) -> ClanPages:
	panel = p
	return self


# --- the clan -------------------------------------------------------------------

func home(box: VBoxContainer) -> void:
	var c: Dictionary = panel.clan()
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	box.add_child(top)
	top.add_child(ClanEmblem.new(c, 96))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	words.add_child(UITheme.label("%s  [%s]" % [c.name, c.tag], UITheme.FONT_TITLE))
	words.add_child(_line("%d of %d members. Your rank: %s" % [c.members, ClanRules.MEMBERS_MAX, ClanRules.RANK_NAMES.get(panel.client().rank(), "")], UITheme.MUTED))
	if str(c.about) != "":
		box.add_child(_line(c.about))
	_group(box, "ALLIES", c.allies, "none")
	_group(box, "RIVALS", c.rivals, "none")
	if not c.pacts.is_empty():
		box.add_child(UITheme.heading("ALLIANCE OFFERED BY"))
		for o: Dictionary in c.pacts:
			var r := _clan_row(box, o)
			_button(r, "Accept", panel.act.bind("relate", {"clan": o.id, "kind": "ally"}))
			_button(r, "Refuse", panel.act.bind("relate", {"clan": o.id, "kind": "none"}))
	box.add_child(UITheme.heading("WHAT HAPPENED"))
	for i in range(c.feed.size() - 1, -1, -1):
		box.add_child(_line("%s   %s" % [_when(c.feed[i].at), c.feed[i].text], UITheme.TEXT, UITheme.FONT_SMALL))
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 10)
	box.add_child(row)
	if panel.client().may("identity"):
		_button(row, "Change the clan", panel.show_form.bind(true))
	if panel.client().may("disband"):
		_button(row, "Disband", panel.ask_first.bind("Disband %s?" % c.name, "Every member is let go and the clan is gone for good.", "Disband", "disband", {"name": c.name}))
	else:
		_button(row, "Leave the clan", panel.ask_first.bind("Leave %s?" % c.name, "You would have to be invited or ask to come back.", "Leave", "leave", {}))


func _group(box: VBoxContainer, title: String, those: Array, end: String) -> void:
	if those.is_empty():
		return
	box.add_child(UITheme.heading(title))
	for o: Dictionary in those:
		var r := _clan_row(box, o)
		if panel.client().may("relations"):
			_button(r, "End", panel.act.bind("relate", {"clan": o.id, "kind": end}))


func people(box: VBoxContainer) -> void:
	var c: Dictionary = panel.clan()
	var mine: String = panel.client().rank()
	if panel.client().may("invite"):
		box.add_child(UITheme.heading("INVITE BY NAME OR PLAYER CODE"))
		_entry(box, "Name or code", ClanRules.NAME_MAX + 8, "Invite", func(t: String) -> void: panel.act("invite", {"who": t}))
	if not c.asks.is_empty():
		box.add_child(UITheme.heading("WAITING TO JOIN"))
		for p: Dictionary in c.asks:
			var r := _row(box, p.name, p.text)
			_button(r, "Accept", panel.act.bind("admit", {"who": p.id, "yes": true}))
			_button(r, "Refuse", panel.act.bind("admit", {"who": p.id, "yes": false}))
	if not c.invites.is_empty():
		box.add_child(UITheme.heading("INVITED"))
		for p: Dictionary in c.invites:
			_button(_row(box, p.name, ""), "Take back", panel.act.bind("uninvite", {"who": p.id}))
	box.add_child(UITheme.heading("MEMBERS"))
	for p: Dictionary in c.people:
		var r := _row(box, p.name, "%s since %s" % [ClanRules.RANK_NAMES[p.rank], Time.get_date_string_from_unix_time(int(p.since))])
		var at := ClanRules.power(p.rank)
		if at + 1 < ClanRules.RANKS.size() and ClanRules.may_rank(mine, p.rank, ClanRules.RANKS[at + 1]):
			_button(r, "Promote", panel.act.bind("rank", {"who": p.id, "to": ClanRules.RANKS[at + 1]}))
		if at > 0 and ClanRules.may_rank(mine, p.rank, ClanRules.RANKS[at - 1]):
			_button(r, "Demote", panel.act.bind("rank", {"who": p.id, "to": ClanRules.RANKS[at - 1]}))
		if ClanRules.may_remove(mine, p.rank):
			_button(r, "Remove", panel.ask_first.bind("Remove %s?" % p.name, "They leave the clan and cannot ask to return for an hour.", "Remove", "remove", {"who": p.id}))
		if panel.client().may("transfer") and p.rank == "commander":
			_button(r, "Hand over", panel.ask_first.bind("Make %s the founder?" % p.name, "The clan becomes theirs. You become a commander.", "Hand over", "transfer", {"who": p.id}))


func chat(box: VBoxContainer) -> void:
	_entry(box, "Write to the clan", ClanRules.CHAT_MAX, "Send", func(t: String) -> void: panel.act("say", {"text": t}))
	if panel.lines.is_empty():
		box.add_child(_line("Nobody has written yet.", UITheme.MUTED))
	for i in range(panel.lines.size() - 1, -1, -1):
		var l: Dictionary = panel.lines[i]
		var r := _row(box, "%s   %s" % [l.name, _when(l.at)], l.text)
		if l.who != panel.client().me.id:
			_button(r, "Report", panel.act.bind("report", {"line": l.id}, "Reported to whoever runs this server"))


# --- outside a clan -------------------------------------------------------------

func find(box: VBoxContainer) -> void:
	var out: bool = panel.clan().is_empty()
	var invites: Array = panel.client().me.get("invites", [])
	if out and not invites.is_empty():
		box.add_child(UITheme.heading("INVITATIONS"))
		for c: Dictionary in invites:
			var r := _clan_row(box, c)
			_button(r, "Join", panel.act.bind("answer", {"clan": c.id, "yes": true}))
			_button(r, "Refuse", panel.act.bind("answer", {"clan": c.id, "yes": false}))
	_entry(box, "Clan name or tag", ClanRules.NAME_MAX, "Search", panel.search, panel.sought)
	if panel.found.is_empty():
		box.add_child(_line("No clan here has that name." if panel.sought != "" else "There are no clans on this server yet.", UITheme.MUTED))
	for c: Dictionary in panel.found:
		var r := _clan_row(box, c)
		if out:
			_button(r, "Join" if c.open else "Ask to join", panel.act.bind("apply", {"clan": c.id}, "" if c.open else "Asked. They will answer when they see it"))
		elif c.id != panel.clan().id and panel.client().may("relations"):
			_button(r, "Offer alliance", panel.act.bind("relate", {"clan": c.id, "kind": "ally"}, "Offered. It holds once they accept"))
			_button(r, "Name rival", panel.act.bind("relate", {"clan": c.id, "kind": "rival"}))
		if panel.clan().get("id", "") != c.id and str(c.about) != "":
			_button(r, "Report", panel.act.bind("report", {"clan": c.id}, "Reported to whoever runs this server"))


	if out:
		box.add_child(UITheme.heading("YOUR PLAYER CODE"))
		var id: String = panel.client().me.get("id", "")
		var r := _row(box, id, "Give it to an officer whose invitation cannot find your name")
		_button(r, "Copy", func() -> void:
			DisplayServer.clipboard_set(id)
			panel.say("Copied"))


# --- parts ------------------------------------------------------------------------

func _line(text: String, color := UITheme.TEXT, size := UITheme.FONT_BODY) -> Label:
	var l := UITheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A row of words with room for buttons at its end; upright they go below.
func _row(box: VBoxContainer, title: String, more: String, before: Control = null) -> Control:
	var row := BoxContainer.new()
	row.vertical = Screen.is_portrait()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_constant_override("separation", 14)
	row.add_child(head)
	if before:
		head.add_child(before)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 0)
	head.add_child(words)
	words.add_child(_line(title))
	if more != "":
		words.add_child(_line(more, UITheme.MUTED, UITheme.FONT_SMALL))
	var ends: Control = HFlowContainer.new() if Screen.is_portrait() else HBoxContainer.new()
	row.add_child(ends)
	box.add_child(HSeparator.new())
	return ends


func _clan_row(box: VBoxContainer, c: Dictionary) -> Control:
	return _row(box, "%s  [%s]" % [c.name, c.tag], "%d %s%s" % [c.members, "member" if int(c.members) == 1 else "members", ". " + c.about if str(c.about) != "" else ""], ClanEmblem.new(c))


func _button(to: Control, text: String, cb: Callable) -> UIButton:
	var b := UIButton.new(text)
	b.custom_minimum_size = Vector2(120, 56)
	b.pressed.connect(cb)
	to.add_child(b)
	return b


func _entry(box: VBoxContainer, hint: String, most: int, word: String, cb: Callable, was := "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = was
	e.max_length = most
	e.custom_minimum_size = Vector2(200, 60)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(e)
	var go := func() -> void:
		var t := e.text.strip_edges()
		if t != "" or word == "Search":
			if word != "Search":
				e.text = ""
			cb.call(t)
	e.text_submitted.connect(func(_t: String) -> void: go.call())
	_button(row, word, go)


static func _when(at: Variant) -> String:
	var bias := int(Time.get_time_zone_from_system().bias) * 60
	var d := Time.get_datetime_dict_from_unix_time(int(at) + bias)
	return "%02d.%02d. %02d:%02d" % [d.day, d.month, d.hour, d.minute]
