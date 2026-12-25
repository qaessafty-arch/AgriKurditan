class_name ServiceLink
extends Node
## The one wire between a player's game and a service (ClanServer,
## WorldServer). Both ends hold
## this node as "Link" under their own root, each with its own MultiplayerAPI,
## so it runs beside a co-op session, or both ends in one game.
##
## Messages are JSON in bytes with a limit on their size, so nothing but plain
## values ever arrives, and a wrong one is dropped before anyone reads it.

const ASK_MOST := 4096
const ANSWER_MOST := 200000

signal asked(from: int, number: int, what: String, args: Dictionary)
signal answered(number: int, answer: Dictionary)
signal told(kind: String, data: Dictionary)


func ask(number: int, what: String, args: Dictionary) -> void:
	_ask.rpc_id(1, number, what, JSON.stringify(args).to_utf8_buffer())


func answer(to: int, number: int, a: Dictionary) -> void:
	_answer.rpc_id(to, number, JSON.stringify(a).to_utf8_buffer())


func tell(to: int, kind: String, data: Dictionary) -> void:
	_told.rpc_id(to, kind, JSON.stringify(data).to_utf8_buffer())


## True only for a true: text compared with one is an error in Godot, and
## what others send may be anything.
static func yes(v: Variant) -> bool:
	return typeof(v) == TYPE_BOOL and v


static func read(raw: PackedByteArray, most: int) -> Variant:
	if raw.is_empty() or raw.size() > most:
		return null
	var json := JSON.new()
	return json.data if json.parse(raw.get_string_from_utf8()) == OK and typeof(json.data) == TYPE_DICTIONARY else null


@rpc("any_peer", "reliable")
func _ask(number: int, what: String, raw: PackedByteArray) -> void:
	if not multiplayer.is_server():
		return
	var args: Variant = read(raw, ASK_MOST)
	if args == null or what.length() > 20:
		args = {}
		what = ""                # still answered (refused), so it counts against its sender
	asked.emit(multiplayer.get_remote_sender_id(), number, what, args)


@rpc("authority", "reliable")
func _answer(number: int, raw: PackedByteArray) -> void:
	var a: Variant = read(raw, ANSWER_MOST)
	if a != null:
		answered.emit(number, a)


@rpc("authority", "reliable")
func _told(kind: String, raw: PackedByteArray) -> void:
	var d: Variant = read(raw, ANSWER_MOST)
	if d != null:
		told.emit(kind, d)
