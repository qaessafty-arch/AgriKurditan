class_name PlayerAnimator
extends Node
## Animation state machine built on AnimationTree:
##
##   locomotion (BlendSpace1D: Idle - Walk - Jog - Sprint by ground speed;
##     two of them, so a change of mode, such as crouching, cross-fades)
##     -> air (Transition: grounded / falling loop)
##     -> upper (OneShot, filtered to spine+arms+head: casting while moving)
##     -> action (OneShot, full body: roll, land, interact, jump start)
##
## Blend times are short so animation never delays control response.

## The upper body (for casting while moving): this bone and all below it.
const UPPER_ROOT := "spine_02"

var tree: AnimationTree
var model: CharacterModel
var _action_anim: AnimationNodeAnimation
var _upper_anim: AnimationNodeAnimation
var _grounded := true
var current_action: StringName = &""
## Pins planted feet, for those set up with `plant`.
var foot_lock: FootLock
var foot_ground: FootGround
var side_step: SideStep        ## made when first needed
var feet_rest: FeetRest
var crouch_pose: CrouchPose
var _fresh := false            ## not shown yet
var _own := 1.0                ## how fast this one breathes: no two in step
var _shown := 0.0              ## the speed the body shows, a little behind the real one
var gaits: Array = []          ## recorded gaits (Gaits.MEN), empty for those without them
## Set by the player each frame its feet may be planted (ordinary running
## on the ground); traversal, villagers and enemies leave it off.
var plant_feet := false


## `plant`: give the feet a FootLock.
func setup(m: CharacterModel, plant := false) -> void:
	model = m
	tree = AnimationTree.new()
	tree.name = "AnimationTree"
	m.get_node("Rig").add_child(tree)
	tree.add_animation_library(&"", m.anim_library())
	gaits = Gaits.of(m)
	var points := []
	for p: Array in (gaits if gaits else [[0.0, &"Idle"], [1.8, &"Walk"], [4.6, &"Jog_Fwd"], [7.2, &"Sprint"]]):
		points.append([p[1], p[0]])
	var root := AnimationNodeBlendTree.new()

	for id: StringName in LOCO:
		var loco := AnimationNodeBlendSpace1D.new()
		loco.min_space = 0.0
		loco.max_space = 8.0
		loco.sync = true
		for p: Array in points:
			var a := AnimationNodeAnimation.new()
			a.animation = p[0]
			loco.add_blend_point(a, p[1], -1, p[0])
		root.add_node(id, loco, Vector2(-200, 100 * LOCO.find(id)))
	var gait := AnimationNodeTransition.new()
	gait.add_input("a")
	gait.add_input("b")
	gait.xfade_time = MODE_FADE
	root.add_node(&"gait", gait, Vector2(0, 0))
	root.connect_node(&"gait", 0, LOCO[0])
	root.connect_node(&"gait", 1, LOCO[1])
	var loco_speed := AnimationNodeTimeScale.new()
	root.add_node(&"loco_speed", loco_speed, Vector2(200, 0))
	root.connect_node(&"loco_speed", 0, &"gait")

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
	var top := m.skeleton.find_bone(UPPER_ROOT)
	for i in m.skeleton.get_bone_count():
		var b := i
		while b >= 0 and b != top:
			b = m.skeleton.get_bone_parent(b)
		if b == top and top >= 0:
			upper.set_filter_path(NodePath(skel_path + ":" + m.skeleton.get_bone_name(i)), true)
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
	# Life: the whole body hands over to the death clip, which holds its
	# last frame, until revive().
	var death := AnimationNodeAnimation.new()
	death.animation = &"Death01"
	root.add_node(&"death_clip", death, Vector2(800, 200))
	var life := AnimationNodeTransition.new()
	life.add_input("alive")
	life.add_input("dead")
	life.xfade_time = 0.12
	root.add_node(&"life", life, Vector2(1000, 0))
	root.connect_node(&"life", 0, &"action")
	root.connect_node(&"life", 1, &"death_clip")
	root.connect_node(&"output", 0, &"life")

	tree.tree_root = root
	tree.active = true
	if plant:
		foot_lock = FootLock.new()
		foot_lock.name = "FootLock"
		m.skeleton.add_child(foot_lock)
		foot_lock.setup(m)
	if gaits:
		crouch_pose = CrouchPose.new()
		m.skeleton.add_child(crouch_pose)
		m.skeleton.move_child(crouch_pose, 0)
		crouch_pose.setup(m)
		feet_rest = FeetRest.new()
		m.skeleton.add_child(feet_rest)
		feet_rest.setup(m)
		foot_ground = FootGround.new()
		m.skeleton.add_child(foot_ground)
		foot_ground.setup(m)
	# The ground/air Transition outputs nothing until it gets a first
	# request; without this, anything that starts on the ground and never
	# leaves it (villagers) stays in its bind pose.
	tree.set("parameters/air/transition_request", "ground")
	tree.set("parameters/gait/transition_request", "a")
	tree.set("parameters/life/transition_request", "alive")
	if gaits:
		# people standing together do not move as one
		_own = randf_range(0.9, 1.1)
		_fresh = true


