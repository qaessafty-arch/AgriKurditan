extends TestCase
## The panel for riding and driving (RideHud, F105).

const CAR := {"title": "Pickup", "mode": "Road", "speed": 46.0, "top": 129.6, "rev": 0.5, "gear": "3", "health": 0.8,
	"flat": [false, false, true, false], "chips": [["Engine", true], ["Lights", false], ["Handbrake", false]]}

var _r: RideHud


func before_each() -> void:
	Settings.reset_to_defaults(false)
	_r = RideHud.new()
	add_child(_r)


func after_each() -> void:
	_r.queue_free()
	Settings.reset_to_defaults(false)
	Lang.use("en")


func test_every_kind_of_ride_draws() -> void:
	var states := [CAR, {"speed": 20.0},
		{"mode": "Canter", "speed": 27.0, "top": 48.0, "health": 1.0, "stamina": 0.7, "chips": [["Walk", false], ["Canter", true]]},
		{"mode": "Gliding", "speed": 60.0, "health": 0.2, "stamina": 0.1, "tired": true, "altitude": 128.0, "heading": 350.0, "chips": [["Glide", true]]},
		{"mode": "Rowing", "speed": 6.0, "health": 1.0, "stamina": 1.0, "warn": "Aground"}]
	for code: String in ["en", "ckb", "kmr", "ar"]:
		Lang.use(code)
		for d: Dictionary in states:
			_r.set_state(d)
			await frames(2)
			assert_true(_r.visible)
	_r.set_state({})
	assert_false(_r.visible, "gone on foot")


func test_the_needles_run_after_the_speed() -> void:
	_r.set_state(CAR)
	assert_near(_r._speed, 46.0, 0.01, "getting in shows what is, at once")
	var on := CAR.duplicate()
	on.speed = 90.0
	_r.set_state(on)
	await frames(1)
	assert_true(_r._speed > 46.0 and _r._speed < 90.0, "on its way (%.1f)" % _r._speed)
	Settings.set_value("ui/reduced_motion", true, false)
	await frames(2)
	assert_near(_r._speed, 90.0, 0.01, "no sweep with less motion")


func test_the_compass_takes_the_short_way() -> void:
	_r.set_state({"altitude": 50.0, "heading": 350.0})
	_r.set_state({"altitude": 50.0, "heading": 10.0})
	await frames(1)
	assert_true(_r._heading >= 350.0 and _r._heading <= 370.0, "over north (%.0f)" % _r._heading)


func test_the_dial_has_room_for_the_top_speed() -> void:
	for kind: String in ["offroader", "pickup", "wagon", "truck"]:
		var top: float = float(Car.KINDS[kind].max_speed) * 3.6
		assert_true(RideHud.dial_end(top) >= top, kind)
		assert_eq(fmod(RideHud.dial_end(top), 20.0), 0.0, kind)


func test_the_panel_is_one_whole_shape_inside_its_size() -> void:
	var line := RideHud.outline()
	assert_true(Geometry2D.triangulate_polygon(line).size() > 0, "it can be filled")
	var room := Rect2(Vector2.ZERO, RideHud.SIZE).grow(0.5)
	for p in line:
		assert_true(room.has_point(p), str(p))


func test_a_car_tells_the_panel_all_it_shows() -> void:
	for id: String in RideHud.SIGNS.values():
		assert_true(Icons.has(id), id)


func test_the_place_s_name_stays_on_the_screen() -> void:
	assert_near(RojanMinimap.name_left(50.0, 80.0, 400.0, 1280.0), 10.0, 0.01, "under the middle where there is room")
	assert_near(600.0 + RojanMinimap.name_left(50.0, 160.0, 600.0, 720.0) + 160.0, 714.0, 0.01, "short of the edge")
	assert_near(4.0 + RojanMinimap.name_left(40.0, 160.0, 4.0, 720.0), 6.0, 0.01, "and at the left")
