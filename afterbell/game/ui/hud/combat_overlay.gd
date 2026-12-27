class_name CombatOverlay
extends Control
## Screen-space combat read-outs drawn over the 3D view:
##  * a reticle on the lock-on target;
##  * a red edge flash when the player is hit.
## Reads the scene, never changes it.

var camera: Camera3D
var lock_target: Node3D
var _hurt := 0.0
## Width of the red edge when hurt: a firefight, where hits come often and
## the aim display shows where from, uses a thin one.
var hurt_edge := 70.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func flash_hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta * 2.5)
	var some := busy()
	if some or _drawn:
		queue_redraw()
	_drawn = some


var _drawn := false


## Whether there is anything to show: a hurt edge or a lock.
func busy() -> bool:
	return _hurt > 0.0 or is_instance_valid(lock_target)


func _draw() -> void:
	if _hurt > 0.0:
		var r := get_rect()
		var c := Color(0.85, 0.08, 0.06, 0.45 * _hurt)
		var w := hurt_edge
		draw_rect(Rect2(0, 0, r.size.x, w), c)
		draw_rect(Rect2(0, r.size.y - w, r.size.x, w), c)
		draw_rect(Rect2(0, 0, w, r.size.y), c)
		draw_rect(Rect2(r.size.x - w, 0, w, r.size.y), c)
	if camera == null or not camera.is_inside_tree():
		return
	if lock_target and is_instance_valid(lock_target):
		var chest := lock_target.global_position + Vector3.UP * 1.2
		if not camera.is_position_behind(chest):
			var p := camera.unproject_position(chest)
			var t := Time.get_ticks_msec() / 1000.0
			var r := 26.0 + sin(t * 6.0) * 2.0
			for i in 4:
				var a0 := t * 1.5 + i * PI * 0.5
				draw_arc(p, r, a0, a0 + 0.9, 10, Color(1, 0.85, 0.5, 0.95), 3.0, true)