## Swaps the clip held when standing still (villager activities: kneeling,
## sitting, holding a torch). The blend space keeps its other points.
func set_idle(anim: StringName) -> void:
	var face := PersonFace.of(model.skeleton) if model else null
	if face:
		face.talking = anim == &"Idle_Talking"
	if tree == null:
		return
	var loco := (tree.tree_root as AnimationNodeBlendTree).get_node(LOCO[_side]) as AnimationNodeBlendSpace1D
	var a := loco.get_blend_point_node(0) as AnimationNodeAnimation
	if a.animation != anim:
		a.animation = anim


## Locomotion clips per movement mode (idle, walk, jog, sprint points).
## There is no climbing clip in the library: climbing holds the jump pose.
const MODE_CLIPS := {
	"ground": [&"Idle", &"Walk", &"Jog_Fwd", &"Sprint"],
	"swim": [&"Swim_Idle", &"Swim_Fwd", &"Swim_Fwd", &"Swim_Fwd"],
	"climb": [&"Jump", &"Jump", &"Jump", &"Jump"],
	# in the saddle: seated, both hands forward on the reins
	"ride": [&"Driving", &"Driving", &"Driving", &"Driving"],
	# low walk (Player.CROUCH_SPEED 1.6 sits near the second point)
	"crouch": [&"Crouch_Idle", &"Crouch_Fwd", &"Crouch_Fwd", &"Crouch_Fwd"],
}
## The two locomotion spaces; the one not showing takes the next mode's
## clips and is faded to, so nobody snaps into a crouch.
const LOCO: Array[StringName] = [&"loco", &"loco_b"]
const MODE_FADE := 0.2
const GET_GOING := 9.0
var mode := "ground"
## The stride is played backwards (Footwork): the body moves away from
## where it faces.
var backwards := false
## Radians from the hips to the way the body goes (Footwork, SideStep).
var turned := 0.0
var hurt := false              ## limping (set_health)
var _side := 0


func set_mode(m: String) -> void:
	if tree == null or m == mode or not MODE_CLIPS.has(m):
		return
	mode = m
	_change_over()


## Their health, as a share: badly hurt, the people of Rojan limp.
func set_health(share: float) -> void:
	var now := not gaits.is_empty() and Gaits.limping(share, hurt)
	if tree == null or now == hurt:
		return
	hurt = now
	if mode == "ground":
		_change_over()


## Fades to the other locomotion space, filled with the present clips.
func _change_over() -> void:
	_side = 1 - _side
	var loco := (tree.tree_root as AnimationNodeBlendTree).get_node(LOCO[_side]) as AnimationNodeBlendSpace1D
	for i in loco.get_blend_point_count():
		(loco.get_blend_point_node(i) as AnimationNodeAnimation).animation = _clip_at(i)
	tree.set("parameters/gait/transition_request", "b" if _side == 1 else "a")


