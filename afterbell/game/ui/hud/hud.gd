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
## Layout id -> Icons name. The buttons carry no text (Stage 2): the icon
## names the action, and changes with it (WORD_ICONS, PROMPT_ICONS).
const ICONS := {"sprint": "sprint", "crouch": "crouch", "dodge": "dodge", "blink": "blink", "jump": "jump",
	"attack": "strike", "power": "pulse", "guard": "guard", "lock": "lock", "power2": "spark",
	"ult": "toll", "titan": "titan", "pause": "pause", "item": "potion", "interact": "interact", "shoot": "shoot", "swap": "swap"}
## A button's action word (its accessible name) -> the icon that shows it.
const WORD_ICONS := {"JUMP": "jump", "FLY": "fly", "RISE": "rise", "DIVE": "dive", "LEAP": "leap",
	"BREACH": "breach", "DODGE": "dodge", "STRIKE": "strike", "PUNCH": "punch", "STOMP": "stomp",
	"BOULDER": "boulder", "TITAN": "titan", "HOLD": "titan", "REVERT": "revert", "GAIT": "ride", "GALLOP": "sprint", "BRAKE": "brake",
	"LIGHTS": "lamp", "HANDBRAKE": "handbrake", "GO": "gas", "FLAP": "rise", "GLIDE": "fly", "BOOST": "sprint", "LAND": "leap",
	"CLIMB": "rise", "RUN": "sprint", "GO ROUND": "rise"}
## The first word of an interaction prompt -> its icon (the hand otherwise).
const PROMPT_ICONS := {"talk": "talk", "speak": "talk", "listen": "talk", "ask": "talk",
	"open": "open", "enter": "open", "read": "read", "examine": "read", "study": "read",
	"ride": "ride", "mount": "ride", "offer": "offer", "feed": "offer", "give": "offer",
	"travel": "waystone", "return": "waystone", "leave": "waystone"}
## Four button sizes (radius in canvas units, short side 720): the primary
## action, the main thumb buttons, the secondary ones, the small utilities.
const R_PRIMARY := 72.0
const R_MAIN := 50.0
const R_SECONDARY := 44.0
const R_UTILITY := 38.0

var joystick: TouchJoystick
var look: TouchLookArea
var btn_jump: TouchButton
var btn_dodge: TouchButton
var btn_blink: TouchButton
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
## A mode that hands the player a gun of its own, outside the campaign's
## gear (Rojan), shows the shoot button; `scope_ready` shows the lock button,
## which then works the rifle's scope.
var armed := false
var scope_ready := false
var btn_item: TouchButton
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
var prompt_label: Label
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
	elif not on and not _hidden_for_cine.is_empty():
		for c in _hidden_for_cine:
			if is_instance_valid(c):
				c.visible = true
		_hidden_for_cine.clear()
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


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(_root)

	combat_overlay = CombatOverlay.new()
	_root.add_child(combat_overlay)

	look = TouchLookArea.new()
	look.look_drag.connect(func(d: Vector2) -> void: look_drag.emit(d))
	_root.add_child(look)

	vitals = VitalsBar.new()
	vitals.outfit = face_outfit
	vitals.look = face_look
	_root.add_child(vitals)
	objective_label = _make_label(20, UITheme.CREAM)
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shard_label = _make_label(20, UITheme.CYAN)
	shard_label.visible = false
	prompt_label = _make_label(22, UITheme.CREAM)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = _make_label(22, UITheme.CREAM)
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
	btn_titan = _button("titan", InputActions.TITAN, "tap", "TITAN")
	btn_item = _button("item", InputActions.ITEM, "tap", "QUICK ITEM")
	btn_shoot = _button("shoot", InputActions.SHOOT, "tap", "SHOOT")
	btn_swap = _button("swap", InputActions.SWAP_GUN, "tap", "NEXT GUN")
	btn_pause = _button("pause", &"", "tap", "PAUSE")
	btn_pause.pressed.connect(func() -> void: pause_pressed.emit())
	_root.add_child(joystick)
	_touch_controls = [joystick, btn_sprint, btn_crouch, btn_dodge, btn_blink, btn_jump, btn_interact, btn_attack, btn_guard, btn_power, btn_lock, btn_power2, btn_ult, btn_titan, btn_item, btn_shoot, btn_swap, btn_pause]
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
	ride_hud = RideHud.new()
	_root.add_child(ride_hud)
	Events.crouch_changed.connect(set_crouching)
	Events.firearm_changed.connect(set_firearm)
	Events.ability_state_changed.connect(_on_ability)
	Events.ability_failed.connect(_on_ability_failed)
	Events.dimension_changed.connect(_on_dimension)
	Events.orientation_changed.connect(_on_orientation)
	Events.settings_changed.connect(_on_settings)
	get_viewport().size_changed.connect(_layout)
	objective_label.text = GameState.objective_text()
	_on_prompt("")
	_on_slots()
	Campaign.emit_state()
	_layout()


