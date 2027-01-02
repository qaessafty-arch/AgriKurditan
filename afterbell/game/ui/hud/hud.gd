class_name HUD
extends CanvasLayer
## Gameplay HUD for touch, keyboard and gamepad.
##
## Two dedicated layouts (landscape primary, portrait alternative), both
## computed from the safe area in canvas units where the short side is
## always 720, so controls keep their physical size when the phone turns.
## On rotation every held touch is released and new touches are ignored for
## a moment, which prevents accidental presses while the hand moves.
##
## The HUD only writes InputMap actions and camera look deltas. It never
## touches gameplay objects, so gameplay works identically without it.

signal look_drag(delta: Vector2)
signal pause_pressed
signal sprint_toggled(on: bool)

const ROTATION_INPUT_BLOCK_MS := 350
const ICONS := HudSigns.ICONS
const R_PRIMARY := HudPlaces.R_PRIMARY
const R_MAIN := HudPlaces.R_MAIN
const R_SECONDARY := HudPlaces.R_SECONDARY
const R_UTILITY := HudPlaces.R_UTILITY

var joystick: TouchJoystick
var look: TouchLookArea
var btn_jump: TouchButton
var btn_dodge: TouchButton
var btn_pack: TouchButton
var has_pack := false
var btn_interact: TouchButton
var btn_sprint: TouchButton
var btn_crouch: TouchButton
var btn_pause: TouchButton
var btn_attack: TouchButton
var btn_lock: TouchButton
var btn_grenade: TouchButton             # layout id "power2", as players' saved layouts have it
var btn_shoot: TouchButton
var btn_swap: TouchButton
var btn_reload: TouchButton
var weapon_card: WeaponCard
## Once the player is handed a gun the shoot button shows; `scope_ready` shows the lock button,
## which then works the rifle's scope.
var peaceful := false        ## the story: nothing to fight with, so none of its buttons
var armed := false
var scope_ready := false
var btn_item: TouchButton
var btn_fire2: TouchButton             # the left hand's, on Rojan when asked for
var dialogue: DialogueBox
var combat_overlay: CombatOverlay
var vitals: VitalsBar
var objective_label: Label
var minimap: RojanMinimap
var prompt_label: PromptChip
var notices: NoticeCard
var equipment: EquipmentStrip
var director: HudDirector        ## which preset, and how strongly each part stands
const TOAST_LEAST := 380.0       ## the narrowest a message beside the task card gets
const TOAST_UNDER := 470.0       ## as wide as one under it gets
var _toast_top := 0.0
var _toast_y := 0.0

var toast_label: Label
var edit_overlay: Control
var _root: Control
var _touch_controls: Array[TouchControl] = []
var _prompt := ""
var _toast_t := 0.0
var _plate_text := {}            # plated Label -> text it was last fitted to
var _plate_max := {}             # plated Label -> its maximum width
var editing := false
var sprint_on := false
## Cinematic mode hides everything but the dialogue box (films).
var _hidden_for_cine: Array[CanvasItem] = []


func set_cinematic(on: bool) -> void:
	if on and _hidden_for_cine.is_empty():
		release_all()
		_hide_for_cine()
		notices.hold(true)
	elif not on and not _hidden_for_cine.is_empty():
		for c in _hidden_for_cine:
			if is_instance_valid(c):
				c.visible = true
		_hidden_for_cine.clear()
		notices.hold(false)
		_layout()


## Also run after a layout, which shows the controls again (a fight nearby,
## a turned phone).
func _hide_for_cine() -> void:
	for c in _root.get_children():
		if c is CanvasItem and c != dialogue and (c as CanvasItem).visible:
			(c as CanvasItem).visible = false
			if not _hidden_for_cine.has(c):
				_hidden_for_cine.append(c)


## Shows the corner map, once it has land to show (RojanMinimap.setup).
func show_minimap() -> void:
	minimap.visible = true
	_layout()


func is_cinematic() -> bool:
	return not _hidden_for_cine.is_empty()


