class_name ClansPanel
extends PanelContainer
## The clans screen, from the title and from Rojan's pause menu: which clan
## server to use (a friend's, or this device), then the player's clan, its
## people, its chat, and the other clans on that server.

signal closed

const TABS_IN := [["Clan", "home"], ["Members", "people"], ["Chat", "chat"], ["Other clans", "find"]]
const TABS_OUT := [["Find a clan", "find"], ["Found a clan", "form"]]

var pages: ClanPages
var lines: Array = []                    ## the chat, oldest first
var found: Array = []
var sought := ""

var _tab := ""
var _tabs: HBoxContainer
var _box: VBoxContainer
var _scroll: ScrollContainer
var _note: Label
var _header: PanelHeader
var _where: Label
var _over: ColorRect                     ## the dimming under a question
var _busy := false


func client() -> ClanClient:
	return ClanClient.one


func clan() -> Dictionary:
	return client().me.get("clan", {}) if client() else {}


func _ready() -> void:
	pages = ClanPages.new().setup(self)
	add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 12)
	add_child(all)
	_header = PanelHeader.new("Clans", func() -> void: closed.emit())
	_where = _header.note()
	all.add_child(_header)
	var bar := ScrollContainer.new()
	bar.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bar.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bar.custom_minimum_size.y = 62
	all.add_child(bar)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	bar.add_child(_tabs)
	_note = UITheme.label("", UITheme.FONT_BODY, UITheme.INFO)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = false
	all.add_child(_note)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	all.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 10)
	_scroll.add_child(_box)
	visibility_changed.connect(func() -> void:
		if visible:
			_open())
	get_viewport().size_changed.connect(func() -> void: _draw_page.call_deferred())
	_open()


func say(text: String, bad := false) -> void:
	_note.text = text
	_note.visible = text != ""
	_note.add_theme_color_override("font_color", UITheme.WARN if bad else UITheme.INFO)


func _open() -> void:
	if client() and client().signed_in:
		_listen()
		client().refresh()
	_rebuild()


func _listen() -> void:
	var c := client()
	if not c.changed.is_connected(_on_changed):
		c.changed.connect(_on_changed)
		c.said.connect(_on_said)
		c.notice.connect(func(t: String) -> void: say(t))
		c.gone.connect(_on_gone)


## The clan changed: the page is drawn again unless words are being typed in it.
func _on_changed() -> void:
	var at := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if at is LineEdit and _box.is_ancestor_of(at) and (at as LineEdit).text != "" and _tab in ["form", "chat", "people"] and not clan().is_empty() == (_tab != "form"):
		return
	_rebuild()


func _on_said(line: Dictionary) -> void:
	lines.append(line)
	if _tab == "chat":
		_draw_page()


func _on_gone(why: String) -> void:
	if ClanClient.one:
		ClanClient.one.queue_free()
		ClanClient.one = null
	say(why, true)
	_rebuild()


# --- the frame ------------------------------------------------------------------

func _rebuild() -> void:
	if not is_inside_tree():
		return
	for b in _tabs.get_children():
		b.queue_free()
	var on := client() != null and client().signed_in
	_where.text = ("%s     Check: %s" % ["Clan code %s" % code() if ClanServer.here else "Server %s" % client().address, ServiceSeal.words(ServiceSeal.print_of(client().cert))]) if on else ""
	(_tabs.get_parent() as Control).visible = on
	if not on:
		_tab = ""
		_draw_page()
		return
	var set_of: Array = TABS_OUT if clan().is_empty() else TABS_IN
	if not set_of.any(func(t: Array) -> bool: return t[1] == _tab):
		_tab = set_of[0][1]
		if _tab == "find":
			search("")
	for t: Array in set_of:
		var n: int = clan().get("asks", []).size() if t[1] == "people" else 0
		var b := UIButton.new("%s (%d)" % [t[0], n] if n > 0 else t[0])
		b.custom_minimum_size.y = 58
		b.set_chosen(t[1] == _tab)
		b.pressed.connect(select.bind(t[1]))
		_tabs.add_child(b)
	var out := UIButton.new("Change server")
	out.custom_minimum_size.y = 58
	out.pressed.connect(_disconnect)
	_tabs.add_child(out)
	_draw_page()


func select(tab: String) -> void:
	_tab = tab
	say("")
	_scroll.scroll_vertical = 0
	if tab == "find":
		search(sought)
	elif tab == "chat":
		var a := await client().ask("chat")
		lines = a.get("lines", [])
	_rebuild()


func _draw_page() -> void:
	if not is_inside_tree():
		return
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	match _tab:
		"":
			_page_connect()
		"form":
			show_form(not clan().is_empty())
		_:
			pages.call(_tab, _box)
	_refocus.call_deferred()


## Keys and gamepad: a page drawn again must not leave them with nothing
## focused. A field is never taken by itself, as that opens a phone's keyboard.
func _refocus() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or get_viewport().gui_get_focus_owner() != null:
		return
	for b: UIButton in _tabs.get_children():
		if b.button_pressed and not b.is_queued_for_deletion():
			b.grab_focus()
			return
	_header.back.grab_focus()