## Power buttons follow the campaign loadout; empty slots hide. Each power
## shows its own icon; all share the one button look.
func _on_slots() -> void:
	btn_power.text = Arsenal.power(Campaign.slot_a).get("label", "PULSE") if Campaign.slot_a != "" else "PULSE"
	btn_power.icon_name = power_icon(Campaign.slot_a if Campaign.slot_a != "" else "pulse")
	if not armed:    # there it throws grenades (set_grenades)
		btn_power2.text = Arsenal.power(Campaign.slot_b).get("label", "")
		btn_power2.icon_name = power_icon(Campaign.slot_b)
	for b in [btn_power, btn_power2, btn_ult]:
		b.queue_redraw()
	if is_inside_tree():
		_layout()


## A dark, soft-edged plate behind HUD text so it stays readable over
## bright sky, sea glare or snow.
static func backing_plate() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.SHADE, 0.5)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	sb.anti_aliasing = true
	return sb


## The current-objective card: the dark plate with a gold quest edge.
static func quest_card() -> StyleBoxFlat:
	var sb := backing_plate()
	sb.bg_color = Color(UITheme.SHADE, 0.58)
	sb.border_color = UITheme.MUSTARD
	sb.border_width_left = 4
	sb.content_margin_left = 14
	sb.set_corner_radius_all(6)
	return sb


## Shrinks a plated label to its text (no wide empty plate), within `max_w`;
## `centre_x` keeps centred labels (toasts) centred. Empty text hides it.
func fit_plate(l: Label, max_w: float, centre_x := NAN) -> void:
	_plate_text[l] = l.text
	var font := l.get_theme_font(&"font")
	var fs := l.get_theme_font_size(&"font_size")
	var inner := max_w - 24.0
	var w := font.get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, inner, fs).x if l.text != "" else 0.0
	l.size = Vector2(minf(max_w, ceilf(w) + 28.0), 0)
	if not is_nan(centre_x):
		l.position.x = centre_x - l.size.x * 0.5
	l.self_modulate.a = 1.0 if l.text != "" else 0.0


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


## The Icons name for a power id (the spark for an unknown or empty one).
static func power_icon(power_id: String) -> String:
	if power_id == "pulse":
		return "pulse"
	if power_id == "afterbell_toll":
		return "toll"
	return power_id if Icons.has(power_id) else "spark"


## The icon for an interaction prompt, from its first word.
static func prompt_icon(prompt: String) -> String:
	var first := prompt.strip_edges().get_slice(" ", 0).to_lower()
	return PROMPT_ICONS.get(first, "interact")


## Sets a button's action word and the icon that shows it, together.
func set_word(b: TouchButton, word: String) -> void:
	b.text = word
	b.icon_name = WORD_ICONS.get(word, b.icon_name)
	b.queue_redraw()


# --------------------------------------------------------------------------
# layout

## Clear space kept between two buttons, and between a button and the edge
## of the safe area or a card (canvas units).
const MIN_GAP := 10.0
const EDGE_GAP := 8.0


## Returns control centres and radii for the current orientation; public so
## tests can check the layouts without rendering. When the chosen button
## size cannot fit this screen with safe spacing (a large size on a short
## or narrow screen), the cluster is drawn smaller, in 0.05 steps, until it
## fits; "fit_scale" holds the size used.
func compute_layout(portrait: bool, sr: Rect2, button_scale: float, left_handed: bool) -> Dictionary:
	var s := button_scale
	var L := _layout_at(portrait, sr, s, left_handed)
	while s > 0.6 and not layout_fits(L, portrait, sr):
		s -= 0.05
		L = _layout_at(portrait, sr, s, left_handed)
	L["fit_scale"] = s
	return L