## The clip of blend point `i` in the present mode.
func _clip_at(i: int) -> StringName:
	if i == 0 and mode == "ground" and _stand != &"":
		return _stand
	if gaits and mode == "ground":
		return (Gaits.HURT if hurt else gaits)[i][1]
	var clips: Array = MODE_CLIPS[mode]
	return clips[mini(i, clips.size() - 1)]


var _stand := &""


## How they stand from now on when they are not walking (a sword held ready);
## &"" for their own way.
func stand_as(anim: StringName) -> void:
	_stand = anim
	if mode == "ground":
		_change_over()


## As set_idle, but the body moves over into `anim` instead of snapping to
## it: a villager kneels down, sits or gets up again.
func ease_idle(anim: StringName) -> void:
	if tree == null:
		return
	var root := tree.tree_root as AnimationNodeBlendTree
	if ((root.get_node(LOCO[_side]) as AnimationNodeBlendSpace1D).get_blend_point_node(0) as AnimationNodeAnimation).animation == anim:
		return
	_side = 1 - _side
	var loco := root.get_node(LOCO[_side]) as AnimationNodeBlendSpace1D
	for i in loco.get_blend_point_count():
		(loco.get_blend_point_node(i) as AnimationNodeAnimation).animation = anim if i == 0 else _clip_at(i)
	tree.set("parameters/gait/transition_request", "b" if _side == 1 else "a")


## Ground speed (m/s) each clip covers at normal playback, measured from
## the planted ball of the foot (tests/unit/test_zz_player_finish.gd):
## Walk 1.0, Jog_Fwd 6.1, Sprint 9.2. The blend points sit at the game's
## walk, jog and sprint speeds (1.8, 4.6, 7.2), so the walk must play
## faster and the jog and sprint slower for the planted foot to hold.
const CLIP_SPEED := [[0.0, 0.0], [1.8, 1.0], [4.6, 6.1], [7.2, 9.2], [8.0, 10.2]]
## A walk played much faster than this reads as scurrying; below walking
## pace a little slide is kept instead.
const MAX_RATE := 1.6
## Crouch_Fwd covers 0.78 m/s at its own pace (measured the same way; it is
## a slow, two-second creep), so the crouch walk plays about twice as fast.
const CROUCH_CLIP_SPEED := 0.78
const CROUCH_MAX_RATE := 2.1
## Off only in tests, to measure the slide without the fitted rate.
static var stride_fit := true


