class_name HubBar
extends PanelContainer
## The head of Rojan's pages: the pages themselves as tabs, and at the other
## end the hour, the weather, the season and who is there. Every word of it
## is read from the running game.

signal asked(tab: String)
signal closed

const TABS := [["map", "Map"], ["missions", "Missions"], ["gear", "Equipment"], ["journal", "Journal"], ["commander", "Commander"], ["clan", "Clan"], ["settings", "Settings"]]

var rojan: Rojan
var tabs := {}
var back: UIButton
var _status: Label
var _t := 0.0


func setup(rj: Rojan, now: String) -> HubBar:
	rojan = rj
	name = "Hub"
	var box := UITheme.panel_box(UITheme.INK, 0)
	box.set_border_width_all(0)
	box.border_width_bottom = 1
	box.content_margin_top = 4
	box.content_margin_bottom = 0
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	col.add_child(row)
	var scroll := ScrollContainer.new()     # an upright phone has not room for all
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(scroll)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 2)
	scroll.add_child(line)
	for t: Array in TABS:
		if t[0] == "commander" and rojan.commander == null or t[0] == "clan" and Demo.on():
			continue
		var b := _tab(t[1], t[0] == now)
		b.pressed.connect(func() -> void: asked.emit(t[0]))
		line.add_child(b)
		tabs[t[0]] = b
	_status = UITheme.label("", UITheme.FONT_SMALL, UITheme.MUTED)
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.visible = not Screen.is_portrait()
	row.add_child(_status)
	back = UIButton.new("Back")
	back.custom_minimum_size = Vector2(110, 52)
	back.pressed.connect(func() -> void: closed.emit())
	row.add_child(back)
	col.add_child(Motif.new(7.0))
	_say()
	_into_view.call_deferred(scroll, now)
	return self


## The open page's tab is in view, from whichever side the language starts.
func _into_view(scroll: ScrollContainer, now: String) -> void:
	await get_tree().process_frame
	if is_instance_valid(scroll) and tabs.has(now):
		scroll.ensure_control_visible(tabs[now])


static func _tab(text: String, now: bool) -> UIButton:
	var b := UIButton.new(text)
	b.custom_minimum_size = Vector2(112, 52)
	b.set_chosen(now)
	var bare := StyleBoxFlat.new()
	bare.draw_center = false
	bare.content_margin_left = 16
	bare.content_margin_right = 16
	var on := bare.duplicate() as StyleBoxFlat
	on.draw_center = true
	on.bg_color = Color(UITheme.ACCENT, 0.13)
	on.border_color = UITheme.ACCENT
	on.border_width_bottom = 3
	b.add_theme_stylebox_override("normal", bare)
	b.add_theme_stylebox_override("pressed", on)
	b.add_theme_stylebox_override("hover_pressed", on)
	b.add_theme_color_override("font_color", UITheme.MUTED)
	return b


func _process(delta: float) -> void:
	_t += delta
	if _t > 1.0:
		_t = 0.0
		_say()


func _say() -> void:
	_status.text = "   ".join(status(rojan).map(func(w: String) -> String: return Lang.words(w))) + "  "


## The hour, the sky, the season, and whether anyone else is there.
static func status(rj: Rojan) -> Array:
	var h := float(Campaign.world.hour)
	var out := ["%02d:%02d" % [int(h), int(fposmod(h, 1.0) * 60.0)], rj._weather.capitalize(), str(rj.land_now.get("name", "spring")).capitalize()]
	if rj.market:
		out.append(Purse.words(rj.market.purse.dinars))
	if Net.active():
		out.append("Online: %d" % maxi(1, Net.peers.size()))
	else:
		out.append("Playing alone")
	return out