## Whose face the player card shows (set before the HUD enters the tree).
var face_outfit := "peshmerga"
var face_look := "0"
var face_person := ""


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR   # thumbs stay where they are in every language
	add_child(_root)

	combat_overlay = HudParts.make("damage") as CombatOverlay
	_root.add_child(combat_overlay)

	look = TouchLookArea.new()
	look.look_drag.connect(func(d: Vector2) -> void: look_drag.emit(d))
	_root.add_child(look)

	vitals = HudParts.make("vitals") as VitalsBar
	vitals.outfit = face_outfit
	vitals.look = face_look
	vitals.person = face_person
	_root.add_child(vitals)
	objective_label = _make_label(20, HudStyle.SOFT)
	Lang.page(objective_label)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label = HudParts.make("prompt") as PromptChip
	_root.add_child(prompt_label)
	toast_label = _make_label(18, HudStyle.SOFT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_stylebox_override("normal", backing_plate())
	objective_label.add_theme_stylebox_override("normal", quest_card())

	joystick = TouchJoystick.new()
	joystick.layout_id = "joystick"
	# Sprint on touch is a toggle (holding a button while steering and
	# looking is awkward on a phone); keyboard/gamepad sprint is held.
	btn_sprint = _button("sprint", &"", "tap", "SPRINT")
	btn_sprint.pressed.connect(func() -> void: set_sprint(not sprint_on))
	btn_crouch = _button("crouch", InputActions.CROUCH, "tap", "CROUCH")
	btn_dodge = _button("dodge", InputActions.DODGE, "tap", "DODGE")
	btn_jump = _button("jump", InputActions.JUMP, "tap", "JUMP")
	btn_interact = _button("interact", InputActions.INTERACT, "tap", "")
	btn_attack = _button("attack", InputActions.ATTACK, "tap", "STRIKE")
	btn_attack.primary = true
	btn_lock = _button("lock", InputActions.LOCK, "tap", "LOCK")
	btn_grenade = _button("power2", InputActions.GRENADE, "tap", "GRENADE")
	btn_grenade.icon_name = "grenade"
	btn_pack = _button("pack", InputActions.BACKPACK, "tap", "BACKPACK")
	btn_item = _button("item", InputActions.ITEM, "tap", "QUICK ITEM")
	btn_shoot = _button("shoot", InputActions.SHOOT, "tap", "SHOOT")
	btn_swap = _button("swap", InputActions.SWAP_GUN, "tap", "NEXT GUN")
	btn_reload = _button("reload", InputActions.RELOAD, "tap", "RELOAD")
	btn_fire2 = _button("fire2", InputActions.SHOOT, "hold", "SHOOT")
	btn_fire2.icon_name = "fire"
	btn_fire2.dragged.connect(look_drag.emit)
	btn_pause = _button("pause", &"", "tap", "PAUSE")
	btn_pause.pressed.connect(func() -> void: pause_pressed.emit())
	_root.add_child(joystick)
	drive_pad = DrivePad.new().setup(_root)
	add_child(drive_pad)
	_touch_controls = [joystick, btn_sprint, btn_crouch, btn_dodge, btn_jump, btn_interact, btn_attack, btn_lock, btn_grenade, btn_item, btn_shoot, btn_swap, btn_reload, btn_fire2, btn_pack, btn_pause]
	for c in _touch_controls:
		if c != joystick:
			_root.add_child(c)
		c.layout_moved.connect(_layout)

	minimap = HudParts.make("corner_map") as RojanMinimap
	minimap.visible = false
	_root.add_child(minimap)
	dialogue = DialogueBox.new()
	_root.add_child(dialogue)
	Lang.page(dialogue)
	_build_edit_overlay()
	Events.interaction_prompt_changed.connect(_on_prompt)
	Events.toast_requested.connect(toast)
	Events.objective_changed.connect(func(t: String) -> void: objective_label.text = t)
	Events.player_vitals_changed.connect(_on_vitals)
	Events.ride_changed.connect(set_ride)
	weapon_card = HudParts.make("weapon") as WeaponCard
	weapon_card.visible = false
	_root.add_child(weapon_card)
	dialogue.visibility_changed.connect(_place_card)
	equipment = HudParts.make("equipment") as EquipmentStrip
	_root.add_child(equipment)
	notices = HudParts.make("notice") as NoticeCard
	_root.add_child(notices)
	Events.mission_notice.connect(notices.say)
	Events.player_armor_changed.connect(vitals.set_armor)
	ride_hud = HudParts.make("ride") as RideHud
	_root.add_child(ride_hud)
	ride_hud.visibility_changed.connect(_layout)
	Events.crouch_changed.connect(set_crouching)
	Events.firearm_changed.connect(set_firearm)
	Events.orientation_changed.connect(_on_orientation)
	Events.settings_changed.connect(_on_settings)
	get_viewport().size_changed.connect(_layout)
	director = HudDirector.new(self)
	add_child(director)
	for pair: Array in [["vitals", vitals], ["weapon", weapon_card], ["equipment", equipment], ["objective", objective_label], ["ride", ride_hud], ["map", minimap]]:
		director.adopt(pair[0], pair[1])
	for b: TouchButton in [btn_lock, btn_grenade, btn_item, btn_swap, btn_reload, btn_fire2]:
		director.adopt("buttons", b)
	btn_shoot.pressed.connect(director.tell.bind("buttons"))      # the gun is up: what goes with it too
	director.note_goal(objective_label.text)
	_on_prompt("")
	_layout()


## A dark, soft-edged plate behind HUD text so it stays readable over
## bright sky, sea glare or snow.
static func backing_plate() -> StyleBoxFlat:
	return HudStyle.card()


## The current-objective card: the dark plate with a gold edge.
static func quest_card() -> StyleBoxFlat:
	var sb := backing_plate()
	sb.border_color = HudStyle.GOLD
	sb.set_border_width_all(0)
	sb.border_width_left = 4
	sb.set_corner_radius_all(UITheme.RADIUS_SMALL)
	sb.content_margin_left = 14
	return sb


## Shrinks a plated label to its text (no wide empty plate), within `max_w`;
## `centre_x` keeps centred labels (toasts) centred. Empty text hides it.
func fit_plate(l: Label, max_w: float, centre_x := NAN) -> void:
	_plate_text[l] = l.text
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	var inner := max_w - 24.0
	var words := Lang.words(l.text)   # as it is shown, not as it is written in the code
	var w := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, inner, fs).x if words != "" else 0.0
	# wrapped only when it must be: a wrapped label keeps the height of its
	# last text for a while, and the card stood half empty
	l.autowrap_mode = TextServer.AUTOWRAP_OFF if font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= inner else TextServer.AUTOWRAP_WORD_SMART
	l.size = Vector2(minf(max_w, ceilf(w) + 28.0), 0)
	if not is_nan(centre_x):
		l.position.x = centre_x - l.size.x * 0.5
	l.self_modulate.a = 1.0 if l.text != "" else 0.0


