class_name ColossusBoss
extends Boss
## Talos's bronze colossus on the Aegean shore: the Titan duel.
##
## Below HIDE_AT of its health the bronze hide closes: hits from a
## human-sized body deal HUMAN_FACTOR of their damage, a Titan's hits land
## in full. As the hide closes it sheds a lasting energy orb large enough
## to fill the bar, so the player can always rise for the finish. Without a
## Titan the fight still ends (slowly): nothing here can soft-lock.

signal hide_closed(boss: ColossusBoss)

const HIDE_AT := 0.35
const HUMAN_FACTOR := 0.1

var hide_closed_flag := false


func take_hit(hit: Hit) -> bool:
	if hide_closed_flag and not _from_titan(hit):
		hit.amount *= HUMAN_FACTOR
		hit.stagger = 0.0
		Sfx.play_at(&"sword_hit", global_position + Vector3.UP * 3.0, -4.0, 0.7)
	var ok := super(hit)
	if ok and not hide_closed_flag and health > 0.0 and health <= max_health * HIDE_AT:
		_close_hide()
	return ok


static func _from_titan(hit: Hit) -> bool:
	return hit.source is Player and (hit.source as Player).titan != null and (hit.source as Player).titan.is_giant()


func _close_hide() -> void:
	hide_closed_flag = true
	mat.set_shader_parameter("rim", Color(1.0, 0.78, 0.35))
	VFX.shockwave(get_parent(), global_position, Color(1.0, 0.7, 0.3), 8.0, 0.8)
	Reactions.blast(global_position, 9.0, 0.0, 1.2)
	Sfx.play_at(&"boss_roar", global_position + Vector3.UP * 3.0, 3.0, 0.6)
	Events.camera_shake_requested.emit(0.7)
	var orb := Pickup.drop(get_parent(), global_position + facing * 3.0, Pickup.Kind.ENERGY)
	orb.amount = 999.0
	orb.lasting = true
	orb.name = "TitanOrb"
	hide_closed.emit(self)