## True when every button is inside the safe area with EDGE_GAP to spare,
## clear of the cards by EDGE_GAP, and MIN_GAP from every other button.
func layout_fits(L: Dictionary, portrait: bool, sr: Rect2) -> bool:
	var inner := sr.grow(-EDGE_GAP)
	var cards := panel_rects(portrait, sr, 1.0, true).values()
	var ids: Array = []
	for k: String in L:
		if L[k] is Array and k != "pause":
			ids.append(k)
	for id: String in ids:
		var c: Vector2 = L[id][0]
		var r: float = L[id][1]
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		if not inner.encloses(box):
			return false
		for card: Rect2 in cards:
			if card.grow(EDGE_GAP).intersects(box):
				return false
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var a: Array = L[ids[i]]
			var b: Array = L[ids[k]]
			if (a[0] as Vector2).distance_to(b[0]) - float(a[1]) - float(b[1]) < MIN_GAP:
				return false
	return true


func _layout_at(portrait: bool, sr: Rect2, s: float, left_handed: bool) -> Dictionary:
	var L := {}
	# Right thumb: ATTACK is the big home button; the rest sit on an arc
	# around it, ordered by how often they are pressed.
	if portrait:
		var j := Vector2(sr.position.x + 150 * s, sr.end.y - 230 * s)
		var a := Vector2(sr.end.x - 105 * s, sr.end.y - 190 * s)
		L = {
			"joystick": [j, 96.0 * s],
			"attack": [a, R_PRIMARY * s],
			"jump": [a + Vector2(-160, 50) * s, R_MAIN * s],
			"dodge": [a + Vector2(-158, -90) * s, R_MAIN * s],
			"blink": [a + Vector2(-60, -172) * s, R_MAIN * s],
			"power": [a + Vector2(40, -265) * s, R_SECONDARY * s],
			"interact": [a + Vector2(-205, -225) * s, R_MAIN * s],
			"lock": [a + Vector2(40, -372) * s, R_UTILITY * s],
			"guard": [a + Vector2(-270, 110) * s, R_SECONDARY * s],
			"power2": [a + Vector2(-60, -300) * s, R_SECONDARY * s],
			"ult": [a + Vector2(-150, -370) * s, R_SECONDARY * s],
			"titan": [a + Vector2(-255, -335) * s, R_SECONDARY * s],
			"sprint": [j + Vector2(-20, -185) * s, R_SECONDARY * s],
			"crouch": [j + Vector2(-80, -280) * s, R_UTILITY * s],
			"shoot": [a + Vector2(40, -135) * s, R_SECONDARY * s],
			"item": [j + Vector2(100, -215) * s, R_UTILITY * s],
			"swap": [a + Vector2(-380, -350) * s, R_UTILITY * s],
			"pause": [Vector2(sr.end.x - 16 - R_UTILITY, sr.position.y + 16 + R_UTILITY), R_UTILITY],
			"zone": Rect2(sr.position.x, sr.position.y + sr.size.y * 0.55, sr.size.x * 0.5, sr.size.y * 0.45),
		}
	else:
		# Two rings around STRIKE: the inner ring holds movement and the
		# main power (always shown), the outer ring holds the contextual
		# buttons (talk, guard and lock in combat, second power, toll).
		var j := Vector2(sr.position.x + 190 * s, sr.end.y - 170 * s)
		var a := Vector2(sr.end.x - 125 * s, sr.end.y - 120 * s)
		L = {
			"joystick": [j, 90.0 * s],
			"attack": [a, R_PRIMARY * s],
			"jump": [a + _ring(160, 200) * s, R_MAIN * s],
			"dodge": [a + _ring(160, 158) * s, R_MAIN * s],
			"blink": [a + _ring(160, 116) * s, R_MAIN * s],
			"power": [a + _ring(160, 74) * s, R_SECONDARY * s],
			"guard": [a + _ring(270, 186) * s, R_SECONDARY * s],
			"lock": [a + _ring(270, 160) * s, R_UTILITY * s],
			"interact": [a + _ring(270, 134) * s, R_MAIN * s],
			"power2": [a + _ring(270, 108) * s, R_SECONDARY * s],
			"ult": [a + _ring(270, 82) * s, R_SECONDARY * s],
			"titan": [a + _ring(370, 150) * s, R_SECONDARY * s],
			"sprint": [j + Vector2(130, -140) * s, R_SECONDARY * s],
			"crouch": [j + Vector2(230, -40) * s, R_UTILITY * s],
			"shoot": [a + Vector2(-180, -305) * s, R_SECONDARY * s],
			"item": [j + Vector2(10, -215) * s, R_UTILITY * s],
			"swap": [j + Vector2(100, -240) * s, R_UTILITY * s],
			"pause": [Vector2(sr.end.x - 14 - R_UTILITY, sr.position.y + 14 + R_UTILITY), R_UTILITY],
			"zone": Rect2(sr.position.x, sr.position.y + sr.size.y * 0.3, sr.size.x * 0.42, sr.size.y * 0.7),
		}
	if left_handed:
		var mx := sr.position.x + sr.end.x
		for k in L:
			if k == "pause":
				continue
			if k == "zone":
				var z: Rect2 = L[k]
				L[k] = Rect2(mx - z.end.x, z.position.y, z.size.x, z.size.y)
			else:
				var c: Vector2 = L[k][0]
				L[k] = [Vector2(mx - c.x, c.y), L[k][1]]
	return L


