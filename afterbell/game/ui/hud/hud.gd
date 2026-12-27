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
var btn_blink: TouchButton
var btn_pack: TouchButton
## The old story's power buttons. Off on Rojan (owner, 2026-12-27).
var old_powers := true
var has_pack := false
var btn_interact: TouchButton
var btn_sprint: TouchButton
var btn_crouch: TouchButton
var btn_pause: TouchButton
var btn_attack: TouchButton
var btn_power: TouchButton
var btn_lock: TouchButton
var btn_guard: TouchButton
var btn_power2: TouchButton
var btn_ult: TouchButton
var btn_titan: TouchButton
var btn_shoot: TouchButton
var btn_swap: TouchButton
var btn_reload: TouchButton
var weapon_card: WeaponCard
## A mode that hands the player a gun of its own, outside the campaign's
## gear (Rojan), shows the shoot button; `scope_ready` shows the lock button,
## which then works the rifle's scope.
var peaceful := false        ## the story: nothing to fight with, so none of its buttons
var armed := false
var scope_ready := false
var btn_item: TouchButton
var btn_fire2: TouchButton             # the left hand's, on Rojan when asked for
var titan_bar: TitanBar
var titan: TitanController           # bound by the scene (bind_titan)
var _giant_shown := false
var boss_bar: BossBar
var xp_bar: XPBar
var dialogue: DialogueBox
var combat_overlay: CombatOverlay
var vitals: VitalsBar
var objective_label: Label
var minimap: Minimap               # open regions only (region sets region_id)
var shard_label: Label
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
## Art-style HUD opacity (Minimalism thins the HUD). 1 = normal.
var style_alpha := 1.0:
	set(v):
		style_alpha = v
		if _root:
			_root.modulate.a = v


## Cinematic mode hides everything but the dialogue box (boss intros).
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


## Shows the corner minimap for an open region.
func show_minimap(region_id: String) -> void:
	minimap.region_id = region_id
	minimap.visible = region_id != ""
	_layout()


func is_cinematic() -> bool:
	return not _hidden_for_cine.is_empty()


