class_name WorldTicket
extends RefCounted
## What a player carries from one region's server to the next: who they are,
## where they cross and until when it holds, sealed with a secret only the
## servers have. The player's game passes it on and cannot change it.

const HOLDS := 30.0                      ## seconds


## The servers' shared secret, kept in a file beside their data, made on
## the first start. Never in the game's files or the repository.
static func secret(path: String) -> PackedByteArray:
	if FileAccess.file_exists(path):
		var had := FileAccess.get_file_as_bytes(path)
		return had if had.size() == 32 else PackedByteArray()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var made := Crypto.new().generate_random_bytes(32)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null or not f.store_buffer(made):
		return PackedByteArray()
	f.close()
	FileAccess.set_unix_permissions(path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	return made


static func seal(what: Dictionary, key: PackedByteArray) -> String:
	var body := JSON.stringify(what)
	return Marshalls.utf8_to_base64(body) + "." + Crypto.new().hmac_digest(HashingContext.HASH_SHA256, key, body.to_utf8_buffer()).hex_encode()


## What a ticket says, or {} unless one of our servers sealed it for this
## player and this region and it still holds.
static func open(ticket: Variant, key: PackedByteArray, id: String, region: String, now: float) -> Dictionary:
	if typeof(ticket) != TYPE_STRING or (ticket as String).length() > 1500 or key.size() != 32:
		return {}
	var bits := (ticket as String).split(".")
	if bits.size() != 2 or bits[1].length() != 64 or not bits[1].is_valid_hex_number():
		return {}
	var body := Marshalls.base64_to_raw(bits[0])
	var crypto := Crypto.new()
	if body.is_empty() or not crypto.constant_time_compare(crypto.hmac_digest(HashingContext.HASH_SHA256, key, body), bits[1].hex_decode()):
		return {}
	var d: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY or d.get("id") != id or d.get("to") != region or float(d.get("until", 0.0)) < now:
		return {}
	return d
