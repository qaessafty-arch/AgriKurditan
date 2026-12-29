extends TestCase
## F110: the host's router is asked to let far friends in. There is none in
## the test, so one that answers as told stands in for it.

class Gate:
	func is_valid_gateway() -> bool: return true

class Router:
	var found := true
	var ip := "81.20.30.40"
	var leases := true
	var opens := true
	var open := {}
	var shuts := 0
	func discover(_ms: int, _ttl: int, _kind: String) -> int:
		return UPNP.UPNP_RESULT_SUCCESS if found else UPNP.UPNP_RESULT_NO_DEVICES
	func get_gateway() -> Object: return Gate.new() if found else null
	func query_external_address() -> String: return ip
	func add_port_mapping(port: int, _in: int, _name: String, proto: String, lease: int) -> int:
		if not opens or (lease > 0 and not leases):
			return UPNP.UPNP_RESULT_ACTION_FAILED
		open[port] = proto
		return UPNP.UPNP_RESULT_SUCCESS
	func delete_port_mapping(port: int, _proto: String) -> int:
		open.erase(port)
		shuts += 1
		return UPNP.UPNP_RESULT_SUCCESS


func _asked(r: Router) -> NetDoor:
	var d := NetDoor.new()
	d.maker = func() -> Object: return r
	d.open(24711)
	assert_eq(d.state, NetDoor.State.ASKING, "the game does not wait for it")
	# by the clock: without a screen 120 frames are over before a busy machine starts a thread
	var until := Time.get_ticks_msec() + 5000
	while d.state == NetDoor.State.ASKING and Time.get_ticks_msec() < until:
		OS.delay_msec(1)
		await frames(1)
	return d


func test_the_router_opens_and_is_shut_again() -> void:
	for leases: bool in [true, false]:
		var r := Router.new()
		r.leases = leases
		var d := await _asked(r)
		assert_eq(d.state, NetDoor.State.OPEN)
		assert_eq(d.address, "81.20.30.40")
		assert_eq(r.open, {24711: "UDP"}, "that one port and no other")
		d.finish()
		assert_eq(r.open, {}, "nothing stays open")
		assert_eq(d.address, "")


func test_what_cannot_be_is_said() -> void:
	var none := Router.new()
	none.found = false
	var d := await _asked(none)
	assert_eq(d.state, NetDoor.State.NO_ROUTER)
	assert_true(d.says().contains("24711"))
	d.finish()
	var shared := Router.new()
	shared.ip = "100.72.1.9"
	d = await _asked(shared)
	assert_eq(d.state, NetDoor.State.SHARED, "a provider's shared address is no use")
	assert_eq(shared.open, {}, "so nothing is opened")
	d.finish()
	var no := Router.new()
	no.opens = false
	d = await _asked(no)
	assert_eq(d.state, NetDoor.State.REFUSED)
	d.finish()


func test_a_late_answer_is_let_go() -> void:
	var r := Router.new()
	var d := NetDoor.new()
	d.maker = func() -> Object: return r
	d.open(24711)
	d.shut()
	var until := Time.get_ticks_msec() + 5000
	while r.shuts == 0 and Time.get_ticks_msec() < until:
		OS.delay_msec(1)
		await frames(1)
	assert_eq(d.state, NetDoor.State.SHUT)
	assert_eq(r.open, {}, "and what it opened is shut")
	assert_eq(d.address, "")
	d.finish()


func test_an_answer_in_the_moment_of_closing_leaves_nothing_open() -> void:
	var r := Router.new()
	var d := NetDoor.new()
	d.maker = func() -> Object: return r
	d.open(24711)
	var until := Time.get_ticks_msec() + 5000
	while r.open.is_empty() and Time.get_ticks_msec() < until:
		OS.delay_msec(1)              # no frame passes: the answer is on its way, not here
	assert_false(r.open.is_empty(), "the router has opened")
	d.finish()
	await frames(2)
	assert_eq(r.open, {}, "and is shut although the game was closing")


func test_addresses_the_world_can_reach() -> void:
	for ip: String in ["81.20.30.40", "172.32.0.1", "100.63.0.1", "100.128.0.1", "192.169.1.1"]:
		assert_true(NetDoor.reachable(ip), ip)
	for ip: String in ["", "nonsense", "10.0.0.1", "127.0.0.1", "192.168.1.1", "172.16.0.1", "172.31.9.9", "100.64.0.1", "100.127.0.1", "169.254.1.1", "0.0.0.0", "255.255.255.255", "::1", "999.1.1.1"]:
		assert_false(NetDoor.reachable(ip), ip)


func test_the_far_code_reads_back() -> void:
	assert_eq(Net.far_code(), "", "none before the router opened")
	assert_eq(Net.decode_code(Net.encode_code("81.20.30.40", 24711)), {"address": "81.20.30.40", "port": 24711})
