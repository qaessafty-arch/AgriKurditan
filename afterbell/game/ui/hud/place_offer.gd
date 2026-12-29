class_name PlaceOffer
extends PanelContainer
## The card at a place not yet known (RojanGuide): its name, what can be done
## there, and the question with its button. A finger presses the button; on
## a keyboard the key stands on it. It holds nothing up: left alone it goes.

const WIDE := 460.0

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
	var box := HudStyle.plate(0.72)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	_name = UITheme.label("", UITheme.FONT_BODY, HudStyle.GOLD)
	_name.add_theme_font_override("font", UITheme.STRONG)
	col.add_child(_name)
	_do = UITheme.label("", UITheme.FONT_SMALL)
	_do.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_do)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	yes = UIButton.new("Do you want to know this place?", UIButton.Variant.PRIMARY)
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no = UIButton.new("×")
	no.tooltip_text = "Close"
	for b: UIButton in [yes, no]:
		b.custom_minimum_size = Vector2(64, 60)
		b.focus_mode = Control.FOCUS_NONE       # the game keeps its keys
		row.add_child(b)
	no.add_theme_font_size_override("font_size", roundi(30 * float(Settings.get_value("ui/text_scale"))))
	yes.pressed.connect(func() -> void: guide.show_place(guide.asked))
	no.pressed.connect(func() -> void: guide.put_away())


func ask(called: String, to_do: String) -> void:
	_name.text = called
	_do.text = to_do
	var key := KeyBinds.word(InputActions.TOUR)
	yes.text = "Do you want to know this place?"
	if not Settings.touch_controls_visible() and key != "":
		yes.text = "%s  [%s]" % [Lang.words(yes.text), key]
	visible = true
	# "Discovered: ..." says no more than the card does
	var hud := guide.rojan.hud
	if hud.toast_label.text.contains(Lang.words(called)):
		hud._toast_t = 0.0
		hud.toast_label.modulate.a = 0.0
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


## High in the middle, under whatever message stands there.
func _place() -> void:
	var sr := Screen.safe_rect()
	var up := Screen.is_portrait()
	var wide := minf(WIDE, sr.size.x - 40.0)
	_do.custom_minimum_size.x = wide - 24.0
	size = Vector2(wide, 0.0)
	var under := sr.position.y + (384.0 if up else 84.0)
	var hud := guide.rojan.hud
	if hud.objective_label.visible and not up:
		var o := Rect2(hud.objective_label.position, hud.objective_label.size * hud.objective_label.scale)
		if o.end.x > sr.get_center().x - wide * 0.5:
			under = maxf(under, o.end.y + 8.0)
	for other: Control in [hud.notices, hud.toast_label]:
		if other.modulate.a > 0.05 and other.position.y < sr.get_center().y:
			under = maxf(under, other.position.y + other.size.y * other.scale.y + 8.0)
	position = Vector2(sr.get_center().x - wide * 0.5, under)


func _process(_delta: float) -> void:
	if visible:
		_place()
