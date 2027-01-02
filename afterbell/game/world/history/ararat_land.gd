class_name AraratLand
extends EraValley
## Between Great and Little Ararat, for the chapter "The Ararat Uprising"
## (docs/HISTORY.md).
##
## From what is written: a broad mountain under ice and beside it a smaller
## one, a nearly perfect cone; between them a saddle with a spring below it,
## Serdarbulak; at their feet ash and sand, over that a green belt where the
## herds are in summer, over that black lava broken into blocks. Streams are
## lost in the porous ground, so that water is scarce in sight of all that
## ice. In 1930 the border with Persia ran up the smaller mountain.
##
## Drawn in to be walked: from the plain to the saddle is most of a day in
## truth, and the village that was called the capital lies out of sight.
## x runs east, z runs south, down to the plain of Bayazid.

const LOW := Vector2(-180, 330)            ## where the way leaves the plain
const PASTURE := Vector2(-40, 60)          ## the tents
const POOL := Vector2(74, 8)               ## where the snow's water stands until August
const CAMP := Vector2(-246, -226)          ## the fighters' camp behind the first lava
const CAVE := Vector2(-292, -256)
const FLAG := Vector2(-200, -286)
const RIDGE := Vector2(232, 70)            ## the end of the second lava, over the way from the east
const MEADOW := Vector2(16, -140)          ## the upper grass
const SPRING := Vector2(124, -322)         ## Serdarbulak
const SADDLE := Vector2(60, -408)
const STONES := Vector2(300, -404)         ## where the other country begins
const STONE := Vector2(-392, 372)          ## the stone for the valley of Zilan
## Lava that has run down and set: a line, half its width, metres high.
const LAVA := [
	[[Vector2(-512, -400), Vector2(-420, -330), Vector2(-330, -300), Vector2(-300, -200), Vector2(-214, -150), Vector2(-168, -76), Vector2(-176, 0), Vector2(-150, 60)], 26.0, 9.0],
	[[Vector2(190, -512), Vector2(206, -380), Vector2(180, -270), Vector2(216, -160), Vector2(250, -60), Vector2(238, 40), Vector2(226, 110)], 22.0, 8.0],
	[[Vector2(-120, -512), Vector2(-70, -400), Vector2(-96, -300), Vector2(-60, -230)], 17.0, 6.0],
	[[Vector2(512, -250), Vector2(430, -190), Vector2(400, -90), Vector2(420, 10)], 24.0, 8.0]]
## [middle, how wide at its foot, how high, how it rises]
const PEAKS := [[Vector2(-1380, -1500), 2000.0, 1980.0, 1.95], [Vector2(1400, -1040), 1240.0, 1060.0, 1.4]]
const SNOW_LINE := 800.0
const GREEN_LINE := 380.0