## Where a message may stand, as [its greatest width, its middle, its top]:
## beside the task card when it is as high up. If a long task leaves too little
## room there it goes under the card, between the two columns of buttons.
func _toast_room() -> Array:
	var mid := Screen.safe_rect().get_center().x
	var most: float = _plate_max[toast_label]
	var under := objective_label.position.y + objective_label.size.y * objective_label.scale.y
	if not armed or not objective_label.visible or objective_label.text == "" or _toast_top > under:
		return [most, mid, _toast_top]
	var room := 2.0 * (mid - (objective_label.position.x + objective_label.size.x * objective_label.scale.x + 12.0))
	if room < TOAST_LEAST:
		return [minf(TOAST_UNDER, most), mid, under + 10.0]
	return [minf(room, most), mid, _toast_top]


func _make_label(size: int, color: Color) -> Label:
	var l := UITheme.label("", size, color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	return l


func _button(id: String, action: StringName, mode: String, text: String) -> TouchButton:
	var b := TouchButton.new()
	b.layout_id = id
	b.action = action
	b.mode = mode
	b.text = text
	b.icon_name = ICONS.get(id, "")
	return b


## Sets a button's action word and the icon that shows it, together.
func set_word(b: TouchButton, word: String) -> void:
	b.text = word
	b.icon_name = HudSigns.WORD_ICONS.get(word, b.icon_name)
	b.queue_redraw()


# --------------------------------------------------------------------------
# layout

## Where everything stands is HudPlaces' to say; these two stay for tests.
func compute_layout(portrait: bool, sr: Rect2, button_scale: float, left_handed: bool) -> Dictionary:
	return HudPlaces.compute(portrait, sr, button_scale, left_handed)


func panel_rects(portrait: bool, sr: Rect2, map_scale: float, map_shown: bool) -> Dictionary:
	return HudPlaces.panels(portrait, sr, map_scale, map_shown)


func _layout() -> void:
	var portrait := Screen.is_portrait()
	var sr := Screen.safe_rect()
	var L := compute_layout(portrait, sr, Settings.get_value("ui/button_scale"), Settings.get_value("ui/left_handed"))
	L["fire2"] = HudPlaces.left_fire(portrait, sr, L["fit_scale"], Settings.get_value("ui/left_handed"))
	for c in _touch_controls:
		var e: Array = L[c.layout_id]
		c.place(e[0], e[1])
	joystick.zone = L["zone"]
	var touch := Settings.touch_controls_visible() or editing
	for c in _touch_controls:
		c.visible = touch or c == btn_pause
	btn_interact.visible = touch and _prompt != "" or editing
	btn_lock.visible = touch and (editing or scope_ready)
	btn_grenade.visible = touch and (armed or editing)
	btn_shoot.visible = touch and (armed or editing)
	btn_swap.visible = touch and (armed or editing)
	btn_reload.visible = touch and (armed or editing)
	if pedals():
		btn_shoot.visible = touch      # with or without a gun of their own
		btn_reload.visible = touch
	btn_fire2.visible = touch and armed and Settings.get_value("ui/left_fire")
	btn_pack.visible = touch and has_pack
	if not editing:
		for c in _touch_controls:
			# a mode's own gun keeps its buttons even where the player hid them
			var kept := ((c == btn_shoot or c == btn_swap or c == btn_grenade or c == btn_reload) and armed) or (c == btn_lock and scope_ready)
			if HudLayout.is_hidden(c.layout_id) and not kept:
				c.visible = false
	if peaceful and not editing and not pedals():
		for c: Control in [btn_attack, btn_grenade, btn_lock, btn_shoot, btn_fire2, btn_swap, btn_reload]:
			c.visible = c.visible and ride_words.has(_id_of(c))
	if blade and not editing:
		btn_shoot.visible = touch
		btn_lock.visible = touch
	if one_gun and not editing:
		btn_swap.visible = false
		btn_grenade.visible = false
	if not ride_words.is_empty() and not editing:
		for c in _touch_controls:
			if not ride_words.has(_id_of(c)) and c not in [btn_pause, btn_pack, btn_interact, joystick, btn_item]:
				c.visible = false
	drive_pad.place(self, touch, portrait, sr)
	ride_hud.position = RideHud.spot(portrait, sr)
	_refresh_item()
	look.visible = touch
	# text panels
	var P := panel_rects(portrait, sr, HudLayout.map_scale(), minimap.visible)
	for pair in [[vitals, "vitals"], [objective_label, "objective"], [minimap, "minimap"]]:
		var rect: Rect2 = P[pair[1]]
		(pair[0] as Control).position = rect.position
		(pair[0] as Control).size = rect.size
	if portrait:
		prompt_label.position = Vector2(sr.position.x, sr.end.y - 520)
		toast_label.position = Vector2(sr.position.x, sr.position.y + sr.size.y * 0.34)
	else:
		prompt_label.position = Vector2(sr.position.x, sr.end.y - 90)
		if ride_hud.visible:
			prompt_label.position.y = ride_hud.position.y - 52.0   # clear of the plate
		toast_label.position = Vector2(sr.position.x, sr.position.y + (86.0 if armed else sr.size.y * 0.22))   # with a gun: clear of the aim
	# text panel scale (HUD editor): the cards keep their corner, grow down
	var ps := HudLayout.panel_scale()
	for p: Control in [vitals, objective_label]:
		p.scale = Vector2(ps, ps)
	objective_label.position.y = vitals.position.y + (objective_label.position.y - vitals.position.y) * ps
	dialogue.place(sr, portrait)
	_place_call()
	_place_card()
	prompt_label.size = Vector2(sr.size.x, PromptChip.TALL)
	toast_label.size = Vector2(sr.size.x - 80, 90)
	toast_label.position.x = sr.position.x + 40
	prompt_label.visible = not touch and _prompt != ""
	_plate_max[objective_label] = objective_label.size.x
	_plate_max[toast_label] = toast_label.size.x
	_toast_top = toast_label.position.y
	_plate_text.clear()
	if editor_bar:
		editor_bar.reset_size()
		var bw := editor_bar.get_combined_minimum_size().x
		editor_bar.position = Vector2(sr.get_center().x - bw / 2.0, sr.position.y + (176.0 if portrait else 12.0))
		editor_bar.refresh()
	if not _hidden_for_cine.is_empty():
		_hide_for_cine()


## Where the card would stand if the objective above it were short.
var _card_y := 0.0


## Under the compass, and under the objective where that reaches in between;
## a passing message then stands under the notice.
func _clear_notices() -> void:
	var y := Screen.safe_rect().position.y + (384.0 if Screen.is_portrait() else 84.0)
	var o := Rect2(objective_label.position, objective_label.size * objective_label.scale)
	if objective_label.visible and objective_label.text != "" and o.end.x > notices.position.x and o.end.y > y:
		y = o.end.y + 8.0
	if notices.position.y != y:
		notices.position.y = y
	if toast_label.modulate.a > 0.0:
		toast_label.position.y = maxf(_toast_y, y + notices.size.y + 8.0) if notices.modulate.a > 0.0 else _toast_y


## Under the objective, the gun's card gives way when that grows a line.
func _clear_card() -> void:
	if not weapon_card.visible or _card_y > Screen.safe_rect().get_center().y:
		return
	var o := objective_label
	weapon_card.position.y = maxf(_card_y, o.position.y + o.size.y * o.scale.y + 6.0) if o.visible and o.text != "" else _card_y


## The gun's card: only with a gun of the mode's own, on foot, and never
## under someone's words.
func _place_card() -> void:
	weapon_card.visible = armed and not peaceful and not editing and not dialogue.visible and ride_words.is_empty() and not ride_hud.visible
	var sr := Screen.safe_rect()
	var touch := Settings.touch_controls_visible() or editing
	var taken: Array[Rect2] = []
	for c in _touch_controls:
		if c.visible:
			taken.append(Rect2(c.position, c.size))
	var k := HudLayout.panel_scale()
	weapon_card.scale = Vector2(k, k)
	weapon_card.position = WeaponCard.spot(Screen.is_portrait(), sr, touch, taken, WeaponCard.SIZE * k)
	_card_y = weapon_card.position.y
	# over the gun's card; where the buttons are, they carry the counts
	equipment.visible = weapon_card.visible and not touch
	equipment.position = weapon_card.position + Vector2(WeaponCard.SIZE.x * k - equipment.size.x, -EquipmentStrip.TILE.y - 6.0)
	var wide := minf(NoticeCard.WIDE, sr.size.x - 40.0)
	notices.size = Vector2(wide, NoticeCard.TALL)
	notices.position = Vector2(sr.get_center().x - wide * 0.5, 0.0)
	_clear_notices()


func _on_orientation(_portrait: bool) -> void:
	release_all()
	var until := Time.get_ticks_msec() + ROTATION_INPUT_BLOCK_MS
	look.blocked_until = until
	for c in _touch_controls:
		c.set_process_input(false)
	get_tree().create_timer(ROTATION_INPUT_BLOCK_MS / 1000.0, true).timeout.connect(func() -> void:
		for c in _touch_controls:
			c.set_process_input(true))
	_layout.call_deferred()


## Lets go of every held touch control (rotation, pause, focus loss).
func release_all() -> void:
	joystick.release()
	drive_pad.release()
	look.release()
	for c in _touch_controls:
		if c is TouchButton:
			(c as TouchButton)._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)


