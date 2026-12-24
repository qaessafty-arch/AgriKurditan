extends Node
## Many players against a real clan server in another process
## (tools/clan_smoke.sh). Part 1 founds clans, fills them, works and chats,
## then goes on changing things until the server is killed under it. Part 2
## signs the same players in to the server started again and finds every
## change that had been confirmed.

const EACH := 10
var players: Array[ClanClient] = []
var fails := 0
var times: Array[float] = []
var args := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	Engine.max_fps = 60
	await get_tree().process_frame
	await _sign_in(int(args.get("players", 60)))
	if args.get("part") == "2":
		await _after()
	else:
		await _work()
		await _until_killed()
	print("CLAN_SMOKE part=%s fails=%d" % [args.get("part", "1"), fails])
	get_tree().quit(0 if fails == 0 else 1)


func check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
	print("CLAN_%s %s" % ["OK" if ok else "FAIL", what])


func _sign_in(n: int) -> void:
	var done := []
	var bad: Array[String] = []
	for i in n:
		var c := ClanClient.new()
		c.name = "P%d" % i
		c.my_key = "user://smoke_keys/%d.key" % i
		add_child(c)
		players.append(c)
		_enter(c, i, done, bad)
	while done.size() < n:
		await get_tree().process_frame
	check(bad.is_empty(), "%d players signed in %s" % [n, bad.slice(0, 3)])


func _enter(c: ClanClient, i: int, done: Array, bad: Array[String]) -> void:
	var why := await c.enter("127.0.0.1", int(args.get("port", ClanServer.PORT)), "Player%d" % i)
	if why != "":
		bad.append(why)
	done.append(i)


func _ask(i: int, what: String, a := {}) -> Dictionary:
	var t := Time.get_ticks_usec()
	var r := await players[i].ask(what, a)
	times.append((Time.get_ticks_usec() - t) / 1000.0)
	return r


func _each(who: Array, what: Callable) -> int:
	var tally := {"done": 0, "good": 0}
	for i: int in who:
		_one(i, what, tally)
	while tally.done < who.size():
		await get_tree().process_frame
	return tally.good


func _one(i: int, what: Callable, tally: Dictionary) -> void:
	var r: Dictionary = await what.call(i)
	tally.done += 1
	if r.ok:
		tally.good += 1


func _work() -> void:
	var n := players.size()
	var heads := range(0, n, EACH)
	var rest := range(n).filter(func(i: int) -> bool: return i % EACH != 0)
	var founded := await _each(heads, func(i: int) -> Dictionary:
		return await _ask(i, "create", {"name": "Clan number %d" % i, "tag": "C%d" % i, "about": "0", "emblem": "sun", "primary": "1f5fc4", "secondary": "d9dde2", "open": true}))
	check(founded == heads.size(), "%d clans founded at once" % founded)
	var twin := await _each(rest.slice(0, 5), func(i: int) -> Dictionary:
		return await _ask(i, "create", {"name": "CLAN NUMBER 0", "tag": "X%d" % i, "about": "", "emblem": "sun", "primary": "1f5fc4", "secondary": "d9dde2", "open": true}))
	check(twin == 0, "a name already taken is refused")
	var racing := await _each(rest.slice(0, 5), func(i: int) -> Dictionary:
		return await _ask(i, "create", {"name": "Same Moment", "tag": "SM", "about": "", "emblem": "sun", "primary": "1f5fc4", "secondary": "d9dde2", "open": true}))
	check(racing == 1, "five ask for one name in the same moment: %d gets it" % racing)
	for i: int in rest.slice(0, 5):
		await _ask(i, "disband", {"name": "Same Moment"})
	var ids := {}
	for i: int in heads:
		await players[i].refresh()
		ids[i] = players[i].me.clan.id
	var joined := await _each(rest, func(i: int) -> Dictionary:
		return await _ask(i, "apply", {"clan": ids[i - i % EACH]}))
	check(joined == rest.size(), "%d joined" % joined)
	var ranked := await _each(heads, func(i: int) -> Dictionary:
		return await _ask(i, "rank", {"who": players[i + 1].me.id, "to": "officer"}))
	check(ranked == heads.size(), "an officer in each")
	var heard := [0]
	for c in players:
		c.said.connect(func(_l: Dictionary) -> void: heard[0] += 1)
	for round_ in 3:
		await _each(range(n), func(i: int) -> Dictionary: return await _ask(i, "say", {"text": "Line %d" % round_}))
		await _each(range(n), func(i: int) -> Dictionary: return await _ask(i, "chat"))
		await get_tree().create_timer(2.2).timeout
	check(heard[0] >= n * 3 * (EACH - 1), "every line reached the clan (%d)" % heard[0])
	times.sort()
	print("CLAN_TIMES %d questions: middle %.0f ms, 95 of 100 under %.0f ms, slowest %.0f ms" % [times.size(), times[times.size() / 2], times[int(times.size() * 0.95)], times[-1]])


## Founders change their clan as fast as it is confirmed; the server dies
## somewhere in between. What was confirmed goes to a file for part 2.
func _until_killed() -> void:
	var sure := {}
	var open := [0]
	print("CLAN_KILL_ME")
	for i in range(0, players.size(), EACH):
		open[0] += 1
		_change(i, sure, open)
	while open[0] > 0:
		await get_tree().process_frame
	var f := FileAccess.open("user://smoke_sure.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(sure))
	var total := 0
	for v: int in sure.values():
		total += v
	check(total > 0, "%d changes confirmed before the server was killed" % total)


func _change(i: int, sure: Dictionary, open: Array) -> void:
	var c: Dictionary = players[i].me.clan
	var n := 0
	while true:
		n += 1
		var r := await players[i].ask("edit", {"name": c.name, "tag": c.tag, "about": str(n), "emblem": "sun", "primary": "1f5fc4", "secondary": "d9dde2", "open": true})
		if r.ok:
			sure[str(i)] = n
		elif str(r.why).begins_with("Too fast"):
			n -= 1
			await get_tree().create_timer(0.1).timeout
		else:
			break
	open[0] -= 1


func _after() -> void:
	var sure: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://smoke_sure.json"))
	var lost := 0
	for i: String in sure:
		if int(players[int(i)].me.clan.get("about", "-1")) < int(sure[i]):
			lost += 1
	check(lost == 0, "every confirmed change is there after the kill (%d clans)" % sure.size())
	check(players.all(func(c: ClanClient) -> bool: return c.me.clan.get("members", 0) == EACH), "every player is in their clan, %d in each" % EACH)
	check(players[1].rank() == "officer" and players[2].rank() == "recruit", "ranks kept")
	var a := await _ask(2, "disband", {"name": players[2].me.clan.name})
	check(not a.ok, "a recruit cannot disband")
