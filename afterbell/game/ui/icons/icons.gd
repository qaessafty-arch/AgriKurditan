class_name Icons
extends RefCounted
## The game's icon family: hand-drawn 24x24 SVG line icons, rasterised at
## runtime at the exact pixel size each control asks for, so they stay sharp
## on every screen density. White strokes; callers tint with modulate.
## Original artwork made for this project (no third-party icon set).

const _HEAD := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"24\" height=\"24\" viewBox=\"0 0 24 24\" fill=\"none\" stroke=\"#ffffff\" stroke-width=\"%s\" stroke-linecap=\"round\" stroke-linejoin=\"round\">"

const PATHS := {
	# --- combat actions ---
	"strike": "<path d=\"M5 19 19 5\"/><path d=\"M14.5 5H19v4.5\"/><path d=\"M4 14l6 6\"/><path d=\"M3 21l2-2\"/>",
	"dodge": "<path d=\"M4 6l6 6-6 6\"/><path d=\"M11 6l6 6-6 6\"/><path d=\"M20 5v14\"/>",
	"jump": "<path d=\"M12 18V4\"/><path d=\"M6 10l6-6 6 6\"/><path d=\"M5 21h14\"/>",
	"guard": "<path d=\"M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z\"/><path d=\"M12 7v10\"/>",
	"blink": "<path d=\"M12 2l2.2 7.8L22 12l-7.8 2.2L12 22l-2.2-7.8L2 12l7.8-2.2z\"/>",
	"pulse": "<circle cx=\"12\" cy=\"12\" r=\"2.5\"/><path d=\"M7.5 7.5a6.4 6.4 0 0 0 0 9\"/><path d=\"M16.5 7.5a6.4 6.4 0 0 1 0 9\"/><path d=\"M4.5 4.5a10.6 10.6 0 0 0 0 15\"/><path d=\"M19.5 4.5a10.6 10.6 0 0 1 0 15\"/>",
	"lock": "<circle cx=\"12\" cy=\"12\" r=\"7\"/><circle cx=\"12\" cy=\"12\" r=\"1.5\"/><path d=\"M12 2v4\"/><path d=\"M12 18v4\"/><path d=\"M2 12h4\"/><path d=\"M18 12h4\"/>",
	"sprint": "<path d=\"M9 12h11\"/><path d=\"M15 6l6 6-6 6\"/><path d=\"M3 8h5\"/><path d=\"M2 12h3\"/><path d=\"M3 16h5\"/>",
	"swap": "<path d=\"M4 8h13\"/><path d=\"M14 5l3 3-3 3\"/><path d=\"M20 16H7\"/><path d=\"M10 13l-3 3 3 3\"/>",
	"crouch": "<circle cx=\"15\" cy=\"5\" r=\"2\"/><path d=\"M13.5 8.5c-2 1-4 2.5-5 5\"/><path d=\"M8.5 13.5l5.5 1.5-1 5\"/><path d=\"M8.5 13.5l-2.5 6.5\"/><path d=\"M12 10l3.5 2.5\"/>",
	"shoot": "<path d=\"M3 8h15v4H10l-1.5 6H5l1.5-6H3z\"/><path d=\"M18 9.5h3\"/><path d=\"M10 12v2h2.5\"/>",
	"titan": "<path d=\"M2 20l6-11 4 6 3-4 7 9z\"/><path d=\"M8 9l1.5 3\"/>",
	"punch": "<path d=\"M6 11h10a3 3 0 0 1 3 3v2a5 5 0 0 1-5 5H10a4 4 0 0 1-4-4z\"/><path d=\"M6 11V8a2 2 0 0 1 4 0v3\"/><path d=\"M10 11V7a2 2 0 0 1 4 0v4\"/><path d=\"M14 11V8a2 2 0 0 1 4 0v4\"/>",
	"stomp": "<path d=\"M12 3v10\"/><path d=\"M7.5 9l4.5 4.5L16.5 9\"/><path d=\"M3 18h18\"/><path d=\"M6 22l2-4\"/><path d=\"M18 22l-2-4\"/><path d=\"M12 22v-4\"/>",
	"boulder": "<path d=\"M9 5l7 1 4 5-1 6-6 3-6-2-3-5 2-6z\"/><path d=\"M10 9l2 3-1 3\"/><path d=\"M12 12l3-1\"/>",
	"toll": "<path d=\"M6 16v-5a6 6 0 0 1 12 0v5l2 2H4z\"/><path d=\"M10 21h4\"/><path d=\"M12 3V2\"/>",
	"spark": "<path d=\"M13 2L5 13h6l-1 9 8-11h-6z\"/>",
	"prone": "<circle cx=\"18.5\" cy=\"10.5\" r=\"2\"/><path d=\"M15.500 13.500L9 15l-6.500 1.500\"/><path d=\"M15.500 13.500l1.500 4h4\"/><path d=\"M9 15l-3-3.500-3.500.500\"/><path d=\"M2 20.500h20\"/>",
	"reload": "<path d=\"M19.500 9A8 8 0 1 0 20 13\"/><path d=\"M20 4v5h-5\"/><path d=\"M10.500 16v-5.500l1.500-2.500 1.500 2.500V16z\"/>",
	"fire": "<circle cx=\"12\" cy=\"12\" r=\"8.500\"/><path d=\"M12 1.500v6\"/><path d=\"M12 16.500v6\"/><path d=\"M1.500 12h6\"/><path d=\"M16.500 12h6\"/>",
	"grenade": "<path d=\"M12 9.5c-3.6 0-6 2.6-6 6s2.4 6 6 6 6-2.600 6-6-2.400-6-6-6z\"/><path d=\"M10 9.700V6h4v3.700\"/><path d=\"M10 6h5.500l3 5.500\"/><circle cx=\"7.500\" cy=\"5\" r=\"2\"/><path d=\"M6.300 15.500h11.400\"/>",
	"view": "<path d=\"M2 12c2.500-4.500 6-6.500 10-6.500s7.500 2 10 6.500c-2.500 4.500-6 6.500-10 6.500S4.500 16.500 2 12z\"/><circle cx=\"12\" cy=\"12\" r=\"3\"/>",
	"track": "<path d=\"M8 3c-2 2-2.500 5-1.500 8\"/><path d=\"M10.500 3c.5 3 0 6-1.500 8\"/><path d=\"M15 11c-2 2-2.500 5-1.500 8\"/><path d=\"M17.500 11c.5 3 0 6-1.500 8\"/><path d=\"M4 21h5\"/>",
	"sit": "<circle cx=\"12\" cy=\"5\" r=\"2.200\"/><path d=\"M12 8.500v6\"/><path d=\"M12 10l-4 3.500\"/><path d=\"M12 10l4 3.500\"/><path d=\"M12 14.500l-7.500 2 7 3\"/><path d=\"M12 14.500l7.500 2-7 3\"/>",
	"pack": "<path d=\"M6 10a6 6 0 0 1 12 0v9a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2z\"/><path d=\"M9.500 4.500V3.500a1.500 1.500 0 0 1 1.500-1.500h2a1.500 1.500 0 0 1 1.500 1.500v1\"/><path d=\"M8.500 13.500h7V18h-7z\"/><path d=\"M9 9.500h6\"/><path d=\"M6 13H4v5h2\"/><path d=\"M18 13h2v5h-2\"/>",
	"firstaid": "<path d=\"M4 8h16v11H4z\"/><path d=\"M9 8V5.500h6V8\"/><path d=\"M12 10.500v6\"/><path d=\"M9 13.500h6\"/>",
	"rounds": "<path d=\"M5 20v-9l2-4 2 4v9z\"/><path d=\"M10.500 20v-9l2-4 2 4v9z\"/><path d=\"M16 20v-9l2-4 2 4v9z\"/><path d=\"M5 17h4\"/><path d=\"M10.500 17h4\"/><path d=\"M16 17h4\"/>",
	"torch": "<path d=\"M3 10h9l4-3v10l-4-3H3z\"/><path d=\"M19 12h3\"/><path d=\"M18.500 8l2-1.500\"/><path d=\"M18.500 16l2 1.500\"/>",
	"all": "<path d=\"M4 4h6v6H4z\"/><path d=\"M14 4h6v6h-6z\"/><path d=\"M4 14h6v6H4z\"/><path d=\"M14 14h6v6h-6z\"/>",
	"sack": "<path d=\"M9 7.500C5.500 10 4 13.500 4 16.500 4 20 7 21 12 21s8-1 8-4.500c0-3-1.500-6.500-5-9z\"/><path d=\"M9 7.500h6\"/><path d=\"M9 7.500L7.500 3.500l3 1L12 3l1.500 1.500 3-1L15 7.500\"/>",
	"coin": "<circle cx=\"12\" cy=\"12\" r=\"8.500\"/><circle cx=\"12\" cy=\"12\" r=\"5\"/><path d=\"M12 9.500v5\"/>",
	"pause": "<path d=\"M9 5v14\"/><path d=\"M15 5v14\"/>",
	"potion": "<path d=\"M10 3h4\"/><path d=\"M10.5 3v5L6 15a4.5 4.5 0 0 0 4 6.5h4a4.5 4.5 0 0 0 4-6.5l-4.5-7V3\"/><path d=\"M7.5 15h9\"/>",
	"interact": "<path d=\"M8 13V5.5a1.5 1.5 0 0 1 3 0V12\"/><path d=\"M11 11.5v-2a1.5 1.5 0 0 1 3 0V12\"/><path d=\"M14 10.5a1.5 1.5 0 0 1 3 0V12\"/><path d=\"M17 11.5a1.5 1.5 0 0 1 3 0V15a7 7 0 0 1-7 7h-1a6 6 0 0 1-5-2.7L4.3 15.6a1.6 1.6 0 0 1 2.6-1.8L8 15\"/>",
	# --- contextual states of the round buttons (Stage 2: the icon carries
	# the action, so the buttons need no text) ---
	"fly": "<path d=\"M3 17c6 0 11-4 13-11\"/><path d=\"M16 6c1.5 1.8 3.5 2.8 6 3\"/><path d=\"M5 17.5c3.5 2 7.5 2 10.5-.5\"/><path d=\"M8.5 14c2.2.8 4.4.6 6.5-.8\"/><path d=\"M11.5 10.5c1.6.4 3.2.2 4.8-.8\"/>",
	"rise": "<path d=\"M6 12l6-6 6 6\"/><path d=\"M6 19l6-6 6 6\"/>",
	"dive": "<path d=\"M12 3v10\"/><path d=\"M7.5 9l4.5 4.5L16.5 9\"/><path d=\"M3 19c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0\"/>",
	"breach": "<path d=\"M4 15c2-8 11-11 15.5-6\"/><path d=\"M15.5 8.5l4 .5.5-4\"/><path d=\"M3 19.5c1.5-1.5 3-1.5 4.5 0s3 1.5 4.5 0 3-1.5 4.5 0 3 1.5 4.5 0\"/>",
	"gas": "<path d=\"M8 3h7l2 15a2 2 0 0 1-2 2h-6a2 2 0 0 1-2-2z\"/><path d=\"M10 8h4\"/><path d=\"M10 12h4.5\"/><path d=\"M10 16h5\"/>",
	"brake": "<path d=\"M5 9h14v7H5z\"/><path d=\"M12 9V3\"/><path d=\"M9 12.5h6\"/><path d=\"M4 21h16\"/>",
	"handbrake": "<circle cx=\"12\" cy=\"12\" r=\"6\"/><path d=\"M12 9v3.5\"/><path d=\"M12 15v.1\"/><path d=\"M4.5 6a10 10 0 0 0 0 12\"/><path d=\"M19.5 6a10 10 0 0 1 0 12\"/>",
	"lamp": "<path d=\"M10 6c-4 0-6 3-6 6s2 6 6 6c2 0 2-12 0-12z\"/><path d=\"M15 8h6\"/><path d=\"M15 12h6\"/><path d=\"M15 16h6\"/>",
	"leap": "<path d=\"M4 18C6 9 15 6 19.5 13\"/><path d=\"M15.5 12.5l4 .5.5-4\"/><path d=\"M3 21h5\"/><path d=\"M16 21h5\"/>",
	"talk": "<path d=\"M4 5h16v11H10l-5 4v-4H4z\"/><path d=\"M8 9.5h8\"/><path d=\"M8 12.5h5\"/>",
	"open": "<path d=\"M6 21V4h10v17\"/><path d=\"M3 21h18\"/><path d=\"M13 12.5h.01\"/>",
	"read": "<path d=\"M3 5.5c3-1 6-1 9 1 3-2 6-2 9-1v13c-3-1-6-1-9 1-3-2-6-2-9-1z\"/><path d=\"M12 6.5v13\"/>",
	"ride": "<path d=\"M7 20H5v-9a7 7 0 0 1 14 0v9h-2\"/><path d=\"M8.5 8h.01\"/><path d=\"M15.5 8h.01\"/><path d=\"M7 14h.01\"/><path d=\"M17 14h.01\"/>",
	"offer": "<circle cx=\"15\" cy=\"7\" r=\"3\"/><path d=\"M3 14h3.5l3 2h4.5a1.8 1.8 0 0 1 0 3.6H10\"/><path d=\"M14.5 19l5-2.3a1.6 1.6 0 0 1 1.6 2.7L15 22H6.5\"/>",
	"revert": "<path d=\"M4 12a8 8 0 1 0 2.4-5.7\"/><path d=\"M4 3.5V8h4.5\"/>",
	# --- powers (one per Arsenal power; Pulse and the Toll above) ---
	"crescent": "<path d=\"M19 4.5a8.5 8.5 0 1 0 0 15A7 7 0 1 1 19 4.5z\"/>",
	"shatter_dash": "<path d=\"M3 12h10\"/><path d=\"M13 7.5l5 4.5-5 4.5\"/><path d=\"M4 7.5l3 1\"/><path d=\"M4 16.5l3-1\"/><path d=\"M19.5 6l1.5-1.5\"/><path d=\"M19.5 18l1.5 1.5\"/><path d=\"M20.5 12H22\"/>",
	"lantern_flare": "<path d=\"M9 4h6\"/><path d=\"M12 2v2\"/><path d=\"M8 7h8l1 10H7z\"/><path d=\"M8 20h8\"/><path d=\"M12 10.5c1.3 1.2 1.3 2.6 0 3.8-1.3-1.2-1.3-2.6 0-3.8z\"/>",
	"ember_ward": "<circle cx=\"12\" cy=\"12\" r=\"8.5\"/><path d=\"M12 7c2.6 2.4 2.6 5.4 0 8-2.6-2.6-2.6-5.6 0-8z\"/>",
	"mirror_double": "<circle cx=\"6.5\" cy=\"8\" r=\"2.5\"/><path d=\"M2.5 19a4 4 0 0 1 8 0\"/><circle cx=\"17.5\" cy=\"8\" r=\"2.5\"/><path d=\"M13.5 19a4 4 0 0 1 8 0\"/><path d=\"M12 3v18\"/>",
	"thorn_snare": "<path d=\"M3 20c4-2 6-6 9-8s6-5 9-9\"/><path d=\"M7.5 17.3l-2.3-2.8\"/><path d=\"M12 12l.6-3.4\"/><path d=\"M16.2 8.6l3.3.9\"/><path d=\"M9.5 14.8l3 1.4\"/>",
	"warbrand": "<path d=\"M5 19L15.5 8.5\"/><path d=\"M4 14l6 6\"/><path d=\"M3 21l2-2\"/><path d=\"M15.5 8.5c.5-3 2.5-4.6 5.5-5.5-.3 3-1.8 5.2-4.8 6.2\"/>",
	"ink_stillness": "<path d=\"M6 3h12\"/><path d=\"M6 21h12\"/><path d=\"M7.5 3c0 5 9 6 9 9s-9 4-9 9\"/><path d=\"M16.5 3c0 5-9 6-9 9s9 4 9 9\"/>",
	"storm_call": "<path d=\"M7 16.5H6a4 4 0 0 1-.4-8A6 6 0 0 1 17 7.6a4 4 0 0 1 1 7.9h-.5\"/><path d=\"M12.5 12.5l-2 4h3l-2 4.5\"/>",
	# --- menus ---
	"resume": "<path d=\"M7 4l13 8-13 8z\"/>",
	"loadout": "<path d=\"M6 8h12l1 12H5z\"/><path d=\"M9 8V6a3 3 0 0 1 6 0v2\"/><path d=\"M9 13h6\"/>",
	"bestiary": "<path d=\"M4 4h7a2 2 0 0 1 2 2v14a2 2 0 0 0-2-2H4z\"/><path d=\"M20 4h-5a2 2 0 0 0-2 2v14a2 2 0 0 1 2-2h5z\"/><path d=\"M6.5 9h3\"/><path d=\"M15.5 9h2\"/>",
	"settings": "<circle cx=\"12\" cy=\"12\" r=\"3\"/><path d=\"M12 2v3\"/><path d=\"M12 19v3\"/><path d=\"M2 12h3\"/><path d=\"M19 12h3\"/><path d=\"M4.9 4.9l2.1 2.1\"/><path d=\"M17 17l2.1 2.1\"/><path d=\"M4.9 19.1L7 17\"/><path d=\"M17 7l2.1-2.1\"/><circle cx=\"12\" cy=\"12\" r=\"7\"/>",
	"quit": "<path d=\"M10 4H5v16h5\"/><path d=\"M14 8l4 4-4 4\"/><path d=\"M18 12H9\"/>",
	"quests": "<path d=\"M7 3h10a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2z\"/><path d=\"M12 7v6\"/><path d=\"M12 17h.01\"/>",
	"map": "<path d=\"M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z\"/><path d=\"M9 3v15\"/><path d=\"M15 6v15\"/>",
	"character": "<circle cx=\"12\" cy=\"7.5\" r=\"4\"/><path d=\"M4 21a8 8 0 0 1 16 0\"/>",
	"gear": "<path d=\"M5 4h14v6a7 7 0 0 1-14 0z\"/><path d=\"M9 4v8\"/><path d=\"M15 4v8\"/><path d=\"M8 21h8\"/><path d=\"M12 17v4\"/>",
	"skills": "<circle cx=\"12\" cy=\"5\" r=\"2\"/><circle cx=\"6\" cy=\"19\" r=\"2\"/><circle cx=\"18\" cy=\"19\" r=\"2\"/><circle cx=\"12\" cy=\"13\" r=\"2\"/><path d=\"M12 7v4\"/><path d=\"M10.6 14.4l-3.2 3.2\"/><path d=\"M13.4 14.4l3.2 3.2\"/>",
	"powers": "<path d=\"M13 2L5 13h6l-1 9 8-11h-6z\"/>",
	"blades": "<path d=\"M5 19 19 5\"/><path d=\"M14.5 5H19v4.5\"/><path d=\"M4 14l6 6\"/><path d=\"M3 21l2-2\"/>",
	"journal": "<path d=\"M5 4a2 2 0 0 1 2-2h12v17H7a2 2 0 0 0-2 2z\"/><path d=\"M5 21a2 2 0 0 0 2 1h12\"/><path d=\"M9 7h6\"/><path d=\"M9 11h4\"/>",
	"back": "<path d=\"M15 5l-7 7 7 7\"/>",
	"waystone": "<path d=\"M9 21V8l3-5 3 5v13\"/><path d=\"M6 21h12\"/><path d=\"M12 10v4\"/>",
}

static var _cache := {}


static func has(icon_name: String) -> bool:
	return PATHS.has(icon_name)


## The SVG source for an icon, or "" if the name is unknown.
static func svg(icon_name: String, stroke := 2.0) -> String:
	if not PATHS.has(icon_name):
		return ""
	return (_HEAD % str(stroke)) + str(PATHS[icon_name]) + "</svg>"


## A white icon texture `px` pixels square, or null if the name is unknown.
static func tex(icon_name: String, px := 48) -> Texture2D:
	if not PATHS.has(icon_name):
		return null
	px = clampi(px, 12, 256)
	var key := "%s@%d" % [icon_name, px]
	if _cache.has(key):
		return _cache[key]
	var img := Image.new()
	# Thinner strokes at large sizes would look spidery; keep ~2px at 24.
	var err := img.load_svg_from_string(svg(icon_name, 2.0), px / 24.0)
	if err != OK:
		push_warning("Icons: could not rasterise %s" % icon_name)
		return null
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t
