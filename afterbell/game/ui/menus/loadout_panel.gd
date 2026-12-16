class_name LoadoutPanel
extends PanelContainer
## Character, gear, skills, powers, blades and the journal. Opened from the pause menu, so
## it runs while the tree is paused.

signal closed
signal travel_requested(point_id: String)   # a fast-travel button on the Map tab

## Set by an open region before the panel is added: enables the Map tab.
var map_region := ""
var map_player := Vector2.ZERO
var map_facing := Vector2(0, -1)
var map_event := ""
var map_travel_block := ""   # why fast travel is off right now ("" = it is on)

var _tabs: TabContainer
var _points: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_theme_stylebox_override("panel", UITheme.panel_box(Color(0.06, 0.055, 0.09, 0.97), 20))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := UITheme.label("Loadout", UITheme.FONT_TITLE, UITheme.MUSTARD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	_points = UITheme.label("", UITheme.FONT_SMALL, UITheme.CYAN)
	var back := UIButton.new("Done", UIButton.Variant.PRIMARY)
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)
	# Narrow screens: the points line goes under the title so the header
	# never runs off the edge at large text sizes.
	if Screen.is_portrait():
		_points.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(_points)
	else:
		head.add_child(_points)
		head.move_child(_points, 1)
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_tabs)
	refresh()
	back.grab_focus.call_deferred()


func refresh() -> void:
	var keep := _tabs.current_tab if _tabs.get_tab_count() > 0 else 0
	for c in _tabs.get_children():
		_tabs.remove_child(c)
		c.queue_free()
	_points.text = "Level %d   ·   %d skill · %d attribute point%s   " % [Campaign.level, Campaign.skill_points,
		Campaign.attr_points, "" if Campaign.attr_points == 1 else "s"]
	_tabs.add_child(_character_tab())
	_tabs.add_child(_gear_tab())
	_tabs.add_child(_skills_tab())
	_tabs.add_child(_powers_tab())
	_tabs.add_child(_blades_tab())
	_tabs.add_child(_quests_tab())
	_tabs.add_child(_titans_tab())
	if map_region != "":
		_tabs.add_child(_map_tab())
	_tabs.add_child(_journal_tab())
	var px := int(26 * float(Settings.get_value("ui/text_scale")))
	for i in _tabs.get_tab_count():
		var icon_id := str(_tabs.get_child(i).name).to_lower()
		if not Icons.has(icon_id):
			icon_id = icon_id.trim_suffix("s")
		_tabs.set_tab_icon(i, Icons.tex(icon_id, px))
	_tabs.current_tab = clampi(keep, 0, _tabs.get_tab_count() - 1)


## A muted note that wraps to the panel width.
func _note(box: Control, text: String, size := UITheme.FONT_SMALL) -> void:
	var l := UITheme.label(text, size, UITheme.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)


func _scroll(title: String) -> Array:
	var s := ScrollContainer.new()
	s.name = title
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	s.add_child(box)
	return [s, box]