func _on_settings() -> void:
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	_layout()


## The hands that play now: the signs for keys or for the gamepad's buttons
## follow whichever was used last.
var on_pad := false


func _input(event: InputEvent) -> void:
	var pad := event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5)
	if pad != on_pad and (pad or event is InputEventKey or event is InputEventMouseButton):
		on_pad = pad
		equipment.set_pad(pad)
		_on_prompt(_prompt)


# --------------------------------------------------------------------------
# state from gameplay

func _on_prompt(text: String) -> void:
	_prompt = text
	btn_interact.text = text.to_upper() if text.length() <= 10 else "USE"
	btn_interact.icon_name = HudSigns.prompt_icon(text)
	btn_interact.queue_redraw()
	prompt_label.say(KeyBinds.word(InputActions.INTERACT, "pad" if on_pad else "key"), text)
	_layout()


func _on_vitals(h: float, s: float) -> void:
	var was := vitals.health
	vitals.set_values(h, s)
	if h < was - 0.001:
		combat_overlay.flash_hurt()
	# fractions 0..1
	btn_dodge.dimmed = s < Player.DODGE_STAMINA / PlayerStats.MAX_STAMINA
	btn_sprint.dimmed = s < 0.1
	for b in [btn_dodge, btn_sprint]:
		b.queue_redraw()
	if s <= 0.0:
		set_sprint(false)


