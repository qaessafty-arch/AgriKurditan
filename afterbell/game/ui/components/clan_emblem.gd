class_name ClanEmblem
extends Control
## A clan's emblem: one flat shape in its second colour on a shield of its
## first. Shapes are this game's own, plain things anyone may carry.

## Points on a 0..1 square; a motif may be several shapes.
const SHAPES := {
	"peak": [[0.16, 0.7, 0.4, 0.3, 0.52, 0.48, 0.62, 0.36, 0.84, 0.7]],
	"oak": [[0.46, 0.8, 0.46, 0.6, 0.28, 0.6, 0.22, 0.46, 0.32, 0.38, 0.34, 0.26, 0.5, 0.2, 0.66, 0.26, 0.68, 0.38, 0.78, 0.46, 0.72, 0.6, 0.54, 0.6, 0.54, 0.8]],
	"river": [[0.2, 0.36, 0.35, 0.28, 0.5, 0.36, 0.65, 0.44, 0.8, 0.36, 0.8, 0.46, 0.65, 0.54, 0.5, 0.46, 0.35, 0.38, 0.2, 0.46],
		[0.2, 0.56, 0.35, 0.48, 0.5, 0.56, 0.65, 0.64, 0.8, 0.56, 0.8, 0.66, 0.65, 0.74, 0.5, 0.66, 0.35, 0.58, 0.2, 0.66]],
	"tower": [[0.32, 0.76, 0.36, 0.42, 0.3, 0.42, 0.3, 0.24, 0.39, 0.24, 0.39, 0.32, 0.455, 0.32, 0.455, 0.24, 0.545, 0.24, 0.545, 0.32, 0.61, 0.32, 0.61, 0.24, 0.7, 0.24, 0.7, 0.42, 0.64, 0.42, 0.68, 0.76]],
	"eagle": [[0.5, 0.74, 0.44, 0.56, 0.14, 0.34, 0.4, 0.38, 0.46, 0.26, 0.54, 0.26, 0.6, 0.38, 0.86, 0.34, 0.56, 0.56]],
	"horse": [[0.34, 0.78, 0.4, 0.56, 0.32, 0.52, 0.24, 0.56, 0.22, 0.46, 0.4, 0.3, 0.46, 0.18, 0.52, 0.28, 0.66, 0.4, 0.72, 0.78]],
}

var look := {"emblem": "peak", "primary": "1f5fc4", "secondary": "d9dde2"}


func _init(of := {}, side := 56.0) -> void:
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_look(of)


func show_look(of: Dictionary) -> void:
	for k: String in look:
		if of.has(k):
			look[k] = str(of[k])
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var at := (size - Vector2(s, s)) * 0.5
	var shield := _points([0.08, 0.06, 0.92, 0.06, 0.92, 0.56, 0.78, 0.8, 0.5, 0.96, 0.22, 0.8, 0.08, 0.56], s, at)
	draw_colored_polygon(shield, _color(look.primary))
	var ink := _color(look.secondary)
	match look.emblem:
		"sun":
			draw_circle(at + Vector2(0.5, 0.47) * s, 0.15 * s, ink, true, -1.0, true)
			for i in 8:
				var a := TAU * i / 8.0
				var d := Vector2(cos(a), sin(a))
				draw_colored_polygon(PackedVector2Array([at + Vector2(0.5, 0.47) * s + (d * 0.2 + d.orthogonal() * 0.05) * s,
					at + Vector2(0.5, 0.47) * s + d * 0.32 * s, at + Vector2(0.5, 0.47) * s + (d * 0.2 - d.orthogonal() * 0.05) * s]), ink)
		"star":
			var pts := PackedVector2Array()
			for i in 12:
				var r := 0.31 if i % 2 == 0 else 0.16
				pts.append(at + (Vector2(0.5, 0.47) + Vector2.UP.rotated(TAU * i / 12.0) * r) * s)
			draw_colored_polygon(pts, ink)
		_:
			for shape: Array in SHAPES.get(look.emblem, []):
				draw_colored_polygon(_points(shape, s, at), ink)
	shield.append(shield[0])
	draw_polyline(shield, Color(1, 1, 1, 0.22), maxf(1.0, s * 0.02), true)


static func _color(hex: String) -> Color:
	return Color(hex) if hex in ClanRules.COLORS else Color(ClanRules.COLORS[0])


static func _points(flat: Array, s: float, at: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(at + Vector2(flat[i], flat[i + 1]) * s)
	return out
