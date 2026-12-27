extends Node3D
## Lays both hands on every gun and closes the fingers until they touch it;
## writes combat/gun_grips.gd (run again when a gun's mesh changes):
##   godot --headless --path game res://tests/tools/grip_fit.tscn
## Look at the result with grip_sheet.tscn.

## Where a hand goes, on the mesh: `at` a point inside the grip, `lean` how far
## its axis leans forward from upright, `trigger`; `fore` a point on the fore-end's middle line.
const WHERE := {
	"rifle": {"at": Vector3(-0.366, -0.002, 0), "lean": 42, "trigger": Vector3(-0.292, -0.013, 0), "fore": Vector3(0.05, 0.03, 0)},
	"automatic": {"at": Vector3(-0.066, -0.072, 0), "lean": 20, "trigger": Vector3(0.006, -0.056, 0), "fore": Vector3(0.24, -0.02, 0)},
	"carbine": {"at": Vector3(-0.122, -0.046, 0), "lean": 44, "trigger": Vector3(-0.018, -0.066, 0), "fore": Vector3(0.22, -0.02, 0)},
	"shotgun": {"at": Vector3(-0.124, -0.035, 0), "lean": 42, "trigger": Vector3(-0.044, -0.048, 0), "fore": Vector3(0.17, -0.02, 0)},
	"sidearm": {"at": Vector3(-0.008, 0.000, 0), "lean": 10, "trigger": Vector3(0.050, 0.022, 0)},
	"compact": {"at": Vector3(-0.064, -0.060, 0), "lean": 17, "trigger": Vector3(0.004, -0.036, 0), "drop": 0.022},
	"revolver": {"at": Vector3(-0.062, -0.055, 0), "lean": 25, "trigger": Vector3(0.014, -0.056, 0)},
}
const FINGERS: Array[String] = ["index", "middle", "ring", "pinky"]
const PALM := 0.019            ## from the wrist's plane to the skin of the palm, metres
const PAD := 0.0075            ## half a finger
const OTHER := 0.011           ## the first hand's fingers, under the second's

var sk: Skeleton3D
var body: StaticBody3D
var space: PhysicsDirectSpaceState3D
var part := CapsuleShape3D.new()
var extra := 0.0
var hand := Transform3D.IDENTITY      ## in the gun's space
var s := "r"


func _ready() -> void:
	var m := CharacterModel.new()
	m.outfit = "peshmerga"
	add_child(m)
	sk = m.skeleton
	var out := "class_name GunGrips\nextends RefCounted\n## Both hands on every gun, in the gun's own space: [where the wrist is, how the\n## hand lies, {finger: [spread, first, second, third joint] radians}]. Made by\n## tests/tools/grip_fit.tscn from the meshes themselves; not written by hand.\n\nconst HANDS := {\n"
	for id: String in GunModels.ORDER:
		if body:
			body.free()
		body = StaticBody3D.new()
		body.collision_layer = 1 << 20
		var cs := CollisionShape3D.new()
		cs.shape = GunModels.mesh(id).create_trimesh_shape()
		(cs.shape as ConcavePolygonShape3D).backface_collision = true
		body.add_child(cs)
		add_child(body)
		for i in 3:
			await get_tree().physics_frame
		space = get_world_3d().direct_space_state
		var w: Dictionary = WHERE[id]
		out += "\t\"%s\": {\n" % id
		for side: String in ["r", "l"]:
			s = side
			extra = 0.0
			var f := _trigger_hand(w) if side == "r" else (_fore_hand(w) if w.has("fore") else _second_hand(w))
			var q := hand.basis.get_rotation_quaternion()
			var o := hand.origin
			var said: Array[String] = []
			for k: String in f:
				said.append("\"%s\": [%s]" % [k, ", ".join((f[k] as Array).map(func(a: float) -> String: return "%.3f" % a))])
			out += "\t\t\"%s\": [Vector3(%.4f, %.4f, %.4f), Quaternion(%.5f, %.5f, %.5f, %.5f),\n\t\t\t{%s}],\n" % [side, o.x, o.y, o.z, q.x, q.y, q.z, q.w, ", ".join(said)]
		out += "\t},\n"
	var file := FileAccess.open("res://combat/gun_grips.gd", FileAccess.WRITE)
	file.store_string(out + "}\n")
	file.close()
	print("GRIP written")
	get_tree().quit()


## Where the line from `a` to `b` first meets the gun, or INF.
func _ray(a: Vector3, b: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 << 20)
	q.hit_back_faces = true
	var h := space.intersect_ray(q)
	return h.position if not h.is_empty() else Vector3.INF


func _hit(a: Vector3, b: Vector3) -> bool:
	return _ray(a, b) != Vector3.INF


## A finger as thick as `thick` from `a` to `b` touches the gun.
func _touches(a: Vector3, b: Vector3, thick: float) -> bool:
	part.radius = thick
	part.height = a.distance_to(b) + thick * 2.0
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = part
	q.collision_mask = 1 << 20
	q.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	return not space.intersect_shape(q, 1).is_empty()


