class_name CoopPanel
extends PanelContainer
## Online co-op from the title screen (M3): your name and look, Host World
## (opens your co-op world and shows the join code) and Join Friend (by code).
## Real ENet sessions over LAN; over the internet the host's router must
## forward UDP port Net.PORT, or both players share a VPN. No relay exists.

signal closed

const START_REGION := "ash"

var _name: LineEdit
var _code: LineEdit
var _status: Label
var _host_info: Label
var _looks: Array[UIButton] = []
var _start: UIButton
var _start_rojan: UIButton
var _sides: Array[UIButton] = []
var _columns: BoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)

	var header := PanelHeader.new("Online Co-op", _on_back)
	box.add_child(header)

	var note := UITheme.label("Two to four players. Co-op uses its own character and save; your story save is untouched.",
		UITheme.FONT_SMALL, UITheme.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)

	# two columns sideways, so joining and hosting need no scrolling; one upright
	_columns = BoxContainer.new()
	_columns.add_theme_constant_override("separation", 28)
	box.add_child(_columns)
	var play := _column()
	var you := _column()

	play.add_child(UITheme.heading("JOIN FRIEND"))
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 10)
	play.add_child(join_row)
	_code = LineEdit.new()
	_code.placeholder_text = "Code (ABCDE-FGHIJ) or address"
	_code.custom_minimum_size = Vector2(200, 60)
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.text_submitted.connect(func(_t: String) -> void: _on_join())
	join_row.add_child(_code)
	var join := UIButton.new("Join", UIButton.Variant.PRIMARY)
	join.custom_minimum_size = Vector2(150, 64)
	join.pressed.connect(_on_join)
	join_row.add_child(join)

	_status = UITheme.label("", UITheme.FONT_BODY, UITheme.MUTED)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play.add_child(_status)

	play.add_child(UITheme.heading("HOST WORLD"))
	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 10)
	play.add_child(host_row)
	var host := UIButton.new("Host World")
	host.custom_minimum_size = Vector2(220, 64)
	host.pressed.connect(_on_host)
	host_row.add_child(host)
	_start = UIButton.new("Enter World")
	_start.custom_minimum_size = Vector2(220, 64)
	_start.visible = false
	_start.pressed.connect(_enter_hosted)
	host_row.add_child(_start)
	_start_rojan = UIButton.new("Enter Rojan")
	_start_rojan.custom_minimum_size = Vector2(220, 64)
	_start_rojan.visible = false
	_start_rojan.pressed.connect(_enter_rojan)
	host_row.add_child(_start_rojan)
	_host_info = UITheme.label("", UITheme.FONT_BODY, UITheme.TEXT)
	_host_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_info.visible = false
	play.add_child(_host_info)

	var help := UITheme.label("Same Wi-Fi: works as is. Over the internet: the host forwards UDP port %d on their router, or both join the same VPN (for example Tailscale or ZeroTier). There is no matchmaking server." % Net.PORT,
		UITheme.FONT_SMALL, Color(UITheme.TEXT, 0.55))
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	play.add_child(help)

	you.add_child(UITheme.heading("YOUR NAME"))
	_name = LineEdit.new()
	_name.text = str(Net.profile.name)
	_name.max_length = Net.NAME_MAX
	_name.custom_minimum_size = Vector2(0, 60)
	_name.text_submitted.connect(func(_t: String) -> void: _save_name())
	_name.focus_exited.connect(_save_name)
	you.add_child(_name)

	you.add_child(UITheme.heading("YOUR LOOK IN THE STORY"))
	var looks := HBoxContainer.new()
	looks.add_theme_constant_override("separation", 8)
	you.add_child(looks)
	for i in RemotePlayer.LOOKS.size():
		var b := UIButton.new(str(RemotePlayer.LOOKS[i][0]).capitalize())
		b.custom_minimum_size = Vector2(120, 56)
		b.pressed.connect(_pick_look.bind(i))
		looks.add_child(b)
		_looks.append(b)
	_pick_look(int(Net.profile.outfit))
	var look_note := UITheme.label("On Rojan the same choice picks one of four sets of clothes. The first screen shows them: Change clothes.",
		UITheme.FONT_SMALL, UITheme.MUTED)
	look_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	you.add_child(look_note)

	# Rojan (docs/ROJAN.md, Stage 4): the side taken on the Rojan map
	you.add_child(UITheme.heading("YOUR SIDE ON ROJAN"))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 8)
	you.add_child(sides)
	for side: String in Net.SIDES:
		var b := UIButton.new("Peshmerga" if side == "peshmerga" else "Varn Militia")
		b.custom_minimum_size = Vector2(180, 56)
		b.pressed.connect(_pick_side.bind(side))
		sides.add_child(b)
		_sides.append(b)
	_pick_side(Net.clean_side(Net.profile.side))
	var side_note := UITheme.label("Peshmerga and Varn players fight each other there, and each side's soldiers fight the other side. No friendly fire.",
		UITheme.FONT_SMALL, UITheme.MUTED)
	side_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	you.add_child(side_note)

	resized.connect(_turn)
	_turn()
	Net.status_changed.connect(_on_status)
	_on_status(Net.status)


func _column() -> VBoxContainer:
	var c := VBoxContainer.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = 1.0
	c.add_theme_constant_override("separation", 12)
	_columns.add_child(c)
	return c


func _turn() -> void:
	_columns.vertical = Screen.is_portrait() or size.x < 1000.0


func _save_name() -> void:
	Net.set_player_name(_name.text)
	_name.text = str(Net.profile.name)


func _pick_look(i: int) -> void:
	Net.profile.outfit = i
	Net.set_player_name(str(Net.profile.name))   # stores the profile
	for j in _looks.size():
		_looks[j].set_chosen(j == i)


func _pick_side(side: String) -> void:
	Net.set_side(side)
	for j in _sides.size():
		_sides[j].set_chosen(Net.SIDES[j] == Net.profile.side)


func _on_status(t: String) -> void:
	if is_instance_valid(_status):
		_status.text = t


func _on_host() -> void:
	_save_name()
	if Net.host() != OK:
		return
	_host_info.text = "Your code: %s\nLocal address: %s:%d\nShare the code, then enter your world. Friends can join any time." % [
		Net.join_code(), Net.local_address(), Net.PORT]
	_host_info.visible = true
	_start.visible = true
	_start_rojan.visible = true
	_start.grab_focus()


func _enter_hosted() -> void:
	var rid := START_REGION
	Net.region_id = rid
	Region.region_override = rid
	SceneLoader.go(Region.SCENE_PATH)


## Host: the session goes to the Rojan map; friends follow (RojanNet).
func _enter_rojan() -> void:
	Net.region_id = Net.ROJAN
	SceneLoader.go(Rojan.SCENE_PATH)


func _on_join() -> void:
	_save_name()
	var c := _code.text.strip_edges()
	if c == "":
		_on_status("Type your friend's code first")
		return
	Net.join(c)   # the host's welcome moves us into their region


func _on_back() -> void:
	if Net.active():
		Net.leave("")
	_host_info.text = ""
	_host_info.visible = false
	_start.visible = false
	closed.emit()
