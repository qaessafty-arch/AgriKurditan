class_name HudPlaces
extends RefCounted
## Where the touch buttons and the cards stand for a screen, before the
## player's own changes (HudLayout). Pure rules, shared by HUD and tests.

## Four button sizes (radius in canvas units, short side 720): the primary
## action, the main thumb buttons, the secondary ones, the small utilities.
const R_PRIMARY := 72.0
const R_MAIN := 50.0
const R_SECONDARY := 44.0
const R_UTILITY := 38.0

## Clear space kept between two buttons, and between a button and the edge
## of the safe area or a card (canvas units).
const MIN_GAP := 10.0
const EDGE_GAP := 8.0


## Returns control centres and radii for the current orientation; public so
## tests can check the layouts without rendering. When the chosen button
## size cannot fit this screen with safe spacing (a large size on a short
## or narrow screen), the cluster is drawn smaller, in 0.05 steps, until it
## fits; "fit_scale" holds the size used.
static func compute(portrait: bool, sr: Rect2, button_scale: float, left_handed: bool) -> Dictionary:
	var s := button_scale
	var L := _at(portrait, sr, s, left_handed)
	while s > 0.6 and not fits(L, portrait, sr):
		s -= 0.05
		L = _at(portrait, sr, s, left_handed)
	L["fit_scale"] = s
	return L


## True when every button is inside the safe area with EDGE_GAP to spare,
## clear of the cards by EDGE_GAP, and MIN_GAP from every other button.
static func fits(L: Dictionary, portrait: bool, sr: Rect2) -> bool:
	var inner := sr.grow(-EDGE_GAP)
	var cards := panels(portrait, sr, 1.0, true).values()
	var ids: Array = []
	for k: String in L:
		if L[k] is Array and k != "pause" and k != "pack":
			ids.append(k)
	for id: String in ids:
		var c: Vector2 = L[id][0]
		var r: float = L[id][1]
		var box := Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		if not inner.encloses(box):
			return false
		for card: Rect2 in cards:
			if card.grow(EDGE_GAP).intersects(box):
				return false
	for i in ids.size():
		for k in range(i + 1, ids.size()):
			var a: Array = L[ids[i]]
			var b: Array = L[ids[k]]
			if (a[0] as Vector2).distance_to(b[0]) - float(a[1]) - float(b[1]) < MIN_GAP:
				return false
	return true


