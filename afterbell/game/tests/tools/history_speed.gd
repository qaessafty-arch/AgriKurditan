extends Node3D
## A chapter's speed test from the command line: --chapter=dimdim [--phone] [--states=siege,rain].
## On a machine without a graphics card only the counts mean anything.
var building := true
var args := {}


func shot_setup(p_args: Dictionary) -> void:
	args = p_args


func _ready() -> void:
	await get_tree().process_frame
	if args.has("phone"):
		Settings.as_phone = true
	HistorySave.enter = str(args.get("chapter", "dimdim"))
	var era: EraScene = (load(EraScene.SCENE_PATH) as PackedScene).instantiate()
	era._args = {"state": HistoryBook.chapter(HistorySave.enter).opens}
	add_child(era)
	while era.building:
		await get_tree().process_frame
	var t := HistoryPerfTest.new().setup(era)
	t.settle = 1.0
	t.seconds = float(args.get("seconds", "12"))
	if args.has("states"):
		t._states = Array(str(args.states).split(","))
	era.add_child(t)
	while t.report == "":
		await get_tree().process_frame
	building = false
