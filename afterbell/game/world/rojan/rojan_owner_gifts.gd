class_name RojanOwnerGifts
extends RefCounted
## What the owner's panel gives and takes (RojanOwner): money, guns, the
## land's goods and animals, grenades, trust, and the missions themselves.

const GOODS := 50
const MONEY := 1000


## id -> what the button says, for "give" or "take".
static func offers(rj: Rojan, what: String) -> Dictionary:
	var give := what == "give"
	var out := {}
	if rj.market:
		out["money"] = "%d dinars" % MONEY if give else "All the money"
		out["guns"] = "Every gun" if give else "All but the first two guns"
	out["grenades"] = "Grenades"
	if rj.pack and rj.pack.stores:
		out["largest_pack"] = "The largest backpack" if give else "All but the smallest backpack"
		for id: String in PackItems.ORDER:
			out["pack:" + id] = PackItems.get_name_of(id)
	if rj.land:
		if give and not rj.land.claimed:
			out["land"] = "Land of my own"
		for g: String in HomesteadRules.GOODS:
			out["goods:" + g] = ("%d x " % GOODS if give else "All the ") + str(HomesteadRules.GOODS[g][0])
		for s: String in HomesteadRules.STOCK:
			out["stock:" + s] = str(HomesteadRules.STOCK[s].name)
	if rj.hosts:
		out["friends"] = "Friends everywhere" if give else "Every friendship"
	if give and rj.mission and rj.mission.current() != "":
		out["mission"] = "The mission, done"
	return out


static func use(rj: Rojan, what: String, id: String) -> String:
	if not offers(rj, what).has(id):
		return ""
	var give := what == "give"
	match id:
		"money":
			rj.market.purse.earn(MONEY if give else -Purse.MOST)
			rj.market.changed.emit()
			return "You have %s" % Purse.words(rj.market.purse.dinars)
		"guns":
			rj.market.purse.guns.assign(GunModels.ORDER if give else Purse.first_guns())
			rj.player.firearm.carried = rj.market.purse.guns
			if not rj.player.firearm.has(rj.player.firearm.gun.id):
				rj.player.firearm.equip("rifle")
			return "Every gun is yours" if give else "The guns are gone"
		"grenades":
			rj.grenades.left = RojanGrenades.CARRIED if give else 0
			rj.grenades.changed.emit(rj.grenades.left)
			return "Grenades: %d" % rj.grenades.left
		"largest_pack":
			rj.pack.pack.level = PackItems.PACKS.size() - 1 if give else 0
			while rj.pack.pack.weight() > rj.pack.pack.room():     # what no longer fits lies at their feet
				rj.pack.pack.places.back().keep = false
				rj.pack.drop(rj.pack.pack.places.size() - 1, int(rj.pack.pack.places.back().n))
			rj.pack.changed.emit()
			return "%s: yours" % PackItems.PACKS[rj.pack.pack.level][0]
		"land":
			rj.land.act("claim")
			return "The land above Pasture Hamlet is yours"
		"friends":
			for h: String in RojanSettlements.HAMLET_IDS:
				if give:
					rj.hosts.standing[h] = RojanHosts.FRIEND
				else:
					rj.hosts.standing.erase(h)
			rj.hosts.changed.emit()
			return "Friends in every hamlet" if give else "Nobody knows you now"
		"mission":
			var now := rj.mission.current()
			var d := rj.mission.to_dict()
			d[now] = {"step": (QuestDB.quest(now).steps as Array).size(), "count": 0, "done": true}
			return "Done: %s" % QuestDB.quest(now).title if rj.mission.from_dict(d) else ""
	var kind := id.get_slice(":", 0)
	var which := id.get_slice(":", 1)
	if kind == "pack":
		if give:
			rj.pack.pack.add(which, int(PackItems.ALL[which].stack))
		else:
			rj.pack.pack.take(which, 100000)
		rj.pack.changed.emit()
		return "%s: %d" % [PackItems.get_name_of(which), rj.pack.pack.count(which)]
	if kind == "goods":
		rj.land.goods[which] = clampi(int(rj.land.goods.get(which, 0)) + GOODS, 0, HomesteadRules.MOST_GOODS) if give else 0
	else:
		rj.land.stock[which] = clampi(int(rj.land.stock[which]) + (1 if give else -1), 0, HomesteadRules.FLOCK * HomesteadRules.MOST)
		rj.land.herd.refresh()
	rj.land.changed.emit()
	return "%s: %d" % [str(HomesteadRules.GOODS[which][0]) if kind == "goods" else str(HomesteadRules.STOCK[which].name), int(rj.land.goods[which] if kind == "goods" else rj.land.stock[which])]
