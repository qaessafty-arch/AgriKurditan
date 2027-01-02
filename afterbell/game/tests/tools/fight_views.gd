extends Node3D
## Pictures of a chapter's fight while FightBot, or RifleBot, plays it:
##   --scene=res://tests/tools/fight_views.gd --fight=1 --at=4,8,12 --dir=/path [--from=wave] [--hud] [--phone]
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	if args.has("phone"):
		Settings.as_phone = true
	HistorySave.keeps = false
	HistorySave.enter = str(args.get("chapter", "dimdim"))
	var c := HistoryBook.chapter(HistorySave.enter)
	var fights: Array = []
	for i in c.beats.size():
		if c.beats[i]["do"] == "fight":
			fights.append(i)
	var i: int = fights[int(args.get("fight", "0"))]
	var era: EraScene = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": HistoryRules.state_at(c, i)}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	seed(3)
	era.story.state.beat = i
	era.story.go_on()
	for k in 3:
		await get_tree().physics_frame
	era.put_player(era.stage.settled(era.place.spot(era.story.beat().at)), PI * 0.5)
	era.story._begin_fight(int(args.get("from", "0")))
	era.hud.visible = args.has("hud")
	var hands := "rifle_bot" if RifleRules.GUNS.has(era.story.beat().get("with", "")) else "fight_bot"
	var bot: Node = (load("res://tests/tools/%s.gd" % hands) as GDScript).new().setup(era, str(args.get("hand", "careful")), 3)
	add_child(bot)
	era.rig.pitch = float(args.get("pitch", "-12"))
	var t := 0.0
	var n := 0
	for s: String in str(args.get("at", "4")).split(","):
		RenderingServer.render_loop_enabled = false      # nothing is drawn but what is kept
		while t < float(s):
			await get_tree().physics_frame
			t += 1.0 / 60.0
		RenderingServer.render_loop_enabled = true
		if args.has("side"):       # looked at from beside, not from behind
			era.rig.yaw += deg_to_rad(float(args.side))
			era.rig.snap()
		for k in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/fight%s_%d.jpg" % [args.get("dir", "/tmp"), args.get("fight", "0"), n], 0.9)
		n += 1
		var rig: CameraRig = era.rig
		print("VIEW %s s arm=%.1f of %.1f boxed=%.1f pitch=%.0f player=%s camera=%s draws=%d prims=%d foes=%s" % [s, rig.arm.get_hit_length(), rig.arm.spring_length, rig._boxed, rig.pitch,
			era.player.global_position.snappedf(0.1), rig.camera.global_position.snappedf(0.1), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), era.story.fight.foes.size() if era.story.fight else -1])
	building = false
