extends TestCase
## Stage 2 HUD: icon-only buttons in one family, one primary button, four
## sizes, a portrait with a level badge, and safe spacing on every aspect
## ratio and button size the settings allow.

const IDS := ["joystick", "attack", "guard", "jump", "blink", "dodge", "power", "power2", "ult", "interact", "lock", "sprint", "titan", "item", "pause", "pack"]
## Minimum clear space between two buttons, and between a button and the
## edge of the safe area (canvas units; the short side is 720).
const GAP := 10.0
const EDGE := 8.0
var hud: HUD


func before_each() -> void:
	hud = HUD.new()
	add_child(hud)


func after_each() -> void:
	hud.queue_free()


## Landscape: the short side is 720, widths from 4:3 tablets to 21:9 phones,
## with cutouts and a home bar. Portrait: the same turned.
func _screens() -> Array:
	return [
		[false, Rect2(0, 0, 960, 720), "4:3"],
		[false, Rect2(0, 0, 1152, 720), "16:10"],
		[false, Rect2(0, 0, 1280, 720), "16:9"],
		[false, Rect2(60, 0, 1560 - 120, 720 - 24), "19.5:9 notch + home bar"],
		[false, Rect2(0, 0, 1680, 720), "21:9"],
		[true, Rect2(0, 0, 720, 960), "3:4"],
		[true, Rect2(0, 0, 720, 1280), "9:16"],
		[true, Rect2(0, 48, 720, 1560 - 48 - 34), "9:19.5 notch + home bar"],
		[true, Rect2(0, 40, 720, 1680 - 80), "9:21"],
	]


func _spacing(L: Dictionary, sr: Rect2, label: String, panels: Dictionary) -> void:
	var inner := sr.grow(-EDGE)
	for id in IDS:
		var c: Vector2 = L[id][0]
		var r: float = L[id][1]
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		assert_true(inner.encloses(box), "%s: %s within %.0f of the safe edge %s" % [label, id, EDGE, box])
		for p in panels:
			if id == "pause" and p == "minimap":
				continue   # the pause button sits beside the map by design (checked below)
			assert_false((panels[p] as Rect2).grow(4.0).intersects(box), "%s: %s lands on the %s" % [label, id, p])
	for i in IDS.size():
		for j in range(i + 1, IDS.size()):
			var a: Array = L[IDS[i]]
			var b: Array = L[IDS[j]]
			var gap: float = (a[0] as Vector2).distance_to(b[0]) - a[1] - b[1]
			assert_true(gap >= GAP, "%s: %s and %s gap %.1f < %.0f" % [label, IDS[i], IDS[j], gap, GAP])


func test_safe_spacing_on_every_aspect_ratio_and_button_size() -> void:
	for scr in _screens():
		var portrait: bool = scr[0]
		var sr: Rect2 = scr[1]
		for s in [0.75, 1.0, 1.4]:   # the button-size setting's whole range
			for lefty in [false, true]:
				var label := "%s x%.2f%s" % [scr[2], s, " left" if lefty else ""]
				var panels := hud.panel_rects(portrait, sr, 1.0, true)   # cards are not mirrored
				_spacing(hud.compute_layout(portrait, sr, s, lefty), sr, label, panels)


func test_default_button_size_is_never_shrunk_to_fit() -> void:
	for scr in _screens():
		for lefty in [false, true]:
			var L := hud.compute_layout(scr[0], scr[1], 1.0, lefty)
			assert_near(float(L["fit_scale"]), 1.0, 0.001, "%s: default size kept" % scr[2])
	# the largest size fits as chosen on a common phone held either way
	assert_near(float(hud.compute_layout(false, Rect2(0, 0, 1560, 720), 1.25, false)["fit_scale"]), 1.25, 0.001, "x1.25 kept on 19.5:9")
	# portrait is always 720 wide, so the two thumbs' clusters meet first:
	# at x1.25 they are drawn a little smaller, never below x1.1
	assert_true(float(hud.compute_layout(true, Rect2(0, 0, 720, 1560), 1.25, false)["fit_scale"]) >= 1.1 - 0.001, "x1.25 portrait fitted no lower than x1.1")


func test_the_pause_button_clears_the_largest_minimap() -> void:
	for scr in _screens():
		var sr: Rect2 = scr[1]
		var L := hud.compute_layout(scr[0], sr, 1.0, false)
		var map: Rect2 = hud.panel_rects(scr[0], sr, HudLayout.MAP_MAX, true)["minimap"]
		var c: Vector2 = L["pause"][0]
		var r: float = L["pause"][1]
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		assert_false(map.intersects(box), "%s: pause clear of the minimap at its largest" % scr[2])


