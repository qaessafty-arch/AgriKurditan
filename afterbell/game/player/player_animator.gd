class_name PlayerAnimator
extends Node
## Animation state machine built on AnimationTree:
##
##   locomotion (BlendSpace1D: Idle - Walk - Jog - Sprint by ground speed)
##     -> air (Transition: grounded / falling loop)
##     -> upper (OneShot, filtered to spine+arms+head: casting while moving)
##     -> action (OneShot, full body: roll, land, interact, jump start)
##
## Blend times are short so animation never delays control response.

const UPPER_BONES_PREFIX := ["spine_02", "spine_03", "neck_01", "Head", "clavicle", "upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"]

var tree: AnimationTree
var model: CharacterModel
var _action_anim: AnimationNodeAnimation
var _upper_anim: AnimationNodeAnimation
var _grounded := true
var current_action: StringName = &""


func setup(m: CharacterModel) -> void:
	model = m
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	m.get_node("Rig").add_child(tree)
	tree.add_animation_library(&"", CharacterModel.animation_library())
	var root := AnimationNodeBlendTree.new()

	var loco := AnimationNodeBlendSpace1D.new()
	loco.min_space = 0.0
	loco.max_space = 8.0
	loco.sync = true
	for p in [[&"Idle", 0.0], [&"Walk", 1.8], [&"Jog_Fwd", 4.6], [&"Sprint", 7.2]]:
		var a := AnimationNodeAnimation.new()
		a.animation = p[0]
		loco.add_blend_point(a, p[1], -1, p[0])
	root.add_node(&"loco", loco, Vector2(0, 0))
	var loco_speed := AnimationNodeTimeScale.new()
	root.add_node(&"loco_speed", loco_speed, Vector2(200, 0))
	root.connect_node(&"loco_speed", 0, &"loco")

	var fall := AnimationNodeAnimation.new()
	fall.animation = &"Jump"
	root.add_node(&"fall", fall, Vector2(200, 200))
	var air := AnimationNodeTransition.new()
	air.add_input("ground")
	air.add_input("air")
	air.xfade_time = 0.14
	root.add_node(&"air", air, Vector2(400, 0))
	root.connect_node(&"air", 0, &"loco_speed")
	root.connect_node(&"air", 1, &"fall")

	_upper_anim = AnimationNodeAnimation.new()
	_upper_anim.animation = &"Spell_Simple_Shoot"
	root.add_node(&"upper_clip", _upper_anim, Vector2(400, 200))
	var upper_speed := AnimationNodeTimeScale.new()
	root.add_node(&"upper_speed", upper_speed, Vector2(500, 200))
	root.connect_node(&"upper_speed", 0, &"upper_clip")
	var upper := AnimationNodeOneShot.new()
	upper.fadein_time = 0.06
	upper.fadeout_time = 0.18
	upper.filter_enabled = true
	var skel_path := String(m.get_node("Rig").get_path_to(m.skeleton))
	for i in m.skeleton.get_bone_count():
		var bn := m.skeleton.get_bone_name(i)
		for pre: String in UPPER_BONES_PREFIX:
			if bn.begins_with(pre):
				upper.set_filter_path(NodePath(skel_path + ":" + bn), true)
	root.add_node(&"upper", upper, Vector2(600, 0))
	root.connect_node(&"upper", 0, &"air")
	root.connect_node(&"upper", 1, &"upper_speed")

	_action_anim = AnimationNodeAnimation.new()
	_action_anim.animation = &"Roll"
	root.add_node(&"action_clip", _action_anim, Vector2(600, 200))
	var action_speed := AnimationNodeTimeScale.new()
	root.add_node(&"action_speed", action_speed, Vector2(700, 200))
	root.connect_node(&"action_speed", 0, &"action_clip")
	var action := AnimationNodeOneShot.new()
	action.fadein_time = 0.08
	action.fadeout_time = 0.2
	root.add_node(&"action", action, Vector2(800, 0))
	root.connect_node(&"action", 0, &"upper")
	root.connect_node(&"action", 1, &"action_speed")
	root.connect_node(&"output", 0, &"action")

	tree.tree_root = root
	tree.active = true
	# The ground/air Transition outputs nothing until it gets a first
	# request; without this, anything that starts on the ground and never
	# leaves it (villagers) stays in its bind pose.
	tree.set("parameters/air/transition_request", "ground")


## Swaps the clip held when standing still (villager activities: kneeling,
## sitting, holding a torch). The blend space keeps its other points.
func set_idle(anim: StringName) -> void:
	if tree == null:
		return
	var loco := (tree.tree_root as AnimationNodeBlendTree).get_node(&"loco") as AnimationNodeBlendSpace1D
	var a := loco.get_blend_point_node(0) as AnimationNodeAnimation
	if a.animation != anim:
		a.animation = anim


func update_locomotion(speed: float, grounded: bool, vertical_speed: float) -> void:
	if tree == null:
		return
	tree.set("parameters/loco/blend_position", speed)
	# Playback rate follows speed between blend points to limit foot sliding.
	var rate := 1.0
	if speed > 0.2 and speed < 1.8:
		rate = clampf(speed / 1.8, 0.6, 1.0)
	elif speed > 7.4:
		rate = speed / 7.2
	tree.set("parameters/loco_speed/scale", rate)
	var want_air := not grounded and vertical_speed < -1.0
	if not grounded and vertical_speed > 0.0:
		want_air = true
	if want_air != not _grounded:
		_grounded = not want_air
		tree.set("parameters/air/transition_request", "air" if want_air else "ground")


func play_action(anim: StringName, speed := 1.0) -> void:
	_action_anim.animation = anim
	current_action = anim
	tree.set("parameters/action_speed/scale", speed)
	tree.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func play_upper(anim: StringName, speed := 1.0) -> void:
	_upper_anim.animation = anim
	tree.set("parameters/upper_speed/scale", speed)
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func stop_action() -> void:
	tree.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func is_action_playing() -> bool:
	return bool(tree.get("parameters/action/active"))


func on_jump() -> void:
	play_action(&"Jump_Start", 2.2)


func on_land(fall_speed: float) -> void:
	if fall_speed > 9.0:
		play_action(&"Jump_Land", 1.6)