## Playback rate that makes the planted foot keep pace with the ground at
## `speed`, so the feet neither skate nor moonwalk.
static func stride_rate(speed: float) -> float:
	if speed < 0.15:
		return 1.0
	var nat := 0.0
	for i in range(1, CLIP_SPEED.size()):
		var a: Array = CLIP_SPEED[i - 1]
		var b: Array = CLIP_SPEED[i]
		if speed <= float(b[0]) or i == CLIP_SPEED.size() - 1:
			var t := clampf((speed - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.5)
			nat = lerpf(float(a[1]), float(b[1]), t)
			break
	return clampf(speed / maxf(nat, 0.01), 0.6, MAX_RATE)


func update_locomotion(speed: float, grounded: bool, vertical_speed: float) -> void:
	if tree == null:
		return
	# a body takes a moment to get into a run and out of it
	_shown = lerpf(_shown, speed, 1.0 - exp(-GET_GOING * get_process_delta_time())) if gaits else speed
	for id in LOCO:
		tree.set("parameters/%s/blend_position" % id, _shown)
	var rate := stride_rate(speed) if stride_fit else 1.0
	if gaits and mode == "ground" and stride_fit:
		rate = Gaits.rate(speed, Gaits.HURT if hurt else gaits, _shown) if speed > 0.15 else _own
	if mode == "crouch":
		rate = clampf(speed / CROUCH_CLIP_SPEED, 0.6, CROUCH_MAX_RATE) if speed > 0.15 and stride_fit else 1.0
	tree.set("parameters/loco_speed/scale", -rate if backwards and speed > 0.15 else rate)
	if feet_rest:
		feet_rest.standing = grounded and speed < 0.3 and mode in ["ground", "crouch"] and not is_action_playing() and not is_dead()
	if crouch_pose:
		crouch_pose.on = mode == "crouch" and grounded and not is_action_playing() and not is_dead()
		crouch_pose.still = speed < 0.3
	if foot_ground:
		foot_ground.crouched = mode == "crouch"
		foot_ground.on = grounded and mode in ["ground", "crouch"] and not is_action_playing() and not is_dead()
	if foot_lock:
		foot_lock.planting = plant_feet and stride_fit and grounded and speed > 0.3 \
				and mode in ["ground", "crouch"] and not is_action_playing() and not is_dead()
	if turned != 0.0 and side_step == null and model and model.skeleton:
		side_step = SideStep.new()
		side_step.setup(model)
		model.skeleton.add_child(side_step)
		if foot_lock:
			model.skeleton.move_child(side_step, foot_lock.get_index())
		else:
			model.skeleton.move_child(side_step, 0)
	if side_step:
		side_step.turn = turned if grounded and speed > 0.2 and mode in ["ground", "crouch"] else 0.0
	plant_feet = false
	backwards = false
	turned = 0.0
	if _fresh:
		# here, not in setup: by now they have been told to sit or stand, and
		# the first step of a tree does not fade into that
		_fresh = false
		tree.advance(randf() * 12.0)
	var want_air := not grounded and vertical_speed < -1.0
	if not grounded and vertical_speed > 0.0:
		want_air = true
	if want_air != not _grounded:
		_grounded = not want_air
		tree.set("parameters/air/transition_request", "air" if want_air else "ground")


## Every one-shot this animator plays (co-op sends the player's to friends).
signal action_played(anim: StringName, speed: float)


func play_action(anim: StringName, speed := 1.0) -> void:
	action_played.emit(anim, speed)
	_action_anim.animation = anim
	current_action = anim
	tree.set("parameters/action_speed/scale", speed)
	tree.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


func play_upper(anim: StringName, speed := 1.0) -> void:
	_upper_anim.animation = anim
	tree.set("parameters/upper_speed/scale", speed)
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## Lets the upper body go back to what the legs are doing.
func stop_upper() -> void:
	tree.set("parameters/upper/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func stop_action() -> void:
	tree.set("parameters/action/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)


func is_action_playing() -> bool:
	return bool(tree.get("parameters/action/active"))


## Falls with the death clip and stays down.
func play_death() -> void:
	stop_action()
	tree.set("parameters/life/transition_request", "dead")


## Stands back up: the body returns to locomotion through a slow crouch
## (the landing clip, played gently), as if getting to their feet.
func revive() -> void:
	tree.set("parameters/life/transition_request", "alive")
	play_action(&"Jump_Land", 0.75)


func is_dead() -> bool:
	return str(tree.get("parameters/life/current_state")) == "dead"


func on_jump() -> void:
	play_action(&"Jump_Start", 2.2)


## A real drop is taken by the knees whatever the legs were doing. From a
## hop, standing, the knees give a little; on the move the run is picked up
## at once (the full-body clip would drag the feet over the ground).
func on_land(fall_speed: float, ground_speed := 99.0) -> void:
	if fall_speed > 9.0:
		play_action(&"Jump_Land", 1.6)
	elif fall_speed > 3.0 and ground_speed < 1.0:
		play_action(&"Jump_Land", 2.4)


## Jumping and landing leave the hands free to keep hold of a rifle.
func hands_free() -> bool:
	return not is_action_playing() or current_action in [&"Jump_Start", &"Jump_Land"]