## The first-aid button shows how much of it is left.
func _refresh_item() -> void:
	if btn_item == null:
		return
	var n := heals
	btn_item.visible = Settings.touch_controls_visible() and (n > 0 or editing)
	btn_item.badge = str(n) if n > 0 else ""
	btn_item.queue_redraw()
	if equipment:
		equipment.set_counts(equipment.grenades, n)


## A mode with a backpack (RojanPack): its button, and how many dressings
## and the like the quick button has to use.
var heals := 0


func set_pack(p_heals: int) -> void:
	heals = p_heals
	if not has_pack:
		has_pack = true
		btn_item.icon_name = "firstaid"
		equipment.drink_sign = "firstaid"
		btn_item.text = "FIRST AID"
		_layout()
	_refresh_item()


## A mode that hands the player its own gun (Rojan): show its buttons.
## The rifle takes the big button (held: keeps firing; dragged: aims), and
## the strike its small one.
func set_armed(gun: bool, scope: bool) -> void:
	if peaceful:
		return
	if gun != armed:
		var slot := btn_attack.layout_id
		btn_attack.layout_id = btn_shoot.layout_id
		btn_shoot.layout_id = slot
		btn_shoot.primary = gun
		btn_attack.primary = not gun
		btn_shoot.mode = "hold" if gun else "tap"
		btn_shoot.icon_name = "fire" if gun else "shoot"
		if gun:
			btn_shoot.dragged.connect(look_drag.emit)
		else:
			btn_shoot.dragged.disconnect(look_drag.emit)
			btn_shoot.badge = ""
	armed = gun
	combat_overlay.hurt_edge = 12.0 if gun else 70.0
	scope_ready = scope
	_layout()


## The story on Rojan: hands with nothing in them.
func set_peaceful() -> void:
	set_armed(false, false)
	peaceful = true
	_layout()


