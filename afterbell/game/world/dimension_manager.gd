class_name DimensionManager
extends Node
## Owns the two realities and switches between them.
##
## The Academy and the Veil are built at the same coordinates. Each lives on
## its own render layer; the active one is drawn by the main camera, the
## other only through the portal. The inactive world's root is
## PROCESS_MODE_DISABLED, which also removes its colliders and areas from
## physics, so movement, Blink, the camera arm and interaction only ever see
## the active reality.

signal changed(dimension: StringName)

const LAYER := {&"academy": 1, &"veil": 2}
const SURFACE_LAYER := {&"academy": 1 << 16, &"veil": 1 << 17}
const SHARED_LAYER := 1 << 19   # player, VFX

var roots := {}          # dimension -> Node3D
var envs := {}           # dimension -> Environment
var suns := {}           # dimension -> DirectionalLight3D
var portals := {}        # dimension -> Portal
var ambience := {}       # dimension -> AudioStreamPlayer
var world_env: WorldEnvironment
var camera: Camera3D
var current: StringName = &""


static func other(dim: StringName) -> StringName:
	return &"veil" if dim == &"academy" else &"academy"


## Puts every visual under node on the dimension's layer and restricts its
## lights to that layer (plus the shared layer, so the player is lit).
static func assign_layers(node: Node, dim: StringName) -> void:
	var bit: int = LAYER[dim]
	if node is Light3D:
		(node as Light3D).light_cull_mask = bit | SHARED_LAYER
	elif node is VisualInstance3D:
		(node as VisualInstance3D).layers = bit
	for c in node.get_children():
		assign_layers(c, dim)


static func set_shared(node: Node) -> void:
	if node is VisualInstance3D and not node is Light3D:
		(node as VisualInstance3D).layers = SHARED_LAYER
	for c in node.get_children():
		set_shared(c)


func register(dim: StringName, root: Node3D, sun: DirectionalLight3D, portal: Portal) -> void:
	roots[dim] = root
	suns[dim] = sun
	portals[dim] = portal
	envs[dim] = Atmosphere.environment(dim)
	assign_layers(root, dim)
	if portal:
		portal.surface.layers = SURFACE_LAYER[dim]
	var amb := AudioStreamPlayer.new()
	amb.stream = Sfx.stream(&"amb_academy" if dim == &"academy" else &"amb_veil")
	amb.bus = &"Music"
	amb.volume_db = -80.0
	add_child(amb)
	ambience[dim] = amb


## Applies a reality immediately (the visual transition is the caller's).
func set_dimension(dim: StringName) -> void:
	current = dim
	GameState.dimension = dim
	for d in roots:
		var active: bool = d == dim
		(roots[d] as Node3D).process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		var sun: DirectionalLight3D = suns[d]
		# Both suns stay on so the portal view of the other side is lit, but
		# only the active one lights the player and casts shadows.
		sun.light_cull_mask = LAYER[d] | (SHARED_LAYER if active else 0)
		sun.shadow_enabled = active and Settings.get_value("graphics/quality") != "low"
		var amb: AudioStreamPlayer = ambience[d]
		if active:
			if not amb.playing:
				amb.play()
			amb.create_tween().tween_property(amb, "volume_db", -6.0, 1.2)
		else:
			amb.create_tween().tween_property(amb, "volume_db", -80.0, 0.8)
	world_env.environment = envs[dim]
	if camera:
		camera.cull_mask = LAYER[dim] | SURFACE_LAYER[dim] | SHARED_LAYER
	Events.dimension_changed.emit(dim)
	changed.emit(dim)


func layer_of(dim: StringName) -> int:
	return LAYER[dim]