## The gun's skin met going from `from` along `way`; half way when nothing is.
func _skin(from: Vector3, way: Vector3) -> Vector3:
	var h := _ray(from, from + way * 0.3)
	return h if h != Vector3.INF else from + way * 0.15


## Lays the palm (looking along `n`, fingers along `y`) on the gun by `at`.
func _lay(at: Vector3, n: Vector3, y: Vector3, along := 0.066, across := 0.0) -> void:
	var x := -n if s == "r" else n
	var b := Basis(x, y, x.cross(y)).orthonormalized()
	var p := _skin(at - n * 0.15, n) - n * extra
	hand = Transform3D(b, p - b * Vector3(-PALM if s == "r" else PALM, along, across))


## Tries every way of laying the hand (`lay` takes how far along the palm the
## gun lies and an angle in degrees) and keeps the one that touches most.
func _settle(lay: Callable, angles: Array, fingers: Array, knuckle := Vector3.INF, w_free := 1) -> Dictionary:
	var best := {}
	var least := INF
	var where := hand
	var how := []
	for angle: int in angles:
		for spot in 48:
			var along := 26 + (spot % 12) * 5
			var lower: int = (spot / 12) * 7 - 7
			if lower != 0 and w_free != 1:
				continue
			lay.call(along * 0.001, deg_to_rad(angle), lower * 0.001)
			var out := _close(fingers)
			var d := _loose(out)
			if knuckle != Vector3.INF:
				var far := _joints("index", [0.0, 0.0, 0.0, 0.0])[0].origin.distance_to(knuckle)
				d += maxf(0.0, far - 0.078) * 4.0 + maxf(0.0, 0.05 - far) * 3.0
			if d < least:
				least = d
				best = out
				where = hand
				how = [angle, along, lower]
	hand = where
	print("GRIP hand_%s at %s degrees, %s mm along, %s lower, loose by %.1f cm" % [s, how[0], how[1], how[2], least * 100.0])
	return best


## How far the fingers' pads and the palm are from the gun, summed; more for
## what is inside it.
func _loose(f: Dictionary) -> float:
	var d := 0.0
	for k: String in f:
		var j := _joints(k, f[k])
		for n in [0, 1, 2]:
			var mid := j[n].origin.lerp(j[n + 1].origin, 0.6)
			var h := _ray(mid, mid + _pad(j[n]).normalized() * 0.04)
			d += (h.distance_to(mid) - PAD if h != Vector3.INF else 0.04) * [0.5, 1.0, 1.2][n]
	var look := -hand.basis.x if s == "r" else hand.basis.x
	for k: String in f:        # the last joints should come round to the far side
		var j := _joints(k, f[k])
		d += (1.0 + _pad(j[2]).normalized().dot(look)) * 0.03 + (1.0 + _pad(j[1]).normalized().dot(look)) * 0.015
	for y in [0.02, 0.045, 0.07]:
		for z in [-0.02, 0.0, 0.02]:
			var at := hand * Vector3(0.0, y, z)
			var h := _ray(at - look * 0.004, at + look * 0.05)
			var gap := at.distance_to(h) - PALM - extra if h != Vector3.INF else 0.02
			d += clampf(gap, 0.0, 0.02) * 0.6 if gap >= -0.004 else 0.03
	return d


func _trigger_hand(w: Dictionary) -> Dictionary:
	var lean := deg_to_rad(w.lean)
	var up := Vector3(sin(lean), cos(lean), 0)
	var ahead := Vector3(cos(lean), -sin(lean), 0)
	var lay := func(along: float, yaw: float, lower: float) -> void:
		_lay(w.at, Vector3.FORWARD * cos(yaw) + ahead * sin(yaw), ahead * cos(yaw) + Vector3.BACK * sin(yaw), along, lower)
	var out := _settle(lay, range(-10, 41, 5), ["middle", "ring", "pinky"], w.trigger)
	out["index"] = _reach_for("index", w.trigger + Vector3(0.006, 0.0, 0.004), 18)
	var by := _skin(w.at + up * 0.034 + ahead * 0.012 + Vector3.FORWARD * 0.15, Vector3.BACK) + Vector3.FORWARD * PAD
	out["thumb"] = _thumb(by)
	return out


## Under the fore-end, the fingers up its right side.
func _fore_hand(w: Dictionary) -> Dictionary:
	var roll := Basis(Vector3.RIGHT, deg_to_rad(18.0))
	var lay := func(along: float, a: float, _lower: float) -> void:
		_lay(w.fore, roll * Vector3.UP, roll * (Vector3.RIGHT * cos(a) + Vector3.BACK * sin(a)), along)
	var out := _settle(lay, range(45, 71, 5), FINGERS, Vector3.INF, 0)
	out["thumb"] = _thumb(_skin(w.fore + Vector3(0.045, 0.0, -0.15), Vector3.BACK) + Vector3.FORWARD * PAD)
	return out