static func _at(portrait: bool, sr: Rect2, s: float, left_handed: bool) -> Dictionary:
	var L := {}
	# Right thumb: ATTACK is the big home button; the rest sit on an arc
	# around it, ordered by how often they are pressed.
	if portrait:
		var j := Vector2(sr.position.x + 150 * s, sr.end.y - 230 * s)
		var a := Vector2(sr.end.x - 105 * s, sr.end.y - 190 * s)
		L = {
			"joystick": [j, 96.0 * s],
			"attack": [a, R_PRIMARY * s],
			"jump": [a + Vector2(-160, 50) * s, R_MAIN * s],
			"dodge": [a + Vector2(-158, -90) * s, R_MAIN * s],
			"blink": [a + Vector2(-60, -172) * s, R_MAIN * s],
			"power": [a + Vector2(40, -265) * s, R_SECONDARY * s],
			"interact": [a + Vector2(-205, -225) * s, R_MAIN * s],
			"lock": [a + Vector2(40, -372) * s, R_UTILITY * s],
			"guard": [a + Vector2(-270, 110) * s, R_SECONDARY * s],
			"power2": [a + Vector2(-60, -300) * s, R_SECONDARY * s],
			"ult": [a + Vector2(-150, -370) * s, R_SECONDARY * s],
			"titan": [a + Vector2(-255, -335) * s, R_SECONDARY * s],
			"sprint": [j + Vector2(-20, -185) * s, R_SECONDARY * s],
			"crouch": [j + Vector2(-80, -280) * s, R_UTILITY * s],
			"shoot": [a + Vector2(40, -135) * s, R_SECONDARY * s],
			"item": [j + Vector2(100, -215) * s, R_UTILITY * s],
			"swap": [a + Vector2(-380, -350) * s, R_UTILITY * s],
			"pause": [Vector2(sr.end.x - 16 - R_UTILITY, sr.position.y + 16 + R_UTILITY), R_UTILITY],
			"pack": [Vector2(sr.end.x - 30 - R_UTILITY * 3.0, sr.position.y + 16 + R_UTILITY), R_UTILITY],
			"zone": Rect2(sr.position.x, sr.position.y + sr.size.y * 0.55, sr.size.x * 0.5, sr.size.y * 0.45),
		}
	else:
		# Two rings around STRIKE: the inner ring holds movement and the
		# main power (always shown), the outer ring holds the contextual
		# buttons (talk, guard and lock in combat, second power, toll).
		var j := Vector2(sr.position.x + 190 * s, sr.end.y - 170 * s)
		var a := Vector2(sr.end.x - 125 * s, sr.end.y - 120 * s)
		L = {
			"joystick": [j, 90.0 * s],
			"attack": [a, R_PRIMARY * s],
			"jump": [a + _ring(160, 200) * s, R_MAIN * s],
			"dodge": [a + _ring(160, 158) * s, R_MAIN * s],
			"blink": [a + _ring(160, 116) * s, R_MAIN * s],
			"power": [a + _ring(160, 74) * s, R_SECONDARY * s],
			"guard": [a + _ring(270, 186) * s, R_SECONDARY * s],
			"lock": [a + _ring(270, 160) * s, R_UTILITY * s],
			"interact": [a + _ring(270, 134) * s, R_MAIN * s],
			"power2": [a + _ring(270, 108) * s, R_SECONDARY * s],
			"ult": [a + _ring(270, 82) * s, R_SECONDARY * s],
			"titan": [a + _ring(370, 150) * s, R_SECONDARY * s],
			"sprint": [j + Vector2(130, -140) * s, R_SECONDARY * s],
			"crouch": [j + Vector2(230, -40) * s, R_UTILITY * s],
			"shoot": [a + Vector2(-180, -305) * s, R_SECONDARY * s],
			"item": [j + Vector2(10, -215) * s, R_UTILITY * s],
			"swap": [j + Vector2(100, -240) * s, R_UTILITY * s],
			"pause": [Vector2(sr.end.x - 14 - R_UTILITY, sr.position.y + 14 + R_UTILITY), R_UTILITY],
			"pack": [Vector2(sr.end.x - 14 - R_UTILITY, sr.position.y + 28 + R_UTILITY * 3.0), R_UTILITY],
			"zone": Rect2(sr.position.x, sr.position.y + sr.size.y * 0.3, sr.size.x * 0.42, sr.size.y * 0.7),
		}
	if left_handed:
		var mx := sr.position.x + sr.end.x
		for k in L:
			if k == "pause" or k == "pack":
				continue
			if k == "zone":
				var z: Rect2 = L[k]
				L[k] = Rect2(mx - z.end.x, z.position.y, z.size.x, z.size.y)
			else:
				var c: Vector2 = L[k][0]
				L[k] = [Vector2(mx - c.x, c.y), L[k][1]]
	return L


## The second fire button, for the other hand (ui/left_fire): over the stick,
## at the size the rest came out at.
static func left_fire(portrait: bool, sr: Rect2, s: float, left_handed: bool) -> Array:
	var c := Vector2(sr.position.x + 150 * s, sr.end.y - 230 * s) + Vector2(-78, -384) * s if portrait \
			else Vector2(sr.position.x + 190 * s, sr.end.y - 170 * s) + Vector2(-100, -190) * s
	return [Vector2(sr.position.x + sr.end.x - c.x, c.y) if left_handed else c, R_SECONDARY * s]


## Where the cards sit (before the editor's panel scale): the player card,
## the quest card and the minimap. Public so tests can check that no button
## lands on them at any aspect ratio.
static func panels(portrait: bool, sr: Rect2, map_scale: float, map_shown: bool) -> Dictionary:
	var m := 18.0
	if portrait:
		var mp := 90.0 * map_scale
		return {
			"vitals": Rect2(sr.position + Vector2(m, m + 8), Vector2(minf(330, sr.size.x - 140), 62)),
			"objective": Rect2(sr.position + Vector2(m, m + 80), Vector2(sr.size.x - (140 if map_shown else 120), 60)),
			"minimap": Rect2(Vector2(sr.end.x - 12 - mp, sr.position.y + 98), Vector2(mp, mp)),
		}
	var ml := 140.0 * map_scale
	return {
		"vitals": Rect2(sr.position + Vector2(m, m), Vector2(340, 62)),
		"objective": Rect2(sr.position + Vector2(m, m + 72), Vector2(minf(620, sr.size.x * 0.5), 60)),
		"minimap": Rect2(Vector2(sr.end.x - 110 - ml, sr.position.y + 16), Vector2(ml, ml)),
	}


## Offset on a ring around the home button: degrees, 0 = right, 90 = up.
static func _ring(r: float, deg: float) -> Vector2:
	return Vector2(cos(deg_to_rad(deg)), -sin(deg_to_rad(deg))) * r
