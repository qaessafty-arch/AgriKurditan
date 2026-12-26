extends TestCase
## Money on the Rojan map (Purse), and the owner's code (OwnerCode).


func after_each() -> void:
	OwnerCode.forget()
	OwnerCode.path = OwnerCode.PATH
	OwnerCode._known = -1


func test_money_comes_and_goes() -> void:
	var p := Purse.new()
	assert_eq(p.dinars, Purse.START)
	assert_true(p.pay(20))
	assert_eq(p.dinars, Purse.START - 20)
	assert_false(p.pay(Purse.START), "not more than there is")
	assert_false(p.pay(-5), "nor less than nothing")
	assert_eq(p.dinars, Purse.START - 20)
	p.earn(Purse.MOST * 2)
	assert_eq(p.dinars, Purse.MOST)


func test_prices_make_sense() -> void:
	for id: String in Purse.GOODS:
		assert_true(HomesteadRules.GOODS.has(id), id)
		assert_true(Purse.GOODS[id][0] < Purse.GOODS[id][1], "%s: no money from buying and selling" % id)
	for id: String in HomesteadRules.GOODS:
		assert_true(Purse.GOODS.has(id), "%s has a price" % id)
	for id: String in RojanAnimal.SPECIES:
		if id in Purse.GAME:
			assert_true(int(Purse.GAME[id]) > 0, id)
	assert_eq(Purse.first_guns().size(), 2, "the rifle and the sidearm are there from the first day")
	for id: String in GunModels.ORDER:
		assert_true(Purse.gun_price(id) == 0 or Purse.gun_price(id) >= 120, "%s: %d" % [id, Purse.gun_price(id)])


func test_a_purse_from_a_file_is_checked() -> void:
	var p := Purse.new()
	p.earn(400)
	p.guns.append("shotgun")
	var back: Variant = Purse.parse(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(back.dinars, p.dinars)
	assert_eq(back.guns, Array(p.guns))
	assert_eq((Purse.parse({}).guns as Array).size(), GunModels.ORDER.size(), "a save from before keeps every gun")
	for bad: Variant in [null, 7, [], {"dinars": -1, "guns": []}, {"dinars": NAN, "guns": []}, {"dinars": INF, "guns": []},
			{"dinars": 1e12, "guns": []}, {"dinars": "9", "guns": []}, {"dinars": 5}, {"dinars": 5, "guns": ["tank"]},
			{"dinars": 5, "guns": [3]}, {"dinars": 5, "guns": "rifle"}, {"dinars": 5, "guns": range(99)}]:
		assert_true(Purse.parse(bad) == null, "refused: %s" % str(bad))


func test_the_owners_code() -> void:
	OwnerCode.path = "user://test_owner.cfg"
	OwnerCode.forget()
	assert_false(OwnerCode.on())
	for wrong: String in ["", "q", "qbrz", "q.brz1", "' or 1=1"]:
		assert_false(OwnerCode.enter(wrong), wrong)
	assert_false(OwnerCode.on())
	assert_true(OwnerCode.enter(" Q.brz "), "capitals and spaces of a phone's keyboard are no matter")
	OwnerCode._known = -1
	assert_true(OwnerCode.on(), "kept on the device")
	OwnerCode.forget()
	assert_false(OwnerCode.on())