var blade := false             ## a sabre and a shield in hand (the history chapters)


## Steel in hand, or put away: STRIKE and LOCK are back, and the place of
## SHOOT is the shield's, held as long as the finger is on it.
func set_blade(on: bool) -> void:
	if on == blade:
		return
	blade = on
	peaceful = not on
	btn_shoot.action = InputActions.GUARD if on else InputActions.SHOOT
	btn_shoot.mode = "hold" if on else "tap"
	set_word(btn_shoot, "GUARD" if on else "SHOOT")
	btn_shoot.icon_name = "guard" if on else "shoot"
	_layout()


var one_gun := false          ## a rifle and nothing else (the history chapters)


## A rifle in hand for a fight, or given back.
func set_rifle(on: bool, scope := false) -> void:
	if on == one_gun:
		return
	one_gun = on
	peaceful = false
	set_armed(on, scope)
	peaceful = not on
	_layout()


## Sitting or lying down (RojanIndoors): the fight's buttons are put away.
func set_resting(on: bool) -> void:
	peaceful = on
	_layout()


## How many grenades there are to throw.
func set_grenades(left: int) -> void:
	btn_grenade.badge = str(left)
	weapon_card.set_grenades(left)
	equipment.set_counts(left, equipment.drinks)
	director.tell("equipment")
	btn_grenade.dimmed = left <= 0
	btn_grenade.queue_redraw()


## Nothing is being said in the middle of the screen.
func middle_free() -> bool:
	return _toast_t <= 0.0 and not notices.is_up() and notices.waiting() == 0


func toast(text: String, seconds := 1.6) -> void:
	toast_label.text = text
	_toast_t = seconds
	toast_label.modulate.a = 1.0


func _process(delta: float) -> void:
	for l: Label in _plate_max:
		if _plate_text.get(l, null) != l.text:
			var room: Array = _toast_room() if l == toast_label else [_plate_max[l], NAN]
			fit_plate(l, room[0], room[1])
			if l == toast_label:
				l.position.y = room[2]
				_toast_y = room[2]
	_clear_card()
	_clear_notices()
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t < 0.4:
			toast_label.modulate.a = maxf(0.0, _toast_t / 0.4)


## Swimming (P1 ocean): at the surface DODGE becomes DIVE; under the water
## JUMP becomes RISE. `breath` is the air left, 0 to 1.
var swim_mode := ""
var breath_meter: BreathMeter


func set_swim(mode: String, breath: float) -> void:
	set_breath(breath)
	if mode == swim_mode:
		return
	swim_mode = mode
	set_word(btn_dodge, "DIVE" if mode == "surface" else "DODGE")
	set_word(btn_jump, "RISE" if mode == "dive" else "JUMP")
	btn_dodge.modulate.a = 0.3 if mode == "dive" else 1.0
	btn_attack.modulate.a = 0.3 if mode != "" else 1.0
	btn_dodge.queue_redraw()
	btn_jump.queue_redraw()


## The wheel and pedals of a touch screen (F107).
var drive_pad: DrivePad


## On one of Rojan's rides or in its car (Events.ride_changed): the plate,
## and the buttons that mean something there under their own words
## (state.words: button id -> word); the rest are put away until it is over.
var ride_hud: RideHud
var ride_words := {}


## The fire button still fires (on a horse); in a car it is the pedal, and
## the reload button the horn (B43).
func _gun_shown() -> bool:
	return ride_words.is_empty() or str(ride_words.get("reload", "HORN")) != "HORN"


## In something with a gas pedal and a brake.
func pedals() -> bool:
	return ride_words.has("shoot") and not _gun_shown()


func set_ride(state: Dictionary) -> void:
	var words: Dictionary = state.get("words", {})
	if words == ride_words:
		return
	ride_words = words
	for b: TouchButton in [btn_jump, btn_dodge, btn_sprint, btn_crouch, btn_shoot, btn_attack, btn_reload]:
		var was := {btn_jump: "JUMP", btn_dodge: "DODGE", btn_sprint: "SPRINT", btn_crouch: "CROUCH", btn_shoot: "SHOOT", btn_attack: "STRIKE", btn_reload: "RELOAD"}[b] as String
		b.icon_name = {btn_shoot: "fire" if armed else "shoot", btn_attack: "strike"}.get(b, ICONS[b.layout_id])
		set_word(b, words.get(_id_of(b), was))
		b.queue_redraw()
	# pedals and the handbrake are held; let go, they are off
	var pedals := pedals()
	btn_shoot.mode = "hold" if armed or pedals else "tap"
	btn_attack.mode = "hold" if pedals else "tap"
	btn_jump.mode = "hold" if pedals or str(words.get("jump", "")) in ["FLY", "CLIMB"] else "tap"
	btn_crouch.mode = "hold" if words.has("crouch") else "tap"
	if pedals:
		btn_shoot.badge = ""
		btn_shoot.cooldown = 0.0
		btn_shoot.dimmed = false
		btn_reload.dimmed = false      # it is the horn
		btn_reload.cooldown = 0.0
	elif not _rounds.is_empty():
		set_firearm(_rounds[0], _rounds[1], _rounds[2])
	_layout()


