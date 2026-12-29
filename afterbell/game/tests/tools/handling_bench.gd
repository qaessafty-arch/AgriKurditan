extends Node3D
## How each vehicle behaves in the hand, in numbers, all at once on one wide plate:
##   godot --headless --fixed-fps 60 --path game res://tests/tools/handling_bench.tscn [-- --print=slalom]
## jerk: the wheel thrown over at 80 km/h for 1.5 s, then let go.
## slalom: left and right at 70 km/h. slide: handbrake and full lock at 50,
## then only gas. rough: straight on at 80, hands off. tap: a quick touch.
## most: the widest angle between where it points and where it goes, degrees;
## calm: seconds until it goes where it points again (- never); lean, degrees.

const KINDS := ["offroader", "pickup", "wagon", "truck"]
const GROUNDS := [&"road", &"", &"mud", &"snow"]
const TESTS := {"jerk": 80.0, "slalom": 70.0, "slide": 50.0, "rough": 80.0, "tap": 80.0}
var runs: Array[Dictionary] = []


func _ready() -> void:
	var box := BoxShape3D.new()
	box.size = Vector3(900, 2, 900)
	var n := 0
	for t: String in TESTS:
		for k: String in KINDS:
			for g: StringName in GROUNDS:
				var c := Car.make(k) as Offroader
				c.bench_ground = g
				add_child(c)
				var plate := StaticBody3D.new()
				var cs := CollisionShape3D.new()
				cs.shape = box
				plate.add_child(cs)
				add_child(plate)
				plate.global_position = Vector3((n % 12) * 1000.0, -1.0, (n / 12) * 1000.0)
				c.global_position = plate.global_position + Vector3(0, 1.05 + c.ride, 200)
				c.driver = Player.new()
				c._starting = 0.0
				var v: float = minf(TESTS[t], float(c.def().max_speed) * 3.6 * 0.9) / 3.6
				runs.append({"test": t, "kind": k, "on": g, "car": c, "v": v, "most": 0.0, "lean": 0.0, "last": 0.0, "from": c.global_position, "turn": 0.0})
				n += 1
	for i in 60:
		await get_tree().physics_frame
	for r in runs:
		var c: Offroader = r.car
		c.drive.running = true
		c.drive.gear = 3
		c.linear_velocity = Vector3(0, 0, -r.v)
		r.from = c.global_position
	for i in 60 * 9:
		for r in runs:
			_hand(r, i / 60.0)
		await get_tree().physics_frame
		for r in runs:
			_watch(r, i / 60.0)
	for r in runs:
		var c: Offroader = r.car
		var calm := "%.1f" % maxf(0.0, r.last - _free(r.test)) if r.last < 8.5 else "-"
		print("HAND %-7s %-10s %-5s most %5.1f  calm %4s s  lean %4.1f  turned %4.0f  aside %5.1f m  end %3.0f km/h" % [r.test, r.kind, r.on if r.on != &"" else &"firm", r.most, calm, r.lean, rad_to_deg(r.turn), absf(c.global_position.x - r.from.x), c.linear_velocity.length() * 3.6])
		c.driver.free()
	get_tree().quit()


static func _free(t: String) -> float:
	return {"jerk": 1.5, "slalom": 6.0, "slide": 0.8, "rough": 0.0, "tap": 0.15}[t]


func _hand(r: Dictionary, t: float) -> void:
	var c: Offroader = r.car
	var gas: float = clampf((r.v - c.linear_velocity.length()) * 0.5, 0.0, 1.0)
	var steer := 0.0
	var hb := false
	match r.test:
		"jerk": steer = 1.0 if t < 1.5 else 0.0
		"tap": steer = 1.0 if t < 0.15 else 0.0
		"slalom": steer = signf(sin(t * TAU / 2.4)) if t < 6.0 else 0.0
		"slide":
			steer = 1.0 if t < 0.8 else 0.0
			hb = t < 0.8
	c.drive_input(gas, steer, hb)


func _watch(r: Dictionary, t: float) -> void:
	var c: Offroader = r.car
	var v := c.linear_velocity
	r.turn += c.angular_velocity.y / 60.0
	r.lean = maxf(r.lean, rad_to_deg(asin(clampf(absf(c.global_basis.x.y), 0.0, 1.0))))
	if Vector2(v.x, v.z).length() < 2.0:
		return
	var off := absf(rad_to_deg((-c.global_basis.z).signed_angle_to(v, Vector3.UP)))
	r.most = maxf(r.most, off)
	if off > 6.0 or absf(c.angular_velocity.y) > 0.12:
		r.last = t
