class_name PlaceOffer
extends PanelContainer
## The card at a place not yet known (RojanGuide): its name, what can be done
## there, and the question with its button. A finger presses the button; on
## a keyboard the key stands on it. It holds nothing up: left alone it goes.

const WIDE := 490.0
const LEAST := 380.0           ## narrower than this it does not stand beside the task
const GAP := 10.0
const SMALL := 17

var guide: RojanGuide
var _name: Label
var _do: Label
var yes: UIButton
var no: UIButton
var _tween: Tween


func setup(p_guide: RojanGuide) -> PlaceOffer:
	guide = p_guide
	name = "PlaceOffer"
	return self


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	theme = UITheme.build(Settings.get_value("ui/text_scale"))
	var box := HudStyle.plate(0.62)
	box.set_content_margin_all(8)
	box.content_margin_left = 14
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	_name = UITheme.label("", SMALL, HudStyle.GOLD)
	_name.add_theme_font_override("font", UITheme.STRONG)
	_do = UITheme.label("", SMALL - 2)
	var question := UITheme.label("Do you want to know this place?", SMALL)
	for l: Label in [_name, _do, question]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(l)
	yes = UIButton.new("Yes", UIButton.Variant.PRIMARY)
	no = UIButton.new("×")
	no.tooltip_text = "Close"
	for b: UIButton in [yes, no]:
		b.custom_minimum_size = Vector2(76 if b == yes else 52, 52)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE       # the game keeps its keys
		row.add_child(b)
	no.add_theme_font_size_override("font_size", roundi(26 * float(Settings.get_value("ui/text_scale"))))
	yes.pressed.connect(func() -> void: guide.show_place(guide.asked))
	no.pressed.connect(func() -> void: guide.put_away())


func ask(called: String, to_do: String) -> void:
	_name.text = called
	_do.text = to_do
	var key := KeyBinds.word(InputActions.TOUR)
	yes.text = "Yes"
	if not Settings.touch_controls_visible() and key != "":
		yes.text = "%s  [%s]" % [Lang.words("Yes"), key]
	visible = true
	_place()
	Sfx.play_ui(&"pickup", -14.0)
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.0 if Settings.get_value("ui/reduced_motion") else 0.25)
	# wrapped words are a frame late with their height
	await get_tree().process_frame
	if is_inside_tree():
		_place()


func put_away() -> void:
	if _tween:
		_tween.kill()
	visible = false


## High in the middle: beside what there is to do when there is room between it
## and the buttons, else under it; and under whatever message stands there.
func _place() -> void:
	var sr := Screen.safe_rect()
	var up := Screen.is_portrait()
	var hud := guide.rojan.hud
	var wide := minf(WIDE, sr.size.x - 40.0)
	var x := sr.get_center().x - wide * 0.5
	var under := sr.position.y + (384.0 if up else 72.0)
	if hud.objective_label.visible and hud.objective_label.text != "" and not up:
		var o := Rect2(hud.objective_label.position, hud.objective_label.size * hud.objective_label.scale)
		if o.end.x + GAP > x:
			var right := sr.end.x
			for b in hud._touch_controls:
				if b.visible and b.position.y < under + 130.0 and b.position.x > o.end.x:
					right = minf(right, b.position.x)
			if right - o.end.x - GAP * 2.0 >= LEAST:
				x = o.end.x + GAP
				wide = minf(wide, right - GAP - x)
			else:
				under = maxf(under, o.end.y + 8.0)
	size = Vector2(wide, 0.0)
	for other: Control in [hud.notices, hud.toast_label]:
		if other.modulate.a > 0.05 and other.position.y < sr.get_center().y:
			under = maxf(under, other.position.y + other.size.y * other.scale.y + 8.0)
	position = Vector2(x, under)


func _process(_delta: float) -> void:
	if visible:
		_place()
