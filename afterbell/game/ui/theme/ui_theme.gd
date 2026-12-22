class_name UITheme
## Builds the game's UI Theme in code from a small set of tokens, so text
## size and colours stay consistent everywhere and follow the text-size
## setting.

## Look 4: one family of warm charcoals for every surface, darkest at the
## back: SHADE (dims the game, HUD plates), PANEL and SURFACE (panels over
## the game, full menus), PANEL_LIGHT (controls on them).
const INK := Color("211f1c")
const SHADE := Color("0d0c0b")
const PANEL := Color("181715d1")
const SURFACE := Color("181715f7")
const PANEL_LIGHT := Color("2e2b27f0")
const PANEL_HOVER := Color("3b3731f5")
const PANEL_PRESSED := Color("211f1cfa")
const CREAM := Color("f0e4c8")
const MUSTARD := Color("e0b35a")
const CYAN := Color("6fd6ff")
const ENERGY := Color("58c8ff")
const TEAL := Color("2f7f7a")
const RED := Color("c4463c")
const HEALTH := Color("d45a4a")
const STAMINA := Color("e2b54a")
const MUTED := Color(0.94, 0.89, 0.78, 0.6)
## Small headings over a group of rows.
const HEADING := Color("b9ab8e")
## HUD round buttons (Stage 2): one flat dark body for every button and a
## single filled colour for the one primary action. No per-button colours.
const BUTTON := Color("181715")
const PRIMARY := Color("a5523b")

const FONT_BODY := 22
const FONT_SMALL := 18
const FONT_TITLE := 34
const RADIUS := 14


static func panel_box(color: Color = PANEL, radius: int = RADIUS, border: Color = Color(1, 1, 1, 0.08)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(2)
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


static func build(text_scale: float = 1.0) -> Theme:
	var t := Theme.new()
	t.default_font_size = int(FONT_BODY * text_scale)
	t.set_color("font_color", "Label", Color.WHITE if Settings.get_value("ui/high_contrast") else CREAM)
	t.set_color("font_outline_color", "Label", INK)
	t.set_constant("outline_size", "Label", 0)
	t.set_stylebox("panel", "PanelContainer", panel_box())
	t.set_stylebox("panel", "Panel", panel_box())

	var normal := panel_box(PANEL_LIGHT, 12)
	normal.content_margin_top = 14
	normal.content_margin_bottom = 14
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = PANEL_HOVER
	hover.border_color = MUSTARD
	# Pressed and selected: a gold edge, not a colour fill, to keep one
	# restrained accent across every screen.
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = PANEL_PRESSED
	pressed.border_color = MUSTARD
	var focus := normal.duplicate() as StyleBoxFlat
	focus.border_color = MUSTARD
	focus.set_border_width_all(3)
	focus.draw_center = false
	for type in ["Button", "OptionButton", "CheckButton"]:
		t.set_stylebox("normal", type, normal)
		t.set_stylebox("hover", type, hover)
		t.set_stylebox("pressed", type, pressed)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("disabled", type, normal)
		t.set_color("font_color", type, CREAM)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, MUSTARD)
		t.set_color("font_hover_pressed_color", type, MUSTARD)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_font_size("font_size", type, int(FONT_BODY * text_scale))

	# Switches: no box, a large drawn pill that reads clearly at arm's length.
	var bare := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", bare)
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = MUSTARD
	ring.set_border_width_all(2)
	ring.set_corner_radius_all(20)
	t.set_stylebox("focus", "CheckButton", ring)
	t.set_icon("checked", "CheckButton", _switch(true))
	t.set_icon("unchecked", "CheckButton", _switch(false))
	t.set_icon("checked_disabled", "CheckButton", _switch(true, 0.4))
	t.set_icon("unchecked_disabled", "CheckButton", _switch(false, 0.4))

	var field := panel_box(PANEL_PRESSED, 12)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("read_only", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", focus)
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("caret_color", "LineEdit", MUSTARD)

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.15)
	track.set_corner_radius_all(6)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = MUSTARD
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", _dot(28, CREAM))
	t.set_icon("grabber_highlight", "HSlider", _dot(28, Color.WHITE))
	return t


## A 72x40 switch: gold track with the knob right when on, dim track with
## the knob left when off.
static func _switch(on: bool, alpha := 1.0) -> Texture2D:
	var w := 72
	var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := h / 2.0
	var track := Color(MUSTARD, alpha) if on else Color(1, 1, 1, 0.18 * alpha)
	var knob_c := Vector2(w - r, r) if on else Vector2(r, r)
	var knob := Color(INK, alpha) if on else Color(CREAM, alpha)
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


static func label(text: String, size: int = FONT_BODY, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", int(size * float(Settings.get_value("ui/text_scale"))))
	l.add_theme_color_override("font_color", color)
	return l