func lay() -> void:
	seed_of = 1930
	sway = 9.0
	ribs = 2.0
	beyond = 50.0
	valley = PackedVector3Array([Vector3(-1400, 52, 470), Vector3(-700, 54, 446), Vector3(-300, 56, 436), Vector3(0, 57, 452), Vector3(300, 59, 440), Vector3(700, 62, 460), Vector3(1400, 66, 480)])
	# from the plain: ash, the green belt with its two steps, grass and lava, the saddle, and down to the Aras
	sides = [
		[Vector2(0, 0), Vector2(60, 2), Vector2(120, 11), Vector2(220, 40), Vector2(300, 62), Vector2(360, 72), Vector2(430, 80), Vector2(520, 112), Vector2(600, 134), Vector2(680, 156), Vector2(760, 196), Vector2(830, 224), Vector2(880, 229), Vector2(960, 214), Vector2(1200, 130), Vector2(1700, 10), Vector2(2600, -14)],
		[Vector2(0, 0), Vector2(200, -4), Vector2(900, -8), Vector2(2000, 20)]]
	gullies = [
		[PackedVector2Array([Vector2(110, -300), Vector2(96, -200), Vector2(120, -100), Vector2(150, 40), Vector2(120, 180), Vector2(150, 300), Vector2(140, 430)]), 5.0, 17.0],
		[PackedVector2Array([Vector2(-360, -60), Vector2(-330, 60), Vector2(-296, 180), Vector2(-310, 300), Vector2(-280, 420)]), 7.0, 20.0]]
	levels = [
		[PASTURE, 135.0, 36.0, 74.0, -0.07], [POOL, 139.0, 10.0, 30.0, -0.02], [CAMP, 219.0, 20.0, 46.0, -0.05], [MEADOW, 176.0, 28.0, 60.0, -0.06],
		[SPRING, 253.0, 11.0, 30.0, -0.04], [SADDLE, 285.0, 20.0, 54.0, 0.0], [STONES, 288.0, 12.0, 34.0, 0.0], [LOW, 72.0, 14.0, 36.0, -0.08], [STONE, 63.0, 10.0, 26.0, -0.03]]
	trodden = [[PASTURE, 12.0, 40.0], [POOL, 5.0, 14.0], [CAMP, 9.0, 24.0], [CAVE, 4.0, 10.0], [SPRING, 5.0, 14.0], [STONE, 2.0, 7.0]]
	clear = [[PASTURE, 48.0], [POOL, 14.0], [CAMP, 24.0], [CAVE, 9.0], [MEADOW, 34.0], [SPRING, 14.0], [SADDLE, 22.0], [STONES, 15.0], [LOW, 18.0], [STONE, 14.0]]
	ways_of = {
		"up": [[Vector2(-512, 440), Vector2(-400, 412), Vector2(-280, 384), Vector2(-184, 334), Vector2(-112, 270), Vector2(-152, 204), Vector2(-84, 138), Vector2(-46, 76)], 1.6, 5.0, 3],
		"pool": [[Vector2(-22, 50), Vector2(24, 30), Vector2(68, 14)], 1.1, 3.6, 2],
		"camp": [[Vector2(-58, 40), Vector2(-104, -10), Vector2(-122, -84), Vector2(-172, -150), Vector2(-206, -200), Vector2(-240, -218)], 1.2, 4.0, 2],
		"high": [[Vector2(-34, 34), Vector2(-4, -30), Vector2(26, -92), Vector2(16, -140), Vector2(52, -208), Vector2(66, -268), Vector2(112, -316), Vector2(96, -360), Vector2(62, -400)], 1.2, 4.0, 2],
		"east": [[Vector2(512, 330), Vector2(430, 268), Vector2(366, 196), Vector2(318, 120), Vector2(296, 30), Vector2(232, -14), Vector2(150, 6), Vector2(84, 14)], 1.4, 4.6, 3],
		"over": [[Vector2(66, -404), Vector2(140, -424), Vector2(210, -410), Vector2(300, -404), Vector2(400, -420), Vector2(512, -450)], 1.2, 4.0, 3]}
	ridges = [[200.0, 2600.0, 420.0, 3200.0, 900.0], [-2800.0, 1100.0, 460.0, 2400.0, 800.0], [3200.0, 900.0, 520.0, 2400.0, 900.0]]


## The two mountains, and the lava that has come down from them.
func own(x: float, z: float, y: float) -> float:
	var p := Vector2(x, z)
	for m: Array in PEAKS:
		var d := p.distance_to(m[0]) / float(m[1])
		if d < 1.0:
			var f := _fine.get_noise_2d(x * 0.16, z * 0.16)
			var up := pow(1.0 - d, float(m[3]))
			# a broad top, not a point
			up = up if up < 0.8 else 0.8 + 0.2 * (1.0 - exp(-(up - 0.8) * 4.0))
			var turn := (p - (m[0] as Vector2)).angle()
			# ribs and gorges run down from the top
			var rib := sin(turn * 9.0 + 2.2 * f) * 0.5 + sin(turn * 23.0 + 3.0 * f) * 0.3
			y += float(m[2]) * (up + 0.014 * rib * smoothstep(0.02, 0.3, up) * (1.0 - smoothstep(0.7, 0.95, up)))
	var on := lava(p)
	if on > 0.0:
		var block := _broken.get_noise_2d(x * 1.9, z * 1.9)
		y += on * (1.0 + 0.55 * block + 0.35 * signf(block) * smoothstep(0.1, 0.25, absf(block)))
	return y


