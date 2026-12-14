extends Node
## Loads and caches data files and textures by logical name.
##
## Generated art comes with JSON layout files (written by tools/artgen) that
## describe frame grids and anchors; this is the single place that reads
## them, so the rest of the code never hard-codes art dimensions.

const GEN := "res://assets/generated/"

var character_layout: Dictionary
var terrain_layout: Dictionary
var props_layout: Dictionary
var props_data: Dictionary
var buildings: Dictionary

var _textures: Dictionary = {}


func _ready() -> void:
	character_layout = load_json(GEN + "character/character_layout.json")
	terrain_layout = load_json(GEN + "terrain/terrain_layout.json")
	props_layout = load_json(GEN + "props/props_layout.json")
	props_data = load_json("res://data/props.json")
	buildings = load_json("res://data/buildings.json")


static func load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % path)
		return {}
	return parsed


func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var tex := load(path) as Texture2D
		if tex == null:
			push_error("Missing texture: " + path)
		_textures[path] = tex
	return _textures[path]


func character_texture(layer: String) -> Texture2D:
	return texture(GEN + "character/%s.png" % layer)


func terrain_texture(file: String) -> Texture2D:
	return texture(GEN + "terrain/" + file)


func prop_texture(prop: String) -> Texture2D:
	var info: Dictionary = props_layout.get(prop, {})
	if info.is_empty():
		push_error("Unknown prop art: " + prop)
		return null
	return texture(GEN + "props/" + str(info["texture"]))


func prop_origin(prop: String) -> Vector2:
	var o: Array = props_layout.get(prop, {}).get("origin", [0, 0])
	return Vector2(o[0], o[1])


func ui_icon(icon_name: String) -> Texture2D:
	if icon_name == "":
		return null
	return texture(GEN + "ui/icon_%s.png" % icon_name)
