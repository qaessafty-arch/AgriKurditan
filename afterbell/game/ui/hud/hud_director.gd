class_name HudDirector
extends Node
## Chooses the HUD's preset (HudModes) and brings its parts up and down.
## It listens to what the game already tells (Events, Net, Settings) and
## changes nothing but how strongly a part is drawn. Nothing runs per frame:
## a part moves by a short tween when what it should be changes, and one timer
## ends what is news.

signal mode_changed(mode: String)

const UP := 0.14
const DOWN := 0.4

var hud: HUD
var mode := "exploration"
var _parts := {}              ## part -> Array[CanvasItem]
var _news := {}               ## part -> msec until which it is news
var _urgent := {}             ## part -> true while it must be seen
var _aim := {}                ## part -> the strength it is at or moving to
var _tweens := {}
var _now := {"fight": false, "ride": "", "low": false, "together": false}
var _fight_until := 0
var _clock: Timer
var _health := 1.0
var _stamina := 1.0
var _rounds := -1
var _goal := ""


func _init(p_hud: HUD) -> void:
	hud = p_hud
	name = "Director"


func _ready() -> void:
	_clock = Timer.new()
	_clock.one_shot = true
	_clock.timeout.connect(refresh)
	add_child(_clock)
	Events.player_vitals_changed.connect(_on_vitals)
	Events.player_armor_changed.connect(func(_a: float) -> void: tell("vitals"))
	Events.firearm_changed.connect(_on_rounds)
	Events.objective_changed.connect(note_goal)
	Events.ride_changed.connect(func(state: Dictionary) -> void: _state("ride", HudModes.ride_kind(state)))
	Events.mount_changed.connect(func(phase: String, _s: float, _m: String) -> void: _state("ride", "horse" if phase != "" else ""))
	Events.crouch_changed.connect(func(on: bool) -> void: _state("low", on))
	Events.satchel_changed.connect(func() -> void: tell("equipment"))
	Events.pause_state_changed.connect(func(paused: bool) -> void:
		if not paused:
			show_all())
	Events.settings_changed.connect(refresh)
	Net.peers_changed.connect(func() -> void:
		tell("party")
		_state("together", Net.active()))
	Net.status_changed.connect(func(_t: String) -> void: tell("party"))
	_now.together = Net.active()
	show_all()


## Hands a part to the director; several things may make up one part.
func adopt(part: String, item: CanvasItem) -> void:
	if not _parts.has(part):
		_parts[part] = []
	(_parts[part] as Array).append(item)
	item.modulate.a = strength(part)


## How strongly a part stands now (or will in a moment).
func strength(part: String) -> float:
	return _aim.get(part, 1.0)


## A part has something to say: it comes up for a while.
func tell(part: String, seconds := HudModes.HOLD) -> void:
	_news[part] = maxi(int(_news.get(part, 0)), Time.get_ticks_msec() + int(seconds * 1000.0))
	refresh()


## Everything for a moment: after a pause, at the start, when asked for.
func show_all(seconds := HudModes.HOLD) -> void:
	for part: String in HudModes.PARTS:
		_news[part] = maxi(int(_news.get(part, 0)), Time.get_ticks_msec() + int(seconds * 1000.0))
	refresh()


## While true the part is shown whatever the preset.
func press(part: String, on: bool) -> void:
	if bool(_urgent.get(part, false)) != on:
		_urgent[part] = on
		refresh()


## An enemy is near, or there was a shot or a wound.
func fight(near: bool) -> void:
	_near = near
	_fight_until = Time.get_ticks_msec() + int(HudModes.FIGHT * 1000.0)     # it lingers after the last one
	refresh()


var _near := false


func _state(what: String, value: Variant) -> void:
	if _now[what] != value:
		_now[what] = value
		refresh()


func _on_vitals(h: float, s: float, _e: float) -> void:
	if h < _health - 0.001:
		_fight_until = Time.get_ticks_msec() + int(HudModes.FIGHT * 1000.0)
		tell("vitals")
	elif absf(h - _health) > 0.001:
		tell("vitals", 2.5)
	if s < 0.6 and s < _stamina - 0.001:
		tell("vitals", 2.0)
	_health = h
	_stamina = s
	press("vitals", h < 0.35 or s < 0.15)


func _on_rounds(ammo: int, magazine: int, reload_left: float) -> void:
	if _rounds >= 0 and ammo < _rounds:
		_fight_until = Time.get_ticks_msec() + int(HudModes.FIGHT * 1000.0)
		tell("weapon")
	elif ammo != _rounds:
		tell("weapon", 2.5)
	_rounds = ammo
	press("weapon", hud.armed and (reload_left > 0.0 or (magazine > 0 and ammo <= magazine * WeaponCard.LOW)))


## A new goal is news; the metres to it are not.
func note_goal(text: String) -> void:
	var goal := HudModes.goal_of(text)
	if goal != _goal:
		_goal = goal
		tell("objective", 8.0)


func refresh() -> void:
	if not is_inside_tree():
		return
	var ms := Time.get_ticks_msec()
	_now.fight = _near or ms < _fight_until
	var to := HudModes.fitting(_now, str(Settings.get_value("ui/hud_mode")))
	if to != mode:
		mode = to
		mode_changed.emit(mode)
	var touch := Settings.touch_controls_visible()
	var own: Dictionary = Settings.get_value("ui/hud_custom")
	var next := _fight_until if ms < _fight_until and not _near else 0
	for part: String in HudModes.PARTS:
		var until := int(_news.get(part, 0))
		if until > ms:
			next = until if next == 0 else mini(next, until)
		_move(part, 1.0 if hud.editing else HudModes.strength(mode, part, until > ms, _urgent.get(part, false), touch, own))
	if next > 0:
		_clock.start(maxf(0.05, (next - ms) / 1000.0 + 0.02))
	else:
		_clock.stop()


func _move(part: String, to: float) -> void:
	if is_equal_approx(_aim.get(part, -1.0), to):
		return
	var from := strength(part)
	_aim[part] = to
	if _tweens.has(part) and (_tweens[part] as Tween).is_valid():
		(_tweens[part] as Tween).kill()
	var items := (_parts.get(part, []) as Array).filter(func(i: Variant) -> bool: return is_instance_valid(i))
	if items.is_empty():
		return
	if Settings.get_value("ui/reduced_motion"):
		for i: CanvasItem in items:
			i.modulate.a = to
		return
	var tw := create_tween().set_parallel()
	_tweens[part] = tw
	for i: CanvasItem in items:
		tw.tween_property(i, "modulate:a", to, UP if to > from else DOWN)
