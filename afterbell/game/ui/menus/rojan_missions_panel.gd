class_name RojanMissionsPanel
extends Control
## Rojan's missions with their real progress, the communities met, the war
## and the hunt. Every number is read from the running game; nothing here
## changes it.

signal closed
## A mission's place is to be shown on the map.
signal show_place(at: Vector2)

const STATE_WORDS := {"done": "Done", "now": "Now", "open": "Waiting for you", "later": "Later"}
const REWARDS := {"vest": "Reward: a vest that softens every hit", "field_kit": "Reward: a kit that closes wounds sooner",
	"sling": "Reward: a sling that steadies every gun"}

var rojan: Rojan
var _list: VBoxContainer
var _side: VBoxContainer
var _cols: BoxContainer


func setup(rj: Rojan) -> RojanMissionsPanel:
	rojan = rj
	return self


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var all := VBoxContainer.new()
	panel.add_child(all)
	all.add_child(PanelHeader.new("Missions", func() -> void: closed.emit()))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	_cols = BoxContainer.new()
	_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 28)
	scroll.add_child(_cols)
	_list = _column(1.6)
	_side = _column(1.0)
	resized.connect(func() -> void: _cols.vertical = size.y > size.x)
	_cols.vertical = size.y > size.x
	fill()
	rojan.mission.changed.connect(fill)


func _exit_tree() -> void:
	if is_instance_valid(rojan) and rojan.mission and rojan.mission.changed.is_connected(fill):
		rojan.mission.changed.disconnect(fill)


func _column(share: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = share
	v.add_theme_constant_override("separation", 10)
	_cols.add_child(v)
	return v


## How far a mission is: "done", "now", "open" (to be asked for) or "later".
static func state_of(m: RojanMission, id: String) -> String:
	if m.quests.is_done(id):
		return "done"
	if m.quests.is_active(id):
		return "now"
	return "open" if id == m.current() else "later"


func fill() -> void:
	for box: VBoxContainer in [_list, _side]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	var m := rojan.mission
	if not m.playing():
		_line(_list, "The missions belong to the Peshmerga.", UITheme.MUTED)
	else:
		for id: String in MissionBook.order():
			_mission(m, id)
	_side.add_child(UITheme.label("Open World", UITheme.FONT_BODY, UITheme.ACCENT))
	if m.playing():
		var all := RojanSettlements.HAMLET_IDS.size()
		_line(_side, "Communities met: %d of %d" % [rojan.hosts.count(RojanHosts.MET), all])
		_line(_side, "Friends in: %d of %d communities" % [rojan.hosts.count(RojanHosts.FRIEND), all])
	_line(_side, "Varn Militia left: %d" % rojan.forces.alive("militia"))
	_line(_side, rojan.wildlife.summary())
	if rojan.fishing and rojan.fishing.caught > 0:
		_line(_side, "Fish landed: %d" % rojan.fishing.caught)


func _mission(m: RojanMission, id: String) -> void:
	var q := QuestDB.quest(id)
	var state := state_of(m, id)
	var card := PanelContainer.new()
	var box := UITheme.panel_box(UITheme.PANEL_LIGHT if state in ["now", "open"] else UITheme.PANEL)
	if state in ["now", "open"]:
		box.border_color = UITheme.ACCENT
		box.border_width_left = 3
	card.add_theme_stylebox_override("panel", box)
	_list.add_child(card)
	var in_card := VBoxContainer.new()
	card.add_child(in_card)
	var row := HBoxContainer.new()
	in_card.add_child(row)
	var title := UITheme.label(str(q.title), UITheme.FONT_BODY, UITheme.MUTED if state in ["later", "done"] else UITheme.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(title)
	row.add_child(UITheme.label(STATE_WORDS[state], UITheme.FONT_SMALL, UITheme.ACCENT if state in ["now", "open"] else UITheme.MUTED))
	if state == "later" or state == "done":
		return
	_line(in_card, str(q.summary), UITheme.MUTED)
	if state == "open":
		_line(in_card, m.objective())
	else:
		var at := int(m.quests.states[id].step)
		for i in at + 1:      # what is behind and what is asked now; the rest is told in its time
			_line(in_card, ("Done: " + str(q.steps[i].text)) if i < at else m.objective(), UITheme.MUTED if i < at else UITheme.TEXT)
	for r: String in q.rewards:
		_line(in_card, REWARDS[r], UITheme.GOLD)
	if m.target() != Vector2.INF:
		var b := UIButton.new("Show on the map")
		b.custom_minimum_size = Vector2(220, 56)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.pressed.connect(func() -> void: show_place.emit(m.target()))
		in_card.add_child(b)


func _line(to: VBoxContainer, text: String, col := UITheme.TEXT) -> void:
	var l := UITheme.label(text, UITheme.FONT_SMALL, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	to.add_child(l)
