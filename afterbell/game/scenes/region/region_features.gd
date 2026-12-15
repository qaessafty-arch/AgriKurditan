class_name RegionFeatures
extends Node
## The smaller placed things of an open region, kept out of region.gd:
## gather spots, quest clues (examine), dig spots (shown only while a dig
## step wants them), walled cisterns to swim in, climbable faces and
## one-time caches. Reads the region data keys gather, clues, digs,
## cisterns, climbs and caches (see world/regions/region_ash.gd).

var region: Node                  # the Region scene
var gatherables: Array[Gatherable] = []
var clues := {}                   # clue id -> Interactable
var digs := {}                    # dig id -> {it: Interactable, mound: Node3D, target: String}
var waters: Array[WaterVolume] = []
var climbs: Array[ClimbSurface] = []
var caches := {}                  # cache id -> Interactable


func setup(p_region: Node) -> void:
	region = p_region
	var d: Dictionary = region.data
	var b: RegionBuilder = region.builder
	for g: Array in d.get("gather", []):
		var it := Gatherable.make(str(g[0]), str(g[1]), Callable(region, "abs_hours"), int(g[3]), float(g[4]))
		add_child(it)
		it.global_position = b.ground(g[2])
		gatherables.append(it)
	for c: Array in d.get("clues", []):
		_place_clue(str(c[0]), str(c[1]), b.ground(c[2]), str(c[3]), str(c[4]))
	for dg: Array in d.get("digs", []):
		_place_dig(str(dg[0]), str(dg[1]), b.ground(dg[2]))
	for cs: Array in d.get("cisterns", []):
		_place_cistern(b, cs[0], cs[1], float(cs[2]))
	for cl: Array in d.get("climbs", []):
		var f: Vector2 = cl[3]
		var c := ClimbSurface.make(b.ground(cl[0]), float(cl[1]), float(cl[2]), Vector3(f.x, 0, f.y), true, _climb_color())
		add_child(c)
		climbs.append(c)
	for ch: Array in d.get("caches", []):
		_place_cache(str(ch[0]), b.ground(ch[1]) + Vector3.UP * float(ch[2]), ch[3])
	refresh()


## Clues and dig spots follow the quest log: call after quest changes.
func refresh() -> void:
	var ql := Campaign.quests
	var want := {}    # kind:target wanted by an active step
	for qid in ql.active_ids():
		var s := ql.current_step(qid)
		if s.type in ["examine", "dig"]:
			want["%s:%s" % [s.type, s.target]] = true
	for id: String in clues:
		var it: Interactable = clues[id]
		var seen := bool(Campaign.world.flags.get("clue:" + id, false))
		it.enabled = want.has("examine:" + str(it.get_meta("target"))) and not seen
		(it.get_meta("glint") as Node3D).visible = it.enabled
	for id: String in digs:
		var dg: Dictionary = digs[id]
		var on := want.has("dig:" + str(dg.target)) and not bool(Campaign.world.flags.get("dug:" + id, false))
		(dg.it as Interactable).enabled = on
		(dg.mound as Node3D).visible = on


func _place_clue(id: String, target: String, at: Vector3, prompt: String, line: String) -> void:
	var it := Interactable.create(prompt, 1.6)
	it.set_meta("target", target)
	add_child(it)
	it.global_position = at
	var glint := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.12
	sm.height = 0.24
	glint.mesh = sm
	glint.position.y = 0.9
	glint.material_override = DimensionBuilder._glow(Color(1.0, 0.85, 0.5), 3.0)
	it.add_child(glint)
	it.set_meta("glint", glint)
	it.interacted.connect(func(_p: Player) -> void:
		Campaign.world.flags["clue:" + id] = true
		await region._say([["", line]])
		await region._notify("examine", target, region._ctx())
		_after_quest())
	clues[id] = it


func _place_dig(id: String, target: String, at: Vector3) -> void:
	var it := Interactable.create("Dig here", 1.6)
	add_child(it)
	it.global_position = at
	var mound := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.9
	cm.height = 0.35
	mound.mesh = cm
	mound.position.y = 0.1
	mound.material_override = DimensionBuilder._plain(Color(0.35, 0.28, 0.22), 0.95)
	it.add_child(mound)
	it.interacted.connect(func(_p: Player) -> void:
		Campaign.world.flags["dug:" + id] = true
		Sfx.play_ui(&"pickup", -4.0)
		region.hud.toast("You dig up something wrapped in old cloth", 2.2)
		await region._notify("dig", target, region._ctx())
		_after_quest())
	digs[id] = {"it": it, "mound": mound, "target": target}


## Water `depth` deep inside walls built by AshKit, and a climbable patch
## on the outside of the south wall to get in.
func _place_cistern(b: RegionBuilder, at: Vector2, size: Vector2, depth: float) -> void:
	var g := b.ground(at)
	var w := WaterVolume.make(g + Vector3.UP * depth * 0.5, Vector3(size.x, depth, size.y))
	add_child(w)
	waters.append(w)
	var face_z := at.y + size.y * 0.5 + 0.8     # wall thickness 0.8
	var c := ClimbSurface.make(b.ground(Vector2(at.x, face_z)), 3.0, depth + 0.4, Vector3.BACK, true, _climb_color())
	add_child(c)
	climbs.append(c)


func _place_cache(id: String, at: Vector3, items: Dictionary) -> void:
	if bool(Campaign.world.flags.get("cache:" + id, false)):
		return
	var it := Interactable.create("Search", 1.4)
	add_child(it)
	it.global_position = at
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.8, 0.5, 0.5)
	box.mesh = bm
	box.position.y = 0.25
	box.material_override = DimensionBuilder._plain(Color(0.4, 0.28, 0.18), 0.8)
	it.add_child(box)
	it.interacted.connect(func(_p: Player) -> void:
		Campaign.world.flags["cache:" + id] = true
		var got: Array[String] = []
		for k: String in items:
			var n := Campaign.satchel.add(k, int(items[k]))
			if n > 0:
				got.append("%s x%d" % [String(Satchel.item(k).get("name", k)), n])
		Events.satchel_changed.emit()
		Sfx.play_ui(&"pickup", -4.0)
		region.hud.toast("Found: " + (", ".join(got) if not got.is_empty() else "nothing you can carry"), 2.4)
		caches.erase(id)
		it.queue_free()
		Campaign.save_to_disk())
	caches[id] = it


func _after_quest() -> void:
	refresh()
	region._refresh_objective()
	region._refresh_markers()
	Campaign.save_to_disk()


func _climb_color() -> Color:
	return Color(str((region.data.get("palette", {}) as Dictionary).get("climb", "3f5a2a")))
