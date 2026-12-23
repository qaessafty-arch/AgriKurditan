class_name RojanRecover
extends Node
## Catching your breath: once nobody has hurt the player for a while, their
## health comes slowly back. Rojan has no potions, so without it one wound
## would last until the player falls. Alone only: in co-op the host keeps
## everyone's health (HealthLedger) and nothing here touches it.

const AFTER := 9.0            ## seconds since the last hurt
const RATE := 7.0             ## health a second

var player: Player
var after := AFTER          ## this player's own (the nurse's kit shortens it)
var rate := RATE
var calm := 0.0
var _was := 0.0


func setup(p: Player) -> RojanRecover:
	player = p
	name = "Recover"
	_was = p.stats.health
	return self


## Health after `delta` more seconds, `calm` seconds after the last hurt.
static func step(health: float, most: float, p_calm: float, delta: float, wait := AFTER, a_second := RATE) -> float:
	return minf(most, health + a_second * delta) if p_calm >= wait and health > 0.0 else health


func _physics_process(delta: float) -> void:
	var s := player.stats
	calm = 0.0 if s.health < _was - 0.01 else calm + delta
	if s.health < s.max_health and not s.is_down():
		s.health = step(s.health, s.max_health, calm, delta, after, rate)
		s.changed.emit()
	_was = s.health
