class_name OwnerCode
extends RefCounted
## The owner's own code (owner, 2026-12-26): typed once under Settings, it
## opens the owner's panel on this device, in any build. The code itself is
## not written here, only its fingerprint; that keeps it from being read,
## not from being guessed, so the panel stays out of co-op, where it could
## spoil another player's game.

const MARK := "25d3c90aa4786bdcb912c4291f9210b6ee1b97705bf594798c06f38a93813606"
const PATH := "user://owner.cfg"

static var path := PATH
static var _known := -1


static func on() -> bool:
	if Demo.on():
		return false            # the demo is for everybody
	if _known < 0:
		var f := ConfigFile.new()
		_known = int(f.load(path) == OK and str(f.get_value("owner", "mark", "")) == MARK)
	return _known == 1


static func fits(code: String) -> bool:
	return code.strip_edges().to_lower().sha256_text() == MARK


## True when it was the code.
static func enter(code: String) -> bool:
	if Demo.on() or not fits(code):
		return false
	var f := ConfigFile.new()
	f.set_value("owner", "mark", MARK)
	f.save(path)
	_known = 1
	return true


static func forget() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_known = 0