func _row(box: Control, title: String, desc: String, color: Color, buttons: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var tl := UITheme.label(title, UITheme.FONT_BODY, color)
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tl)
	var d := UITheme.label(desc, UITheme.FONT_SMALL, UITheme.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(d)
	for b: Array in buttons:
		var btn := UIButton.new(b[0], UIButton.Variant.PRIMARY if b.size() > 3 and b[3] else UIButton.Variant.SECONDARY)
		btn.disabled = not b[2]
		btn.pressed.connect(b[1])
		row.add_child(btn)


func _character_tab() -> Control:
	var sb := _scroll("Character")
	var box: VBoxContainer = sb[1]
	var totals := Campaign.attribute_totals()
	box.add_child(UITheme.label("ATTRIBUTES   ·   %d to spend" % Campaign.attr_points, UITheme.FONT_SMALL, UITheme.MUSTARD))
	for k: String in Attributes.KEYS:
		var info: Dictionary = Attributes.INFO[k]
		var spent := int(Campaign.attributes.get(k, 0))
		var gear := int(totals[k]) - spent
		var title := "%s   %d" % [info.name, int(totals[k])]
		if gear != 0:
			title += "   (%d + %d from gear)" % [spent, gear]
		var err := Attributes.spend_error(k, Campaign.attributes, Campaign.attr_points)
		_row(box, title, info.desc, Color(info.color).lightened(0.2),
			[["+1", func() -> void:
				Campaign.spend_attribute(k)
				Sfx.play_ui(&"unlock", -8.0)
				refresh(), err == ""]])
	_row(box, "Reset attributes", "Returns every spent attribute point.", UITheme.MUTED,
		[["Reset", func() -> void:
			Campaign.reset_attributes()
			refresh(), Campaign.attr_points < Attributes.points_for_level(Campaign.level)]])
	box.add_child(UITheme.label("TOTAL BONUSES (skills, attributes and gear)", UITheme.FONT_SMALL, UITheme.MUSTARD))
	var lines: PackedStringArray = []
	for stat: String in ItemDB.AFFIXES:
		if Attributes.is_key(stat):
			continue
		var v := Campaign.stat(stat)
		if v != 0.0:
			lines.append(ItemDB.describe_affix(stat, v))
	var l := UITheme.label("\n".join(lines) if not lines.is_empty() else "No bonuses yet.", UITheme.FONT_SMALL, UITheme.CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(l)
	return sb[0]


func _item_text(it: Dictionary) -> String:
	var r := ItemDB.rarity(str(it.rarity))
	return "%s · %s · item level %d\n%s" % [r.name, ItemDB.SLOT_NAMES[ItemDB.slot_of(it)], int(it.level), "  ·  ".join(ItemDB.describe(it))]


func _gear_tab() -> Control:
	var sb := _scroll("Gear")
	var box: VBoxContainer = sb[1]
	var inv := Campaign.inventory
	box.add_child(UITheme.label("EQUIPPED   ·   %d essence   ·   bag %d/%d" % [inv.essence, inv.items.size(), Inventory.CAPACITY],
		UITheme.FONT_SMALL, UITheme.MUSTARD))
	for slot: String in ItemDB.SLOTS:
		var it := inv.equipped_item(slot)
		if it.is_empty():
			_row(box, "%s   —" % ItemDB.SLOT_NAMES[slot], "Empty. Defeated enemies sometimes drop gear; Wardens always do.", UITheme.MUTED, [])
			continue
		var cost := ItemDB.temper_cost(it)
		_row(box, ItemDB.display_name(it), _item_text(it), ItemDB.rarity_color(str(it.rarity)).lightened(0.15),
			[["Temper (%d)" % cost if cost >= 0 else "Max temper", func() -> void:
				Campaign.temper_item(int(it.uid))
				Sfx.play_ui(&"unlock", -6.0)
				refresh(), cost >= 0 and inv.essence >= cost],
			["Remove", func() -> void:
				Campaign.unequip_item(slot)
				refresh(), true]])
	box.add_child(UITheme.label("BAG", UITheme.FONT_SMALL, UITheme.MUSTARD))
	var shown := 0
	for it: Dictionary in inv.sorted_bag():
		if inv.is_equipped(int(it.uid)):
			continue
		shown += 1
		_row(box, ItemDB.display_name(it), _item_text(it), ItemDB.rarity_color(str(it.rarity)).lightened(0.15),
			[["Equip", func() -> void:
				Campaign.equip_item(int(it.uid))
				refresh(), true, true],
			["Salvage (+%d)" % ItemDB.salvage_value(it), func() -> void:
				Campaign.salvage_item(int(it.uid))
				refresh(), true]])
	if shown == 0:
		box.add_child(UITheme.label("Nothing spare in the bag.", UITheme.FONT_BODY, UITheme.MUTED))
	else:
		_row(box, "Salvage Common and Uncommon", "Turns every spare Common and Uncommon item into essence.", UITheme.MUTED,
			[["Salvage", func() -> void:
				Campaign.salvage_spare(1)
				refresh(), true]])
	return sb[0]


func _skills_tab() -> Control:
	var sb := _scroll("Skills")
	var box: VBoxContainer = sb[1]
	for branch in SkillTree.BRANCHES:
		box.add_child(UITheme.label(branch.to_upper(), UITheme.FONT_SMALL, UITheme.MUSTARD))
		for id in SkillTree.ids_in(branch):
			var n := SkillTree.node(id)
			var rank := int(Campaign.skills.get(id, 0))
			var err := SkillTree.purchase_error(id, Campaign.skills, Campaign.skill_points)
			var req: String = n.requires
			var note := "" if req == "" or Campaign.skills.has(req) else "   (needs %s)" % SkillTree.node(req).name
			_row(box, "%s   %d/%d" % [n.name, rank, n.max], "%s  Cost %d.%s" % [n.desc, n.cost, note],
				UITheme.CREAM if rank > 0 else UITheme.MUTED,
				[["Learn" if rank == 0 else "Rank up", func() -> void:
					Campaign.buy_skill(id)
					Sfx.play_ui(&"unlock", -6.0)
					refresh(), err == ""]])
	_row(box, "Unlearn everything", "Refunds every skill point.", UITheme.MUTED,
		[["Refund", func() -> void:
			Campaign.refund_skills()
			refresh(), SkillTree.spent(Campaign.skills) > 0]])
	return sb[0]


func _powers_tab() -> Control:
	var sb := _scroll("Powers")
	var box: VBoxContainer = sb[1]
	for id: String in Arsenal.POWERS:
		var p := Arsenal.power(id)
		var have := Campaign.has_power(id)
		if not have:
			_row(box, "???", "Found in Chapter %d." % int(p.chapter), UITheme.MUTED, [])
			continue
		var desc: String = "%s  Energy %d · cooldown %.0fs" % [p.desc, int(p.energy), float(p.cooldown)] if not Arsenal.is_ultimate(id) else p.desc
		var buttons: Array = []
		if Arsenal.is_ultimate(id):
			buttons.append(["Equipped" if Campaign.ultimate == id else "Equip", func() -> void:
				Campaign.equip_power("ult", id)
				refresh(), Campaign.ultimate != id])
		else:
			buttons.append(["Slot 1" + (" ✓" if Campaign.slot_a == id else ""), func() -> void:
				Campaign.equip_power("a", id)
				refresh(), Campaign.slot_a != id, Campaign.slot_a == id])
			buttons.append(["Slot 2" + (" ✓" if Campaign.slot_b == id else ""), func() -> void:
				Campaign.equip_power("b", id)
				refresh(), Campaign.slot_b != id, Campaign.slot_b == id])
		_row(box, p.name, desc, Arsenal.power_color(id).lightened(0.3), buttons)
	return sb[0]


func _blades_tab() -> Control:
	var sb := _scroll("Blades")
	var box: VBoxContainer = sb[1]
	for id: String in Arsenal.WEAPONS:
		var w := Arsenal.weapon(id)
		if not Campaign.weapons.has(id):
			_row(box, "???", "Found in Chapter %d." % int(w.chapter), UITheme.MUTED, [])
			continue
		var stats := "Damage x%.2f · speed x%.2f" % [float(w.damage), float(w.speed)]
		_row(box, w.name, "%s  %s" % [w.desc, stats], Arsenal.weapon_color(id).lightened(0.2),
			[["Wielding" if Campaign.weapon == id else "Wield", func() -> void:
				Campaign.equip_weapon(id)
				refresh(), Campaign.weapon != id, Campaign.weapon == id]])
	return sb[0]


func _journal_tab() -> Control:
	var sb := _scroll("Journal")
	var box: VBoxContainer = sb[1]
	var mins := int(Campaign.play_seconds / 60.0)
	_note(box, "Defeated %d · fell %d times · %dh %02dm" % [Campaign.kills, Campaign.deaths, mins / 60, mins % 60])
	var any := false
	for n in range(1, ChapterData.COUNT + 1):
		var c := ChapterData.get_chapter(n)
		for i in (c.lore as Array).size():
			var id := "%d_%d" % [n, i]
			if not Campaign.lore.has(id):
				continue
			any = true
			var l: Array = c.lore[i]
			_row(box, "%s  —  %s" % [l[0], c.place], l[1], UITheme.CREAM, [])
	if not any:
		_note(box, "Lore stones you read in the dimensions are kept here.", UITheme.FONT_BODY)
	return sb[0]


## The quest the map and the Quests tab track: the main quest first.
static func tracked_quest() -> String:
	var ids := Campaign.quests.active_ids()
	for id in ids:
		if QuestDB.quest(id).get("main", false):
			return id
	return ids[0] if not ids.is_empty() else ""


## Area id the tracked quest's current step points at, or "".
static func tracked_area() -> String:
	var id := tracked_quest()
	if id == "":
		return ""
	var st := Campaign.quests.current_step(id)
	if st.get("type", "") == "reach":
		return str(st.target)
	return str(st.get("area", ""))


func _quests_tab() -> Control:
	var sb := _scroll("Quests")
	var box: VBoxContainer = sb[1]
	var active := Campaign.quests.active_ids()
	var track := tracked_quest()
	active.sort_custom(func(a: String, b: String) -> bool: return a == track and b != track)
	if active.is_empty():
		_note(box, "No open quests. Villagers marked (!) have work for you.", UITheme.FONT_BODY)
	for id in active:
		var q := QuestDB.quest(id)
		var region := str(RegionData.region(str(q.region)).get("name", ""))
		var tag := "MAIN  ·  " if q.get("main", false) else ""
		_row(box, ("▶ " if id == track else "") + str(q.title), "%s%s\n%s\n→ %s" % [tag, region, q.summary, Campaign.quests.objective_text(id)],
			UITheme.MUSTARD if id == track else UITheme.CREAM, [])
	var done: Array[String] = []
	for id: String in Campaign.quests.states:
		if Campaign.quests.is_done(id):
			done.append(id)
	if not done.is_empty():
		box.add_child(UITheme.label("Completed", UITheme.FONT_BODY, UITheme.CYAN))
		for id in done:
			box.add_child(UITheme.label("✓  " + str(QuestDB.quest(id).get("title", id)), UITheme.FONT_SMALL, UITheme.MUTED))
	return sb[0]


func _titans_tab() -> Control:
	var sb := _scroll("Titans")
	var box: VBoxContainer = sb[1]
	_note(box, "Hold the Titan button in open land to rise. Hits drain Stability, not health.")
	for id: String in TitanDB.FORMS:
		var f := TitanDB.form(id)
		var desc := ""
		var col := UITheme.MUTED
		if not f.get("implemented", false):
			desc = "Not in this build yet."
		elif Campaign.titans.has(id):
			col = UITheme.MUSTARD
			var mv: Dictionary = f.moves
			desc = "Unlocked  ·  %ds in form  ·  %ds cooldown  ·  Stability %d\nPunch %d  ·  Stomp %d  ·  Boulder %d  ·  Weak to %s" % [
				int(f.duration), int(f.cooldown), int(f.stability), int(mv.punch.damage), int(mv.stomp.damage),
				int(mv.boulder.damage), str(f.weak_to)]
		else:
			desc = "Unlocks after chapter %d." % int(f.unlock_chapter)
		_row(box, str(f.name), desc, col, [])
	return sb[0]


func _map_tab() -> Control:
	var v := VBoxContainer.new()
	v.name = "Map"
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var title := UITheme.label(str(RegionData.region(map_region).get("name", "")), UITheme.FONT_BODY, UITheme.MUSTARD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	v.add_child(head)
	var m := RegionMap.new()
	m.region_id = map_region
	m.player_pos = map_player
	m.player_facing = map_facing
	m.target_area = tracked_area()
	m.event_area = map_event
	m.fog = true
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(m)
	# the whole continent, one tap away
	var world := ContinentMap.new()
	world.name = "ContinentMap"
	world.region_id = map_region
	world.player_pos = map_player
	world.visible = false
	world.size_flags_vertical = Control.SIZE_EXPAND_FILL
	world.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(world)
	if Continent.has(map_region):
		var flip := UIButton.new("Continent", UIButton.Variant.SECONDARY)
		flip.name = "MapToggle"
		flip.pressed.connect(func() -> void:
			world.visible = not world.visible
			m.visible = not world.visible
			title.text = "The Continent" if world.visible else str(RegionData.region(map_region).get("name", ""))
			flip.text = "This land" if world.visible else "Continent")
		head.add_child(flip)
	v.add_child(_travel_row())
	return v


## Fast travel: the village and every attuned shrine.
func _travel_row() -> Control:
	var row := HFlowContainer.new()
	row.name = "Travel"
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	var head := "Travel to" if map_travel_block == "" else "Travel: " + map_travel_block
	row.add_child(UITheme.label(head, UITheme.FONT_SMALL, UITheme.MUTED))
	for t: Dictionary in Discovery.travel_points(map_region):
		var b := UIButton.new(str(t.name), UIButton.Variant.SECONDARY)
		b.name = "Travel_" + str(t.id)
		b.disabled = map_travel_block != ""
		var id := str(t.id)
		b.pressed.connect(func() -> void: travel_requested.emit(id))
		row.add_child(b)
	return row


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
		return
	# Shoulder buttons (and Page Up/Down) flip tabs on gamepad/keyboard.
	var step := 0
	if event is InputEventJoypadButton and event.pressed:
		var jb := event as InputEventJoypadButton
		step = -1 if jb.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if jb.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc := (event as InputEventKey).keycode
		step = -1 if kc == KEY_PAGEUP else (1 if kc == KEY_PAGEDOWN else 0)
	if step != 0:
		cycle_tab(step)
		get_viewport().set_input_as_handled()


func cycle_tab(step: int) -> void:
	var n := _tabs.get_tab_count()
	_tabs.current_tab = posmod(_tabs.current_tab + step, n)
