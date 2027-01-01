class_name GunModels
extends RefCounted
## What each firearm looks like, where hands go on it and how it sounds.
## The numbers of a shot are in Firearm.KINDS; nothing here changes them.
##
## Every mesh lies along X with the muzzle at +X and its right side at +Z,
## in metres. Two are Poly Haven models; the rest were modelled for this game
## (`assets/rojan/weapons/<name>/SOURCE.txt`).

const DIR := "res://assets/rojan/weapons/"
## In the order the swap button goes through them.
const ORDER: Array[String] = ["rifle", "automatic", "carbine", "shotgun", "sidearm", "compact", "revolver"]

## mesh; by_hand: the bolt is worked after every shot; short: a pistol, held out in both hands rather than shouldered;
## loud: its report (GunVoice), `voice` another gun's, whose grips it has too; without: surfaces left out. Hand places are points on the mesh: `grip` the
## trigger hand, `fore` the other, `bolt` where it is worked, `butt` the end
## that goes to the shoulder, `tip` the muzzle, `feed` a
## magazine the other hand changes (without it the trigger hand loads at the bolt). A gun without them (the
## scanned rifle) uses shares of its length, measured on the scan.
const MODELS := {
	"rifle": {"mesh": "bolt_action_rifle_7_62", "by_hand": true, "loud": 0.0},
	"old_rifle": {"mesh": "bolt_action_rifle_7_62", "without": [5, 6], "by_hand": true, "loud": 0.0, "voice": "rifle"},
	# a light machine gun of the last war, made in code (EraThings)
	"drum_gun": {"mesh": "", "made": "drum_gun", "loud": 0.5, "voice": "automatic",
		"grip": Vector3(-0.055, -0.07, 0.0), "fore": Vector3(0.27, -0.045, 0.0), "bolt": Vector3(0.11, 0.01, 0.04),
		"butt": Vector3(-0.415, -0.045, 0.0), "tip": Vector3(0.97, 0.0, 0.0)},
	"automatic": {"mesh": "automatic_rifle_7_62", "loud": -1.0,
		"grip": Vector3(-0.055, -0.07, 0.0), "fore": Vector3(0.27, -0.028, 0.0), "bolt": Vector3(0.11, 0.01, 0.04),
		"feed": Vector3(0.09, -0.13, 0.0), "butt": Vector3(-0.343, -0.045, 0.0), "tip": Vector3(0.54, 0.0, 0.0)},
	"carbine": {"mesh": "wooden_carbine_7_62", "loud": -0.5,
		"grip": Vector3(-0.095, -0.05, 0.0), "fore": Vector3(0.25, -0.03, 0.0), "bolt": Vector3(0.08, 0.012, 0.04),
		"butt": Vector3(-0.348, -0.045, 0.0), "tip": Vector3(0.66, 0.0, 0.0)},
	"shotgun": {"mesh": "double_barrel_shotgun", "loud": 1.0,
		"grip": Vector3(-0.115, -0.045, 0.0), "fore": Vector3(0.2, -0.035, 0.0), "bolt": Vector3(0.03, 0.02, 0.03),
		"butt": Vector3(-0.42, -0.05, 0.0), "tip": Vector3(0.7, 0.0, 0.0)},
	"sidearm": {"mesh": "service_pistol", "short": true, "loud": -3.0,
		"grip": Vector3(-0.018, 0.0, 0.0), "tip": Vector3(0.174, 0.064, 0.0)},
	"compact": {"mesh": "compact_pistol_9mm", "short": true, "loud": -4.0,
		"grip": Vector3(-0.055, -0.052, 0.0), "tip": Vector3(0.099, 0.001, 0.0)},
	"revolver": {"mesh": "field_revolver", "short": true, "loud": -1.5,
		"grip": Vector3(-0.06, -0.06, 0.0), "tip": Vector3(0.158, 0.0, 0.0)},
}

static var _meshes := {}


static func path(id: String) -> String:
	var m: String = MODELS[id if MODELS.has(id) else "rifle"].mesh
	return "%s%s/%s_game.res" % [DIR, m, m]


## Every gun's file, for the loader.
static func files() -> Array[String]:
	var out: Array[String] = []
	for id in ORDER:
		out.append(path(id))
	return out


static func mesh(id: String) -> Mesh:
	if not _meshes.has(id) and str((MODELS.get(id, {}) as Dictionary).get("made", "")) != "":
		_meshes[id] = _made(str(MODELS[id].made))
	if not _meshes.has(id):
		_meshes[id] = _bare(id, _finished(load(path(id)) as Mesh)) if ResourceLoader.exists(path(id)) else null
	return _meshes[id]


## A gun of the chapters' own drawer, laid along X as the others are.
static func _made(kind: String) -> Mesh:
	var t := EraThings.make(kind)
	var xf := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.245, -0.27, 0.0))
	var out := ArrayMesh.new()
	for s in t.mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(t.mesh, s, xf)
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, t.mesh.surface_get_material(s))
	t.free()
	return out


## The scan without its glass, for a gun of a time that had none.
static func _bare(id: String, m: Mesh) -> Mesh:
	var without: Array = (MODELS.get(id, {}) as Dictionary).get("without", [])
	if without.is_empty():
		return m
	var out := ArrayMesh.new()
	for s in m.get_surface_count():
		if not without.has(s):
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(s))
			out.surface_set_material(out.get_surface_count() - 1, m.surface_get_material(s))
	return out


## The gun's pictures under the shader that adds what they are too coarse
## for: grain, brush lines, scratches, dust.
static func _finished(m: Mesh) -> Mesh:
	for s in m.get_surface_count():
		var from := m.surface_get_material(s) as BaseMaterial3D
		if from == null or from.albedo_texture == null:
			continue
		var to := ShaderMaterial.new()
		to.shader = preload("res://shaders/gun.gdshader")
		to.set_shader_parameter("colour_map", from.albedo_texture)
		to.set_shader_parameter("arm_map", from.roughness_texture)
		to.set_shader_parameter("normal_map", from.normal_texture)
		m.surface_set_material(s, to)
	return m


static func is_short(id: String) -> bool:
	return bool((MODELS.get(id, {}) as Dictionary).get("short", false))


## The next gun after `id`, round and round.
static func next(id: String, step := 1) -> String:
	return ORDER[posmod(ORDER.find(id) + step, ORDER.size())]


## The gun's report, heard from `at`.
static func report(id: String, at: Vector3, softer := 0.0) -> void:
	var m: Dictionary = MODELS[id if MODELS.has(id) else "rifle"]
	GunVoice.shot(str(m.get("voice", id)) if MODELS.has(id) else "rifle", at, float(m.loud) - softer)
