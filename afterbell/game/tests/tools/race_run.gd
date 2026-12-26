extends Node
## Rivals round the course by themselves, printed every two seconds:
##   godot --headless --fixed-fps 60 --path game res://tests/tools/race_run.tscn


func _ready() -> void:
	Campaign.new_campaign()
	var rj := (load(Rojan.SCENE_PATH) as PackedScene).instantiate() as Rojan
	add_child(rj)
	while rj.building:
		await get_tree().process_frame
	var race := rj.race
	for i in race.gates.size():
		var g := race.gates[i]
		print("RACE gate %d %s way %s h %.1f" % [i, g.at.round(), g.way.snapped(Vector2.ONE * 0.01), rj.terrain.height(g.at.x, g.at.y)])
	var g3 := rj.terrain.ground(race.gates[0].at)
	rj.player.teleport_to(g3 + Vector3.UP * 0.2)
	await rj.chunks.build_all_now(g3)
	await race.ready_up()
	race._count = 0.05
	for t in 60 * 170:
		await get_tree().physics_frame
		if race.state == "on" and t % 6 == 0:      # the player keeps up with the middle of the field
			race._was = race.gates[race.next].at
			var m := race.rivals[t / 120 % 3]
			rj.player.saddle.mount.global_position = m.global_position + Vector3(3, 1.5, 0)
			race.next = m.next
		if t % 600 == 0:
			print("RACE %5.1f " % race.seconds, "  ".join(race.rivals.map(func(r: RaceHorse) -> String:
				return "g%d (%.0f,%.0f) y%+.1f v%.1f s%.0f %s" % [r.next, r.global_position.x, r.global_position.z, r.global_position.y - rj.terrain.height(r.global_position.x, r.global_position.z), r.speed, r.stamina, r.refused if r.done_at <= 0.0 else "HOME %.1f" % r.done_at])))
			if race.rivals.all(func(r: RaceHorse) -> bool: return r.done_at > 0.0) or race.state != "on" and t > 60:
				break
	get_tree().quit()