## Whose face the player card shows (set before the HUD enters the tree).
var face_outfit := "huntress"
var face_look := "hero"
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
	shard_label = _make_label(20, HudStyle.FRIEND)
	shard_label.visible = false
	prompt_label = HudParts.make("prompt") as PromptChip
	_root.add_child(prompt_label)
	toast_label = _make_label(22, HudStyle.SOFT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l: Label in [shard_label, toast_label]:
		l.add_theme_stylebox_override("normal", backing_plate())
	objective_label.add_theme_stylebox_override("normal", quest_card())
	shard_label.add_theme_font_size_override("font_size", 16)

	joystick = TouchJoystick.new()
	joystick.layout_id = "joystick"
	# Sprint on touch is a toggle (holding a button while steering and
	# looking is awkward on a phone); keyboard/gamepad sprint is held.
	btn_sprint = _button("sprint", &"", "tap", "SPRINT")
	btn_sprint.pressed.connect(func() -> void: set_sprint(not sprint_on))
	btn_crouch = _button("crouch", InputActions.CROUCH, "tap", "CROUCH")
	btn_dodge = _button("dodge", InputActions.DODGE, "tap", "DODGE")
	btn_blink = _button("blink", InputActions.BLINK, "tap", "BLINK")
	btn_jump = _button("jump", InputActions.JUMP, "tap", "JUMP")
	btn_interact = _button("interact", InputActions.INTERACT, "tap", "")
	btn_attack = _button("attack", InputActions.ATTACK, "tap", "STRIKE")
	btn_attack.primary = true
	btn_power = _button("power", InputActions.POWER, "tap", "PULSE")
	btn_guard = _button("guard", InputActions.GUARD, "tap", "GUARD")
	btn_lock = _button("lock", InputActions.LOCK, "tap", "LOCK")
	btn_power2 = _button("power2", InputActions.POWER2, "tap", "")
	btn_ult = _button("ult", InputActions.ULT, "tap", "TOLL")
	# Titan: hold to rise (the press/release reach TitanController through
	# the input action, which times the hold).
	btn_pack = _button("pack", InputActions.BACKPACK, "tap", "BACKPACK")
	btn_titan = _button("titan", InputActions.TITAN, "tap", "TITAN")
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
	_touch_controls = [joystick, btn_sprint, btn_crouch, btn_dodge, btn_blink, btn_jump, btn_interact, btn_attack, btn_guard, btn_power, btn_lock, btn_power2, btn_ult, btn_titan, btn_item, btn_shoot, btn_swap, btn_reload, btn_fire2, btn_pack, btn_pause]
	for c in _touch_controls:
		if c != joystick:
			_root.add_child(c)
		c.layout_moved.connect(_layout)

	boss_bar = BossBar.new()
	_root.add_child(boss_bar)
	minimap = Minimap.new()
	minimap.visible = false
	_root.add_child(minimap)
	xp_bar = XPBar.new()
	_root.add_child(xp_bar)
	dialogue = DialogueBox.new()
	_root.add_child(dialogue)
	Lang.page(dialogue)
	titan_bar = TitanBar.new()
	_root.add_child(titan_bar)
	_build_edit_overlay()
	Events.boss_changed.connect(boss_bar.show_boss)
	Events.power_slots_changed.connect(_on_slots)
	Events.toll_changed.connect(func(f: float) -> void:
		btn_ult.cooldown = 1.0 - f
		btn_ult.active = f >= 1.0
		btn_ult.queue_redraw())
	Campaign.xp_changed.connect(xp_bar.set_xp)
	Campaign.xp_changed.connect(vitals.set_xp)
	xp_bar.visible = false       # level and XP now live on the vitals medallion
	Events.interaction_prompt_changed.connect(_on_prompt)
	Events.satchel_changed.connect(_refresh_item)
	Events.toast_requested.connect(toast)
	Events.objective_changed.connect(func(t: String) -> void: objective_label.text = t)
	Events.shards_changed.connect(_on_shards)
	Events.player_vitals_changed.connect(_on_vitals)
	Events.mount_changed.connect(set_riding)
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
	Events.ability_state_changed.connect(_on_ability)
	Events.ability_failed.connect(_on_ability_failed)
	Events.dimension_changed.connect(_on_dimension)
	Events.orientation_changed.connect(_on_orientation)
	Events.settings_changed.connect(_on_settings)
	get_viewport().size_changed.connect(_layout)
	objective_label.text = GameState.objective_text()
	director = HudDirector.new(self)
	add_child(director)
	for pair: Array in [["vitals", vitals], ["weapon", weapon_card], ["equipment", equipment], ["objective", objective_label], ["ride", ride_hud], ["map", minimap]]:
		director.adopt(pair[0], pair[1])
	director.note_goal(objective_label.text)
	_on_prompt("")
	_on_slots()
	Campaign.emit_state()
	_layout()


## Power buttons follow the campaign loadout; empty slots hide. Each power
## shows its own icon; all share the one button look.
func _on_slots() -> void:
	btn_power.text = Arsenal.power(Campaign.slot_a).get("label", "PULSE") if Campaign.slot_a != "" else "PULSE"
	btn_power.icon_name = HudSigns.power_icon(Campaign.slot_a if Campaign.slot_a != "" else "pulse")
	if not armed:    # there it throws grenades (set_grenades)
		btn_power2.text = Arsenal.power(Campaign.slot_b).get("label", "")
		btn_power2.icon_name = HudSigns.power_icon(Campaign.slot_b)
	for b in [btn_power, btn_power2, btn_ult]:
		b.queue_redraw()
	if is_inside_tree():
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
	if l == toast_label:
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


## GUARD and LOCK only matter in a fight: they show while a living enemy is
## near, a boss is up, or the player is locked on, so exploring stays clean.
const COMBAT_RANGE := 22.0
var in_combat := false
var _combat_check := 0.0


func combat_near() -> bool:
	if boss_bar and boss_bar.visible:
		return true
	var p := get_tree().get_first_node_in_group(&"player") as Node3D
	if p == null:
		return false
	for e in get_tree().get_nodes_in_group(&"enemy"):
		if e is Node3D and e.has_method("is_alive") and e.is_alive() \
				and (e as Node3D).global_position.distance_squared_to(p.global_position) < COMBAT_RANGE * COMBAT_RANGE:
			return true
	return false


func _layout() -> void:
	var portrait := Screen.is_portrait()
	var sr := Screen.safe_rect()
	var L := compute_layout(portrait, sr, Settings.get_value("ui/button_scale"), Settings.get_value("ui/left_handed"))
	# on Rojan the reload button has Blink's place, unless that is shown
	L["reload"] = L["blink"] if _powers_away() else L["ult"]
	L["fire2"] = HudPlaces.left_fire(portrait, sr, L["fit_scale"], Settings.get_value("ui/left_handed"))
	for c in _touch_controls:
		var e: Array = L[c.layout_id]
		c.place(e[0], e[1])
	joystick.zone = L["zone"]
	var touch := Settings.touch_controls_visible() or editing
	for c in _touch_controls:
		c.visible = touch or c == btn_pause
	btn_interact.visible = touch and _prompt != "" or editing
	btn_guard.visible = touch and (in_combat or editing)
	btn_lock.visible = touch and (in_combat or editing or scope_ready)
	btn_power2.visible = touch and (Campaign.slot_b != "" or editing or _giant_shown or armed)
	btn_ult.visible = touch and (Campaign.ultimate != "" or editing)
	btn_titan.visible = touch and (not Campaign.titans.is_empty() or editing)
	btn_shoot.visible = touch and (armed or Equipment.owns(Campaign.world.flags, "sidearm") or editing)
	btn_swap.visible = touch and (armed or editing)
	btn_reload.visible = touch and armed and (_powers_away() or not btn_ult.visible)
	btn_fire2.visible = touch and armed and Settings.get_value("ui/left_fire")
	btn_pack.visible = touch and has_pack
	if _powers_away():
		for c: Control in [btn_blink, btn_power, btn_ult, btn_titan]:
			c.visible = false
	if not editing:
		for c in _touch_controls:
			# a mode's own gun keeps its buttons even where the player hid them
			var kept := ((c == btn_shoot or c == btn_swap or c == btn_power2 or c == btn_reload) and armed) or (c == btn_lock and scope_ready)
			if HudLayout.is_hidden(c.layout_id) and not kept:
				c.visible = false
	if peaceful and not editing:
		for c: Control in [btn_attack, btn_power, btn_power2, btn_guard, btn_lock, btn_ult, btn_titan, btn_blink, btn_shoot, btn_fire2, btn_swap, btn_reload]:
			c.visible = c.visible and ride_words.has(_id_of(c))
	if not ride_words.is_empty() and not editing:
		for c in _touch_controls:
			if not ride_words.has(_id_of(c)) and c not in [btn_pause, btn_pack, btn_interact, joystick, btn_item]:
				c.visible = false
	ride_hud.position = RideHud.spot(portrait, sr)
	_refresh_item()
	boss_bar.position = Vector2(sr.get_center().x - 300, sr.position.y + (110 if portrait else 18))
	boss_bar.size = Vector2(600, 54)
	look.visible = touch
	# text panels
	var m := 18.0
	var P := panel_rects(portrait, sr, HudLayout.map_scale(), minimap.visible)
	for pair in [[vitals, "vitals"], [objective_label, "objective"], [minimap, "minimap"]]:
		var rect: Rect2 = P[pair[1]]
		(pair[0] as Control).position = rect.position
		(pair[0] as Control).size = rect.size
	if portrait:
		shard_label.position = sr.position + Vector2(m, m + 150)
		prompt_label.position = Vector2(sr.position.x, sr.end.y - 520)
		toast_label.position = Vector2(sr.position.x, sr.position.y + sr.size.y * 0.34)
	else:
		shard_label.position = sr.position + Vector2(m, m + 140)
		var ml := minimap.size.x
		if minimap.visible:
			# the day, clock and weather sit small under the map
			shard_label.position = minimap.position + Vector2(-40, ml + 8)
		prompt_label.position = Vector2(sr.position.x, sr.end.y - 90)
		if ride_hud.visible:
			prompt_label.position.y = ride_hud.position.y - 52.0   # clear of the plate
		toast_label.position = Vector2(sr.position.x, sr.position.y + (86.0 if armed else sr.size.y * 0.22))   # with a gun: clear of the aim
	# text panel scale (HUD editor): the cards keep their corner, grow down
	var ps := HudLayout.panel_scale()
	for p: Control in [vitals, objective_label, xp_bar, titan_bar]:
		p.scale = Vector2(ps, ps)
	objective_label.position.y = vitals.position.y + (objective_label.position.y - vitals.position.y) * ps
	xp_bar.position = vitals.position + Vector2(0, 58.0 * ps)
	xp_bar.size = Vector2(vitals.size.x, 10)
	# below the clock line (and below the portrait boss bar)
	titan_bar.position = Vector2(vitals.position.x, sr.position.y + (262.0 if portrait else 200.0))
	titan_bar.size = Vector2(vitals.size.x, 62)
	if portrait:
		boss_bar.position = Vector2(sr.position.x + 20, sr.position.y + 190)
		boss_bar.size = Vector2(sr.size.x - 40, 54)
	else:
		# centred, but never under the vitals or the pause button
		var left := maxf(sr.get_center().x - 300, vitals.position.x + vitals.size.x + 24)
		var right := minf(sr.get_center().x + 300, sr.end.x - (262 if minimap.visible else 96))
		boss_bar.position = Vector2(left, sr.position.y + 18)
		boss_bar.size = Vector2(maxf(240, right - left), 54)
	dialogue.place(sr, portrait)
	_place_call()
	_place_card()
	prompt_label.size = Vector2(sr.size.x, PromptChip.TALL)
	vitals.powers = not _powers_away()
	toast_label.size = Vector2(sr.size.x - 80, 90)
	toast_label.position.x = sr.position.x + 40
	prompt_label.visible = not touch and _prompt != ""
	_plate_max[objective_label] = objective_label.size.x
	_plate_max[shard_label] = 220.0 if (minimap.visible and not portrait) else minf(560.0, sr.size.x - 40.0)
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


## Rojan's touch screen leaves the story's Blink and Pulse out (owner,
## 2026-12-23); Settings > Controls brings them back. The keys still work.
func _powers_away() -> bool:
	return armed or not old_powers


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


func _on_vitals(h: float, s: float, e: float) -> void:
	if ride_mode != "":
		s = mount_stamina   # in the saddle the bar is the mount's stamina
	var was := vitals.health
	vitals.set_values(h, s, e)
	if h < was - 0.001:
		combat_overlay.flash_hurt()
	# fractions 0..1
	btn_dodge.dimmed = s < Player.DODGE_STAMINA / PlayerStats.MAX_STAMINA
	btn_sprint.dimmed = s < 0.1
	btn_blink.dimmed = e < Blink.ENERGY_COST / PlayerStats.MAX_ENERGY
	btn_power.dimmed = e < float(Arsenal.power(Campaign.slot_a).get("energy", Pulse.ENERGY_COST)) / PlayerStats.MAX_ENERGY
	if not armed:
		btn_power2.dimmed = e < float(Arsenal.power(Campaign.slot_b).get("energy", 0.0)) / PlayerStats.MAX_ENERGY
	for b in [btn_dodge, btn_sprint, btn_blink]:
		b.queue_redraw()
	if s <= 0.0:
		set_sprint(false)


func _on_ability(id: StringName, left: float, total: float, _usable: bool) -> void:
	var b: TouchButton = {&"blink": btn_blink}.get(id)
	if String(id) == Campaign.slot_a:
		b = btn_power
	elif String(id) == Campaign.slot_b:
		b = btn_power2
	if b:
		b.cooldown = left / total if total > 0.0 else 0.0
		b.queue_redraw()


func _on_ability_failed(id: StringName, reason: String) -> void:
	if id == &"lock":
		toast("No target in view")
		return
	if id != &"blink":
		if id == &"titan":
			toast(reason)
			Sfx.play_ui(&"fail", -8.0)
			return
		var why := {"energy": "Not enough energy", "no_target": "No enemy in reach", "charging": "The Toll is still charging",
			"blocked": "Something is in the way", "no_blade": "Needs a blade", "empty": "No power in that slot", "air": "Needs solid ground", "busy": "Not while swimming or climbing"}
		if why.has(reason):
			toast(why[reason])
			Sfx.play_ui(&"fail", -8.0)
		return
	if id != &"blink":
		return
	var msg := {"energy": "Not enough energy", "no_ground": "Nowhere safe to land", "blocked": "Something is in the way",
		"no_room": "No room there", "no_sight": "Something is in the way", "bounds": "Can't go that far", "air": "Blink recharges on landing",
		"steep": "Too steep to land"}
	if reason != "cooldown":
		toast(msg.get(reason, "Can't blink there"))
		Sfx.play_ui(&"fail", -8.0)


func _on_shards(n: int, total: int) -> void:
	shard_label.text = "Echo shards  %d / %d" % [n, total]


func _on_dimension(dim: StringName) -> void:
	shard_label.visible = dim == &"veil" or not GameState.shards.is_empty()
	_on_shards(GameState.shards.size(), GameState.SHARDS_TOTAL)


## The quick-use potion button shows how many potions are left.
func _refresh_item() -> void:
	if btn_item == null:
		return
	var n := heals if has_pack else Campaign.satchel.count("salve") + Campaign.satchel.count("draught")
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


## Sitting or lying down (RojanIndoors): the fight's buttons are put away.
func set_resting(on: bool) -> void:
	peaceful = on
	_layout()


## A mode with grenades (Rojan): the second power's button throws them.
func set_grenades(left: int) -> void:
	btn_power2.icon_name = "grenade"
	set_word(btn_power2, "GRENADE")
	btn_power2.badge = str(left)
	weapon_card.set_grenades(left)
	equipment.set_counts(left, equipment.drinks)
	director.tell("equipment")
	btn_power2.dimmed = left <= 0
	btn_power2.queue_redraw()


func toast(text: String, seconds := 1.6) -> void:
	toast_label.text = text
	_toast_t = seconds
	toast_label.modulate.a = 1.0


## Connects the Titan button and bar to the player's TitanController.
func bind_titan(t: TitanController) -> void:
	titan = t
	t.reverted.connect(_on_titan_reverted)
	_layout()


func _on_titan_reverted(reason: String) -> void:
	toast({"broken": "Stability broken", "time": "The stone falls away", "manual": "Titan released"}.get(reason, ""))


## Button and bar state, refreshed every frame while a Titan is bound.
func _update_titan() -> void:
	if titan == null or not is_instance_valid(titan):
		titan_bar.visible = false
		return
	var giant := titan.is_giant()
	titan_bar.visible = giant
	if giant != _giant_shown:
		_show_titan_controls(giant)
	if giant:
		var f := titan.form
		titan_bar.set_values(String(f.name).to_upper(), titan.time_left / float(f.duration),
			titan.stability / maxf(1.0, titan.max_stability))
	var err := titan.activation_error() if not giant else ""
	var full_cd := float(titan.form.get("cooldown", 90.0))
	var cd := titan.cooldown_left / full_cd if full_cd > 0.0 else 0.0
	var txt := "REVERT" if titan.is_titan() else ("HOLD" if titan.hold_fraction() > 0.0 else "TITAN")
	var dim := err != "" and not giant
	var hold := titan.hold_fraction() if not giant else 0.0
	if btn_titan.text != txt or not is_equal_approx(btn_titan.cooldown, cd) or btn_titan.dimmed != dim \
			or btn_titan.active != giant or not is_equal_approx(btn_titan.progress, hold):
		set_word(btn_titan, txt)
		btn_titan.progress = hold
		btn_titan.cooldown = cd
		btn_titan.dimmed = dim
		btn_titan.active = giant
		btn_titan.queue_redraw()


## While giant the right thumb's buttons become the Titan's moves; the
## ones a Titan can't use fade out.
func _show_titan_controls(giant: bool) -> void:
	_giant_shown = giant
	for b: TouchButton in [btn_jump, btn_dodge, btn_blink, btn_guard, btn_ult]:
		b.modulate.a = 0.3 if giant else 1.0
	if giant:
		set_word(btn_attack, "PUNCH")
		set_word(btn_power, "STOMP")
		set_word(btn_power2, "BOULDER")
		btn_power2.visible = Settings.touch_controls_visible()
	else:
		set_word(btn_attack, "STRIKE")
		_on_slots()


func _process(delta: float) -> void:
	_update_titan()
	_combat_check -= delta
	if _combat_check <= 0.0:
		_combat_check = 0.4
		var c := combat_near()
		if c != in_combat:
			in_combat = c
			director.fight(c)
			_layout()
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
	for b: TouchButton in [btn_attack, btn_blink, btn_power]:
		b.modulate.a = 0.3 if mode != "" else 1.0
	btn_dodge.queue_redraw()
	btn_jump.queue_redraw()


## In the saddle (Events.mount_changed): JUMP becomes FLY on the ground
## and RISE in the air, DODGE becomes DIVE in the air; on a land mount JUMP
## is LEAP; at sea JUMP is BREACH at the surface and RISE under it, DODGE
## is DIVE. The stamina bar shows the mount's. Powers and Blink rest;
## STRIKE kicks, bites or buffets.
var ride_mode := ""
var ride_medium := ""
var mount_stamina := 1.0


func set_riding(phase: String, stamina: float, medium := "air") -> void:
	mount_stamina = stamina
	if ride_mode != "" or phase != "":
		vitals.set_values(vitals.health, stamina if phase != "" else vitals.stamina, vitals.energy)
	if phase == ride_mode and medium == ride_medium:
		return
	ride_mode = phase
	ride_medium = medium
	swim_mode = "?"   # the swim labels are set again once off in the water
	var air := phase in ["takeoff", "air", "landing"]
	var sea := medium == "water"
	if phase == "":
		set_word(btn_jump, "JUMP")
	elif sea:
		set_word(btn_jump, "RISE" if phase == "deep" else "BREACH")
	elif medium == "air":
		set_word(btn_jump, "RISE" if air else "FLY")
	else:
		set_word(btn_jump, "LEAP")   # a land mount
	set_word(btn_dodge, "DIVE" if air or (sea and phase != "") else "DODGE")
	btn_dodge.modulate.a = 0.3 if phase == "ground" or (sea and phase == "breach") else 1.0
	for b: TouchButton in [btn_blink, btn_power, btn_power2, btn_guard, btn_crouch]:
		if b:
			b.modulate.a = 0.3 if phase != "" else 1.0
	for b: TouchButton in [btn_dodge, btn_jump, btn_blink, btn_power, btn_power2, btn_guard, btn_crouch]:
		if b:
			b.queue_redraw()


## On one of Rojan's rides or in its car (Events.ride_changed): the plate,
## and the buttons that mean something there under their own words
## (state.words: button id -> word); the rest are put away until it is over.
var ride_hud: RideHud
var ride_words := {}


## The fire button still fires (on a horse); in a car it is the pedal.
func _gun_shown() -> bool:
	return ride_words.is_empty() or ride_words.has("reload")


func set_ride(state: Dictionary) -> void:
	var words: Dictionary = state.get("words", {})
	if words == ride_words:
		return
	ride_words = words
	for b: TouchButton in [btn_jump, btn_dodge, btn_sprint, btn_crouch, btn_shoot, btn_attack]:
		var was := {btn_jump: "JUMP", btn_dodge: "DODGE", btn_sprint: "SPRINT", btn_crouch: "CROUCH", btn_shoot: "SHOOT", btn_attack: "STRIKE"}[b] as String
		b.icon_name = {btn_shoot: "fire" if armed else "shoot", btn_attack: "strike"}.get(b, ICONS[b.layout_id])
		set_word(b, words.get(_id_of(b), was))
		b.queue_redraw()
	# pedals and the handbrake are held; let go, they are off
	var pedals := words.has("shoot") and not _gun_shown()
	btn_shoot.mode = "hold" if armed or pedals else "tap"
	btn_attack.mode = "hold" if pedals else "tap"
	btn_jump.mode = "hold" if pedals or str(words.get("jump", "")) in ["FLY", "CLIMB"] else "tap"
	btn_crouch.mode = "hold" if words.has("crouch") else "tap"
	if pedals:
		btn_shoot.badge = ""
		btn_shoot.cooldown = 0.0
		btn_shoot.dimmed = false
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
	_place_call()


## The button that changes between the two views (Rojan, touch only).
var btn_view: TouchButton


func show_view_button() -> void:
	btn_view = _button("view", InputActions.VIEW, "tap", "VIEW")
	btn_view.icon_name = "view"
	_root.add_child(btn_view)
	_layout()


## The button of the tracking view (Rojan, touch only): on until tapped again.
var btn_track: TouchButton


func show_track_button() -> TouchButton:
	btn_track = _button("track", &"", "tap", "TRACK")
	btn_track.icon_name = "track"
	_root.add_child(btn_track)
	_layout()
	return btn_track


## The button that sits the player down where they are (Rojan, touch only).
var btn_sit: TouchButton


func show_sit_button() -> void:
	btn_sit = _button("sit", InputActions.SIT, "tap", "SIT")
	btn_sit.icon_name = "sit"
	_root.add_child(btn_sit)
	_layout()


func _place_call() -> void:
	if btn_sit:
		var by := Rect2(minimap.position, minimap.size)
		# beside the ride's call, over the track button
		btn_sit.place(Vector2(by.get_center().x - R_UTILITY * 2.0 - 14.0, by.end.y + 16.0 + R_UTILITY) if Screen.is_portrait() else Vector2(by.position.x - 30.0 - R_UTILITY * 3.0, by.position.y + R_UTILITY), R_UTILITY)
		btn_sit.visible = Settings.touch_controls_visible() and not editing and not dialogue.visible and not in_combat and ride_words.is_empty() and not ride_hud.visible
	if btn_track:
		var by := Rect2(minimap.position, minimap.size)
		# beside the view's button, towards the middle: the row below is the gun's
		btn_track.place(Vector2(by.get_center().x - R_UTILITY * 2.0 - 14.0, by.end.y + 30.0 + R_UTILITY * 3.0) if Screen.is_portrait() else Vector2(by.position.x - 30.0 - R_UTILITY * 3.0, by.position.y + R_UTILITY * 3.0 + 14.0), R_UTILITY)
		btn_track.visible = Settings.touch_controls_visible() and not editing and not dialogue.visible and ride_words.is_empty() and not ride_hud.visible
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


## The breath meter alone (riding a sea mount under the water).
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


## Lights the crouch button while the player keeps low (Events.crouch_changed).
## The sidearm's state: reloading shows as the button's cooldown sweep,
## an empty magazine dims it.
func set_firearm(ammo: int, magazine: int, reload_frac: float) -> void:
	if btn_shoot == null:
		return
	weapon_card.set_rounds(ammo, magazine, reload_frac)
	btn_reload.dimmed = ammo >= magazine or reload_frac > 0.0
	btn_reload.cooldown = reload_frac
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
