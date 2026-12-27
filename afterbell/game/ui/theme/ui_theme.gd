class_name UITheme
## Builds the game's UI Theme in code from a small set of tokens, so text
## size and colours stay consistent everywhere and follow the text-size
## setting.

## Look 7 (owner, 2026-12-27): the menus wear the HUD's colours (HudStyle):
## charcoal ground and panels, soft white and warm grey type, and gold for
## what is chosen or yours. GOLD, paler, is for what is rare or first, and
## muted olive for friends and quiet notes. Red is danger, amber a warning,
## and nothing else is coloured. A thin row of diamonds (Motif), the
## plainest figure of woven work, closes the head of a page. Solid surfaces
## with one-pixel edges; no glow, glass or gradient. SHADE is the darkest
## (dims the game), then PANEL and SURFACE, then PANEL_LIGHT (controls on
## them).
const INK := Color("0d0f0c")
const SHADE := Color("090a08")
const PANEL := Color("141613e6")
const SURFACE := Color("141613fa")
const PANEL_LIGHT := Color("252821f5")
const PANEL_HOVER := Color("34382ef8")
## A chosen or pressed control: charcoal with some of the gold in it.
const PANEL_PRESSED := Color("41361efa")
const FIELD := Color("0d0f0cfa")
const EDGE := HudStyle.EDGE
const TEXT := HudStyle.SOFT
const ACCENT := HudStyle.GOLD
## For the rare and the first only: an old place, a record, a rank.
const GOLD := Color("f2e0a8")
## The same gold for a filled control, dark enough for white words on it.
const ACCENT_DEEP := Color("76592a")
const INFO := HudStyle.FRIEND
const WARN := Color("e8953a")
const RED := Color("e5574b")
const MUTED := HudStyle.MUTED
## Small headings over a group of rows.
const HEADING := Color("a3a493")

const FONT_BODY := 22
const FONT_SMALL := 18
const FONT_TITLE := 34
## Corners: 8 for a panel or a plate, 4 for a control on it.
const RADIUS := 8
const RADIUS_SMALL := 4
## Barlow, and Vazirmatn for Arabic script (Sorani); see assets/ui/fonts.
## The body weight is the project's default font (project.godot, gui/theme).
const STRONG: Font = preload("res://ui/theme/font_strong.tres")
## Titles and the large figures of the HUD: Barlow, and Noto Kufi Arabic, the
## squarer hand of signs, for Kurdish and Arabic.
const DISPLAY: Font = preload("res://ui/theme/font_title.tres")


static func panel_box(color: Color = PANEL, radius: int = RADIUS, border: Color = EDGE) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(1)
	if Settings.get_value("ui/high_contrast"):
		# Opaque panels with a clear edge, for readability.
		sb.bg_color = Color(color.r, color.g, color.b, maxf(color.a, 0.97))
		sb.border_color = Color(1, 1, 1, 0.55)
		sb.set_border_width_all(3)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## The dark plate behind words and values over the game.
static func plate(alpha := 0.66) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(SHADE, 0.92 if Settings.get_value("ui/high_contrast") else alpha)
	sb.border_color = EDGE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(RADIUS)
	return sb


