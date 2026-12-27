class_name MapSigns
extends RefCounted
## The map's own small signs, drawn as shapes so they are sharp at any size.
## A sign is known by its shape; colour only repeats it, so the map reads
## without telling colours apart.

const DARK := Color("12140f")


## The sign on its dark disc, ringed in `col`; `loud` is the one picked.
static func badge(on: CanvasItem, sign: String, at: Vector2, r: float, col: Color, loud := false) -> void:
	on.draw_circle(at, r + (3.0 if loud else 1.5), UITheme.ACCENT if loud else Color(col, 0.9), true, -1.0, true)
	on.draw_circle(at, r, DARK if not loud else UITheme.ACCENT_DEEP, true, -1.0, true)
	shape(on, sign, at, r * 0.62, Color.WHITE if loud else col)


## The bare shape, `r` from its middle to its edge.
static func shape(on: CanvasItem, sign: String, c: Vector2, r: float, col: Color) -> void:
	var w := maxf(1.5, r * 0.22)
	var poly := func(pts: Array) -> void:
		var out := PackedVector2Array()
		for i in range(0, pts.size(), 2):
			out.append(c + Vector2(pts[i], pts[i + 1]) * r)
		on.draw_colored_polygon(out, col)
	var line := func(pts: Array) -> void:
		var out := PackedVector2Array()
		for i in range(0, pts.size(), 2):
			out.append(c + Vector2(pts[i], pts[i + 1]) * r)
		on.draw_polyline(out, col, w, true)
	match sign:
		"flag":
			line.call([-0.6, 1.0, -0.6, -1.0])
			poly.call([-0.6, -1.0, 0.9, -0.55, -0.6, 0.05])
		"town":
			poly.call([-1.0, 0.9, -1.0, -0.1, -0.35, -0.1, -0.35, 0.9])
			poly.call([-0.25, 0.9, -0.25, -0.9, 0.4, -0.9, 0.4, 0.9])
			poly.call([0.5, 0.9, 0.5, 0.15, 1.0, 0.15, 1.0, 0.9])
		"village":
			poly.call([-0.95, 0.85, -0.95, -0.15, 0.1, -0.15, 0.1, 0.85])
			poly.call([0.2, 0.85, 0.2, -0.6, 0.95, -0.6, 0.95, 0.85])
		"tower":
			poly.call([-0.5, 1.0, -0.35, -0.35, 0.35, -0.35, 0.5, 1.0])
			poly.call([-0.65, -0.35, -0.65, -1.0, -0.25, -1.0, -0.25, -0.7, 0.25, -0.7, 0.25, -1.0, 0.65, -1.0, 0.65, -0.35])
		"house":
			poly.call([-1.0, -0.1, 0.0, -0.95, 1.0, -0.1])
			poly.call([-0.7, 0.0, 0.7, 0.0, 0.7, 0.9, -0.7, 0.9])
		"ruin":
			poly.call([-0.95, 1.0, -0.95, 0.75, 0.95, 0.75, 0.95, 1.0])
			for x: float in [-0.72, 0.0, 0.72]:
				line.call([x, 0.7, x, -0.75 if x < 0.5 else -0.1])
			line.call([-0.95, -0.85, 0.25, -0.85])
		"peak":
			poly.call([-1.05, 0.8, -0.3, -0.75, 0.05, -0.05, 0.4, -0.45, 1.05, 0.8])
		"water":
			for y: float in [-0.45, 0.05, 0.55]:
				line.call([-0.95, y, -0.55, y - 0.25, -0.05, y + 0.08, 0.45, y - 0.25, 0.95, y])
		"tree":
			on.draw_circle(c + Vector2(0, -0.3) * r, 0.62 * r, col, true, -1.0, true)
			line.call([0.0, 0.2, 0.0, 1.0])
		"well":
			on.draw_arc(c, 0.75 * r, 0, TAU, 20, col, w, true)
			on.draw_circle(c, 0.3 * r, col, true, -1.0, true)
		"tent":
			poly.call([-1.0, 0.8, 0.0, -0.85, 1.0, 0.8, 0.3, 0.8, 0.0, 0.1, -0.3, 0.8])
		"stones":
			for k: Array in [[-0.65, -0.2], [0.0, -0.95], [0.65, -0.35]]:
				poly.call([k[0] - 0.22, 0.9, k[0] - 0.16, k[1], k[0] + 0.16, k[1], k[0] + 0.22, 0.9])
		"basket":
			on.draw_arc(c + Vector2(0, -0.1) * r, 0.62 * r, PI, TAU, 14, col, w, true)
			poly.call([-0.95, -0.05, 0.95, -0.05, 0.65, 0.9, -0.65, 0.9])
		"bed":
			line.call([-0.95, -0.5, -0.95, 0.8])
			poly.call([-0.95, 0.1, 0.95, 0.1, 0.95, 0.5, -0.95, 0.5])
			on.draw_circle(c + Vector2(-0.5, -0.2) * r, 0.26 * r, col, true, -1.0, true)
			line.call([0.95, 0.3, 0.95, 0.8])
		"fish":
			var body := []
			for i in 16:
				var a := TAU * i / 16.0
				body.append_array([cos(a) * 0.68 - 0.22, sin(a) * 0.42])
			poly.call(body)
			poly.call([0.3, 0.0, 1.0, -0.5, 1.0, 0.5])
		"field":
			for x: float in [-0.65, 0.0, 0.65]:
				line.call([x, 0.9, x * 0.55, -0.7])
			line.call([-0.95, 0.9, 0.95, 0.9])
		"race":
			line.call([-0.7, 1.0, -0.7, -0.9])
			for q: Array in [[-0.7, -0.9], [0.15, -0.9], [-0.28, -0.45], [0.57, -0.45], [-0.7, 0.0], [0.15, 0.0]]:
				poly.call([q[0], q[1], q[0] + 0.42, q[1], q[0] + 0.42, q[1] + 0.45, q[0], q[1] + 0.45])
		"horse":
			poly.call([-0.6, 0.95, -0.35, 0.1, -0.8, 0.2, -0.95, -0.15, -0.2, -0.65, -0.05, -1.0, 0.15, -0.65, 0.65, -0.2, 0.75, 0.95])
		"car":
			poly.call([-1.0, 0.45, -1.0, -0.05, -0.6, -0.1, -0.35, -0.6, 0.45, -0.6, 0.7, -0.1, 1.0, 0.0, 1.0, 0.45])
			for x: float in [-0.55, 0.55]:
				on.draw_circle(c + Vector2(x, 0.5) * r, 0.26 * r, col, true, -1.0, true)
		"eagle":
			poly.call([0.0, 0.8, -0.22, 0.1, -1.05, -0.35, -0.3, -0.3, 0.0, -0.75, 0.3, -0.3, 1.05, -0.35, 0.22, 0.1])
		"boat":
			poly.call([-1.0, 0.15, 1.0, 0.15, 0.6, 0.75, -0.6, 0.75])
			line.call([-0.7, -0.7, 0.35, 0.5])
			line.call([0.7, -0.7, -0.35, 0.5])
		"mission":
			poly.call([0.0, -1.0, 1.0, 0.0, 0.0, 1.0, -1.0, 0.0])
		"enemy":
			line.call([-0.7, -0.7, 0.7, 0.7])
			line.call([0.7, -0.7, -0.7, 0.7])
		"friend":
			on.draw_circle(c + Vector2(0, -0.45) * r, 0.4 * r, col, true, -1.0, true)
			poly.call([-0.75, 0.9, -0.5, 0.15, 0.5, 0.15, 0.75, 0.9])
		"mark":
			on.draw_arc(c, 0.8 * r, 0, TAU, 24, col, w, true)
			on.draw_circle(c, 0.32 * r, col, true, -1.0, true)
		_:
			on.draw_circle(c, 0.5 * r, col, true, -1.0, true)


## The colour a mark is drawn in.
static func colour(m: Dictionary) -> Color:
	if MapMarks.rare(m):
		return UITheme.GOLD
	match str(m.kind):
		"mission": return UITheme.ACCENT
		"told": return UITheme.RED
		"friend", "their_mark": return UITheme.INFO
	match str(m.side):
		"militia": return Color("e8877c")
		"peshmerga": return Color("9fd08c")
		"contested": return Color("e6cc7a")
	return UITheme.TEXT


## A small control showing one sign, for lists and cards.
static func icon(sign: String, side: float, col := UITheme.TEXT, on_disc := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(side, side)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		if on_disc:
			badge(c, sign, c.size * 0.5, side * 0.44, col)
		else:
			shape(c, sign, c.size * 0.5, side * 0.38, col))
	return c
