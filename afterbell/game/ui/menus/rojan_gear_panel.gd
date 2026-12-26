class_name RojanGearPanel
extends Control
## Rojan's "Equipment" page: the guns the player carries, what each does by
## the numbers its shots use (Firearm.KINDS), and which is in hand; the
## grenades left and what the missions have given. Taking out a gun here is
## the same as the swap button, and is refused when that would be.

signal closed

## [what it is called, unit]; the values are in numbers().
const ROWS := [["Damage", ""], ["Head shot", ""], ["Reach", "m"], ["Rounds a minute", ""], ["Magazine", ""], ["Reload", "s"]]
const WORN := [
	[QuestsRojan.ROAD, "Vest", "softens every hit by a fifth"],
	[QuestsRojan.MEDICINE, "Nurse's kit", "wounds close sooner"],
	[QuestsRojan.FORT, "Commander's sling", "steadies every gun"],
]

var rojan: Rojan
var shown := ""
var take: UIButton
var _guns := {}
var _picture: TextureRect
var _name: Label
var _rows: GridContainer
var _cols: BoxContainer
var _why: Label


## One thin measure: how near the best of all guns this one is.
class Bar extends Control:
	var share := 0.0
	func _init(s: float) -> void:
		share = s
		custom_minimum_size = Vector2(90, 8)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UITheme.PANEL_HOVER)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * share, size.y)), UITheme.TEXT)


func setup(rj: Rojan) -> RojanGearPanel:
	rojan = rj
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	panel.add_child(all)
	all.add_child(PanelHeader.new("Equipment", func() -> void: closed.emit()))
	_cols = BoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 20)
	all.add_child(_cols)

	var list := _scroll(1.0)
	for id: String in GunModels.ORDER:
		var b := UIButton.new(str(Firearm.KINDS[id].name))
		b.icon = load(WeaponCard.DIR % id) as Texture2D
		b.add_theme_constant_override("icon_max_width", 120)
		b.add_theme_constant_override("h_separation", 14)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 58
		b.pressed.connect(show_gun.bind(id))
		list.add_child(b)
		_guns[id] = b

	var side := _scroll(1.25)
	_picture = TextureRect.new()
	_picture.custom_minimum_size = Vector2(0, 88)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	side.add_child(_picture)
	var top := HBoxContainer.new()
	side.add_child(top)
	_name = UITheme.label("", UITheme.FONT_BODY)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_name)
	take = UIButton.new("", UIButton.Variant.PRIMARY)
	take.custom_minimum_size = Vector2(170, 56)
	take.pressed.connect(func() -> void: take_out(shown))
	top.add_child(take)
	_why = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(_why)
	_rows = GridContainer.new()
	_rows.columns = 3
	_rows.add_theme_constant_override("h_separation", 14)
	_rows.add_theme_constant_override("v_separation", 6)
	side.add_child(_rows)
	side.add_child(HSeparator.new())
	side.add_child(UITheme.label("Carried", UITheme.FONT_BODY, UITheme.ACCENT))
	_pair(side, "Grenades", "%d of %d" % [rojan.grenades.left, RojanGrenades.CARRIED])
	if rojan.mission.playing():
		for w: Array in WORN:
			var got := rojan.mission.quests.is_done(w[0])
			_pair(side, "%s: %s" % [w[1], w[2]], "Worn" if got else "From \"%s\"" % QuestDB.quest(w[0]).title, got)
	resized.connect(_turn)
	_turn()
	show_gun(rojan.player.firearm.gun.id)
	(_guns[shown] as Button).grab_focus.call_deferred()


func _turn() -> void:
	_cols.vertical = size.y > size.x


func _scroll(share: float) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_stretch_ratio = share
	_cols.add_child(s)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	var pad := MarginContainer.new()     # the scroll bar's own room
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_child(box)
	s.add_child(pad)
	return box


func _pair(to: Container, what: String, value: String, lit := true) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var a := UITheme.label(what, UITheme.FONT_SMALL, UITheme.TEXT if lit else UITheme.MUTED)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.size_flags_stretch_ratio = 1.3
	a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(a)
	var b := UITheme.label(value, UITheme.FONT_SMALL, UITheme.TEXT if lit else UITheme.MUTED)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(b)
	to.add_child(row)


## What a gun does, in ROWS' order, from the numbers its shots use.
static func numbers(id: String) -> Array[float]:
	var k: Dictionary = Firearm.KINDS[id]
	return [float(k.damage), float(k.damage) * float(k.get("head", 1.0)), float(k.range), 60.0 / float(k.interval), float(k.magazine), float(k.reload)]


## Shows a gun's numbers; it stays put away until taken out.
func show_gun(id: String) -> void:
	shown = id
	for g: String in _guns:
		(_guns[g] as UIButton).set_chosen(g == id)
	_picture.texture = (_guns[id] as Button).icon
	var fire := rojan.player.firearm
	var held := fire.gun.id == id
	var left := int(fire.rounds().get(id, Firearm.KINDS[id].magazine))
	_name.text = "%s\n%d of %d rounds in it" % [Firearm.KINDS[id].name, left, Firearm.KINDS[id].magazine]
	var mine_too := fire.has(id)
	take.text = "In hand" if held else ("Take in hand" if mine_too else "Not yours yet")
	take.disabled = held or not mine_too or not fire.hands_free()
	_why.text = "Market Town sells it for %s." % Purse.words(Purse.gun_price(id)) if not mine_too else "" if held or fire.hands_free() else "Not while your hands are full: get off, stand up or finish first."
	_why.visible = _why.text != ""
	for c in _rows.get_children():
		_rows.remove_child(c)
		c.queue_free()
	var mine := numbers(id)
	for i in ROWS.size():
		var quick: bool = ROWS[i][0] == "Reload"      # here less is better
		var best := INF if quick else 0.0
		for g: String in GunModels.ORDER:
			best = minf(best, numbers(g)[i]) if quick else maxf(best, numbers(g)[i])
		_rows.add_child(UITheme.label(ROWS[i][0], UITheme.FONT_SMALL, UITheme.MUTED))
		_rows.add_child(Bar.new(best / mine[i] if quick else mine[i] / best))
		var n := UITheme.label(("%.1f %s" if ROWS[i][1] == "s" else "%.0f %s") % [mine[i], ROWS[i][1]], UITheme.FONT_SMALL)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.add_child(n)


func take_out(id: String) -> void:
	rojan.player.firearm.take_out(id)
	show_gun(id)
