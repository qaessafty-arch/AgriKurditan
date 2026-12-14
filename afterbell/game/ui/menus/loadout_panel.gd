class_name LoadoutPanel
extends PanelContainer
## Skills, powers, blades and the journal. Opened from the pause menu, so
## it runs while the tree is paused.

signal closed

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
	head.add_child(_points)
	var back := UIButton.new("Done", UIButton.Variant.PRIMARY)
	back.pressed.connect(func() -> void: closed.emit())
	head.add_child(back)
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
	_points.text = "Level %d   ·   %d skill point%s   " % [Campaign.level, Campaign.skill_points, "" if Campaign.skill_points == 1 else "s"]
	_tabs.add_child(_skills_tab())
	_tabs.add_child(_powers_tab())
	_tabs.add_child(_blades_tab())
	_tabs.add_child(_journal_tab())
	_tabs.current_tab = clampi(keep, 0, 3)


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
	col.add_child(UITheme.label(title, UITheme.FONT_BODY, color))
	var d := UITheme.label(desc, UITheme.FONT_SMALL, UITheme.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(d)
	for b: Array in buttons:
		var btn := UIButton.new(b[0], UIButton.Variant.PRIMARY if b.size() > 3 and b[3] else UIButton.Variant.SECONDARY)
		btn.disabled = not b[2]
		btn.pressed.connect(b[1])
		row.add_child(btn)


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
	box.add_child(UITheme.label("Defeated %d · fell %d times · %dh %02dm" % [Campaign.kills, Campaign.deaths, mins / 60, mins % 60], UITheme.FONT_SMALL, UITheme.MUTED))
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
		box.add_child(UITheme.label("Lore stones you read in the dimensions are kept here.", UITheme.FONT_BODY, UITheme.MUTED))
	return sb[0]


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel"):
		closed.emit()
		get_viewport().set_input_as_handled()
