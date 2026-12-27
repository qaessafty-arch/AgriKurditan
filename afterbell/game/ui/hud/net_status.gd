class_name NetStatus
extends Control
## The line to the others in co-op: bars and milliseconds, as ENet itself
## measures the way there and back. Asked twice a second, drawn on a change.
## Shape as well as colour: fewer bars is worse.

const GOOD := 80
const FAIR := 160
const POOR := 300

var ms := -1
var _clock: Timer


func _init() -> void:
	name = "NetStatus"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(74, 18)


func _ready() -> void:
	_clock = Timer.new()
	_clock.wait_time = 0.5
	_clock.autostart = true
	_clock.timeout.connect(func() -> void: set_ms(measure()))
	add_child(_clock)


## The slowest line this device has, or -1 for none (alone, or a peer that is
## not ENet's).
func measure() -> int:
	if not Net.active():
		return -1
	var enet := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null or enet.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return -1
	var worst := -1
	for id in multiplayer.get_peers():
		var p := enet.get_peer(id) if multiplayer.is_server() or id == 1 else null
		if p:
			worst = maxi(worst, int(p.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	return worst


func set_ms(to: int) -> void:
	if to != ms:
		ms = to
		queue_redraw()


static func bars(at: int) -> int:
	if at < 0:
		return 0
	return 4 if at <= GOOD else 3 if at <= FAIR else 2 if at <= POOR else 1


func _draw() -> void:
	var n := bars(ms)
	var ink := HudStyle.OLIVE if n >= 3 else HudStyle.WARN if n == 2 else HudStyle.RED
	for i in 4:
		var h := 4.0 + i * 3.5
		draw_rect(Rect2(i * 5.0, 16.0 - h, 3.0, h), ink if i < n else Color(HudStyle.SOFT, 0.2))
	if ms >= 0:
		draw_string(get_theme_default_font(), Vector2(25, 15), Lang.figures("%d ms" % ms), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, HudStyle.MUTED)
