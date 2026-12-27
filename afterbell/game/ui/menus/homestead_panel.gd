class_name HomesteadPanel
extends CanvasLayer
## The player's land on one page (F71): what is in store, what can be built
## and what it takes, what stands there, and barter with Pasture Hamlet. The
## world waits meanwhile; in co-op it goes on, and only this player stands.

signal closed

var land: Homestead
var _was_paused := false
var _held := false             ## co-op: the player could move before
var _stale := false
var _stock: HBoxContainer
var _cols: BoxContainer
var _lists: Array[VBoxContainer] = []
var _head: PanelHeader
var _panel: PanelContainer


static func open(p_land: Homestead) -> HomesteadPanel:
	var p := HomesteadPanel.new()
	p.land = p_land
	p.name = "LandPage"
	p_land.rojan.hud.release_all()
	p_land.rojan.free_mouse(true)
	p_land.rojan.add_child(p)
	return p


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	if Net.active():
		_held = land.rojan.player.input_enabled
		land.rojan.player.input_enabled = false
		land.changed.connect(_later)
	else:
		get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	root.add_child(UITheme.dim(0.72))
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	root.add_child(_panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 10)
	_panel.add_child(all)
	_head = PanelHeader.new("Your land", close)
	all.add_child(_head)
	_stock = HBoxContainer.new()
	_stock.add_theme_constant_override("separation", 26)
	all.add_child(_stock)
	_cols = BoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 20)
	all.add_child(_cols)
	_lists = [_scroll(1.35), _scroll(1.0)]
	root.resized.connect(_fit)
	_fit()
	fill()
	_head.back.grab_focus.call_deferred()


func _fit() -> void:
	var sr := Screen.safe_rect().grow(-20.0)
	_panel.position = sr.position
	_panel.size = sr.size
	_cols.vertical = Screen.is_portrait()


func _scroll(share: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_stretch_ratio = share
	_cols.add_child(s)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	s.add_child(pad)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)
	return box


## Everything as it is now.
func fill() -> void:
	for box: Node in [_stock, _lists[0], _lists[1]]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	for g: String in HomesteadRules.GOODS:
		var l := UITheme.label("%s %d" % [Lang.words(HomesteadRules.GOODS[g][0]), int(land.goods[g])], UITheme.FONT_BODY, UITheme.TEXT if int(land.goods[g]) > 0 else UITheme.MUTED)
		_stock.add_child(l)
	var left := _lists[0]
	left.add_child(UITheme.label("Build", UITheme.FONT_BODY, UITheme.ACCENT))
	for kind: String in HomesteadRules.ORDER:
		var b: Dictionary = HomesteadRules.BUILDS[kind]
		_row(left, b.name, b.about, HomesteadRules.words(b.cost), "Place", land.things.size() < HomesteadRules.MOST, func() -> void: _choose(kind))
	var right := _lists[1]
	right.add_child(UITheme.label("Barter with Pasture Hamlet", UITheme.FONT_BODY, UITheme.ACCENT))
	for s: String in HomesteadRules.STOCK:
		var room: bool = land.stock.sheep + land.stock.goat < land.count("fold") * HomesteadRules.FLOCK
		_row(right, "%s: %d" % [Lang.words(HomesteadRules.STOCK[s].name), land.stock[s]], "" if room else "Needs room in a fold", HomesteadRules.words(HomesteadRules.STOCK[s].price), "Barter",
			room and HomesteadRules.affords(land.goods, HomesteadRules.STOCK[s].price), func() -> void: _animal(s))
	for i in HomesteadRules.TRADES.size():
		var t: Array = HomesteadRules.TRADES[i]
		_row(right, HomesteadRules.words(t[1]), "", "for %s" % HomesteadRules.words(t[0]), "Barter", HomesteadRules.affords(land.goods, t[0]), func() -> void: _trade(i))
	right.add_child(UITheme.label("Standing here", UITheme.FONT_BODY, UITheme.ACCENT))
	if land.things.is_empty():
		right.add_child(UITheme.label("Nothing yet", UITheme.FONT_SMALL, UITheme.MUTED))
	for i in land.things.size():
		var t := land.things[i]
		var work := int(HomesteadRules.BUILDS[t.kind].work)
		_row(right, HomesteadRules.BUILDS[t.kind].name, "" if land.whole(t) else "%d of %d" % [int(t.done), work],
			"%d m away" % roundi((t.at as Vector2).distance_to(_me())), "Take down", not land.mirror(), func() -> void: _down(i),
			"Move it", func() -> void: _move(i))


func _me() -> Vector2:
	var p := land.rojan.player.global_position
	return Vector2(p.x, p.z)


func _row(to: VBoxContainer, title: String, about: String, cost: String, word: String, can: bool, act: Callable, other := "", then := Callable()) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	words.add_child(UITheme.label(title, UITheme.FONT_BODY))
	for line: Array in [[about, UITheme.MUTED], [cost, UITheme.TEXT]]:
		if line[0] != "":
			var l := UITheme.label(line[0], UITheme.FONT_SMALL, line[1])
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			words.add_child(l)
	for button: Array in [[other, then], [word, act]]:
		if button[0] == "":
			continue
		var b := UIButton.new(button[0])
		b.custom_minimum_size = Vector2(150 if other == "" else 120, 56)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not can
		b.pressed.connect(button[1])
		row.add_child(b)
	to.add_child(row)
	to.add_child(HSeparator.new())


func _choose(kind: String) -> void:
	close()
	land.planner.start(kind)


func _animal(s: String) -> void:
	_do("animal", [s])


func _trade(i: int) -> void:
	_do("trade", [i])


func _move(i: int) -> void:
	var id := int(land.things[i].seed)
	close()
	land.planner.move(id)


func _down(i: int) -> void:
	_do("down", [int(land.things[i].seed)])


func _do(deed: String, given: Array) -> void:
	land.act(deed, given)
	fill()
	_head.back.grab_focus.call_deferred()


## Somebody else changed the land while this page is open: drawn again once
## the finger is off, so no button goes from under it.
func _later() -> void:
	_stale = true


func _process(_delta: float) -> void:
	if _stale and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_stale = false
		fill()
		if get_viewport().gui_get_focus_owner() == null:
			_head.back.grab_focus()


func close() -> void:
	if is_queued_for_deletion():
		return
	get_tree().paused = _was_paused
	if _held:
		land.rojan.player.input_enabled = not land.rojan.is_down()
	land.rojan.free_mouse(false)
	closed.emit()
	queue_free()


## Left with the map while open: the next screen must not start paused.
func _exit_tree() -> void:
	if not is_queued_for_deletion():
		get_tree().paused = _was_paused


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		close()
		get_viewport().set_input_as_handled()
