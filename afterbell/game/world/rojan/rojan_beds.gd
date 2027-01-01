class_name RojanBeds
extends RefCounted
## The beds of rock in all the mountains (F117, F119): hard pale limestone with
## softer, darker marl between, folded a little. One table says where every bed
## begins, what colour it is and how well it stands; the ground's shader
## (as a picture) and the ledges built over the steep ground (RojanCragMesh) both
## read it, so a bed seen on a far face is the ledge underfoot when you get there.
##
## Numbers from (x, z) and the shared noise table only: the same on every machine.

## The Cliff Country: a circle, full within FULL and gone at GONE. The driest
## land, thin pasture and pale roads; the rock itself is everywhere (F119).
const AT := Vector2(2250.0, 420.0)
const FULL := 900.0
const GONE := 1050.0

const PERIOD := 128.0                   ## metres of rock before the beds come round again
const DIP := Vector2(0.16, -0.10)       ## how the beds lean, metres a metre
const BEND := 45.0                      ## and how far they are bent, over PATCH metres
const PATCH := 420.0
const PIXELS := 1024

static var _floors := PackedFloat32Array()     # where each bed begins, 0 .. PERIOD
static var _tone := PackedFloat32Array()       # 0 dark .. 1 pale
static var _soft := PackedFloat32Array()       # 0 stands proud .. 1 worn back
static var _noise := PackedByteArray()
static var _picture: ImageTexture


## Reads the tables once. Call it on the main thread before a worker needs them.
static func ready() -> void:
	if not _noise.is_empty():
		return
	var image := (load(RojanGrass.NOISE) as Texture2D).get_image()
	image.convert(Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1170
	var at := 0.0
	# as such mountains are built: a massive wall of limestone, a pack of thin
	# beds over it, then a slope of marl; never an even ladder
	while at < PERIOD - 1.0:
		var pale := rng.randf_range(0.62, 1.0)
		var stack: Array = [[rng.randf_range(7.0, 11.0), pale, rng.randf_range(0.0, 0.15)]]
		for i in rng.randi_range(2, 4):
			stack.append([rng.randf_range(0.9, 2.4), pale * rng.randf_range(0.6, 1.0), rng.randf_range(0.1, 0.6)])
		stack.append([rng.randf_range(3.0, 6.0), rng.randf_range(0.05, 0.35), 1.0])
		for bed: Array in stack:
			if at < PERIOD - 1.0:
				_floors.append(at)
				_tone.append(bed[1])
				_soft.append(bed[2])
			at += float(bed[0])
	_noise = image.get_data()


## How much p belongs to the Cliff Country, 0..1.
static func here(p: Vector2) -> float:
	return 1.0 - smoothstep(FULL, GONE, p.distance_to(AT))


## The shader's vnoise(), read from the same table.
static func noise(p: Vector2) -> float:
	var i := p.floor()
	var f := p - i
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	var x := posmod(int(i.x), 256)
	var y := posmod(int(i.y), 256)
	var x1 := (x + 1) % 256
	var y1 := (y + 1) % 256
	return lerpf(lerpf(_noise[y * 256 + x], _noise[y * 256 + x1], f.x),
		lerpf(_noise[y1 * 256 + x], _noise[y1 * 256 + x1], f.x), f.y) / 255.0


## What is added to a height to find its place among the beds.
static func fold(p: Vector2) -> float:
	return p.dot(DIP) + noise(p / PATCH) * BEND


## The number of the bed that holds place `f` (a height plus fold).
static func bed_at(f: float) -> int:
	var turn := floori(f / PERIOD)
	var rest := f - turn * PERIOD
	var i := _floors.bsearch(rest, false) - 1
	return turn * _floors.size() + maxi(i, 0)


static func floor_of(bed: int) -> float:
	var n := _floors.size()
	return floorf(float(bed) / n) * PERIOD + _floors[posmod(bed, n)]


static func tone(bed: int) -> float:
	return _tone[posmod(bed, _tone.size())]


static func soft(bed: int) -> float:
	return _soft[posmod(bed, _soft.size())]


## The beds as a picture for the shaders: red the tone, green how soft, blue
## the shadow at the joint under each bed. PERIOD metres from side to side.
static func picture() -> ImageTexture:
	ready()
	if _picture == null:
		var image := Image.create(PIXELS, 4, false, Image.FORMAT_RGB8)
		for x in PIXELS:
			var f := (x + 0.5) * PERIOD / PIXELS
			var bed := bed_at(f)
			var up := minf(f - floor_of(bed), floor_of(bed + 1) - f)
			var c := Color(tone(bed), soft(bed), 1.0 - smoothstep(0.05, 0.45, up))
			for y in 4:
				image.set_pixel(x, y, c)
		image.generate_mipmaps()
		_picture = ImageTexture.create_from_image(image)
	return _picture


## Hands a rock shader what it needs to draw these beds.
static func dress(m: ShaderMaterial) -> void:
	m.set_shader_parameter("beds_map", picture())
	m.set_shader_parameter("crag_at", Vector4(AT.x, AT.y, FULL, GONE))
	m.set_shader_parameter("beds_lie", Vector4(DIP.x, DIP.y, BEND, PERIOD))
