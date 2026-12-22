class_name RojanFolk
extends Node3D
## The people of a village: they stand by their doors, talk by the well and
## walk the lanes. Scenery only: no team, no body to hit, the soldiers do
## not see them, and each player's machine moves its own (nothing is sent
## in co-op). They work only near the player and go in after dark.

const NEAR := 140.0
const SPEED := 1.25
const HOURS := Vector2(5.5, 20.5)

var people: Array[Node3D] = []
var terrain: RojanTerrain
var _walks: Array = []
var _spots: Array = []       ## [Vector2, facing, clip]
var _count := 0
var _side := ""
var _t := 0.0


## Remembers who lives here; nobody is made until someone comes near.
func setup(t: RojanTerrain, centre: Vector2, count: int, walks: Array, spots: Array) -> RojanFolk:
	terrain = t
	position = Vector3(centre.x, 0.0, centre.y)
	_count = count
	_walks = walks
	_spots = spots
	return self


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		var cam := get_viewport().get_camera_3d()
		var here := cam != null and Vector2(cam.global_position.x - position.x, cam.global_position.z - position.z).length() < NEAR
		var hour := float(Campaign.world.hour)
		visible = here and hour > HOURS.x and hour < HOURS.y
		if visible and people.size() < _count:
			_t = 0.05                # one a step, so arriving never hitches
			_add(people.size())
	if not visible:
		return
	for p in people:
		_step(p, delta)


func _add(i: int) -> void:
	var p := Node3D.new()
	p.name = "Villager_%d" % i
	var model := CharacterModel.new()
	model.outfit = "villager"
	model.outfit_variant = str(i % FieldClothes.LOOKS)
	p.add_child(model)
	add_child(p)
	var an := PlayerAnimator.new()
	p.add_child(an)
	an.setup(model)
	p.set_meta("animator", an)
	if i % 2 == 0 and not _walks.is_empty():
		var walk: PackedVector2Array = _walks[(i / 2) % _walks.size()]
		p.set_meta("walk", walk)
		p.set_meta("leg", 1 + i % (walk.size() - 1))
		p.set_meta("dir", 1)
		p.set_meta("rest", 0.0)
		_place(p, walk[i % (walk.size() - 1)])
	elif not _spots.is_empty():
		var spot: Array = _spots[(i / 2) % _spots.size()]
		_place(p, spot[0])
		p.rotation.y = spot[1]
		an.set_idle(spot[2])
	people.append(p)


func _place(p: Node3D, q: Vector2) -> void:
	p.position = Vector3(q.x - position.x, terrain.height(q.x, q.y), q.y - position.z)


func _step(p: Node3D, delta: float) -> void:
	var an: PlayerAnimator = p.get_meta("animator")
	var speed := 0.0
	if p.has_meta("walk"):
		var rest: float = p.get_meta("rest")
		if rest > 0.0:
			p.set_meta("rest", rest - delta)
		else:
			speed = SPEED
			var walk: PackedVector2Array = p.get_meta("walk")
			var leg: int = p.get_meta("leg")
			var q := Vector2(p.position.x + position.x, p.position.z + position.z)
			var to := walk[leg] - q
			if to.length() < 0.3:
				var dir: int = p.get_meta("dir")
				if leg + dir < 0 or leg + dir >= walk.size():
					dir = -dir
					p.set_meta("dir", dir)
					p.set_meta("rest", randf_range(4.0, 11.0))
				p.set_meta("leg", leg + dir)
			else:
				_place(p, q + to.normalized() * minf(SPEED * delta, to.length()))
				p.rotation.y = lerp_angle(p.rotation.y, atan2(to.x, to.y), minf(1.0, delta * 5.0))
	an.update_locomotion(speed, true, 0.0)
