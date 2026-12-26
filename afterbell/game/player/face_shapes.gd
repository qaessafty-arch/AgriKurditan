class_name FaceShapes
extends Resource
## One head as numbers (tools/assets/build_faces.py, packed by
## tools/bake_faces.gd): its points, the ways each part of it can be moved, and
## the eyes and hair that hang on those points. FaceKit makes people of it.

@export var base: PackedVector3Array        ## the points, in MakeHuman's decimetres
@export var weights: PackedVector2Array     ## of the Head and neck_01 bones; the rest is spine_03
@export var v_point: PackedInt32Array       ## the point under each drawn vertex
@export var v_uv: PackedVector2Array
@export var index: PackedInt32Array
@export var covered := 0                    ## indices drawn under headwear; the crown comes after them
@export var lip: PackedInt32Array           ## the mouth's edge in pairs, closed in the dark behind it
@export var names: PackedStringArray
@export var at: Array[PackedInt32Array]     ## shape -> the points it moves
@export var by: Array[PackedVector3Array]   ## and how far
## "eyes" and each hair: ref, w (three points a vertex and their shares), off,
## uv, ix, and size: three [point, point, distance], one for each axis
@export var worn := {}
## Short hair -> how deep it is grown at each drawn vertex, in decimetres
@export var grown := {}

var _find := {}


func shape(name: String) -> int:
	if _find.is_empty():
		for i in names.size():
			_find[names[i]] = i
	return _find.get(name, -1)


## Adds `amount` of a shape to points `p`.
func add(p: PackedVector3Array, name: String, amount: float) -> PackedVector3Array:
	var i := shape(name)
	if i < 0 or is_zero_approx(amount):
		return p
	var idx := at[i]
	var d := by[i]
	for k in idx.size():
		p[idx[k]] += d[k] * amount
	return p


## Where the vertices of `what` ("eyes", a hair) are on points `p`.
func hang(p: PackedVector3Array, what: String) -> PackedVector3Array:
	var e: Dictionary = worn[what]
	var ref: PackedInt32Array = e.ref
	var w: PackedFloat32Array = e.w
	var off: PackedVector3Array = e.off
	var size := Vector3.ZERO
	for k in 3:
		var s: Array = e.size[k]
		size[k] = absf(p[int(s[0])][k] - p[int(s[1])][k]) / float(s[2])
	var out := PackedVector3Array()
	out.resize(off.size())
	for i in off.size():
		var j := i * 3
		out[i] = p[ref[j]] * w[j] + p[ref[j + 1]] * w[j + 1] + p[ref[j + 2]] * w[j + 2] + off[i] * size
	return out
