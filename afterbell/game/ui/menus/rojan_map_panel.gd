class_name RojanMapPanel
extends Control
## Rojan's "Map and missions" page: the whole map (RojanMap) beside the
## mission list with its real progress, the communities met and the war.
## Every number is read from the running game; nothing here changes it but
## the player's own mark.

signal closed

const STATE_WORDS := {"done": "Done", "now": "Now", "open": "Waiting for you", "later": "Later"}
const REWARDS := {"vest": "Reward: a vest that softens every hit", "field_kit": "Reward: a kit that closes wounds sooner",
	"sling": "Reward: a sling that steadies every gun"}

var rojan: Rojan
var map: RojanMap
var _list: VBoxContainer
var _cols: BoxContainer
var _note: Label
var _t := 0.0


func setup(rj: Rojan) -> RojanMapPanel:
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
	var head := PanelHeader.new("Map and missions", func() -> void: closed.emit())
	all.add_child(head)
	_cols = BoxContainer.new()
	_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 16)
	all.add_child(_cols)

	map = RojanMap.new()
	map.terrain = rojan.terrain
	map.land = rojan.minimap.land
	map.mark = rojan.minimap.own
	map.relief.houses = RojanMapRelief.houses_of(rojan)
	map.relief.spots = rojan.settlements.landmarks.spots
	map.relief.fields = RojanMapRelief.fields_of(rojan)
	map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map.size_flags_stretch_ratio = 1.5
	map.marked.connect(func(at: Vector2) -> void:
		rojan.minimap.own = at
		_say_mark())
	_cols.add_child(map)
	_note = UITheme.label("", UITheme.FONT_SMALL)
	var plate := UITheme.plate()
	plate.content_margin_left = 10
	plate.content_margin_right = 10
	plate.content_margin_top = 4
	plate.content_margin_bottom = 4
	_note.add_theme_stylebox_override("normal", plate)
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map.add_child(_note)
	_note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 10)
	_note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var tools := VBoxContainer.new()
	tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.grow_vertical = Control.GROW_DIRECTION_BEGIN
	map.add_child(tools)
	var key := RojanMapKey.new()
	key.visible = false
	key.changed.connect(map.queue_redraw)
	for b: Array in [["Legend", func() -> void:
			key.visible = not key.visible
			map.queue_redraw()], ["+", func() -> void: map.zoom_by(1.6)], ["−", func() -> void: map.zoom_by(1.0 / 1.6)], ["Me", func() -> void: map.look_at_point(map.me, maxf(map.zoom, 3.0))]]:
		var button := UIButton.new(b[0])
		button.custom_minimum_size = Vector2(96, 56)
		button.pressed.connect(b[1])
		tools.add_child(button)
	map.add_child(key)
	key.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 10)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cols.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_list)
	resized.connect(_turn)
	_turn()
	_follow()
	_fill()
	_say_mark()
	rojan.mission.changed.connect(_fill)
	head.back.grab_focus.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(rojan) and rojan.mission and rojan.mission.changed.is_connected(_fill):
		rojan.mission.changed.disconnect(_fill)


## Side by side, or the map above the list on an upright phone.
func _turn() -> void:
	_cols.vertical = size.y > size.x


func _process(delta: float) -> void:
	_t += delta
	if _t > 0.25:      # in co-op the others go on moving
		_t = 0.0
		_follow()


func _follow() -> void:
	var flat := func(n: Node3D) -> Vector2: return Vector2(n.global_position.x, n.global_position.z)
	var mover: Node3D = rojan.player.vehicle if rojan.player.vehicle else rojan.player
	map.me = flat.call(mover)
	map.facing = rojan.minimap.player_facing
	map.mission = rojan.minimap.marker
	map.told = rojan.minimap.told
	map.theirs = rojan.minimap.theirs
	map.friends = []
	if rojan.net:
		for r: RemotePlayer in rojan.net.remotes.values():
			if r.team == rojan.net.my_team():
				map.friends.append([r.display_name, flat.call(r)])
	map.rides = []
	for r: Array in [["Car", rojan.car], ["Horse", rojan.rides.horse], ["Eagle", rojan.rides.eagle]]:
		if is_instance_valid(r[1]) and r[1] != mover:
			map.rides.append([r[0], flat.call(r[1])])
	if rojan.land:
		map.rides.append(["Your land" if rojan.land.claimed else "Free land", HomesteadRules.AT])
	if rojan.race:
		map.rides.append(["Horse race", rojan.race.gates[0].at])
	map.queue_redraw()


func _say_mark() -> void:
	var touch := Settings.touch_controls_visible()
	if map.mark == Vector2.INF:
		_note.text = "Tap to set your mark" if touch else "Click to set your mark"
	else:
		_note.text = "Your mark: %s away, square %s" % [Rojan.distance_text(map.mark.distance_to(map.me)), RojanMap.square_of(map.mark)]


## How far a mission is: "done", "now", "open" (to be asked for) or "later".
static func state_of(m: RojanMission, id: String) -> String:
	if m.quests.is_done(id):
		return "done"
	if m.quests.is_active(id):
		return "now"
	return "open" if id == m.current() else "later"


func _fill() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var m := rojan.mission
	_list.add_child(UITheme.label("Missions", UITheme.FONT_BODY, UITheme.ACCENT))
	if not m.playing():
		_line("The missions belong to the Peshmerga.", UITheme.MUTED)
	else:
		for id: String in QuestsRojan.ORDER:
			_mission(m, id)
	_list.add_child(HSeparator.new())
	_list.add_child(UITheme.label("Rojan", UITheme.FONT_BODY, UITheme.ACCENT))
	if m.playing():
		var all := RojanSettlements.HAMLET_IDS.size()
		_line("Communities met: %d of %d" % [rojan.hosts.count(RojanHosts.MET), all])
		_line("Friends in: %d of %d communities" % [rojan.hosts.count(RojanHosts.FRIEND), all])
	_line("Varn Militia left: %d" % rojan.forces.alive("militia"))
	_line(rojan.wildlife.summary())


func _mission(m: RojanMission, id: String) -> void:
	var q := QuestDB.quest(id)
	var state := state_of(m, id)
	var row := HBoxContainer.new()
	var title := UITheme.label(str(q.title), UITheme.FONT_BODY, UITheme.MUTED if state in ["later", "done"] else UITheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	row.add_child(UITheme.label(STATE_WORDS[state], UITheme.FONT_SMALL, UITheme.ACCENT if state in ["now", "open"] else UITheme.MUTED))
	_list.add_child(row)
	if state == "later" or state == "done":
		return
	_line(str(q.summary), UITheme.MUTED)
	if state == "open":
		_line(m.objective())
	else:
		var at := int(m.quests.states[id].step)
		for i in at + 1:      # what is behind and what is asked now; the rest is told in its time
			_line(("Done: " + str(q.steps[i].text)) if i < at else m.objective(), UITheme.MUTED if i < at else UITheme.TEXT)
	for r: String in q.rewards:
		_line(REWARDS[r], UITheme.MUTED)


func _line(text: String, col := UITheme.TEXT) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_child(l)
