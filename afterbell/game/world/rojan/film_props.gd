class_name FilmProps
extends Node3D
## What a film sets on the land for one of its shots (RojanFilm) and takes
## away again: the school board, and the man who writes on it.

var board: Node3D
var chalk: ChalkBoard
var man: SagaPerson
var hand: ChalkHand
var stick: MeshInstance3D
var _t := 0.0
var _time := 1.0


## The board at `at` ([place, east, south]), on the ground it stood on in
## the story. `time` is how long the shot is.
static func school(rojan: Rojan, at: Array, time: float) -> FilmProps:
	var f := FilmProps.new()
	f.name = "FilmProps"
	f._time = time
	rojan.add_child(f)
	var p: Vector2 = rojan.saga.stage.clear_ground(SagaRules.spot(at)) if rojan.saga else SagaRules.spot(at)
	f.position = rojan.terrain.ground(p)
	f.rotation.y = SagaStage._toward(at[0], p)
	f.board = SagaThings.make("board")
	f.add_child(f.board)
	f.chalk = f.board.get_node(^"ChalkBoard") as ChalkBoard
	var looks: Array = SagaRules.LOOKS["aras"]
	var stand := f.global_transform * Vector3(0.92, 0.0, 0.50)
	stand.y = rojan.terrain.height(stand.x, stand.z)
	f.man = SagaPerson.new().dress("aras", stand, f.rotation.y + PI + 0.28, looks)
	f.man.silent = true
	rojan.add_child(f.man)
	f.hand = ChalkHand.of(f.man.model)
	f.stick = MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = 0.006
	m.bottom_radius = 0.006
	m.height = 0.055
	m.radial_segments = 8
	m.material = SagaThings._colour(Color("e4e3da"), 0.95)
	f.stick.mesh = m
	f.add_child(f.stick)
	f.step(0.0)
	return f


## Where the camera stands for it: from (`k` 0) to (`k` 1), before the board
## and to the left, so the man does not hide what he writes.
func eye(k: float) -> Vector3:
	return global_transform * Vector3(-0.75, 1.62, 3.3).lerp(Vector3(-0.30, 1.50, 1.95), k)


func look() -> Vector3:
	return global_transform * Vector3(0.22, 1.30, 0.0)


func step(delta: float) -> void:
	_t += delta
	var k := clampf(_t / _time, 0.0, 1.0)
	chalk.show_answer(k)
	var at := board.global_transform * chalk.hand_at(k)
	var busy := k > 0.03 and k < ChalkBoard.WRITE.y + 0.04
	hand.at = at if busy else Vector3.INF
	stick.visible = busy and k > ChalkBoard.WRITE.x - 0.04
	stick.global_position = at + global_basis * Vector3(0.012, -0.006, 0.022)
	stick.basis = Basis.from_euler(Vector3(1.05, 0.0, 0.5))


func _exit_tree() -> void:
	if is_instance_valid(man):
		man.queue_free()
