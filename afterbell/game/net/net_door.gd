class_name NetDoor
extends RefCounted
## Opens the host's own router for friends who are not on the same Wi-Fi
## (F110), with UPnP, which most home routers speak and some have switched
## off: no server of ours, no cost. Asking takes seconds, so it is done on a
## thread. What came of it is `state`, and `address` is what the world sees.
##
## Nothing but the router is spoken to, only UDP on the one port is opened,
## and it is closed again when the session ends; a phone that dies leaves it
## open for LEASE at most.

signal changed

enum State { SHUT, ASKING, OPEN, NO_ROUTER, REFUSED, SHARED }

const WAIT_MS := 2500
const LEASE := 14400            ## seconds a router keeps it without us
const NAME := "Afsanay Chiakan"
const SAYS := {
	State.SHUT: "",
	State.ASKING: "Asking your router to let far friends in…",
	State.OPEN: "",
	State.NO_ROUTER: "Your router did not answer. Friends on the same Wi-Fi can join. For friends far away, switch on UPnP in the router's settings, or forward UDP port %d.",
	State.REFUSED: "Your router would not open the way. Friends on the same Wi-Fi can join. For friends far away, forward UDP port %d on the router.",
	State.SHARED: "Your internet company shares one address among many homes, so friends far away cannot reach you. Let a friend host, or all join one VPN. The same Wi-Fi works.",
}

var state := State.SHUT
var address := ""
var port := 0
var maker := func() -> Object: return UPNP.new()   ## tests put their own in
var _threads: Array[Thread] = []
var _over := false              ## the game is closing: a thread tidies up after itself
var _upnp: Object
var _turn := 0                  ## a late answer to an earlier session is let go


func open(p_port: int) -> void:
	shut()
	port = p_port
	_turn += 1
	_become(State.ASKING)
	_begin(_ask.bind(_turn, p_port, maker.call()))


## Closes it, without holding the game up for it.
func shut() -> void:
	_turn += 1
	var was := _upnp
	_upnp = null
	address = ""
	if was and state == State.OPEN:
		_begin(_close.bind(was, port))
	_become(State.SHUT)


## The game is closing: the router is told before it does.
func finish() -> void:
	_over = true
	shut()
	for t in _threads:
		t.wait_to_finish()
	_threads.clear()


func says() -> String:
	var t: String = SAYS[state]
	return Lang.words(t % port if t.contains("%d") else t)


## An address the whole internet can reach, not one shared by a provider or
## belonging to a home behind another router.
static func reachable(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.count(".") != 3:
		return false
	var p := ip.split(".")
	var a := int(p[0])
	var b := int(p[1])
	return not (a in [0, 10, 127] or a >= 224 or (a == 100 and b >= 64 and b < 128) or (a == 169 and b == 254) \
			or (a == 172 and b >= 16 and b < 32) or (a == 192 and b == 168))


func _ask(turn: int, p_port: int, upnp: Object) -> void:
	var to := State.NO_ROUTER
	var ip := ""
	if upnp.discover(WAIT_MS, 2, "InternetGatewayDevice") == UPNP.UPNP_RESULT_SUCCESS:
		var gate: Object = upnp.get_gateway()
		if gate and gate.is_valid_gateway():
			ip = str(upnp.query_external_address())
			to = State.SHARED
			if reachable(ip):
				var no: int = upnp.add_port_mapping(p_port, p_port, NAME, "UDP", LEASE)
				if no != UPNP.UPNP_RESULT_SUCCESS:      # some only know leases without an end
					no = upnp.add_port_mapping(p_port, p_port, NAME, "UDP", 0)
				to = State.OPEN if no == UPNP.UPNP_RESULT_SUCCESS else State.REFUSED
	if _over and to == State.OPEN:
		_close(upnp, p_port)
	_answer.call_deferred(turn, to, ip, upnp)


func _answer(turn: int, to: State, ip: String, upnp: Object) -> void:
	if turn != _turn:
		if to == State.OPEN and state == State.SHUT:   # nobody hosts any more
			if _over:                   # it answered in the very moment the game was closing
				_close(upnp, port)
			else:
				_begin(_close.bind(upnp, port))
		return
	_upnp = upnp
	address = ip if to == State.OPEN else ""
	_become(to)


func _close(upnp: Object, p_port: int) -> void:
	upnp.delete_port_mapping(p_port, "UDP")


## On a thread of its own; those that are done are put away.
func _begin(what: Callable) -> void:
	for t: Thread in _threads.duplicate():
		if not t.is_alive():
			t.wait_to_finish()
			_threads.erase(t)
	var t := Thread.new()
	_threads.append(t)
	t.start(what)


func _become(to: State) -> void:
	if state != to:
		state = to
		changed.emit()