## Where the cards sit (before the editor's panel scale): the player card,
## the quest card and the minimap. Public so tests can check that no button
## lands on them at any aspect ratio.
func panel_rects(portrait: bool, sr: Rect2, map_scale: float, map_shown: bool) -> Dictionary:
	var m := 18.0
	if portrait:
		var mp := 90.0 * map_scale
		return {
			"vitals": Rect2(sr.position + Vector2(m, m + 8), Vector2(minf(330, sr.size.x - 140), 62)),
			"objective": Rect2(sr.position + Vector2(m, m + 80), Vector2(sr.size.x - (140 if map_shown else 120), 60)),
			"minimap": Rect2(Vector2(sr.end.x - 12 - mp, sr.position.y + 98), Vector2(mp, mp)),
		}
	var ml := 140.0 * map_scale
	return {
		"vitals": Rect2(sr.position + Vector2(m, m), Vector2(340, 62)),
		"objective": Rect2(sr.position + Vector2(m, m + 72), Vector2(minf(620, sr.size.x * 0.5), 60)),
		"minimap": Rect2(Vector2(sr.end.x - 110 - ml, sr.position.y + 16), Vector2(ml, ml)),
	}


## Offset on a ring around the home button: degrees, 0 = right, 90 = up.
static func _ring(r: float, deg: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg))) * r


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
	if not editing:
		for c in _touch_controls:
			# a mode's own gun keeps its buttons even where the player hid them
			var kept := ((c == btn_shoot or c == btn_swap or c == btn_power2) and armed) or (c == btn_lock and scope_ready)
			if HudLayout.is_hidden(c.layout_id) and not kept:
				c.visible = false
	if not ride_words.is_empty() and not editing:
		for c in _touch_controls:
			if not ride_words.has(_id_of(c)) and c not in [btn_pause, btn_interact, joystick, btn_item]:
				c.visible = false
	ride_hud.position = RideHud.spot(portrait, sr)
	_place_call()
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
		toast_label.position = Vector2(sr.position.x, sr.position.y + sr.size.y * (0.31 if armed else 0.22))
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
	prompt_label.size = Vector2(sr.size.x, 40)
	toast_label.size = Vector2(sr.size.x - 80, 90)
	toast_label.position.x = sr.position.x + 40
	prompt_label.visible = not touch and _prompt != ""
	_plate_max[objective_label] = objective_label.size.x
	_plate_max[shard_label] = 220.0 if (minimap.visible and not portrait) else minf(560.0, sr.size.x - 40.0)
	_plate_max[toast_label] = toast_label.size.x
	_plate_text.clear()
	if editor_bar:
		editor_bar.reset_size()
		var bw := editor_bar.get_combined_minimum_size().x
		editor_bar.position = Vector2(sr.get_center().x - bw / 2.0, sr.position.y + (150.0 if portrait else 12.0))
		editor_bar.refresh()
	if not _hidden_for_cine.is_empty():
		_hide_for_cine()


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


