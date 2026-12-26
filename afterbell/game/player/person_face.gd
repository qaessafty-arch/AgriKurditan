class_name PersonFace
extends Node
## Life in a person's face: they blink, their eyes move, and their mouth moves
## while they talk. It drives the three shapes the heads carry
## (tools/assets/build_heads.py: blink, talk, look). Only for looks: nothing here
## is sent to other players. Off on the low preset. The head that can move is a
## mesh of its own, so it is there only while the camera is within NEAR; everybody
## else stays the two draws they are.

const NEAR := 6.0              ## metres from the camera; further off nobody can see it
const LEAVE := 7.5             ## and it goes again beyond this
const BLINK := 0.15            ## seconds from open to open
const NAME := "Face"

var talking := false
var closed := false            ## the eyes stay shut (someone who has fallen)
var near := false
var _model: CharacterModel
var _who := ""
var _mesh: MeshInstance3D      ## the moving head; null while far
var _check := randf() * 0.3
var _next := randf_range(0.5, 4.0)     ## until the next blink
var _lid := 1.0                ## 0..1 through a blink
var _gaze := 0.0
var _want := 0.0
var _hold := randf() * 2.0
var _t := randf() * 10.0
var _mouth := 0.0


## Gives the person `m` a face; null on the low preset or in the separate parts
## some tools ask for.
static func give(m: CharacterModel) -> PersonFace:
	if not Settings.quality_at_least("medium") or m.skeleton.get_node_or_null("Merged") == null:
		return null
	var f := PersonFace.new()
	f.name = NAME
	f._model = m
	f._who = m.head if m.head != "" else FieldClothes.head_of(m.outfit, int(m.outfit_variant))
	m.skeleton.add_child(f)
	return f


## The face of whoever `sk` belongs to, or null.
static func of(sk: Skeleton3D) -> PersonFace:
	return sk.get_node_or_null(NAME) as PersonFace if sk else null


func shut(on: bool) -> void:
	closed = on
	if closed:
		talking = false
	_put(1.0 if closed else 0.0, 0.0, 0.0)


## Brings the moving head, or takes it away.
func come(on: bool) -> void:
	if near == on:
		return
	near = on
	_mesh = _model.own_head(_who, on)
	_put(1.0 if closed else 0.0, 0.0, 0.0)


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.3
		var cam := get_viewport().get_camera_3d()
		var d := cam.global_position.distance_to(_model.global_position + Vector3.UP * 1.6) if cam else INF
		come(_model.is_visible_in_tree() and d < (LEAVE if near else NEAR))
	if near and not closed:
		step(delta)


## One frame of a living face.
func step(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_lid = 0.0
		# now and then two together
		_next = 0.28 if randf() < 0.12 else randf_range(2.2, 6.0)
	_lid = minf(1.0, _lid + delta / BLINK)
	_hold -= delta
	if _hold <= 0.0:
		# mostly ahead, with glances aside
		_want = 0.0 if absf(_want) > 0.1 and randf() < 0.7 else randf_range(-0.8, 0.8)
		_hold = randf_range(0.5, 2.6)
	_gaze = move_toward(_gaze, _want, delta * 12.0)
	var open := 0.0
	if talking:
		# syllables, with a pause for breath
		open = absf(sin(_t * 9.0)) * (0.55 + 0.45 * sin(_t * 3.7)) * smoothstep(-0.5, 0.1, sin(_t * 1.15))
	_mouth = move_toward(_mouth, clampf(open, 0.0, 1.0), delta * 9.0)
	_put(sin(_lid * PI), _mouth, _gaze)


func _put(blink: float, talk: float, look: float) -> void:
	if _mesh == null:
		return
	_mesh.set_blend_shape_value(0, blink)
	_mesh.set_blend_shape_value(1, talk)
	_mesh.set_blend_shape_value(2, look)
