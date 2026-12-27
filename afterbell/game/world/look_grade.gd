class_name LookGrade
extends Resource
## One colour grade: what a place, an hour or a weather does to the finished
## picture. The world's own light is RojanLight's; a grade only leans on it,
## so neutral (every value as below) changes nothing. The presets are the
## files in world/grades/, to be edited in the inspector (docs/GRADING.md).
##
## Works on both renderers: exposure, contrast and saturation are the
## Environment's own adjustments, and the tints are a one-dimensional
## colour-correction curve, one texture read in the pass that is drawn anyway.

const STEPS := 9        ## points on the curve

## Pushed into the darks, fading out toward the lights. Small: 0.02 shows.
@export var darks := Vector3.ZERO
## The lights are multiplied by this.
@export var lights := Vector3.ONE
## Above 1 lifts the middle tones.
@export_range(0.7, 1.4) var gamma := 1.0
@export_range(0.5, 1.5) var saturation := 1.0
@export_range(0.7, 1.3) var contrast := 1.0
@export_range(0.5, 1.6) var exposure := 1.0


## From this grade toward another, t 0..1.
func toward(o: LookGrade, t: float) -> LookGrade:
	var g := LookGrade.new()
	g.darks = darks.lerp(o.darks, t)
	g.lights = lights.lerp(o.lights, t)
	g.gamma = lerpf(gamma, o.gamma, t)
	g.saturation = lerpf(saturation, o.saturation, t)
	g.contrast = lerpf(contrast, o.contrast, t)
	g.exposure = lerpf(exposure, o.exposure, t)
	return g


## This grade with `o` laid over it at strength t.
func under(o: LookGrade, t: float) -> LookGrade:
	var g := LookGrade.new()
	g.darks = darks + o.darks * t
	g.lights = lights * Vector3.ONE.lerp(o.lights, t)
	g.gamma = gamma * lerpf(1.0, o.gamma, t)
	g.saturation = saturation * lerpf(1.0, o.saturation, t)
	g.contrast = contrast * lerpf(1.0, o.contrast, t)
	g.exposure = exposure * lerpf(1.0, o.exposure, t)
	return g


func same_as(o: LookGrade) -> bool:
	return darks.distance_to(o.darks) < 0.0005 and lights.distance_to(o.lights) < 0.001 and absf(gamma - o.gamma) < 0.001 \
			and absf(saturation - o.saturation) < 0.001 and absf(contrast - o.contrast) < 0.001 and absf(exposure - o.exposure) < 0.001


## What the curve makes of a value 0..1 in each channel. `brightness` is the
## player's own setting: it bends the middle and leaves black and white alone.
func curve(x: float, brightness := 1.0) -> Color:
	var y := pow(clampf(x, 0.0, 1.0), 1.0 / (gamma * brightness))
	var dark := pow(1.0 - y, 3.0)
	return Color(clampf(y * lights.x + darks.x * dark, 0.0, 1.0), clampf(y * lights.y + darks.y * dark, 0.0, 1.0),
			clampf(y * lights.z + darks.z * dark, 0.0, 1.0))


## Writes the curve into a colour-correction texture.
func write(tex: GradientTexture1D, brightness := 1.0) -> void:
	var at: PackedFloat32Array = []
	var cols: PackedColorArray = []
	for i in STEPS:
		# closer together in the darks, where the curve bends most
		var x := pow(i / float(STEPS - 1), 1.7)
		at.append(x)
		cols.append(curve(x, brightness))
	tex.gradient.offsets = at
	tex.gradient.colors = cols


static func texture() -> GradientTexture1D:
	var tex := GradientTexture1D.new()
	tex.width = 256
	tex.use_hdr = true          # half steps in 8 bits would band the night sky
	tex.gradient = Gradient.new()
	return tex
