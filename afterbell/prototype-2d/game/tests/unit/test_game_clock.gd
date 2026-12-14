extends TestCase

var hours: Array = []
var days: Array = []


func before_each() -> void:
	GameClock.running = false
	GameClock.reset()
	GameClock.hour_changed.connect(_on_hour)
	GameClock.day_changed.connect(_on_day)


func after_each() -> void:
	GameClock.hour_changed.disconnect(_on_hour)
	GameClock.day_changed.disconnect(_on_day)
	GameClock.reset()


func _on_hour(h: int) -> void:
	hours.append(h)


func _on_day(d: int) -> void:
	days.append(d)


func test_starts_monday_morning() -> void:
	assert_eq(GameClock.time_string(), "07:00")
	assert_eq(GameClock.weekday_key(), "DAY_MON")


func test_advance_emits_hours_and_days() -> void:
	GameClock.advance(59.0)
	assert_eq(hours.size(), 0)
	GameClock.advance(1.0)
	assert_eq(hours, [8])
	GameClock.advance(17 * 60.0)  # to 01:00 next day
	assert_eq(days, [1])
	assert_eq(GameClock.weekday_key(), "DAY_TUE")
	assert_eq(GameClock.time_string(), "01:00")


func test_fractional_minutes_accumulate() -> void:
	for i in 120:
		GameClock.advance(0.5)
	assert_eq(GameClock.time_string(), "08:00")


func test_week_wraps() -> void:
	GameClock.advance(7 * 24 * 60.0)
	assert_eq(GameClock.weekday_key(), "DAY_MON")
