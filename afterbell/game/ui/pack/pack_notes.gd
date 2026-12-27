class_name PackNotes
extends VBoxContainer
## Beside the backpack's grid: SPYEYE's few lines above it (`advice`), and
## below it what lies on the ground within reach, with a button to take it.

const STEEL := Color("8fa9bd")        ## SPYEYE's own colour, nowhere else

var rojan: Rojan
var advice := VBoxContainer.new()


func setup(rj: Rojan) -> PackNotes:
	rojan = rj
	add_theme_constant_override("separation", 6)
	advice.add_theme_constant_override("separation", 2)
	return self


func say_advice() -> void:
	for c in advice.get_children():
		advice.remove_child(c)
		c.queue_free()
	var lines := []
	if rojan.pack.stores:
		var near := {}
		for n: Array in rojan.pack.near():
			near[n[1]] = n[2]
		var s := rojan.player.stats
		lines = Spyeye.advise(rojan.pack.pack, rojan.player.firearm.gun.id if rojan.player.firearm.pouch else "", rojan.player.firearm.gun.ammo, s.health / s.max_health, rojan.player.firearm.carried, near)
	else:
		lines = [["Supplies are carried only when you play alone. Here your guns do not run out.", false]]
	for l: Array in lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var tag := UITheme.label("SPYEYE", 16, STEEL)
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(tag)
		var say := UITheme.label(l[0], UITheme.FONT_SMALL, UITheme.WARN if l[1] else UITheme.TEXT)
		say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		say.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(say)
		advice.add_child(row)


func list_near() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if not rojan.pack.stores:
		return
	var lying := rojan.pack.near()
	if lying.is_empty():
		return
	add_child(UITheme.heading("On the ground"))
	for n: Array in lying:
		var row := HBoxContainer.new()
		var l := UITheme.label("%s x%d" % [Lang.words(PackItems.get_name_of(n[1])), n[2]], UITheme.FONT_SMALL)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var b := UIButton.new("Take")
		b.custom_minimum_size = Vector2(120, 50)
		b.pressed.connect(func() -> void: rojan.pack.take_up(n[0], n[1]))
		row.add_child(b)
		add_child(row)
	if lying.size() > 1:
		var every := UIButton.new("Take everything")
		every.custom_minimum_size = Vector2(0, 50)
		every.pressed.connect(func() -> void:
			for n: Array in lying:
				rojan.pack.take_up(n[0], n[1]))
		add_child(every)


## The space round the page: a thing let go there is left on the ground.
class GroundUnder extends Control:
	var page: BackpackPanel

	func setup(p: BackpackPanel) -> GroundUnder:
		page = p
		set_anchors_preset(Control.PRESET_FULL_RECT)
		return self

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("at")

	func _drop_data(_at: Vector2, data: Variant) -> void:
		page.rojan.pack.drop(data.at, data.n)
