class_name CombatOverlay
extends Control
## Screen-space combat read-outs drawn over the 3D view:
##  * health bars over Hollows that are hurt or locked on (fade when idle);
##  * a reticle on the lock-on target;
##  * a red edge flash when the player is hit.
## Reads the scene, never changes it.

var camera: Camera3D
var lock_target: Node3D
var _hurt := 0.0
## Width of the red edge when hurt: a firefight, where hits come often and
## the aim display shows where from, uses a thin one.
var hurt_edge := 70.0
var _seen := {}   # hollow -> seconds since last damage (for fading)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func flash_hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta * 2.5)
	for k in _seen.keys():
		if not is_instance_valid(k):
			_seen.erase(k)
		else:
			_seen[k] += delta
	var some := busy()
	if some or _drawn:
		queue_redraw()
	_drawn = some


var _drawn := false


## Whether there is anything to show: a hurt edge, a lock, or story foes.
func busy() -> bool:
	return _hurt > 0.0 or is_instance_valid(lock_target) or get_tree().get_first_node_in_group(&"hollow") != null


func note_damage(n: Node3D) -> void:
	_seen[n] = 0.0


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
	for n in get_tree().get_nodes_in_group(&"hollow"):
		var h := n as Hollow
		if not h.is_alive() or not h.can_process():
			continue
		var locked := h == lock_target
		var age: float = _seen.get(h, 99.0)
		var alpha := 1.0 if locked else clampf(1.0 - (age - 3.0) / 0.6, 0.0, 1.0)
		if alpha <= 0.0 and h.health >= Hollow.MAX_HEALTH:
			continue
		var head := h.global_position + Vector3.UP * 2.25
		if camera.is_position_behind(head) or camera.global_position.distance_to(head) > 22.0:
			continue
		var p := camera.unproject_position(head)
		var w := 70.0
		var frac := h.health / Hollow.MAX_HEALTH
		draw_rect(Rect2(p.x - w * 0.5 - 2, p.y - 2, w + 4, 10), Color(0, 0, 0, 0.55 * alpha))
		draw_rect(Rect2(p.x - w * 0.5, p.y, w * frac, 6), Color(0.78, 0.4, 1.0, alpha))
		if h.state == Hollow.State.WINDUP:
			draw_circle(p + Vector2(0, -12), 5.0, Color(1.0, 0.45, 0.25, alpha))
	if lock_target and is_instance_valid(lock_target):
		var chest := lock_target.global_position + Vector3.UP * 1.2
		if not camera.is_position_behind(chest):
			var p := camera.unproject_position(chest)
			var t := Time.get_ticks_msec() / 1000.0
			var r := 26.0 + sin(t * 6.0) * 2.0
			for i in 4:
				var a0 := t * 1.5 + i * PI * 0.5
				draw_arc(p, r, a0, a0 + 0.9, 10, Color(1, 0.85, 0.5, 0.95), 3.0, true)
