class_name ClanStore
extends JournalStore
## The clan server's file: accounts, clans, their chat and reports.
##
## Rows: ["a", id, account] ["c", id, clan] (null removes) ["m", clan, line]
## ["r", report].

const CHAT_KEPT := 60
const REPORTS_KEPT := 500

var accounts := {}
var clans := {}
var chat := {}                           ## clan id -> its last lines
var reports: Array = []


func called() -> String:
	return "clans"


func _state() -> Dictionary:
	return {"accounts": accounts, "clans": clans, "chat": chat, "reports": reports}


func _tables() -> Array:
	return ["accounts", "clans", "chat"]


func _parse(v: Variant) -> Dictionary:
	var d := super._parse(v)
	return d if typeof(d.get("reports")) == TYPE_ARRAY else {}


func _take(d: Dictionary) -> void:
	accounts = d.accounts
	clans = d.clans
	chat = d.chat
	reports = d.reports


func _apply(rows: Array) -> void:
	for r: Array in rows:
		match r[0]:
			"a":
				_put(accounts, r[1], r[2])
			"c":
				_put(clans, r[1], r[2])
				if r[2] == null:
					chat.erase(r[1])
			"m":
				var lines: Array = chat.get_or_add(r[1], [])
				lines.append(r[2])
				while lines.size() > CHAT_KEPT:
					lines.pop_front()
			"r":
				reports.append(r[1])
				while reports.size() > REPORTS_KEPT:
					reports.pop_front()


func _row_ok(r: Array) -> bool:
	match r[0]:
		"a", "c":
			return r.size() == 3 and typeof(r[1]) == TYPE_STRING and (r[2] == null or typeof(r[2]) == TYPE_DICTIONARY)
		"m":
			return r.size() == 3 and typeof(r[1]) == TYPE_STRING and typeof(r[2]) == TYPE_DICTIONARY
		"r":
			return typeof(r[1]) == TYPE_DICTIONARY
	return false