## Metres that the lava stands over the grass there.
static func lava(p: Vector2) -> float:
	var most := 0.0
	for l: Array in LAVA:
		var line: Array = l[0]
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			if p.x < minf(a.x, b.x) - 32.0 or p.x > maxf(a.x, b.x) + 32.0 or p.y < minf(a.y, b.y) - 32.0 or p.y > maxf(a.y, b.y) + 32.0:
				continue
			var q := Geometry2D.get_closest_point_to_segment(p, a, b)
			# its edge goes in and out, and it stands steep there
			var wide := float(l[1]) * (0.82 + 0.18 * sin(q.x * 0.11 + q.y * 0.07))
			most = maxf(most, float(l[2]) * (1.0 - smoothstep(wide * 0.66, wide, p.distance_to(q))))
	return most


## Where beds of rock may show (EraLedges): over the camp, in the gorges and
## under the saddle, and not on the lava or where anybody has to walk.
func ledge_room(p: Vector2) -> float:
	var r := 1.0 - smoothstep(0.2, 1.0, lava(p))
	for q: Array in [[PASTURE, 44.0], [POOL, 16.0], [CAMP, 21.0], [MEADOW, 30.0], [SPRING, 12.0], [SADDLE, 20.0], [STONES, 13.0], [LOW, 16.0], [STONE, 12.0]]:
		r *= smoothstep(float(q[1]), float(q[1]) + 7.0, p.distance_to(q[0]))
	for w: int in _by_way.get(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), []):
		var wide := float(_ways[w][2])
		r *= smoothstep(wide - 1.0, wide + 2.5, along(_ways[w][0], p.x, p.y).x)
	return r


func from_water(x: float, z: float) -> float:
	return minf(super(x, z) + 40.0, Vector2(x, z).distance_to(POOL) - 7.0)


func paint(x: float, z: float) -> Color:
	var c := super(x, z)
	# the pool has a wet edge, the plain's ash is bare
	c.b = maxf(c.b, 0.6 * (1.0 - smoothstep(7.0, 12.0, Vector2(x, z).distance_to(POOL))))
	c.b = maxf(c.b, 0.95 * smoothstep(0.4, 2.2, lava(Vector2(x, z))))
	return c


func set_season(s: Dictionary) -> void:
	super(s)
	material.set_shader_parameter("lava", 1.0)
	material.set_shader_parameter("green_line", GREEN_LINE)
	material.set_shader_parameter("snow_line", float(s.get("snow_line", SNOW_LINE)))


## No stream runs here: a pool of snow water in the grass, and the spring under
## the saddle, which is lost again in the ground a little below.
func water(_with: Array = []) -> void:
	var from := PackedVector3Array()
	for p: Vector2 in [SPRING + Vector2(0, -1), SPRING + Vector2(-3, 7), SPRING + Vector2(-9, 15), SPRING + Vector2(-10, 26), SPRING + Vector2(-16, 38), SPRING + Vector2(-17, 52)]:
		from.append(Vector3(p.x, 0.0, p.y))
	_sheet("Spring", from, 0.8, 0.12, true, 4)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := height(POOL.x, POOL.y) + 0.06
	for i in 28:
		for k: Array in [[0.0, 0.0], [1.0, i + 1.0], [1.0, float(i)]]:
			var a := float(k[1]) * TAU / 28.0
			var r := float(k[0]) * (6.2 + 0.9 * sin(a * 3.0 + 0.6) + 0.5 * sin(a * 7.0))
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(0, 0, 1, 1))
			st.set_uv(Vector2(cos(a), sin(a)) * r)
			st.set_color(Color(1.0 - float(k[0]), 0.04, 0.2))
			st.add_vertex(Vector3(POOL.x + cos(a) * r * 1.25, y, POOL.y + sin(a) * r))
	var mi := MeshInstance3D.new()
	mi.name = "Pool"
	mi.mesh = st.commit()
	mi.material_override = EraWater.material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