# --------------------------------------------------------------------------
# state from gameplay

func _on_prompt(text: String) -> void:
	_prompt = text
	btn_interact.text = text.to_upper() if text.length() <= 10 else "USE"
	btn_interact.icon_name = prompt_icon(text)
	btn_interact.queue_redraw()
	var key := "E" if Input.get_connected_joypads().is_empty() else "X"
	prompt_label.text = "[%s] %s" % [key, text] if text != "" else ""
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
	var n := Campaign.satchel.count("salve") + Campaign.satchel.count("draught")
	btn_item.visible = Settings.touch_controls_visible() and (n > 0 or editing)
	btn_item.badge = str(n) if n > 0 else ""
	btn_item.queue_redraw()


## A mode that hands the player its own gun (Rojan): show its buttons.
## The rifle takes the big button (held: keeps firing; dragged: aims), and
## the strike its small one.
func set_armed(gun: bool, scope: bool) -> void:
	if gun != armed:
		var slot := btn_attack.layout_id
		btn_attack.layout_id = btn_shoot.layout_id
		btn_shoot.layout_id = slot
		btn_shoot.primary = gun
		btn_attack.primary = not gun
		btn_shoot.mode = "hold" if gun else "tap"
		if gun:
			btn_shoot.dragged.connect(look_drag.emit)
		else:
			btn_shoot.dragged.disconnect(look_drag.emit)
			btn_shoot.badge = ""
	armed = gun
	combat_overlay.hurt_edge = 12.0 if gun else 70.0
	scope_ready = scope
	_layout()


## A mode with grenades (Rojan): the second power's button throws them.
func set_grenades(left: int) -> void:
	btn_power2.icon_name = "grenade"
	set_word(btn_power2, "GRENADE")
	btn_power2.badge = str(left)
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
			_layout()
	for l: Label in _plate_max:
		if _plate_text.get(l, null) != l.text:
			fit_plate(l, _plate_max[l], Screen.safe_rect().get_center().x if l == toast_label else NAN)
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


func set_ride(state: Dictionary) -> void:
	var words: Dictionary = state.get("words", {})
	if words == ride_words:
		return
	ride_words = words
	for b: TouchButton in [btn_jump, btn_dodge, btn_sprint, btn_crouch, btn_shoot, btn_attack]:
		var was := {btn_jump: "JUMP", btn_dodge: "DODGE", btn_sprint: "SPRINT", btn_crouch: "CROUCH", btn_shoot: "SHOOT", btn_attack: "STRIKE"}[b] as String
		b.icon_name = {btn_shoot: "shoot", btn_attack: "strike"}.get(b, ICONS[b.layout_id])
		set_word(b, words.get(_id_of(b), was))
		b.queue_redraw()
	# pedals and the handbrake are held; let go, they are off
	var pedals := words.has("shoot")
	btn_shoot.mode = "hold" if armed or pedals else "tap"
	btn_attack.mode = "hold" if pedals else "tap"
	btn_jump.mode = "hold" if pedals or str(words.get("jump", "")) in ["FLY", "CLIMB"] else "tap"
	btn_crouch.mode = "hold" if words.has("crouch") else "tap"
	if pedals:
		btn_shoot.badge = ""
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


func _place_call() -> void:
	if btn_call == null:
		return
	var sr := Screen.safe_rect()
	btn_call.place(Vector2(sr.get_center().x, sr.position.y + 330.0) if Screen.is_portrait() else Vector2(sr.get_center().x, sr.end.y - 54.0), R_UTILITY)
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
	var col := Color(UITheme.CYAN, 0.8)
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


## Lights the crouch button while the player keeps low (Events.crouch_changed).
## The sidearm's state: reloading shows as the button's cooldown sweep,
## an empty magazine dims it.
func set_firearm(ammo: int, _magazine: int, reload_frac: float) -> void:
	if btn_shoot == null:
		return
	btn_shoot.cooldown = reload_frac
	btn_shoot.dimmed = ammo <= 0 and reload_frac <= 0.0
	btn_shoot.badge = str(ammo) if armed and not ride_words.has("shoot") else ""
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
