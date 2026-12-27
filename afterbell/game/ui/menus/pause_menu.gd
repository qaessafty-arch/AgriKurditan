class_name PauseMenu
extends CanvasLayer
## Pauses the game tree while open. Runs with PROCESS_MODE_ALWAYS so its own
## UI keeps working while the world is paused.

signal resume_requested
signal quit_requested
signal edit_layout_requested
signal loadout_requested
signal perf_requested

## Shows "Loadout" (skills, powers, blades, journal) when true.
var show_loadout := false
## On Rojan: whose map and missions "Map and missions" shows.
var rojan: Rojan
## The performance test's button: "" for none.
var perf_text := ""

var _main: VBoxContainer
var _list: GridContainer      ## everything under Resume: two abreast sideways
var _settings: SettingsPanel
var _dim: ColorRect


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	Lang.page(root)
	_dim = UITheme.dim()
	root.add_child(_dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	center.add_child(panel)
	_main = VBoxContainer.new()
	_main.custom_minimum_size = Vector2(420, 0)
	_main.add_theme_constant_override("separation", 14)
	panel.add_child(_main)
	var title := UITheme.label("Paused", UITheme.FONT_TITLE)
	_main.add_child(title)
	_add_button("Resume", func(): resume_requested.emit(), UIButton.Variant.PRIMARY, "resume")
	_list = GridContainer.new()
	_list.add_theme_constant_override("h_separation", 14)
	_list.add_theme_constant_override("v_separation", 14)
	_main.add_child(_list)
	root.resized.connect(_turn)
	if show_loadout:
		_add_button("Loadout · Quests · Map", func(): loadout_requested.emit(), UIButton.Variant.SECONDARY, "loadout")
	if rojan:
		_add_button("Map", open_map, UIButton.Variant.SECONDARY, "map")
		_add_button("Missions", open_missions, UIButton.Variant.SECONDARY, "journal")
		_add_button("Equipment", open_gear, UIButton.Variant.SECONDARY, "shoot")
		if rojan.commander:
			_add_button("Commander", open_profile, UIButton.Variant.SECONDARY, "character")
	else:   # potions and the story's creatures: Rojan has neither
		_add_button("Satchel", _open_satchel, UIButton.Variant.SECONDARY, "potion")
		_add_button("Bestiary", _open_bestiary, UIButton.Variant.SECONDARY, "bestiary")
	if rojan:
		_add_button("Clan", open_clan, UIButton.Variant.SECONDARY, "guard")
	if rojan and rojan.land and rojan.land.claimed and rojan.land.here():
		_add_button("Your land", _open_land, UIButton.Variant.SECONDARY, "map")
	_add_button("Settings", _open_settings, UIButton.Variant.SECONDARY, "settings")
	if cheats_allowed() and rojan == null:     # there the Owner page does it all
		_add_button("Cheats", _open_cheats, UIButton.Variant.SECONDARY, "spark")
	if rojan and rojan.commander and RojanOwner.allowed():
		_add_button("Owner", func() -> void: _open_page(RojanOwnerPanel.new().setup(rojan)), UIButton.Variant.SECONDARY, "guard")
	if perf_text != "":
		_add_button(perf_text, func(): perf_requested.emit(), UIButton.Variant.SECONDARY, "settings")
	_add_button("Main menu", func(): quit_requested.emit(), UIButton.Variant.SECONDARY, "quit")

	_turn()

	_settings = SettingsPanel.new()
	_settings.allow_layout_edit = true
	_settings.visible = false
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.offset_left = 60
	_settings.offset_right = -60
	_settings.offset_top = 30
	_settings.offset_bottom = -30
	_settings.closed.connect(_close_settings)
	_settings.edit_layout_requested.connect(func(): edit_layout_requested.emit())
	root.add_child(_settings)
	(_main.get_child(1) as Button).grab_focus.call_deferred()


## One column upright; two when the screen is too low for so many rows.
func _turn() -> void:
	_list.columns = 1 if Screen.is_portrait() or _list.get_child_count() < 6 else 2
	for b: Control in _list.get_children():
		b.custom_minimum_size.x = 300 if _list.columns == 2 else 0


func _add_button(text: String, cb: Callable, kind := UIButton.Variant.SECONDARY, icon_id := "") -> void:
	var b := UIButton.new(text, kind)
	if icon_id != "":
		b.with_icon(icon_id)
	b.pressed.connect(cb)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(_list if _list else _main).add_child(b)


var bestiary: BestiaryPanel
var satchel: SatchelPanel
var cheats: CheatsPanel
var map: RojanMapPanel
var gear: RojanGearPanel
var profile: RojanProfilePanel
var _sub: Control


## Shows a page in the pause menu's place; its `closed` brings that back.
func _open_page(page: Control, tab := "") -> void:
	_sub = page
	var frame := _main.get_parent().get_parent() as Control
	if tab != "" and rojan:
		_head(tab, frame.get_parent())
	frame.get_parent().add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	if hub:
		# the tabs name the page and lead back: its own head would say it twice
		var sr := Screen.safe_rect()
		var all := Vector2(page.get_viewport_rect().size)
		page.offset_left = sr.position.x
		page.offset_right = sr.end.x - all.x
		page.offset_bottom = sr.end.y - all.y
		page.offset_top = sr.position.y + HUB
		for h: Node in page.find_children("*", "PanelHeader", true, false):
			(h as PanelHeader).back.visible = false
	frame.visible = false
	page.connect(&"closed", func() -> void:
		page.queue_free()
		if hub:
			hub.queue_free()
			hub = null
		_sub = null
		missions = null
		bestiary = null
		satchel = null
		cheats = null
		map = null
		gear = null
		profile = null
		frame.visible = true
		(_main.get_child(1) as Button).grab_focus.call_deferred())


const HUB := 66.0

var hub: HubBar
var missions: RojanMissionsPanel


## The tabs over Rojan's pages. Another tab puts its page in this one's place.
func _head(tab: String, root: Control) -> void:
	hub = HubBar.new().setup(rojan, tab)
	root.add_child(hub)
	hub.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hub.offset_top = Screen.safe_rect().position.y
	hub.closed.connect(func() -> void: _sub.emit_signal(&"closed"))
	hub.asked.connect(func(to: String) -> void:
		if to == tab:
			hub.tabs[tab].set_chosen(true)
			return
		_sub.emit_signal(&"closed")
		go(to)
		hub.tabs[to].grab_focus())


func go(tab: String) -> void:
	match tab:
		"map": open_map()
		"missions": open_missions()
		"gear": open_gear()
		"commander": open_profile()
		"clan": open_clan()
		"settings":
			var page := SettingsPanel.new()
			page.allow_layout_edit = true
			page.edit_layout_requested.connect(func() -> void: edit_layout_requested.emit())
			_open_page(page, "settings")


func open_missions() -> void:
	if rojan.saga:
		_open_story()
		return
	missions = RojanMissionsPanel.new().setup(rojan)
	_open_page(missions, "missions")
	missions.show_place.connect(func(at: Vector2) -> void:
		_sub.emit_signal(&"closed")
		open_map()
		map.show_place(at))


## While the story is played: its page stands in the missions' place.
func _open_story() -> void:
	var page := SagaPanel.new().setup(rojan)
	_open_page(page, "missions")
	page.show_place.connect(func(at: Vector2) -> void:
		_sub.emit_signal(&"closed")
		open_map()
		map.show_place(at))
	page.wants.connect(func(id: String) -> void:
		_sub.emit_signal(&"closed")
		resume_requested.emit()
		if id == "":
			rojan.saga.set_aside()
		else:
			rojan.saga.begin(id))


func open_clan() -> void:
	_open_page(ClansPanel.new(), "clan")


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func open_map() -> void:
	map = RojanMapPanel.new().setup(rojan)
	map.resume_asked.connect(func() -> void: resume_requested.emit())
	_open_page(map, "map")


func open_gear() -> void:
	gear = RojanGearPanel.new().setup(rojan)
	_open_page(gear, "gear")


func open_profile() -> void:
	profile = RojanProfilePanel.new().setup(rojan)
	_open_page(profile, "commander")


func _open_bestiary() -> void:
	bestiary = BestiaryPanel.new()
	_open_page(bestiary)


func _open_satchel() -> void:
	satchel = SatchelPanel.new()
	satchel.player = _player()
	_open_page(satchel)


## The cheats panel is a development tool (TD3): offered in debug builds
## only, and never in a co-op session, where it would let one player win.
static func cheats_allowed() -> bool:
	return OS.is_debug_build() and not Net.active()


## The performance test (RojanPerfTest) is for the owner's test packages: they
## are exported with the feature "testing", a build for players without it.
static func perf_allowed() -> bool:
	return (OS.is_debug_build() or OS.has_feature("testing")) and not Net.active()


func _open_cheats() -> void:
	cheats = CheatsPanel.new()
	cheats.player = _player()
	_open_page(cheats)


func _open_land() -> void:
	var land := rojan.land
	resume_requested.emit()
	HomesteadPanel.open(land)


func _open_settings() -> void:
	_settings.visible = true
	_main.get_parent().get_parent().visible = false


func _close_settings() -> void:
	_settings.visible = false
	_main.get_parent().get_parent().visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE):
		if _sub:
			_sub.emit_signal(&"closed")
		elif _settings.visible:
			_close_settings()
		else:
			resume_requested.emit()
		get_viewport().set_input_as_handled()
	elif map and event.is_action_pressed(InputActions.MAP):
		resume_requested.emit()
		get_viewport().set_input_as_handled()
