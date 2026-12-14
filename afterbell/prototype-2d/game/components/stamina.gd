class_name Stamina
extends RefCounted
## Stamina pool for sprinting. Pure logic (no nodes), so it is unit-tested
## directly. Running drains it; after a short delay it regenerates. Emptying
## it causes exhaustion: no running until it refills past `recover_at`.

signal changed(value: float, max_value: float, exhausted: bool)

var max_value := 100.0
var value := 100.0
var drain_per_second := 22.0
var regen_per_second := 16.0
var regen_delay := 0.6
var recover_at := 35.0
var exhausted := false
var _since_drain := 999.0


## Advances the pool. Returns true if the caller may run this frame.
func tick(delta: float, wants_to_run: bool) -> bool:
	var before := Vector2(value, float(exhausted))
	var running := wants_to_run and not exhausted and value > 0.0
	if running:
		value = maxf(0.0, value - drain_per_second * delta)
		_since_drain = 0.0
		if value <= 0.0:
			exhausted = true
	else:
		_since_drain += delta
		if _since_drain >= regen_delay:
			value = minf(max_value, value + regen_per_second * delta)
		if exhausted and value >= recover_at:
			exhausted = false
	if before != Vector2(value, float(exhausted)):
		changed.emit(value, max_value, exhausted)
	return running


func ratio() -> float:
	return value / max_value
