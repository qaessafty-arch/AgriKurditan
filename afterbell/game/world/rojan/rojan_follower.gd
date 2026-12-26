class_name RojanFollower
extends RojanSoldier
## One of the player's own people (Roster) on the map. A soldier in all they
## see and do in a fight; between fights they keep near the player, at their
## pace, round what stands in the way, and low when the player is low.

const RUN := 1.95              ## times a soldier's pace, to catch up
const FIGHT_LEASH := 60.0      ## how far from the player they will chase
const FEEL := 1.5              ## metres ahead they feel for a wall

var recruit := ""
var lead: Node3D               ## who they follow
var holding := false           ## told to stay where they are
var _way_t := 0.0


func enlist(id: String, p_lead: Node3D, at: Vector3, p_level: String) -> RojanFollower:
	recruit = id
	lead = p_lead
	var skills: Array = RecruitsRojan.PEOPLE[id].skills
	setup("peshmerga", "rifleman", p_level, at, -at.direction_to(p_lead.global_position), hash(id))
	place = "squad"
	if skills.has("marksman"):
		_lv = _lv.duplicate()
		_lv.spread = float(_lv.spread) * 0.6
		_lv.sight = float(_lv.sight) * 1.2
	if skills.has("steady_hands"):
		_lv = _lv.duplicate()
		_lv.aim = float(_lv.aim) * 0.8
	name = "Squad_%s" % id
	return self


func _ready() -> void:
	super()
	model.outfit_variant = str(RecruitsRojan.PEOPLE[recruit].look)
	model.head = FieldClothes.others_head(side, int(model.outfit_variant))


func _physics_process(delta: float) -> void:
	if state in [State.IDLE, State.PATROL] and lead and is_instance_valid(lead):
		var low: bool = lead.get(&"crouching") == true and not holding
		if low != crouching and tactics.pinned <= 0.0 and health >= max_health * 0.5:
			_set_crouch(low)
	super(delta)


## Within reach of whoever they follow, not of a post.
func _home_ok(p: Vector3) -> bool:
	var from := post if holding or lead == null or not is_instance_valid(lead) else lead.global_position
	return Vector2(p.x - from.x, p.z - from.z).length() < FIGHT_LEASH


func _walk_to(p: Vector3, pace: float) -> Vector3:
	var far := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	if state == State.IDLE:
		pace = RUN if far > 13.0 else (1.15 if far > 4.0 else 0.6)
	var step := super(p, pace)
	return _round(step) if step.length() > 0.1 else step


## Along a wall instead of through it. Only near the player, where there is
## anything solid to feel for.
func _round(step: Vector3) -> Vector3:
	var dir := step.normalized()
	var from := global_position + Vector3.UP * 0.9
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * FEEL, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty() or (hit.normal as Vector3).y > 0.6:
		return step
	var n := Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	var along_wall := dir - n * dir.dot(n)
	if along_wall.length() < 0.15:
		along_wall = n.cross(Vector3.UP)
	return (along_wall.normalized() + n * 0.25).normalized() * step.length()
