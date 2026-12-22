class_name HealthLedger
extends RefCounted
## The co-op host's own record of each friend's health (TD1), as a
## fraction of their maximum. Clients still resolve the hits they take
## (dodge, guard, ward, armour run on their machine, so combat feels the
## same), but the host's number is the one everyone else sees and the only
## judge of who is down:
## - a lower report is always taken (the client took damage);
## - a higher one only as far as regeneration and a heal budget allow (a
##   full heal at most, earned back over HEAL_REFILL_TIME), so health cannot
##   be topped up at will;
## - after being down, a return to health is taken only once DOWN_MIN has
##   passed (the wake-up at the shrine or base takes longer);
## - a hit the host sends must show as a drop within GRACE; whatever is not
##   paid by then is charged at the unavoidable share (what armour cannot
##   remove). A hit is forgiven when the host saw why it could miss: inside
##   the mercy window after the last hit, or inside a dodge roll's
##   invulnerable start (rolls counted no more often than a real roll
##   allows).
## Pure rules: Net feeds it reports, sent hits and rolls.

const REGEN := 0.025             # fraction a second: the best food buff (Hearty, 2.5 of 100)
const HEAL_BURST := 1.0          # potions, pickups, powers: a full heal at most at once
const HEAL_REFILL_TIME := 60.0   # seconds to earn that budget back
const DOWN_MIN := 1.5            # seconds down before a respawn's full health is taken
const GRACE := 1.5               # seconds for a sent hit to show as a drop
const MERCY := 0.5               # PlayerCombat.HURT_IFRAMES
const ROLL_IFRAMES := 0.45       # PlayerCombat.IFRAME_TIME with a bonus's margin
const ROLL_EVERY := 0.9          # a roll's stamina allows about one a second
const ARMOR_CAP := 0.6           # PlayerCombat: armour removes at most this share

var _s := {}   # peer -> state Dictionary


## A friend's maximum health the host assumes for a level: generous (gear
## and skills add health), so the unavoidable share is never overcharged.
static func max_health_for(level: int) -> float:
	return PlayerStats.MAX_HEALTH + 12.0 * float(clampi(level, 1, 99))


## A health report from `peer` (fraction). Returns the health the host
## takes, which may be lower than reported.
func report(peer: int, reported: float, now: float) -> float:
	var f := clampf(reported, 0.0, 1.0) if is_finite(reported) else -1.0
	if not _s.has(peer):
		_s[peer] = _fresh(maxf(f, 0.0) if f >= 0.0 else 1.0, now)
		return float(_s[peer].hp)
	var s: Dictionary = _s[peer]
	var dt := maxf(now - float(s.t), 0.0)   # budget and regen are capped below, so a long gap is fine
	s.t = now
	s.budget = minf(HEAL_BURST, float(s.budget) + HEAL_BURST * dt / HEAL_REFILL_TIME)
	if f < 0.0:
		f = float(s.hp)   # junk: keep what we have
	if float(s.hp) <= 0.0:
		if f > 0.0 and now - float(s.down_at) >= DOWN_MIN:
			_s[peer] = _fresh(f, now)   # back on their feet
		return float(_s[peer].hp)
	var hp := float(s.hp)
	if f > hp:
		var regen := REGEN * dt
		var gain := minf(f - hp, regen + float(s.budget))
		s.budget = float(s.budget) - maxf(0.0, gain - regen)
		hp += gain
	elif f < hp:
		_pay(s, hp - f)
		hp = f
		s.last_hit = now
	# hits not paid in time: the share no armour removes
	var keep: Array = []
	for o: Dictionary in s.owed:
		if float(o.due) <= now:
			hp -= float(o.left)
			s.last_hit = now
		else:
			keep.append(o)
	s.owed = keep
	hp = maxf(hp, 0.0)
	s.hp = hp
	if hp <= 0.0:
		s.down_at = now
		s.owed = []
	return hp


## The host sent `peer` a hit of `amount` health points.
func sent(peer: int, amount: float, level: int, now: float) -> void:
	if not _s.has(peer) or not is_finite(amount) or amount <= 0.0:
		return
	var s: Dictionary = _s[peer]
	if float(s.hp) <= 0.0:
		return
	if now - float(s.last_hit) < MERCY or now - float(s.last_roll) < ROLL_IFRAMES:
		return   # a hit the client could rightly ignore
	var share := amount * (1.0 - ARMOR_CAP) / max_health_for(level)
	(s.owed as Array).append({"due": now + GRACE, "left": share})


## `peer` started a dodge roll (its action reached the host).
func rolled(peer: int, now: float) -> void:
	if not _s.has(peer):
		return
	var s: Dictionary = _s[peer]
	if now - float(s.roll_counted) >= ROLL_EVERY:
		s.roll_counted = now
		s.last_roll = now


## The host's health for `peer` (fraction), 1.0 for one it has not seen.
func health(peer: int) -> float:
	return float((_s.get(peer, {}) as Dictionary).get("hp", 1.0))


func forget(peer: int) -> void:
	_s.erase(peer)


func _fresh(hp: float, now: float) -> Dictionary:
	return {"hp": hp, "t": now, "budget": HEAL_BURST, "down_at": -100.0, "owed": [],
		"last_hit": -100.0, "last_roll": -100.0, "roll_counted": -100.0}


## A reported drop pays the oldest unpaid hits first.
func _pay(s: Dictionary, drop: float) -> void:
	var keep: Array = []
	for o: Dictionary in s.owed:
		if drop > 0.0:
			var take := minf(drop, float(o.left))
			o.left = float(o.left) - take
			drop -= take
		if float(o.left) > 0.000001:
			keep.append(o)
	s.owed = keep
