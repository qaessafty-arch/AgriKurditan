class_name CoopPanel
extends PanelContainer
## Online co-op from the title screen (M3): your name and look, Host World
## (opens your co-op world and shows the join code) and Join Friend (by code).
## Real ENet sessions over LAN, and over the internet where the host's router
## opens for it (NetDoor). No relay exists.

signal closed

var _name: LineEdit
var _code: LineEdit
var _status: Label
var _host_info: Label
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

	var note := UITheme.label("Two to four players on the Rojan map. What you have saved playing alone is not touched. Your clothes and face are chosen in the fitting room.",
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
	_start_rojan = UIButton.new("Enter the open world")
	_start_rojan.custom_minimum_size = Vector2(220, 64)
	_start_rojan.visible = false
	_start_rojan.pressed.connect(_enter_rojan)
	host_row.add_child(_start_rojan)
	_host_info = UITheme.label("", UITheme.FONT_BODY, UITheme.TEXT)
	_host_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_host_info.visible = false
	play.add_child(_host_info)

	var help := UITheme.label("Same Wi-Fi: always works. Far away: the host should be on home Wi-Fi, not mobile data. The game asks the router to let friends in and shows a second code. Friends may join over mobile data. It does not work with every router or internet company.",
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

	# Rojan (docs/ROJAN.md, Stage 4): the side taken on the Rojan map
	you.add_child(UITheme.heading("YOUR SIDE"))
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
	Net.door.changed.connect(_tell_codes)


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
	Net.region_id = Net.ROJAN     # a friend who is quick arrives there too
	_tell_codes()
	_host_info.visible = true
	_start_rojan.visible = true
	_start_rojan.grab_focus()


func _tell_codes() -> void:
	if not Net.is_host():
		return
	var far := Net.far_code()
	_host_info.text = Lang.words("Code for the same Wi-Fi: %s" % Net.join_code()) + "\n" \
			+ (Lang.words("Code for friends far away: %s" % far) if far != "" else Net.door.says()) + "\n" \
			+ Lang.words("Share the code, then enter the open world. Friends can join any time.")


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
	_start_rojan.visible = false
	closed.emit()
