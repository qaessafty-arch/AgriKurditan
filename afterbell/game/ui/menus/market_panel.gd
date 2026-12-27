class_name MarketPanel
extends CanvasLayer
## The market's page: what can be bought on one side, what can be sold on
## the other, and the money there is. RojanMarket does the trading.

var market: RojanMarket
var said: Label
var _panel: PanelContainer
var money: Label
var _buy: VBoxContainer
var _sell: VBoxContainer
var _cols: BoxContainer


func setup(m: RojanMarket) -> MarketPanel:
	market = m
	return self


static func open(m: RojanMarket) -> MarketPanel:
	var p := MarketPanel.new().setup(m)
	m.rojan.hud.release_all()
	m.rojan.free_mouse(true)
	m.rojan.add_child(p)
	return p


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	add_child(root)
	root.add_child(UITheme.dim(0.72))
	_panel = PanelContainer.new()
	var panel := _panel
	panel.add_theme_stylebox_override("panel", UITheme.panel_box(UITheme.SURFACE))
	root.add_child(panel)
	root.resized.connect(_fit)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 10)
	panel.add_child(all)
	var head := PanelHeader.new("Market", close)
	money = head.note()
	money.add_theme_color_override("font_color", UITheme.GOLD)
	all.add_child(head)
	said = UITheme.label("Sell what you grow, catch and hunt. Buy what you need.", UITheme.FONT_SMALL, UITheme.INFO)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all.add_child(said)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(scroll)
	_cols = BoxContainer.new()
	_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cols.add_theme_constant_override("separation", 28)
	scroll.add_child(_cols)
	_buy = _column()
	_sell = _column()
	_fit()
	fill()
	Lang.page(panel)
	head.back.grab_focus.call_deferred()


func _fit() -> void:
	var sr := Screen.safe_rect().grow(-20.0)
	_panel.position = sr.position
	_panel.size = sr.size
	if _cols:
		_cols.vertical = Screen.is_portrait()


func close() -> void:
	get_tree().paused = false
	market.rojan.free_mouse(false)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(InputActions.PAUSE) or event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _column() -> VBoxContainer:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	_cols.add_child(v)
	return v


func fill() -> void:
	for box: VBoxContainer in [_buy, _sell]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	money.text = Purse.words(market.purse.dinars)
	_buy.add_child(UITheme.label("Buy", UITheme.FONT_BODY, UITheme.ACCENT))
	_offer("A hot meal: whole again", "meal")
	_offer("Grenades", "grenades")
	var bigger := market.price("pack")
	if bigger >= 0:
		var next: Array = PackItems.PACKS[market.rojan.pack.pack.level + 1]
		_offer("%s: %s %d" % [Lang.words(next[0]), Lang.words("holds"), next[1]], "pack")
	for id: String in PackItems.ORDER:
		var lot := int(PackItems.ALL[id].lot)
		_offer(PackItems.get_name_of(id) if lot == 1 else "%d x %s" % [lot, Lang.words(PackItems.get_name_of(id))], "supply", id)
	for id: String in GunModels.ORDER:
		if market.price("gun", id) >= 0:
			_offer(str(Firearm.KINDS[id].name), "gun", id)
	for id: String in Purse.STOCK:
		_offer(str(HomesteadRules.STOCK[id].name), "stock", id)
	for id: String in Purse.GOODS:
		_offer("%d x %s" % [Purse.LOT, Lang.words(str(HomesteadRules.GOODS[id][0]))], "goods", id)
	_sell.add_child(UITheme.label("Sell", UITheme.FONT_BODY, UITheme.ACCENT))
	var any := false
	for id: String in Purse.GAME.keys() + Purse.GOODS.keys():
		var n := market.held(id)
		if n <= 0:
			continue
		any = true
		var game := Purse.GAME.has(id)
		var lot := n if game else mini(n, Purse.LOT)
		var each: int = Purse.GAME[id] if game else Purse.GOODS[id][0]
		_row(_sell, "%s: %d" % [Lang.words(id.capitalize() if game else str(HomesteadRules.GOODS[id][0])), n], "%d for %s" % [lot, Purse.words(lot * each)], true,
			func() -> void: _did(market.sell(id)))
	if not any:
		_sell.add_child(UITheme.label("Nothing to sell yet. Hunt, fish, or work your own land.", UITheme.FONT_SMALL, UITheme.MUTED))
	if market.rojan.land == null or not market.rojan.land.claimed:
		_sell.add_child(UITheme.label("Goods and animals need land of your own, above Pasture Hamlet.", UITheme.FONT_SMALL, UITheme.MUTED))
	for l: Node in _sell.get_children():
		if l is Label:
			(l as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _offer(text: String, what: String, id := "") -> void:
	var cost := market.price(what, id)
	if cost < 0:
		return
	_row(_buy, text, Purse.words(cost), market.purse.can(cost), func() -> void: _did(market.buy(what, id)))


func _row(to: VBoxContainer, text: String, word: String, may: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var l := UITheme.label(text, UITheme.FONT_SMALL, UITheme.TEXT if may else UITheme.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	var b := UIButton.new(word)
	b.custom_minimum_size = Vector2(190, 52)
	b.disabled = not may
	b.pressed.connect(cb)
	row.add_child(b)
	to.add_child(row)


func _did(word: String) -> void:
	if word != "":
		said.text = word
	fill()
