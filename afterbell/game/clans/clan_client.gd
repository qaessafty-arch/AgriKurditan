class_name ClanClient
extends ServiceClient
## This player's side of the clans. What it holds is only for showing.

signal changed                           ## `me` is new
signal said(line: Dictionary)            ## a chat line has come
signal notice(text: String)

static var one: ClanClient               ## the game's own, while signed in

var me := {}                             ## ClanBook's answer to "me"

var _stale := false
var _asking := false


func protocol() -> int:
	return ClanServer.PROTOCOL


func salt() -> String:
	return ClanServer.SALT


## Connects, signs in and learns our clan: "" or why not.
func enter(p_address: String, port := ClanServer.PORT, player_name := "") -> String:
	var why := await sign_in(p_address, port, player_name)
	if why == "":
		await refresh()
	return why


func _exit_tree() -> void:
	super._exit_tree()
	if one == self:
		one = null


## Asks for our own clan again and waits until it is here. Many changes at
## once ask only once more.
func refresh() -> void:
	_stale = true
	while _asking:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if not _stale:
		return                           # whoever was asking saw this change too
	_asking = true
	while _stale:
		_stale = false
		var a := await ask("me")
		if a.ok:
			me = a
			changed.emit()
	_asking = false


func rank() -> String:
	return str(me.get("rank", ""))


func may(what: String) -> bool:
	return ClanRules.may(rank(), what)


func _told(kind: String, d: Dictionary) -> void:
	if d.get("text") is String and kind != "chat":
		notice.emit(d.text)
	match kind:
		"chat":
			said.emit(d)
		"clan", "invite":
			if signed_in:
				refresh()