static func build(text_scale: float = 1.0) -> Theme:
	var t := Theme.new()
	t.default_font_size = int(FONT_BODY * text_scale)
	t.set_color("font_color", "Label", Color.WHITE if Settings.get_value("ui/high_contrast") else TEXT)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 0)
	t.set_constant("line_spacing", "Label", -2)   # the Arabic letters already make a line tall
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())

	var normal := panel_box(PANEL_LIGHT, RADIUS_SMALL)
	normal.content_margin_top = 9
	normal.content_margin_bottom = 9
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = PANEL_HOVER
	hover.border_color = Color(1, 1, 1, 0.3)
	# Chosen: a golden ground and a gold foot. Focused (keyboard, gamepad): a
	# white ring round the control. The two never look alike.
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = PANEL_PRESSED
	pressed.border_color = ACCENT
	pressed.border_width_left = 0
	pressed.border_width_right = 0
	pressed.border_width_top = 0
	pressed.border_width_bottom = 3
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = TEXT
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(RADIUS_SMALL)
	var off := normal.duplicate() as StyleBoxFlat
	off.bg_color = Color(PANEL_LIGHT, 0.45)
	for type in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("disabled", type, off)
		t.set_stylebox("hover_pressed", type, pressed)
		# written from the right the engine asks for these by other names
		for st: Array in [["normal", normal], ["hover", hover], ["pressed", pressed], ["disabled", off], ["hover_pressed", pressed]]:
			t.set_stylebox(st[0] + "_mirrored", type, st[1])
		t.set_font("font", type, STRONG)
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, Color.WHITE)
		t.set_color("font_hover_pressed_color", type, Color.WHITE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_font_size("font_size", type, int(FONT_BODY * text_scale))

	# Switches: no box, a large drawn pill that reads clearly at arm's length.
	var bare := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", bare)
		t.set_stylebox(st + "_mirrored", "CheckButton", bare)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = TEXT
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(20)
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	t.set_icon("checked_disabled", "CheckButton", _switch(true, 0.4))
	t.set_icon("unchecked_disabled", "CheckButton", _switch(false, 0.4))
	t.set_icon("checked_mirrored", "CheckButton", _switch(true, 1.0, true))
	t.set_icon("unchecked_mirrored", "CheckButton", _switch(false, 1.0, true))
	t.set_icon("checked_disabled_mirrored", "CheckButton", _switch(true, 0.4, true))
	t.set_icon("unchecked_disabled_mirrored", "CheckButton", _switch(false, 0.4, true))

	var field := panel_box(FIELD, RADIUS_SMALL)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", ACCENT)

	# the tab row of a TabContainer, the same as a row of chosen buttons
	for st: Array in [["tab_unselected", normal], ["tab_hovered", hover], ["tab_selected", pressed], ["tab_focus", focus], ["tab_disabled", off]]:
		t.set_stylebox(st[0], "TabContainer", st[1])
	t.set_stylebox("panel", "TabContainer", StyleBoxEmpty.new())
	t.set_font("font", "TabContainer", STRONG)
	t.set_color("font_selected_color", "TabContainer", Color.WHITE)
	t.set_color("font_unselected_color", "TabContainer", MUTED)
	t.set_constant("side_margin", "TabContainer", 0)
	t.set_constant("h_separation", "TabContainer", 8)
	t.set_stylebox("panel", "PopupMenu", panel_box(SURFACE, RADIUS_SMALL))
	t.set_stylebox("hover", "PopupMenu", pressed)
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_font_size("font_size", "PopupMenu", int(FONT_BODY * text_scale))
	t.set_constant("v_separation", "PopupMenu", 18)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.15)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = ACCENT
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(28, TEXT))
	t.set_icon("grabber_highlight", "HSlider", _dot(28, Color.WHITE))
	return t


## A 72x40 switch: gold track with the knob right when on, dim track with
## the knob left when off; the other way about where writing starts at the right.
static func _switch(on: bool, alpha := 1.0, mirrored := false) -> Texture2D:
	var w := 72
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := h / 2.0
	var track := Color(ACCENT_DEEP, alpha) if on else Color(1, 1, 1, 0.18 * alpha)
	var knob_c := Vector2(w - r, r) if on != mirrored else Vector2(r, r)
	var knob := Color(TEXT, alpha)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, r, w - r)
			var d_track := p.distance_to(Vector2(cx, r))
			var a_track := clampf(r - d_track, 0.0, 1.0)
			var a_knob := clampf(r - 5.0 - p.distance_to(knob_c), 0.0, 1.0)
			var c := Color(track, track.a * a_track)
			c = c.blend(Color(knob, knob.a * a_knob))
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _dot(size: int, color: Color) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := Vector2(size, size) / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var a := clampf(size / 2.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(color, a))
	return ImageTexture.create_from_image(img)


## The dimming behind a menu or a question: the game stays visible, quiet.
static func dim(alpha := 0.66) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(SHADE, alpha)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r


## The small heading over a group of rows, the same in every menu.
static func heading(text: String) -> Label:
	return label(text.to_upper(), FONT_SMALL, HEADING)


static func label(text: String, size: int = FONT_BODY, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * float(Settings.get_value("ui/text_scale"))))
	l.add_theme_color_override("font_color", color)
	if size >= FONT_TITLE:
		l.add_theme_font_override("font", DISPLAY)
	return l
