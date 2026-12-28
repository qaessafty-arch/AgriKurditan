class_name PartyPanel
extends PanelContainer
## Co-op party on the HUD (M3): the session line (hosting / joined, the
## join code for the host) and one row per other player with their health.
## Only shown while a session is active. The region's NetWorld places it
## under the objective card.

## A friend was hurt or healed.
signal changed

var _status: Label
var _rows: VBoxContainer
var _bars := {}        # peer id -> ProgressBar
var line: NetStatus
var _goal: Label       # clients: what the host is working on


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", HudStyle.card())
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	line = NetStatus.new()
	box.add_child(line)
	_status = UITheme.label("", UITheme.FONT_SMALL - 2, HudStyle.MUTED)
	box.add_child(_status)
	_goal = UITheme.label("", UITheme.FONT_SMALL - 2, HudStyle.GOLD)
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_goal.custom_minimum_size.x = 270
	_goal.visible = false
	box.add_child(_goal)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	box.add_child(_rows)
	Net.peers_changed.connect(rebuild)
	Net.status_changed.connect(func(_t: String) -> void: _refresh_status())
	rebuild()


func _refresh_status() -> void:
	var n := Net.party_size()
	if Net.is_host():
		_status.text = "Hosting  ·  %d/%d  ·  code %s" % [n, Net.MAX_PLAYERS, Net.far_code() if Net.far_code() != "" else Net.join_code()]
	elif Net.is_client():
		_status.text = "Co-op  ·  %d/%d  ·  %s" % [n, Net.MAX_PLAYERS, "reconnecting…" if Net.status.begins_with("Reconnecting") else "connected"]


func rebuild() -> void:
	visible = Net.active()
	for c in _rows.get_children():
		c.queue_free()
	_bars.clear()
	for id: int in Net.peers:
		var p: Dictionary = Net.peers[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var nm := UITheme.label(str(p.name), UITheme.FONT_SMALL - 2, HudStyle.SOFT)
		nm.custom_minimum_size.x = 150
		row.add_child(nm)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(110, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.max_value = 1.0
		bar.value = float(p.get("health", 1.0))
		var fill := StyleBoxFlat.new()
		fill.bg_color = HudStyle.SOFT
		fill.set_corner_radius_all(4)
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(HudStyle.CHARCOAL, 0.5)
		bg.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", bg)
		row.add_child(bar)
		_rows.add_child(row)
		_bars[id] = bar
	_refresh_status()


## Clients: the host's current objective, so the party can follow it.
func set_party_goal(text: String) -> void:
	_goal.text = ("Host: " + text) if text != "" else ""
	_goal.visible = text != "" and Net.is_client()


func _process(_delta: float) -> void:
	if not visible:
		return
	for id: int in _bars:
		if Net.peers.has(id):
			var bar := _bars[id] as ProgressBar
			var to := float(Net.peers[id].get("health", 1.0))
			if absf(bar.value - to) > 0.004:
				bar.value = to
				changed.emit()
