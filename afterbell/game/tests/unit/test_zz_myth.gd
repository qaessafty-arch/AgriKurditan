extends TestCase
## The mythic creatures: detailed CC-BY models wrapped in an aura. Each
## must load with its clips, glow, fight with or without an attack clip,
## threaten before it charges, die without a death clip, live in its
## realm and be credited.

const MYTH := ["magma_hound", "shade_hound", "minotaur", "rime_hound", "pegasus", "ember_drake"]

var _root: Node3D


class Prey extends CharacterBody3D:
	var team := &"player"
	var hits := 0
	var traversal := {"swimming": false}
	func _ready() -> void:
		add_to_group(&"player")
	func is_alive() -> bool:
		return true
	func take_hit(_hit: Hit) -> bool:
		hits += 1
		return true


func before_each() -> void:
	Campaign.new_campaign()
	Reactions.reset()
	_root = Node3D.new()
	add_child(_root)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(120, 1, 120)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(0, -0.5, 0)
	_root.add_child(body)


func after_each() -> void:
	Settings.set_value("graphics/quality", "medium", false)
	if is_instance_valid(_root):
		_root.queue_free()
	Reactions.reset()
	Campaign.new_campaign()
	await frames(2)


func _flat(_x: float, _z: float) -> float:
	return 0.0


func _make(sp: String, at: Vector3) -> Creature:
	var c := Creature.make(sp)
	c.ground_at = _flat
	c.home = at
	_root.add_child(c)
	c.global_position = at
	return c


func _prey(at: Vector3) -> Prey:
	var p := Prey.new()
	_root.add_child(p)
	p.global_position = at
	return p


func test_every_myth_loads_with_its_clips_and_aura() -> void:
	Settings.set_value("graphics/quality", "medium", false)
	for sp: String in MYTH:
		assert_true(Creature.SPECIES.has(sp), "%s exists" % sp)
		var c := _make(sp, Vector3(0, 0.1 if Creature.SPECIES[sp].medium == "land" else 8.0, 0))
		assert_true(c.anim != null and c.has_clip("idle") and c.has_clip("move"), "%s has idle and move clips" % sp)
		assert_true(c.aura != null, "%s has an aura" % sp)
		var meshes := c.model.find_children("*", "MeshInstance3D", true, false)
		assert_true(meshes.size() > 0, "%s has meshes" % sp)
		var surfaces := 0
		var glowing := 0
		for mi: MeshInstance3D in meshes:
			for s in mi.get_surface_override_material_count():
				surfaces += 1
				var m := mi.get_surface_override_material(s)
				if m and m.next_pass == c.aura:
					glowing += 1
		assert_true(surfaces > 0 and glowing == surfaces, "%s: every surface glows (%d/%d)" % [sp, glowing, surfaces])
		assert_true(c.motes != null, "%s gives off motes on medium" % sp)
		# the aura shell is a few centimetres, whatever units the mesh uses
		var unit := (c.global_transform.affine_inverse() * (meshes[0] as Node3D).global_transform).basis.get_scale().x
		var grow_m := float(c.aura.get_shader_parameter("grow")) * unit
		assert_between(grow_m, 0.005, 0.06, "%s: aura shell %.3f m" % [sp, grow_m])
		# the model is creature-sized, not a speck or a giant: measured on its
		# posed bones (a skinned mesh's own box ignores the skeleton's scale)
		var skel := c.model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for b in skel.get_bone_count():
			var at := skel.global_transform * skel.get_bone_global_pose(b).origin - c.global_position
			lo = lo.min(at)
			hi = hi.max(at)
		var size := maxf(hi.x - lo.x, maxf(hi.y - lo.y, hi.z - lo.z))
		assert_between(size, 0.6, 9.0, "%s is %.2f m across" % [sp, size])
		c.queue_free()
	await frames(2)


func test_no_motes_on_low_quality() -> void:
	Settings.set_value("graphics/quality", "low", false)
	var c := _make("magma_hound", Vector3(0, 0.1, 0))
	assert_true(c.aura != null, "the rim still glows on low")
	assert_true(c.motes == null, "but no particles")


func test_a_hound_roars_before_it_charges() -> void:
	var h := _make("shade_hound", Vector3(0, 0.1, 0))
	await physics_frames(10)
	var p := _prey(Vector3(9, 0.1, 0))
	var roared := false
	var start := h.global_position
	var moved_while_roaring := 0.0
	for i in 400:
		await physics_frames(1)
		if h.anim_key == "roar":
			roared = true
			moved_while_roaring = maxf(moved_while_roaring, Vector2(h.global_position.x - start.x, h.global_position.z - start.z).length())
		if p.hits > 0:
			break
	assert_true(roared, "it roars when it spots its prey")
	assert_true(moved_while_roaring < 1.0, "and holds its ground while roaring (%.2f m)" % moved_while_roaring)
	assert_true(p.hits > 0, "then it charges and bites")


func test_a_myth_without_an_attack_clip_still_charges_and_hits() -> void:
	var m := _make("minotaur", Vector3(0, 0.1, 0))
	assert_false(m.has_clip("attack"), "the minotaur has no attack clip")
	await physics_frames(10)
	var p := _prey(Vector3(7, 0.1, 0))
	for i in 400:
		await physics_frames(1)
		if p.hits > 0:
			break
	assert_true(p.hits > 0, "it gores its prey anyway (%d)" % p.hits)


func test_pegasus_only_answers_a_blow() -> void:
	var g := _make("pegasus", Vector3(0, 11.0, 0))
	g.home = Vector3.ZERO
	var p := _prey(Vector3(3, 0.1, 0))
	await physics_frames(60)
	assert_true(g.target == null, "a grazing pegasus ignores you")
	g.take_hit(Hit.make(5.0, Hit.Kind.LIGHT, p))
	assert_true(g.target == p, "until you strike it")


func test_myths_without_a_death_clip_topple_and_fade() -> void:
	var src := _prey(Vector3(30, 0.1, 30))
	var m := _make("magma_hound", Vector3(0, 0.1, 0))
	assert_false(m.has_clip("death"), "no death clip")
	await physics_frames(5)
	m.take_hit(Hit.make(9999.0, Hit.Kind.HEAVY, src))
	assert_false(m.is_alive(), "it dies")
	await physics_frames(90)
	assert_true(absf(m._roll) > 1.2, "it topples onto its side (roll %.2f)" % m._roll)
	assert_true(m.motes == null or not m.motes.emitting, "its motes go out")


func test_every_realm_has_its_myths() -> void:
	var placed := {}
	for id: String in ["ash", "greece", "echo", "frost"]:
		var data: Dictionary = RegionData.region(id)
		var wl: Dictionary = data.get("wildlife", {})
		for e: Array in wl.get("myth", []):
			assert_true(Creature.SPECIES.has(e[0]), "%s: %s is a species" % [id, e[0]])
			placed[e[0]] = true
	for sp: String in MYTH:
		assert_true(placed.has(sp), "%s lives somewhere" % sp)


func test_every_artist_is_credited() -> void:
	var txt := FileAccess.get_file_as_string("res://assets/creatures/myth/CREDITS.txt")
	var screen := str(TitleCredits.CREDITS)
	for who: String in ["Yury Misiyuk", "Mateus Schwaab", "Batuhan13", "DM-913"]:
		assert_true(txt.contains(who), "CREDITS.txt names %s" % who)
		assert_true(screen.contains(who), "the Credits screen names %s" % who)
	assert_true(txt.contains("CC-BY 4.0") or txt.contains("CC BY 4.0"), "with the licence")
