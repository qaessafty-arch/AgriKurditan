class_name ServiceSeal
extends RefCounted
## What makes a service's wire private and its server known (ENet over DTLS).
##
## A server makes its own key and certificate once and keeps them beside its
## data. No company vouches for it, so a player's game remembers the
## certificate of each server it has been to and from then on talks only to
## whoever holds its key. The first visit is the one that is taken on trust:
## both screens show the same `words`, so two people can compare them.
##
## The certificate's fingerprint is part of what a player signs to say who
## they are: a server that passes another's question on gets an answer good
## only for itself.

const NAME := "null-methology.invalid"
const PINS := "servers.json"
const PINS_MOST := 60

var key: CryptoKey
var cert: X509Certificate

static var _spare: ServiceSeal           ## for servers that keep nothing (tests)


## The server's own, from `folder`, made there the first time. Null when what
## is there cannot be read: a new one would shut out everyone who knows the old.
static func own(folder: String) -> ServiceSeal:
	if folder == "":
		if _spare == null:
			_spare = _made()
		return _spare
	var at := folder.path_join("server")
	var s := ServiceSeal.new()
	if FileAccess.file_exists(at + ".key") or FileAccess.file_exists(at + ".crt"):
		s.key = CryptoKey.new()
		s.cert = X509Certificate.new()
		return s if s.key.load(at + ".key") == OK and s.cert.load(at + ".crt") == OK else null
	s = _made()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	# the certificate first: a key alone would be half a pair for ever
	if s.cert.save(at + ".crt") != OK or s.key.save(at + ".key") != OK:
		return null
	FileAccess.set_unix_permissions(at + ".key", FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	return s


## Makes it ahead of time off the main thread: it takes a phone a moment.
static func ready_in(folder: String, tree: SceneTree) -> void:
	var task := WorkerThreadPool.add_task(func() -> void: own(folder))
	while not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_task_completion(task)


static func _made() -> ServiceSeal:
	var s := ServiceSeal.new()
	var c := Crypto.new()
	s.key = c.generate_rsa(2048)
	s.cert = c.generate_self_signed_certificate(s.key, "CN=" + NAME, "20260101000000", "20460101000000")
	return s


## A certificate someone sent, or null.
static func read(pem: Variant) -> X509Certificate:
	if typeof(pem) != TYPE_STRING or (pem as String).length() > 4000 or not (pem as String).begins_with("-----BEGIN CERTIFICATE-----"):
		return null
	var c := X509Certificate.new()
	return c if c.load_from_string(pem) == OK else null


static func print_of(c: X509Certificate) -> String:
	return c.save_to_string().strip_edges().sha256_text()


## The start of the fingerprint, for two people to compare.
static func words(fingerprint: String) -> String:
	var f := fingerprint.left(12).to_upper()
	return "%s %s %s" % [f.substr(0, 4), f.substr(4, 4), f.substr(8, 4)]


## The certificate remembered for a server, or null.
static func pinned(folder: String, at: String) -> X509Certificate:
	return read(_pins(folder).get(at))


static func pin(folder: String, at: String, c: X509Certificate) -> void:
	var d := _pins(folder)
	var pem := c.save_to_string()
	if d.get(at) == pem:
		return
	d.erase(at)
	while d.size() >= PINS_MOST:
		d.erase(d.keys()[0])             # the one longest unchanged
	d[at] = pem
	_keep(folder, d)


static func forget(folder: String, at: String) -> void:
	var d := _pins(folder)
	if d.erase(at):
		_keep(folder, d)


static func _pins(folder: String) -> Dictionary:
	var path := folder.path_join(PINS)
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if typeof(d) == TYPE_DICTIONARY else {}


static func _keep(folder: String, d: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var path := folder.path_join(PINS)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null or not f.store_string(JSON.stringify(d)):
		return
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".new"), ProjectSettings.globalize_path(path))