func test_four_button_sizes_one_primary() -> void:
	var tiers := [HUD.R_PRIMARY, HUD.R_MAIN, HUD.R_SECONDARY, HUD.R_UTILITY]
	for portrait in [false, true]:
		var sr := Rect2(0, 0, 720, 1280) if portrait else Rect2(0, 0, 1280, 720)
		var L := hud.compute_layout(portrait, sr, 1.0, false)
		var used := {}
		for id in IDS:
			if id == "joystick":
				continue
			var r: float = L[id][1]
			assert_true(tiers.has(r), "%s %s radius %.0f is one of the four sizes" % ["portrait" if portrait else "landscape", id, r])
			used[r] = true
		assert_eq(used.size(), 4, "all four sizes in use, no others")
		assert_eq(L["attack"][1], HUD.R_PRIMARY, "strike is the big one")
	var primaries := 0
	for c in hud._touch_controls:
		if c is TouchButton and (c as TouchButton).primary:
			primaries += 1
	assert_eq(primaries, 1, "exactly one primary button")
	assert_true(hud.btn_attack.primary, "STRIKE is primary")
	# one body colour for every other button; the primary alone is filled
	var body := hud.btn_jump.body_color()
	for b: TouchButton in [hud.btn_dodge, hud.btn_blink, hud.btn_sprint, hud.btn_guard, hud.btn_lock, hud.btn_power, hud.btn_ult]:
		assert_true(b.body_color().is_equal_approx(body), "%s shares the button body" % b.layout_id)
	assert_false(hud.btn_attack.body_color().is_equal_approx(body), "the primary is filled differently")


func test_buttons_are_icons_from_one_family_without_text() -> void:
	assert_false(bool(Settings.get_value("ui/action_names")), "action names are off by default")
	for c in hud._touch_controls:
		if c is TouchButton:
			var b := c as TouchButton
			assert_true(Icons.has(b.icon_name), "%s has a family icon (%s)" % [b.layout_id, b.icon_name])
			assert_true(Icons.tex(b.icon_name, 48) != null, "%s icon rasterises" % b.layout_id)
	# every icon in the family is the same kind of drawing: a 24-unit line icon
	for n: String in Icons.PATHS:
		var svg := Icons.svg(n)
		assert_true(svg.contains("viewBox=\"0 0 24 24\"") and svg.contains("fill=\"none\"") and svg.contains("stroke-linecap=\"round\""), "%s is a line icon" % n)
		assert_false(svg.contains("Gradient") or svg.contains("filter"), "%s has no gradient or filter" % n)


func test_context_changes_the_icon_not_a_label() -> void:
	hud.set_riding("ground", 1.0, "air")
	assert_eq([hud.btn_jump.text, hud.btn_jump.icon_name], ["FLY", "fly"], "on a flyer JUMP shows wings")
	hud.set_riding("air", 1.0, "air")
	assert_eq([hud.btn_jump.icon_name, hud.btn_dodge.icon_name], ["rise", "dive"], "in the air RISE and DIVE")
	hud.set_riding("ground", 1.0, "land")
	assert_eq(hud.btn_jump.icon_name, "leap", "on a land mount LEAP")
	hud.set_riding("sea", 1.0, "water")
	assert_eq(hud.btn_jump.icon_name, "breach", "at sea BREACH")
	hud.set_riding("", 1.0, "air")
	assert_eq([hud.btn_jump.text, hud.btn_jump.icon_name, hud.btn_dodge.icon_name], ["JUMP", "jump", "dodge"], "back on foot")
	hud.set_swim("surface", 1.0)
	assert_eq(hud.btn_dodge.icon_name, "dive", "swimming: DODGE dives")
	hud.set_swim("", 1.0)
	for pair in [["Talk to Mira", "talk"], ["Open the gate", "open"], ["Read", "read"], ["Ride", "ride"],
			["Offer grain 0/3", "offer"], ["Travel to Greece", "waystone"], ["Pull the lever", "interact"]]:
		Events.interaction_prompt_changed.emit(pair[0])
		assert_eq(hud.btn_interact.icon_name, pair[1], "prompt '%s' shows %s" % pair)
	Events.interaction_prompt_changed.emit("")


func test_every_power_has_its_own_icon() -> void:
	var seen := {}
	for id: String in Arsenal.POWERS:
		var p: Dictionary = Arsenal.power(id)
		if not p.has("energy"):
			continue   # weapons, not powers
		var icon := HudSigns.power_icon(id)
		assert_true(Icons.has(icon) and icon != "spark", "%s has its own icon" % id)
		assert_false(seen.has(icon), "%s's icon is not shared" % id)
		seen[icon] = true


func test_potion_count_is_a_chip_not_a_label() -> void:
	Campaign.satchel.add("salve", 2)
	hud._refresh_item()
	assert_eq(hud.btn_item.badge, str(Campaign.satchel.count("salve") + Campaign.satchel.count("draught")), "count in the chip")
	assert_eq(hud.btn_item.icon_name, "potion", "the button itself is the potion icon")
	Campaign.satchel.take("salve", 2)


func test_portrait_and_level_badge_on_the_player_card() -> void:
	hud.vitals.size = Vector2(340, 62)
	hud.vitals.set_xp(500, 12, 30, 60)
	assert_eq(hud.vitals.level, 12, "the badge shows the level")
	assert_true(hud.vitals.portrait != null, "the card has a portrait viewport")
	var card := Rect2(Vector2.ZERO, hud.vitals.size)
	assert_true(card.encloses(hud.vitals.badge_rect()), "the badge sits within the card")
	var c := hud.vitals.portrait_center()
	assert_true(hud.vitals.badge_rect().has_point(c + Vector2(VitalsBar.MEDAL_R, VitalsBar.MEDAL_R) * 0.62), "the badge sits on the portrait's edge")
	await frames(5)
	# headless has no renderer: the card falls back to a drawn silhouette
	assert_true(hud.vitals.portrait._frames >= 3, "the portrait checked its one frame")
