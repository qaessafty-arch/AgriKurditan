class_name PlayerArms
extends Node
## What the player holds to fight with in the history chapters: takes up a
## sabre and a shield and gives PlayerCombat their moves, or a rifle
## (RifleRules.GUNS), and puts them away again. A peaceful player has their
## fists back.

var player: Player
var what := ""                 ## "" for nothing
var _held: Array[Node3D] = []


func setup(p: Player) -> PlayerArms:
	player = p
	name = "Arms"
	return self


func take(kind: String, rounds := 0) -> void:
	if kind == what:
		return
	put_down()
	what = kind
	if RifleRules.GUNS.has(kind):
		player.peaceful = false
		player.firearm.hand(RifleRules.GUNS[kind], Cartridges.new(rounds) if rounds > 0 else null)
		return
	var arms := Blade.named(kind)
	BladeMoves.library(player.model.anim_library())
	_held = [BladeGrip.hand(player.model, arms.hand, "r", 0.0, 60.0), BladeGrip.forearm(player.model, arms.arm, 60.0)]
	player.combat.arms = arms
	player.peaceful = false
	player.animator.stand_as(arms.ready)


func put_down() -> void:
	for h in _held:
		if is_instance_valid(h):
			h.queue_free()
	_held.clear()
	if what == "":
		return
	if player.firearm.gun_first:
		player.firearm.give_back()
	what = ""
	player.combat.set_guard(false)
	player.combat.cancel_attack()
	player.combat.set_lock(null)
	player.combat.arms = {}
	player.peaceful = true
	player.animator.stand_as(&"")


## A blow is turned: what is heard and seen of it.
static func turned(by: Player, at: Vector3, parry: bool) -> void:
	var world: Node = by.get_tree().current_scene if by.get_tree().current_scene else by.get_parent()
	var arms := by.combat.arms
	if not arms.is_empty():
		clash(world, at, arms.hand, parry)
	elif parry:
		VFX.burst(world, at, Color(1.0, 0.95, 0.7), 30, 4.0, 0.4)
		VFX.shockwave(world, by.global_position, Color(1.0, 0.9, 0.6), 1.6, 0.3)
		Sfx.play_at(&"sword_hit", at, 0.0, 1.5)
	else:
		VFX.burst(world, at, Color(0.6, 0.85, 1.0), 12, 2.5, 0.25)
		Sfx.play_at(&"sword_hit", at, -4.0, 0.8)


## Steel on steel throws a few sparks; a stick only knocks.
static func clash(world: Node, at: Vector3, hand := "sabre", hard := false) -> void:
	if hand == "practice_stick":
		Sfx.play_at(&"impact_wood", at, 0.0 if hard else -4.0, randf_range(1.1, 1.3))
		return
	Sfx.play_at(&"sword_hit", at, 0.0 if hard else -5.0, randf_range(1.25, 1.4) if hard else randf_range(0.8, 0.95))
	var p := VFX.burst(world, at, Color(1.0, 0.82, 0.5), 9 if hard else 4, 5.0, 0.22)
	(p.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.04
	(p.process_material as ParticleProcessMaterial).gravity = Vector3(0, -9.0, 0)
	p.draw_pass_1 = VFX._spark_mesh(Color(1.0, 0.86, 0.6), 0.022)
