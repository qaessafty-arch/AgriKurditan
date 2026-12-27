class_name CompassStrip
extends Control
## The way the player looks, along the top of the screen on the Rojan map:
## north, east, south, west and what lies between, with the mission, the
## player's own mark, the race's next gate and friends standing where they
## are. What is nearly straight ahead is told with its distance.
## The same signs as on the maps. Enemies are never on it.

const VIEW := 110.0             ## degrees from end to end
const AHEAD := 7.0              ## degrees either side that count as ahead
const LETTERS := {0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW"}

var rojan: Rojan
var _drawn_at := INF
var _wait := 0.0
var _font: Font


func setup(p_rojan: Rojan) -> CompassStrip:
	rojan = p_rojan
	name = "Compass"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	return self


func _ready() -> void:
	_font = get_theme_default_font()
	Events.orientation_changed.connect(func(_p: bool) -> void: place())
	Events.settings_changed.connect(place)
	get_viewport().size_changed.connect(place)
	place()


## Between the player's card and the corner map; under both on an upright phone.
func place() -> void:
	visible = Settings.get_value("ui/compass")
	var r := room(Screen.is_portrait(), Screen.safe_rect(), HudLayout.map_scale(), Settings.touch_controls_visible())
	position = r.position
	size = r.size
	_drawn_at = INF


static func room(portrait: bool, sr: Rect2, map_scale: float, touch := false) -> Rect2:
	var cards := HudPlaces.panels(portrait, sr, map_scale, true)
	if portrait:
		var under := maxf((cards.minimap as Rect2).end.y, (cards.objective as Rect2).end.y) + 8.0
		return Rect2(sr.get_center().x - minf(180.0, sr.size.x * 0.4), under, minf(360.0, sr.size.x * 0.8), 50.0)
	var left := (cards.vitals as Rect2).end.x + 16.0
	var right := (cards.minimap as Rect2).position.x - 16.0
	if touch:      # the small buttons stand beside the corner map there
		right -= HudPlaces.R_UTILITY * 4.0 + 28.0
	# in the middle of the screen where that fits, else in the middle of the gap
	var half := minf(210.0, (right - left) * 0.5)
	var mid := clampf(sr.get_center().x, left + half, right - half)
	return Rect2(mid - half, sr.position.y + 10.0, half * 2.0, 50.0)


## Upright the strip runs across the screen: what hangs under the objective
## on the left begins below it. 0 when there is no strip in the way.
static func under() -> float:
	if not Screen.is_portrait() or not Settings.get_value("ui/compass"):
		return 0.0
	return room(true, Screen.safe_rect(), HudLayout.map_scale()).end.y + 6.0


## The bearing from a to b, degrees clockwise from north (-Z).
static func bearing(a: Vector2, b: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(b.x - a.x, a.y - b.y)), 360.0)


## Where a bearing stands on the strip while looking along `heading`:
## -1 the left end, 0 ahead, 1 the right end; beyond that it is out of view.
static func along(at: float, heading: float) -> float:
	return wrapf(at - heading, -180.0, 180.0) / (VIEW * 0.5)


func _process(delta: float) -> void:
	if not visible:
		return
	_wait -= delta
	var h := heading()
	# redrawn when the view turns, else five times a second for what moves
	if absf(wrapf(h - _drawn_at, -180.0, 180.0)) > 0.25 or _wait <= 0.0:
		_drawn_at = h
		_wait = 0.2
		queue_redraw()


func heading() -> float:
	return fposmod(-rad_to_deg(rojan.rig.yaw), 360.0)


func _draw() -> void:
	if rojan == null or rojan.player == null:
		return
	var h := heading()
	var half := size.x * 0.5
	var line := 24.0
	draw_style_box(HudStyle.plate(0.5), Rect2(-10, 0, size.x + 20, line + 4.0))
	draw_colored_polygon(PackedVector2Array([Vector2(half - 5, -1), Vector2(half + 5, -1), Vector2(half, 6)]), HudStyle.SOFT)
	draw_line(Vector2(0, line), Vector2(size.x, line), Color(HudStyle.SOFT, 0.3), 1.0)
	for deg in range(0, 360, 15):
		var x := along(deg, h)
		if absf(x) > 1.0:
			continue
		var fade := clampf((1.0 - absf(x)) * 5.0, 0.0, 1.0)
		var p := Vector2(half + x * half, line)
		if LETTERS.has(deg):
			_words(LETTERS[deg], p + Vector2(0, -6), 18 if deg % 90 == 0 else 14, Color(HudStyle.SOFT, fade * (1.0 if deg % 90 == 0 else 0.8)))
		else:
			draw_line(p + Vector2(0, -6), p, Color(HudStyle.SOFT, 0.6 * fade), 1.5)
	var me := Vector2(rojan.player.global_position.x, rojan.player.global_position.z)
	var told := ""
	var nearest := AHEAD
	for s: Array in _signs():
		var to: Vector2 = s[1]
		var d := me.distance_to(to)
		if d < 3.0:
			continue
		var x := along(bearing(me, to), h)
		# out of view it waits at the end it would come in from
		var at := Vector2(half + clampf(x, -1.0, 1.0) * half, line)
		match str(s[0]):
			"mission": RojanMap.diamond(self, at, 6.0, HudStyle.GOLD)
			"mark": RojanMap.flag(self, at, 7.0)
			"their mark": RojanMap.flag(self, at, 7.0, HudStyle.FRIEND)
			"friend":
				draw_circle(at, 7.0, HudStyle.CHARCOAL)
				draw_circle(at, 5.0, HudStyle.FRIEND)
		var off := absf(x) * VIEW * 0.5
		if off < nearest:
			nearest = off
			told = ("%s  " % s[2] if s[2] != "" else "") + Lang.figures(Rojan.distance_text(d))
	if told != "":
		_words(told, Vector2(half, line + 24.0), 15, HudStyle.SOFT)


## [kind, where, name]: only what the maps show as well.
func _signs() -> Array:
	var out: Array = []
	var m := rojan.minimap
	if rojan.net:
		for r: RemotePlayer in rojan.net.remotes.values():
			if r.team == rojan.net.my_team():
				out.append(["friend", Vector2(r.global_position.x, r.global_position.z), r.display_name])
	for t: Array in m.theirs:
		out.append(["their mark", t[1], t[0]])
	if m.own != Vector2.INF:
		out.append(["mark", m.own, ""])
	var goal := m.race if m.race != Vector2.INF else m.marker
	if goal != Vector2.INF:
		out.append(["mission", goal, ""])
	return out


func _words(text: String, at: Vector2, fs: int, col: Color) -> void:
	var said := text      # the letters are the same in every language, as on the maps
	var p := at - Vector2(_font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, 0)
	draw_string_outline(_font, p, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(HudStyle.CHARCOAL, 0.75 * col.a))
	draw_string(_font, p, said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