func show_form(change: bool) -> void:
	_tab = "form"
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var f := ClanForm.new().setup(clan() if change else {}, "Save" if change else "Found the clan")
	_box.add_child(f)
	f.sent.connect(func(fields: Dictionary) -> void:
		if await act("edit" if change else "create", fields):
			_tab = "home"
			_rebuild())


## Asks the server; says why not, or `done`. True when it was done.
func act(what: String, args := {}, done := "") -> bool:
	if _busy or client() == null:
		return false
	_busy = true
	var a := await client().ask(what, args)
	if a.ok and client() and not what in ["say", "report"]:
		await client().refresh()         # so what follows sees the change
	_busy = false
	if not is_inside_tree():
		return a.ok
	say(done if a.ok else str(a.why), not a.ok)
	return a.ok


func search(text: String) -> void:
	sought = text
	var a := await client().ask("browse", {"text": text})
	found = a.get("clans", [])
	if _tab == "find":
		_draw_page()


func ask_first(title: String, words: String, yes: String, what: String, args: Dictionary) -> void:
	_sure(title, words, yes, act.bind(what, args))


## Another server answers where a known one did: a friend's device that got a
## new address or was set up again, or somebody in between. Only the player
## can find out which.
func _ask_about_server(text: String, at: Dictionary) -> void:
	_sure("A different server", "The server at %s is not the one you used before. That is normal if it was set up again, or if another device has this address now. If you did not expect it, ask the person who keeps it to read you the check on their screen." % at.address,
		"Connect anyway", func() -> void:
			ServiceClient.forget_server(at.address, at.port)
			connect_to(text))


func _sure(title: String, words: String, yes: String, then: Callable) -> void:
	if _over:
		_over.queue_free()
	_over = UITheme.dim()
	_over.top_level = true
	add_child(_over)
	_over.position = Vector2.ZERO
	_over.size = get_viewport_rect().size
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.add_child(middle)
	var q := ConfirmDialog.new()
	q.setup(title, words, yes, "Cancel", true)
	middle.add_child(q)
	q.focus_default()
	var end := func() -> void:
		_over.queue_free()
		_over = null
	q.cancelled.connect(end)
	q.confirmed.connect(func() -> void:
		end.call()
		then.call())


# --- which server ---------------------------------------------------------------

func _page_connect() -> void:
	var t := UITheme.label("A clan lives on one server: a friend's device or computer that keeps it, or this one. There is no company server, so everyone in a clan uses the same address.", UITheme.FONT_BODY, UITheme.MUTED)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(t)
	_box.add_child(UITheme.heading("JOIN A CLAN SERVER"))
	pages._entry(_box, "Address or code", 60, "Connect", func(a: String) -> void: connect_to(a), str(Settings.get_value("net/clans").get("at", "")))
	_box.add_child(UITheme.heading("KEEP CLANS ON THIS DEVICE"))
	var h := UITheme.label("Friends on the same Wi-Fi or VPN can join while your game is open. The clans are saved here and are there again next time.", UITheme.FONT_SMALL, UITheme.MUTED)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(h)
	var b := UIButton.new("Start here")
	b.custom_minimum_size = Vector2(220, 60)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(keep_here)
	_box.add_child(b)


func keep_here() -> void:
	if ClanServer.here == null:
		var s := ClanServer.new()
		s.name = "ClanServer"
		get_tree().root.add_child(s)
		say("Getting ready...")
		await ServiceSeal.ready_in(ClanServer.FOLDER, get_tree())
		var err := s.start()
		if err != OK:
			s.queue_free()
			say("This device cannot keep clans now (%s)" % error_string(err), true)
			return
		ClanServer.here = s
	if await connect_to("127.0.0.1"):
		say("Friends connect with the clan code %s, or %s" % [code(), Net.local_address()])


## What friends type to reach the server this device keeps.
static func code() -> String:
	return Net.encode_code(Net.local_address(), ClanServer.PORT)


func connect_to(text: String) -> bool:
	if _busy:
		return false
	var at := Net.decode_code(text)
	if at.is_empty():
		say("That is no address or code", true)
		return false
	if not text.contains(":") and text.count(".") == 3:
		at.port = ClanServer.PORT          # an address without a port
	_busy = true
	say("Connecting...")
	var c := ClanClient.new()
	c.name = "ClanClient"
	if ClanClient.one:
		ClanClient.one.free()
	get_tree().root.add_child(c)
	ClanClient.one = c
	var why := await c.enter(at.address, at.port, str(Net.profile.name))
	_busy = false
	if why != "":
		var other := is_instance_valid(c) and c.changed_server
		if is_instance_valid(c):
			c.queue_free()
		ClanClient.one = null
		if is_inside_tree():
			say(why, true)
			if other:
				_ask_about_server(text, at)
		return false
	if at.address != "127.0.0.1":
		Settings.set_value("net/clans", {"at": text})
	if is_inside_tree():
		say("")
		_listen()
		_rebuild()
	return true


func _disconnect() -> void:
	if ClanClient.one:
		ClanClient.one.free()
	if ClanServer.here:
		ClanServer.here.queue_free()
		ClanServer.here = null
	lines = []
	found = []
	say("")
	_rebuild()
