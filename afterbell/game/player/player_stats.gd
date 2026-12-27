class_name PlayerStats
extends Node
## Health and stamina. Stamina regenerates quickly after a short pause. Both are
## authoritative locally in single-player. In multiplayer the server owns
## the same numbers (see docs/MULTIPLAYER.md).

signal changed

## The owner's "No damage" (RojanOwner), until the game closes.
static var unhurt := false

const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const STAMINA_REGEN := 28.0
const STAMINA_DELAY := 0.6
const STAMINA_RECOVER_AT := 30.0

var max_health := MAX_HEALTH
var max_stamina := MAX_STAMINA
var health := MAX_HEALTH
var stamina := MAX_STAMINA
var exhausted := false
var _stamina_wait := 0.0


func _physics_process(delta: float) -> void:
	var before := stamina
	if _stamina_wait > 0.0:
		_stamina_wait -= delta
	else:
		stamina = minf(max_stamina, stamina + STAMINA_REGEN * delta)
		if exhausted and stamina >= STAMINA_RECOVER_AT:
			exhausted = false
	if before != stamina:
		_emit()


func drain_stamina(amount: float) -> void:
	stamina = maxf(0.0, stamina - amount)
	_stamina_wait = STAMINA_DELAY
	if stamina <= 0.0:
		exhausted = true
	_emit()


func spend_stamina(amount: float) -> bool:
	if stamina < amount or exhausted:
		return false
	drain_stamina(amount)
	return true


## Non-lethal damage (falls) never takes the last point of health; combat
## damage can reach 0, which downs the player.
func damage(amount: float, lethal := false) -> void:
	if unhurt and amount > 0.0:
		return
	health = clampf(health - amount, 0.0 if lethal else minf(1.0, health), max_health)
	_emit()


func is_down() -> bool:
	return health <= 0.0


func heal_full() -> void:
	health = max_health
	stamina = max_stamina
	exhausted = false
	_emit()


func _emit() -> void:
	changed.emit()
	Events.player_vitals_changed.emit(health / max_health, stamina / max_stamina)


func heal(amount: float) -> void:
	if is_down():
		return
	health = minf(max_health, health + amount)
	_emit()