## A button's own name: an armed player's fire and strike buttons trade places.
func _id_of(c: TouchControl) -> String:
	return "shoot" if c == btn_shoot else ("attack" if c == btn_attack else c.layout_id)


## The button that whistles for a ride left some way off (touch only).
var btn_call: TouchButton
var _call_on := false


func show_call(on: bool) -> void:
	if on == _call_on:
		return
	_call_on = on
	if btn_call == null:
		btn_call = _button("call", InputActions.WHISTLE, "tap", "CALL")
		btn_call.icon_name = "ride"
		_root.add_child(btn_call)
		director.adopt("buttons", btn_call)
	_place_call()


## The button that changes between the two views (Rojan, touch only).
var btn_view: TouchButton


func show_view_button() -> void:
	btn_view = _button("view", InputActions.VIEW, "tap", "VIEW")
	btn_view.icon_name = "view"
	_root.add_child(btn_view)
	director.adopt("buttons", btn_view)
	_layout()


## The button of the tracking view (Rojan, touch only): on until tapped again.
var btn_track: TouchButton


func show_track_button() -> TouchButton:
	btn_track = _button("track", &"", "tap", "TRACK")
	btn_track.icon_name = "track"
	_root.add_child(btn_track)
	director.adopt("buttons", btn_track)
	_layout()
	return btn_track


## The binoculars' button (Rojan, touch only), above the one for tracks.
var btn_glasses: TouchButton


func show_glasses_button() -> TouchButton:
	btn_glasses = _button("glasses", &"", "tap", "BINOCULARS")
	btn_glasses.icon_name = "glasses"
	_root.add_child(btn_glasses)
	director.adopt("buttons", btn_glasses)
	_layout()
	return btn_glasses


## The button that sits the player down where they are (Rojan, touch only).
var btn_sit: TouchButton


func show_sit_button() -> void:
	btn_sit = _button("sit", InputActions.SIT, "tap", "SIT")
	btn_sit.icon_name = "sit"
	_root.add_child(btn_sit)
	director.adopt("buttons", btn_sit)
	_layout()


func _place_call() -> void:
	if btn_sit:
		var by := Rect2(minimap.position, minimap.size)
		# beside the ride's call, over the track button
		btn_sit.place(Vector2(by.get_center().x - R_UTILITY * 2.0 - 14.0, by.end.y + 16.0 + R_UTILITY) if Screen.is_portrait() else Vector2(by.position.x - 30.0 - R_UTILITY * 3.0, by.position.y + R_UTILITY), R_UTILITY)
		btn_sit.visible = Settings.touch_controls_visible() and not editing and not dialogue.visible and ride_words.is_empty() and not ride_hud.visible
	if btn_track:
		var by := Rect2(minimap.position, minimap.size)
		# beside the view's button, towards the middle: the row below is the gun's
		btn_track.place(Vector2(by.get_center().x - R_UTILITY * 2.0 - 14.0, by.end.y + 30.0 + R_UTILITY * 3.0) if Screen.is_portrait() else Vector2(by.position.x - 30.0 - R_UTILITY * 3.0, by.position.y + R_UTILITY * 3.0 + 14.0), R_UTILITY)
		btn_track.visible = Settings.touch_controls_visible() and not editing and not dialogue.visible and ride_words.is_empty() and not ride_hud.visible
	if btn_glasses and btn_track:
		btn_glasses.place(btn_track.center() + Vector2(-R_UTILITY * 2.0 - 14.0, 0.0), R_UTILITY)
		btn_glasses.visible = btn_track.visible
	if btn_view:
		var by := Rect2(minimap.position, minimap.size)
		btn_view.place(Vector2(by.get_center().x, by.end.y + 30.0 + R_UTILITY * 3.0) if Screen.is_portrait() else Vector2(by.position.x - 16.0 - R_UTILITY, by.position.y + R_UTILITY * 3.0 + 14.0), R_UTILITY)
		btn_view.visible = Settings.touch_controls_visible() and not editing and not dialogue.visible
	if btn_call == null:
		return
	# beside the map sideways, under it upright: never over the view's middle
	var m := Rect2(minimap.position, minimap.size)
	btn_call.place(Vector2(m.get_center().x, m.end.y + 16.0 + R_UTILITY) if Screen.is_portrait() else Vector2(m.position.x - 16.0 - R_UTILITY, m.position.y + R_UTILITY), R_UTILITY)
	btn_call.visible = _call_on and Settings.touch_controls_visible() and not editing


