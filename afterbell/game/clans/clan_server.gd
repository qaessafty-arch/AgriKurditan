class_name ClanServer
extends ServiceServer
## Keeps the clans: passes what signed-in players ask to ClanBook. Runs by
## itself (scenes/clan_server) or inside one player's game for friends on
## the same network.

const PROTOCOL := 2                      ## 2: encrypted
const PORT := 24721
const SALT := "null-methology clans 1 "
const FOLDER := "user://clans/server"
const CHAT_BURST := 5.0
const CHAT_A_SECOND := 0.5

static var here: ClanServer              ## the one this game keeps, if it does

var book: ClanBook
var store: ClanStore


## OK, or why it cannot start. `folder` "" keeps nothing (tests).
func start(p_port := PORT, folder := FOLDER) -> Error:
	store = ClanStore.new()
	if not store.open(folder):
		return ERR_FILE_CORRUPT
	book = ClanBook.new().setup(store)
	book.tell = _tell
	var err := listen(p_port, folder)
	if err != OK:
		stop()
	return err


func stop() -> void:
	super.stop()
	if store:
		store.close()
	store = null


func _exit_tree() -> void:
	if here == self:
		here = null
	super._exit_tree()


func protocol() -> int:
	return PROTOCOL


func salt() -> String:
	return SALT


func _arrived(_peer: int, id: String, called: String) -> String:
	return "" if book.arrive(id, called) else "The server could not save that"


func _held_back(p: Dictionary, what: String, since: float) -> String:
	p.chat = minf(CHAT_BURST, float(p.get("chat", CHAT_BURST)) + since * CHAT_A_SECOND)
	if what != "say":
		return ""
	if p.chat < 1.0:
		return "Too fast. Wait a moment"
	p.chat -= 1.0
	return ""


func _answer(_peer: int, p: Dictionary, what: String, args: Dictionary) -> Dictionary:
	var a := book.ask(p.id, what, args)
	if a.ok and not what in ["me", "browse", "view", "chat"]:
		log_to.call("%s %s" % [what, str(p.id).left(10)])
	return a


func _tell(who: Array, kind: String, data: Dictionary) -> void:
	for peer: int in _peers:
		if _peers[peer].id in who:
			link.tell(peer, kind, data)
