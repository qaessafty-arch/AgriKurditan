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

var max_health := MAX_HEALTH
var max_stamina := MAX_STAMINA
var max_energy := MAX_ENERGY
var stamina_regen := STAMINA_REGEN
var energy_regen := ENERGY_REGEN
var health := MAX_HEALTH
var stamina := MAX_STAMINA
var energy := MAX_ENERGY
var exhausted := false
var _stamina_wait := 0.0
var _energy_wait := 0.0
## Food buff (Satchel.BUFFS id) and seconds left; one at a time.
var buff := ""
var buff_left := 0.0


func _physics_process(delta: float) -> void:
	var before := [health, stamina, energy]
	if buff != "":
		buff_left -= delta
		if buff_left <= 0.0:
			set_buff("", 0.0)
		elif health > 0.0:
			health = minf(max_health, health + buff_value("regen", 0.0) * delta)
	if Cheats.boundless:
		stamina = max_stamina
		energy = max_energy
		exhausted = false
		if before != [health, stamina, energy]:
			_emit()
		return
	if _stamina_wait > 0.0:
		_stamina_wait -= delta
	else:
		stamina = minf(max_stamina, stamina + stamina_regen * buff_value("stamina_regen") * delta)
		if exhausted and stamina >= STAMINA_RECOVER_AT:
			exhausted = false
	if _energy_wait > 0.0:
		_energy_wait -= delta
	else:
		energy = minf(max_energy, energy + energy_regen * delta)
	if before != [health, stamina, energy]:
		_emit()


func drain_stamina(amount: float) -> void:
	if Cheats.boundless:
		return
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
	return Cheats.boundless or energy >= amount


func spend_energy(amount: float) -> bool:
	if Cheats.boundless:
		return true
	if energy < amount:
		return false
	energy -= amount
	_energy_wait = ENERGY_DELAY
	_emit()
	return true


## Non-lethal damage (falls) never takes the last point of health; combat
## damage can reach 0, which downs the player.
func damage(amount: float, lethal := false) -> void:
	if Cheats.god and amount > 0.0:
		return
	if lethal:
		amount *= float(ArtStyle.rule("damage_in"))
	health = clampf(health - amount, 0.0 if lethal else minf(1.0, health), max_health)
	_emit()


func is_down() -> bool:
	return health <= 0.0


func heal_full() -> void:
	health = max_health
	stamina = max_stamina
	energy = max_energy
	exhausted = false
	_emit()


func _emit() -> void:
	changed.emit()
	Events.player_vitals_changed.emit(health / max_health, stamina / max_stamina, energy / max_energy)


## Applies skill-tree bonuses (Campaign) to the maxima and regeneration.
## Current values keep their fraction of the new maximum.
func apply_skills(bonus: Dictionary) -> void:
	var hf := health / max_health
	var ef := energy / max_energy
	max_health = MAX_HEALTH + float(bonus.get("max_health", 0.0))
	max_energy = MAX_ENERGY + float(bonus.get("max_energy", 0.0))
	stamina_regen = STAMINA_REGEN * (1.0 + float(bonus.get("stamina_regen", 0.0)))
	energy_regen = ENERGY_REGEN * (1.0 + float(bonus.get("energy_regen", 0.0)))
	health = hf * max_health
	energy = ef * max_energy
	_emit()


## Starts food buff `id` for `secs` (replacing any other); "" clears it.
func set_buff(id: String, secs: float) -> void:
	buff = id if Satchel.BUFFS.has(id) else ""
	buff_left = secs if buff != "" else 0.0
	Events.buff_changed.emit(buff, buff_left)


## A value of the active buff, or `default` when no buff sets it.
func buff_value(key: String, default := 1.0) -> float:
	if buff == "":
		return default
	return float((Satchel.BUFFS[buff] as Dictionary).get(key, default))


func heal(amount: float) -> void:
	if is_down():
		return
	health = minf(max_health, health + amount)
	_emit()


func add_energy(amount: float) -> void:
	energy = minf(max_energy, energy + amount)
	_emit()
