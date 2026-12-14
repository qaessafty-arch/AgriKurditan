class_name PlayerStats
extends Node
## Health, stamina (physical actions) and energy (supernatural powers).
## Stamina regenerates quickly after a short pause; energy slowly; both are
## authoritative locally in single-player. In multiplayer the server owns
## the same numbers (see docs/MULTIPLAYER.md).

signal changed

const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0
const MAX_ENERGY := 100.0
const STAMINA_REGEN := 28.0
const STAMINA_DELAY := 0.6
const STAMINA_RECOVER_AT := 30.0
const ENERGY_REGEN := 9.0
const ENERGY_DELAY := 1.0

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var energy := MAX_ENERGY
var exhausted := false
var _stamina_wait := 0.0
var _energy_wait := 0.0


func _physics_process(delta: float) -> void:
	var before := [health, stamina, energy]
	if _stamina_wait > 0.0:
		_stamina_wait -= delta
	else:
		stamina = minf(MAX_STAMINA, stamina + STAMINA_REGEN * delta)
		if exhausted and stamina >= STAMINA_RECOVER_AT:
			exhausted = false
	if _energy_wait > 0.0:
		_energy_wait -= delta
	else:
		energy = minf(MAX_ENERGY, energy + ENERGY_REGEN * delta)
	if before != [health, stamina, energy]:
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


func can_spend_energy(amount: float) -> bool:
	return energy >= amount


func spend_energy(amount: float) -> bool:
	if energy < amount:
		return false
	energy -= amount
	_energy_wait = ENERGY_DELAY
	_emit()
	return true


## Non-lethal damage (falls) never takes the last point of health; combat
## damage can reach 0, which downs the player.
func damage(amount: float, lethal := false) -> void:
	health = clampf(health - amount, 0.0 if lethal else minf(1.0, health), MAX_HEALTH)
	_emit()


func is_down() -> bool:
	return health <= 0.0


func heal_full() -> void:
	health = MAX_HEALTH
	stamina = MAX_STAMINA
	energy = MAX_ENERGY
	exhausted = false
	_emit()


func _emit() -> void:
	changed.emit()
	Events.player_vitals_changed.emit(health / MAX_HEALTH, stamina / MAX_STAMINA, energy / MAX_ENERGY)
