class_name WorldTrip
extends Node
## PROTOTYPE: a player's stay in the world across its regions. Holds the line
## to the region they stand in; at a border it opens the next one before
## letting go of the first, and returns to the first if the next is shut.

signal moved(region: String)
signal put(pos: Vector3)                 ## the server set us here
signal lost(why: String)

const HOPS := 4                          ## servers passed on to before giving up

var line: WorldClient
var called := ""
var my_key := ServiceClient.key_path
var crossings := 0

var _cert: X509Certificate               ## the world's: every region's server has it
var _home: Array = []                    ## [address, port] of the line we hold
var _busy := false


func begin(address: String, port: int, player_name: String) -> String:
	called = player_name
	return await _go(address, port, {})


func step(p: Vector3, yaw: float, speed: float, on_ground := true) -> void:
	if line and not _busy:
		line.step(p, yaw, speed, on_ground)


## Goes to a server, and on to wherever it sends us. "" or why not.
func _go(address: String, port: int, args: Dictionary) -> String:
	_busy = true
	var why := "No server keeps that part of the world"
	for hop in HOPS:
		if address == "":
			break
		var c := WorldClient.new()
		c.name = "Line%d" % (Time.get_ticks_usec() % 1000000)
		c.my_key = my_key
		add_child(c)
		var a := await c.enter(address, port, called, args, _cert)
		if not is_inside_tree():
			return "Stopped"
		if a.ok and a.has("pos"):
			if line:
				line.queue_free()
			line = c
			_cert = c.cert
			_home = [address, port]
			c.stand.connect(func(p: Vector3) -> void: put.emit(p))
			c.cross.connect(_cross)
			c.gone.connect(func(w: String) -> void: lost.emit(w))
			_busy = false
			put.emit(c.pos)
			moved.emit(c.region)
			return ""
		_cert = c.cert if a.ok else _cert
		c.queue_free()
		if not a.ok:
			why = str(a.why)
			break
		var on: Dictionary = a.get("elsewhere", {})
		address = str(on.get("address", ""))
		port = int(on.get("port", 0))
		args = {"ticket": on.get("ticket", "")}
	_busy = false
	return why


func _cross(to: Dictionary) -> void:
	var from := _home.duplicate()
	crossings += 1
	if await _go(str(to.address), int(to.port), {"ticket": to.ticket}) == "":
		return
	# shut: the server we left takes us back
	if line:
		line.free()
		line = null
	var why := await _go(from[0], from[1], {"back": true})
	if why != "":
		lost.emit(why)