func set_breath(frac: float) -> void:
	if breath_meter == null:
		breath_meter = BreathMeter.new()
		_root.add_child(breath_meter)
	var sr := Screen.safe_rect()
	breath_meter.position = Vector2(sr.get_center().x - BreathMeter.BUBBLES * 11, sr.position.y + sr.size.y * 0.16)
	breath_meter.size = breath_meter.custom_minimum_size
	breath_meter.set_frac(frac)


func set_sprint(on: bool) -> void:
	if on == sprint_on:
		return
	sprint_on = on
	btn_sprint.active = on
	btn_sprint.queue_redraw()
	sprint_toggled.emit(on)


# --------------------------------------------------------------------------
# layout editing

## Layout editor (P4): the toolbar, the snap guide lines, and selection.
signal editing_finished

var editor_bar: HudEditorBar
var _guides: Control
var _guide := Vector2(NAN, NAN)


func _build_edit_overlay() -> void:
	_guides = Control.new()
	_guides.name = "Guides"
	_guides.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guides.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guides.visible = false
	_guides.draw.connect(_draw_guides)
	_root.add_child(_guides)
	editor_bar = HudEditorBar.new(self)
	editor_bar.visible = false
	editor_bar.done.connect(func() -> void:
		set_editing(false)
		editing_finished.emit())
	_root.add_child(editor_bar)
	edit_overlay = editor_bar
	for c in _touch_controls:
		c.snap_targets = _snap_targets
		c.selected.connect(_select_control)
		c.guides_changed.connect(func(gx: float, gy: float) -> void:
			_guide = Vector2(gx, gy)
			_guides.queue_redraw())


func _snap_targets(except: TouchControl) -> Array:
	var out := []
	for c in _touch_controls:
		if c != except and c.visible:
			out.append(c.center())
	var sr := Screen.safe_rect()
	out.append(sr.get_center())   # the screen's centre lines too
	return out


func _select_control(c: TouchControl) -> void:
	for o in _touch_controls:
		o.is_selected = o == c
		o.queue_redraw()
	editor_bar.select(c.layout_id)


func _draw_guides() -> void:
	var vp := _guides.size
	var col := Color(HudStyle.FRIEND, 0.8)
	if not is_nan(_guide.x):
		_guides.draw_dashed_line(Vector2(_guide.x, 0), Vector2(_guide.x, vp.y), col, 2.0, 10.0)
	if not is_nan(_guide.y):
		_guides.draw_dashed_line(Vector2(0, _guide.y), Vector2(vp.x, _guide.y), col, 2.0, 10.0)


func set_editing(v: bool) -> void:
	editing = v
	editor_bar.visible = v
	_guides.visible = v
	_guide = Vector2(NAN, NAN)
	for c in _touch_controls:
		c.is_selected = false
		if c != btn_pause:
			c.set_editing(v)
	editor_bar.select("")
	btn_pause.visible = not v
	_layout()
	director.refresh()


var _rounds: Array = []        ## as last told, to show again after a drive


## The sidearm's state: reloading shows as the button's cooldown sweep,
## an empty magazine dims it.
func set_firearm(ammo: int, magazine: int, reload_frac: float) -> void:
	if btn_shoot == null:
		return
	_rounds = [ammo, magazine, reload_frac]
	weapon_card.set_rounds(ammo, magazine, reload_frac)
	btn_reload.dimmed = _gun_shown() and (ammo >= magazine or reload_frac > 0.0)
	btn_reload.cooldown = reload_frac if _gun_shown() else 0.0
	btn_reload.queue_redraw()
	btn_shoot.cooldown = reload_frac if _gun_shown() else 0.0   # not on a pedal
	btn_fire2.cooldown = reload_frac
	btn_fire2.dimmed = ammo <= 0 and reload_frac <= 0.0
	btn_fire2.queue_redraw()
	btn_shoot.dimmed = ammo <= 0 and reload_frac <= 0.0 and _gun_shown()
	btn_shoot.badge = str(ammo) if armed and (_gun_shown() or not ride_words.has("shoot")) else ""
	btn_shoot.queue_redraw()


## Standing, crouched or flat (PlayerLow): the button's picture says which.
func set_low(level: int) -> void:
	btn_crouch.icon_name = "prone" if level == 2 else "crouch"
	btn_crouch.queue_redraw()


func set_crouching(on: bool) -> void:
	if btn_crouch == null:
		return
	btn_crouch.active = on
	btn_crouch.queue_redraw()
