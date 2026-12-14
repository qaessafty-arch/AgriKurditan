extends Node
## In-game time.
##
## One real second advances the clock by `minutes_per_second` game minutes
## (default 1: a 24-hour day lasts 24 real minutes, school runs 8:00-15:00).
## The clock runs only while a world is active and the game is not paused.

signal minute_changed(total_minutes: int)
signal hour_changed(hour: int)
signal day_changed(day: int)

const MINUTES_PER_DAY := 24 * 60
const DAY_KEYS := ["DAY_MON", "DAY_TUE", "DAY_WED", "DAY_THU", "DAY_FRI", "DAY_SAT", "DAY_SUN"]
const START_MINUTES := 7 * 60  # day 0 starts at 07:00

var running := false
var minutes_per_second := 1.0
## Total game minutes elapsed since day 0, 00:00.
var total_minutes: float = START_MINUTES


func _process(delta: float) -> void:
	if running:
		advance(delta * minutes_per_second)


## Advances time and emits change signals. Safe for large steps (e.g. sleeping).
func advance(minutes: float) -> void:
	if minutes <= 0.0:
		return
	var before := int(total_minutes)
	total_minutes += minutes
	var after := int(total_minutes)
	if after == before:
		return
	minute_changed.emit(after)
	if after / 60 != before / 60:
		hour_changed.emit(hour())
	if after / MINUTES_PER_DAY != before / MINUTES_PER_DAY:
		day_changed.emit(day())


func reset(minutes: float = START_MINUTES) -> void:
	total_minutes = minutes


func day() -> int:
	return int(total_minutes) / MINUTES_PER_DAY


func hour() -> int:
	return (int(total_minutes) % MINUTES_PER_DAY) / 60


func minute() -> int:
	return int(total_minutes) % 60


## Minutes since midnight of the current day.
func minute_of_day() -> int:
	return int(total_minutes) % MINUTES_PER_DAY


func weekday_key() -> String:
	return DAY_KEYS[day() % 7]


func time_string() -> String:
	return "%02d:%02d" % [hour(), minute()]
