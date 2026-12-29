class_name HistoryArchive
extends HistoryWalk
## The archive the twelve chapters are entered from (ArchivePlace): the player
## walks along the wall as themselves, today, reads, and is asked before every
## journey. Leaving a chapter brings them back in front of its niche.

const SCENE_PATH := "res://scenes/history/archive.tscn"

var place: ArchivePlace
var light: EraLight
var plate: HistoryPlate
var _layer: CanvasLayer
var _args := {}


## Screenshot hook: --plate=dimdim, --codex=dimdim, --at=x,y,z --turn=degrees
func shot_setup(args: Dictionary) -> void:
	_args = args


func _ready() -> void:
	LoadPacer.build_for(self)
	if LoadPacer.on:
		process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	RideMount.terrain = null
	light = EraLight.new()
	add_child(light)
	RojanPreload.start(FieldClothes.files() + FaceKit.files(PersonLook.read(Net.profile.person)))
	place = ArchivePlace.new()
	add_child(place)
	place.progressed.connect(func(p: float) -> void: progress = 0.9 * p)
	await place.build()
	await RojanPreload.ready([])
	light.put(float(_args.get("hour", "16.4")), str(_args.get("weather", "clear")))
	# under a roof of pale concrete the sky's blue is mostly given back warm
	light.env.ambient_light_sky_contribution = 0.35
	light.env.ambient_light_color = Color(0.88, 0.86, 0.84)
	_make_player(["villager", str(Net.profile.outfit), ""], str(Net.profile.person))
	for i in HistoryBook.ORDER.size():
		var id: String = HistoryBook.ORDER[i][0]
		var it := Interactable.create("Read", 1.7)
		it.position = ArchivePlace.niche(i) + Vector3(0, 0, 1.2)
		it.interacted.connect(func(_p: Node) -> void: open(id))
		place.add_child(it)
	for v: Array in [[-11.0, 1.2, 180, "0"], [15.5, -3.4, 175, "1"], [17.0, -3.2, 190, "2"]]:
		var p := EraPerson.new()
		p.dress("visitor", Vector3(v[0], ArchivePlace.GROUND, v[1]), deg_to_rad(v[2]), ["villager", v[3], ""])
		p.silent = true
		place.add_child(p)
	for i in 2:
		await get_tree().physics_frame
	_arrive()
	RojanPreload.finish()
	progress = 1.0
	building = false
	process_mode = Node.PROCESS_MODE_INHERIT
	free_mouse(false)
	goal("Walk along the wall and choose a chapter")
	if _args.has("plate"):
		open(str(_args.plate))
	elif _args.has("codex"):
		open(str(_args.codex))
		_open_pages(str(_args.codex))


## In front of the chapter just left, or at the hall's beginning.
func _arrive() -> void:
	var at := place.start()
	var yaw := PI * 0.5
	for i in HistoryBook.ORDER.size():
		if HistoryBook.ORDER[i][0] == HistorySave.enter:
			at = ArchivePlace.niche(i) + Vector3(0, 0, 4.0)
			yaw = PI
	if _args.has("at"):
		var v := str(_args.at).split_floats(",")
		at = Vector3(v[0], v[1], v[2])
		yaw = deg_to_rad(float(_args.get("turn", "180")))
	player.teleport_to(at + Vector3.UP * 0.12)
	player.facing = Vector3(sin(yaw), 0, cos(yaw))
	player.last_safe_position = player.global_position
	rig.yaw = yaw + PI
	rig.snap()


## Opens what stands under a niche.
func open(id: String) -> void:
	if _layer:
		return
	hold(true)
	_layer = CanvasLayer.new()
	_layer.layer = 29
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.build(Settings.get_value("ui/text_scale"))
	_layer.add_child(root)
	Lang.page(root)
	root.add_child(UITheme.dim())
	var saved: Dictionary = HistorySave.read().get(id, {})
	plate = HistoryPlate.new().setup(id, saved.get("state", {}))
	plate.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(plate)
	plate.closed.connect(close)
	plate.go.connect(_go.bind(id))
	plate.pages.connect(_open_pages.bind(id))


func close() -> void:
	if _layer:
		_layer.queue_free()
		_layer = null
		plate = null
		hold(false)


func _open_pages(id: String) -> void:
	var saved: Dictionary = HistorySave.read().get(id, {})
	# the archive itself always shows how sure things are and where they come from
	var known: Array = (saved.get("state", {}).get("pages", []) as Array) + ["clothes"]
	var page := HistoryCodex.new().setup(HistoryBook.chapter(id), known)
	var root := plate.get_parent() as Control
	root.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 40)
	plate.visible = false
	page.closed.connect(func() -> void:
		page.queue_free()
		plate.visible = true)


func _go(again: bool, id: String) -> void:
	if again:
		HistorySave.forget(id)
	HistorySave.enter = id
	SceneLoader.go(EraScene.SCENE_PATH, HistoryBook.row(id)[1])


func _toggle_pause() -> void:
	if _layer:
		close()
	else:
		super()


func _exit_tree() -> void:
	super()
	if building:
		LoadPacer.unwatch()
