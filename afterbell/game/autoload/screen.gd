extends Node
## Screen orientation and safe area.
##
## Landscape is the primary orientation; portrait is fully supported. The
## canvas is always laid out so the SHORT side is 720 units, which keeps
## buttons the same physical size in both orientations. Every layout reads
## is_portrait() and safe_rect() from here and relayouts on
## Events.orientation_changed.

const SHORT_SIDE := 720
const LONG_SIDE := 1280

var portrait := false
var _forced := ""   # tests: "portrait" / "landscape"


func _ready() -> void:
	get_tree().root.size_changed.connect(_update)
	TouchScroll.watch(get_tree())
	_update()


func is_portrait() -> bool:
	return portrait


## Tests and the editor preview can force an orientation.
func force(mode: String) -> void:
	_forced = mode
	_update()


func _update() -> void:
	var win := get_tree().root
	var s := Vector2(win.size)
	var p := s.y > s.x
	if _forced != "":
		p = _forced == "portrait"
	win.content_scale_size = Vector2i(SHORT_SIDE, LONG_SIDE) if p else Vector2i(LONG_SIDE, SHORT_SIDE)
	if p != portrait:
		portrait = p
		Events.orientation_changed.emit(portrait)


## Visible canvas rect minus display cutouts / system bars, in canvas units.
func safe_rect() -> Rect2:
	var vp := get_viewport().get_visible_rect()
	var win := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if win.x <= 0.0 or safe.size.x <= 0.0 or not (OS.has_feature("android") or OS.has_feature("ios")):
		return vp
	var k := vp.size / win
	var r := Rect2(safe.position * k, safe.size * k)
	return r.intersection(vp)


## Short-side reference length; HUD metrics scale with it.
func unit() -> float:
	var vp := get_viewport().get_visible_rect().size
	return minf(vp.x, vp.y) / float(SHORT_SIDE)