## Round the first hand, from the left.
func _second_hand(w: Dictionary) -> Dictionary:
	extra = OTHER
	var lean := deg_to_rad(w.lean)
	var up := Vector3(sin(lean), cos(lean), 0)
	var ahead := Vector3(cos(lean), -sin(lean), 0)
	var lay := func(along: float, yaw: float, lower: float) -> void:
		_lay(w.at - up * float(w.get("drop", 0.012)), Vector3.BACK * cos(yaw) + ahead * sin(yaw), ahead * cos(yaw) + Vector3.FORWARD * sin(yaw), along, lower)
	var out := _settle(lay, range(10, 51, 5), FINGERS)
	extra = 0.0
	out["thumb"] = _thumb(_skin(w.at + up * 0.05 + ahead * 0.045 + Vector3.FORWARD * 0.15, Vector3.BACK) + Vector3.FORWARD * PAD)
	return out


## The joints of `finger` in the gun's space when turned by `a` [spread, three joints].
func _joints(finger: String, a: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var t := hand
	for k in 4:
		var i := sk.find_bone("%s_0%d%s_%s" % [finger, k + 1, "_leaf" if k == 3 else "", s])
		if k == 0:
			t = hand * sk.get_bone_global_rest(sk.find_bone("hand_" + s)).affine_inverse() * sk.get_bone_global_rest(i)
			t.basis = t.basis.orthonormalized() * RifleHold.finger_turn(a[0], a[1])
		else:
			t = t * sk.get_bone_rest(i)
			if k < 3:
				t.basis = t.basis.orthonormalized() * RifleHold.finger_turn(0.0, a[k + 1])
		out.append(t)
	return out


## Which side of a phalanx is its pad, in its own space (it bends about +X).
func _pad(t: Transform3D) -> Vector3:
	return t.basis.z.normalized() * (PAD + extra)


## The first phalanx (0..2) that meets the gun, or 3.
func _met(j: Array[Transform3D]) -> int:
	for k in 3:
		if _touches(j[k].origin.lerp(j[k + 1].origin, 0.3 if k == 0 else 0.1), j[k].origin.lerp(j[k + 1].origin, 0.9), PAD + extra):
			return k
	return 3


## Closes `fingers` round the gun, joint by joint, until each part touches.
func _close(fingers: Array) -> Dictionary:
	var out := {}
	for f: String in fingers:
		var a := [0.0, 0.0, 0.0, 0.0]
		var stopped := 0           # joints up to here no longer move
		var most := [1.45, 1.75, 1.1]
		for step in 90:
			var b := a.duplicate()
			for k in range(stopped, 3):
				b[k + 1] = minf(b[k + 1] + [0.022, 0.026, 0.016][k], most[k])
			var m := _met(_joints(f, b))
			if m < 3:
				stopped = maxi(stopped, m + 1)
				if stopped >= 3:
					break
				continue
			a = b
		out[f] = a
	return out


## The finger bent so that its last pad lies on `to`, touching nothing else.
func _reach_for(f: String, to: Vector3, wide: int) -> Array:
	var best := []
	var least := INF
	for sp in range(-wide, wide + 1, 6):
		for a1 in range(-12, 80, 5):
			for a2 in range(0, 100, 6):
				var a := [deg_to_rad(sp), deg_to_rad(a1), deg_to_rad(a2), deg_to_rad(a2) * 0.55]
				var j := _joints(f, a)
				var tip := j[2].origin.lerp(j[3].origin, 0.6) + _pad(j[2])
				var d := tip.distance_to(to) + absf(a[0]) * 0.004
				if d < least and d < 0.03 + least * 0.5 or best.is_empty():
					if _met(j) < 2:
						d += 0.02
					if d < least:
						least = d
						best = a
	print("GRIP %s_%s %.1f cm from its place" % [f, s, least * 100.0])
	return best


## The thumb laid along the far side by `to`.
func _thumb(to: Vector3) -> Array:
	var best := [0.0, 0.0, 0.0, 0.0]
	var least := INF
	for sp in range(-70, 71, 10):
		for a1 in range(-50, 71, 10):
			for a2 in range(0, 61, 15):
				var a := [deg_to_rad(sp), deg_to_rad(a1), deg_to_rad(a2), deg_to_rad(a2) * 0.8]
				var j := _joints("thumb", a)
				var d := j[2].origin.lerp(j[3].origin, 0.5).distance_to(to) + absf(a[0]) * 0.006 + absf(a[1]) * 0.006
				if d < least:
					var through := 0
					for k in 3:
						through += int(_hit(j[k].origin, j[k + 1].origin))
					d += 0.02 * through
					if d < least:
						least = d
						best = a
	print("GRIP thumb_%s %.1f cm from its place" % [s, least * 100.0])
	return best
