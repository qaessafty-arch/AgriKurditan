class_name PackDrop
extends Node3D
## Things lying on the ground: what the player left, or what a fallen
## fighter carried. The scans of the things themselves, and a prompt.

signal asked

const SCANS := {"rounds_rifle": "ammo_box", "rounds_pistol": "ammo_box", "shells": "ammo_box", "dressing": "medical_tape",
	"painkillers": "medical_box", "first_aid": "medical_box", "tea": "plastic_thermos", "torch": "signal_flashlight",
	"binoculars": "binoculars", "field_book": "binder_notebook", "field_cloak": "cloak"}
## Small things are drawn larger than they are, or nobody would find them.
const LARGER := {"medical_tape": 1.8, "signal_flashlight": 1.6, "plastic_thermos": 1.15, "ammo_box": 0.7, "medical_box": 1.0}

var holds := {}            ## id -> how many
var _it: Interactable


func setup(what: Dictionary) -> PackDrop:
	holds = what.duplicate()
	name = "Drop"
	return self


func _ready() -> void:
	_it = Interactable.create("Take supplies", 1.5)
	add_child(_it)
	_it.interacted.connect(func(_p: Node) -> void: asked.emit())
	refresh()


func refresh() -> void:
	for c in get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var shown := {}
	for id: String in holds:
		var scan: String = SCANS[id]
		if shown.has(scan) or shown.size() >= 3:
			continue
		shown[scan] = true
		var k := shown.size() - 1
		if scan == "cloak":
			var roll := MeshInstance3D.new()
			roll.mesh = PackModel.cloak()
			roll.position = Vector3(0.4 * k, 0.0, 0.14 * (k % 2))
			roll.visibility_range_end = 70.0
			add_child(roll)
			continue
		var mi := HomesteadThings.scan(self, scan, Vector3(0.32 * k, 0.0, 0.14 * (k % 2)), 1.3 * k, Vector2.ZERO, 70.0)
		if mi:
			mi.scale *= float(LARGER.get(scan, 1.0))
	_it.prompt = "Take: %s" % PackItems.get_name_of(holds.keys()[0]) if holds.size() == 1 else "Take supplies"
