class_name Gatherable
extends Interactable
## A plant, coal seam or fishing spot: use it to put a crafting material in
## the satchel. It grows back after `regrow_hours` of world time; when it
## was last taken is kept in Campaign.world.flags ("gath:<id>" = absolute
## hour), so it stays picked across saves.

const LOOKS := {
	"emberleaf": {"color": "c8402a", "shape": "herb"},
	"ashroot": {"color": "7a5a3a", "shape": "herb"},
	"pepper": {"color": "e0602a", "shape": "herb"},
	"grain": {"color": "d8b860", "shape": "herb"},
	"coal": {"color": "2a2626", "shape": "rock"},
	"river_fish": {"color": "6a9ac0", "shape": "ripple"},
}

var gid := ""
var material_id := ""
var amount := 1
var regrow_hours := 12.0
var clock: Callable            # () -> float absolute world hours
var _visual: Node3D


static func make(p_id: String, p_material: String, p_clock: Callable, p_amount := 1, p_regrow := 12.0) -> Gatherable:
	var g := Gatherable.new()
	g.gid = p_id
	g.material_id = p_material
	g.amount = p_amount
	g.regrow_hours = p_regrow
	g.clock = p_clock
	var verb := "Fish" if p_material == "river_fish" else ("Mine" if p_material == "coal" else "Gather")
	g.prompt = "%s %s" % [verb, String(Satchel.item(p_material).get("name", p_material))]
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.3
	shape.height = 2.0
	cs.shape = shape
	cs.position.y = 1.0
	g.add_child(cs)
	return g


func _ready() -> void:
	_visual = _build_visual()
	add_child(_visual)
	interacted.connect(_take)
	refresh()


func _key() -> String:
	return "gath:" + gid


## Hours since it was last taken (INF if never).
func _since() -> float:
	var flags: Dictionary = Campaign.world.flags
	if not flags.has(_key()) or not clock.is_valid():
		return INF
	return float(clock.call()) - float(flags[_key()])


func is_ready() -> bool:
	return _since() >= regrow_hours


## Shows or hides it to match the world clock (call when time passes).
func refresh() -> void:
	var ok := is_ready()
	enabled = ok
	monitorable = ok
	if _visual:
		_visual.visible = ok


func _take(_p: Player) -> void:
	if not is_ready():
		return
	var got := Campaign.satchel.add(material_id, amount)
	if got <= 0:
		Events.toast_requested.emit("Your satchel can't hold more %s" % Satchel.item(material_id).name)
		return
	Campaign.world.flags[_key()] = float(clock.call()) if clock.is_valid() else 0.0
	Sfx.play_at(&"pickup", global_position, -6.0)
	Events.satchel_changed.emit()
	Events.toast_requested.emit("+%d %s" % [got, Satchel.item(material_id).name])
	refresh()


func _build_visual() -> Node3D:
	var root := Node3D.new()
	var look: Dictionary = LOOKS.get(material_id, {"color": "a0a0a0", "shape": "herb"})
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(String(look.color))
	m.roughness = 0.8
	match String(look.shape):
		"rock":
			var mi := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.9, 0.55, 0.7)
			mi.mesh = b
			mi.position.y = 0.25
			mi.rotation.y = 0.6
			m.metallic = 0.3
			m.roughness = 0.35
			mi.material_override = m
			root.add_child(mi)
		"ripple":
			var mi := MeshInstance3D.new()
			var t := TorusMesh.new()
			t.inner_radius = 0.45
			t.outer_radius = 0.55
			mi.mesh = t
			mi.position.y = 0.05
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.7
			mi.material_override = m
			root.add_child(mi)
		_:
			# a tuft: a few crossed blades with a coloured head
			var stem := StandardMaterial3D.new()
			stem.albedo_color = Color("4a5a2a")
			for i in 5:
				var mi := MeshInstance3D.new()
				var c := CylinderMesh.new()
				c.top_radius = 0.02
				c.bottom_radius = 0.04
				c.height = 0.55
				mi.mesh = c
				var a := TAU * i / 5.0
				mi.position = Vector3(cos(a) * 0.12, 0.27, sin(a) * 0.12)
				mi.rotation = Vector3(sin(a) * 0.3, 0, cos(a) * 0.3)
				mi.material_override = stem
				root.add_child(mi)
				var head := MeshInstance3D.new()
				var s := SphereMesh.new()
				s.radius = 0.07
				s.height = 0.14
				head.mesh = s
				head.position = mi.position + Vector3(sin(a) * 0.08, 0.3, cos(a) * 0.08)
				head.material_override = m
				root.add_child(head)
	return root
