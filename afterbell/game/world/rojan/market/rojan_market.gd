class_name RojanMarket
extends Node
## Buying and selling on the Rojan map, at the stalls of the market town's
## hall. What is paid for, and what comes of it. Alone only: in co-op the
## land's goods are the host's, and there every gun is carried as before.

signal changed

const STALLS := 4

var rojan: Rojan
var purse := Purse.new()


func setup(p_rojan: Rojan) -> RojanMarket:
	rojan = p_rojan
	name = "Market"
	return self


func _ready() -> void:
	rojan.mission.finished.connect(func(id: String) -> void:
		earn(int({QuestsRojan.ROAD: Purse.EARNED.road, QuestsRojan.MEDICINE: Purse.EARNED.medicine, QuestsRojan.FORT: Purse.EARNED.fort}.get(id, 0)), "For what you did"))
	rojan.wildlife.handed_in.connect(func(_n: int) -> void: earn(rojan.wildlife.worth, "The lodge"))
	for i in STALLS:
		var it := Interactable.create("Buy and sell", 1.9)
		it.name = "Stall%d" % i
		add_child(it)
		var at := RojanTown.front(rojan.settlements, i)
		it.global_position = rojan.terrain.ground(at)
		it.interacted.connect(func(_p: Node) -> void: open())


static func open_now() -> bool:
	return not Net.active() and not SagaSave.on


func open() -> void:
	if rojan.is_down() or not open_now():
		return
	MarketPanel.open(self)


## Money earned: said on the screen, and kept.
func earn(n: int, why := "") -> void:
	if n <= 0:
		return
	purse.earn(n)
	rojan.hud.toast(("+%s" % Purse.words(n)) if why == "" else "%s: +%s" % [Lang.words(why), Purse.words(n)], 3.0)
	changed.emit()


func owns(gun: String) -> bool:
	return not open_now() or gun in purse.guns


## What one row of the page would cost; -1 when it cannot be had now.
func price(what: String, id := "") -> int:
	match what:
		"meal": return Purse.MEAL
		"grenades": return Purse.GRENADE * (RojanGrenades.CARRIED - rojan.grenades.left) if rojan.grenades.left < RojanGrenades.CARRIED else -1
		"gun": return -1 if id in purse.guns or not id in GunModels.ORDER else Purse.gun_price(id)
		"pack": return int(PackItems.PACKS[rojan.pack.pack.level + 1][2]) if _packs() and rojan.pack.pack.level + 1 < PackItems.PACKS.size() else -1
		"supply": return int(PackItems.ALL[id].price) if _packs() and PackItems.has(id) and rojan.pack.pack.fits(id) >= int(PackItems.ALL[id].lot) else -1
		"goods": return Purse.GOODS[id][1] * Purse.LOT if Purse.GOODS.has(id) and _land() and int(rojan.land.goods.get(id, 0)) + Purse.LOT <= HomesteadRules.MOST_GOODS else -1
		"stock": return Purse.STOCK[id] if Purse.STOCK.has(id) and _land() and _room() else -1
	return -1


func _packs() -> bool:
	return rojan.pack != null and rojan.pack.stores


func _land() -> bool:
	return rojan.land != null and rojan.land.claimed


func _room() -> bool:
	return int(rojan.land.stock.sheep) + int(rojan.land.stock.goat) < rojan.land.count("fold") * HomesteadRules.FLOCK


## Pays, and it is theirs. What to say; "" when nothing changed hands.
func buy(what: String, id := "") -> String:
	var cost := price(what, id)
	if cost < 0 or not open_now():
		return ""
	if not purse.pay(cost):
		return "You need %s" % Purse.words(cost)
	var said := ""
	match what:
		"meal":
			rojan.player.stats.health = rojan.player.stats.max_health
			said = "Rice, bread and tea. You feel whole again"
		"grenades":
			rojan.grenades.left = RojanGrenades.CARRIED
			rojan.grenades.changed.emit(rojan.grenades.left)
			said = "Grenades: as many as you can carry"
		"gun":
			purse.guns.append(id)
			rojan.player.firearm.take_out(id)
			said = "%s: yours" % Firearm.KINDS[id].name
		"pack":
			rojan.pack.pack.level += 1
			rojan.pack.changed.emit()
			said = "%s: yours" % PackItems.PACKS[rojan.pack.pack.level][0]
		"supply":
			rojan.pack.pack.add(id, int(PackItems.ALL[id].lot))
			rojan.pack.changed.emit()
			said = "%s: in the backpack" % PackItems.get_name_of(id)
		"goods":
			HomesteadRules.gain(rojan.land.goods, {id: Purse.LOT})
			said = "+%s" % HomesteadRules.words({id: Purse.LOT})
		"stock":
			rojan.land.stock[id] = int(rojan.land.stock[id]) + 1
			rojan.land.herd.refresh()
			said = "One more in your fold"
	_done()
	return said


## How many of a good or of game there are to sell.
func held(id: String) -> int:
	if Purse.GAME.has(id):
		return int(rojan.wildlife.carried.get(id, 0))
	return int(rojan.land.goods.get(id, 0)) if _land() else 0


## Sells up to a lot of a good, or all of one kind of game.
func sell(id: String) -> String:
	var n := held(id)
	if n <= 0 or not open_now():
		return ""
	var got := 0
	if Purse.GAME.has(id):
		got = n * int(Purse.GAME[id])
		rojan.wildlife.carried.erase(id)
	elif Purse.GOODS.has(id):
		n = mini(n, Purse.LOT)
		got = n * int(Purse.GOODS[id][0])
		HomesteadRules.pay(rojan.land.goods, {id: n})
	purse.earn(got)
	_done()
	return "+%s" % Purse.words(got)


func _done() -> void:
	Sfx.play_ui(&"pickup", -10.0)
	if rojan.saver:
		rojan.saver.save()
	changed.emit()
