class_name RojanLens
extends CanvasLayer
## What a real camera adds (master brief, techniques 10 and 11): motion blur
## while driving, riding and turning fast, and sun rays past trees and ridges
## when the sun stands low. Under the HUD, in one pass (lens.gdshader).
##
## Off while aiming or fighting, with reduced motion, and on phones unless
## the player asks; "auto" gives it to high and ultra on a computer. When
## neither half has anything to show the pass is not drawn at all.

const MOST_TURN := 0.018       ## screens a frame
const RAYS := 0.34

var rojan: Rojan
var _rect: ColorRect
var _mat: ShaderMaterial
var _was := Basis.IDENTITY
var _rush := 0.0
var _rays := 0.0
var _turn := Vector2.ZERO


func setup(p_rojan: Rojan) -> RojanLens:
	rojan = p_rojan
	name = "Lens"
	layer = -1
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://world/rojan/lens.gdshader")
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)
	return self


static func allowed(key: String) -> bool:
	var v := str(Settings.get_value(key))
	return v == "on" or (v == "auto" and not Settings.as_phone and Settings.quality_at_least("high"))


func _process(delta: float) -> void:
	var p := rojan.player
	var cam := get_viewport().get_camera_3d()
	if p == null or cam == null or rojan.building:
		_rect.visible = false
		return
	_blur(p, cam, delta)
	_shafts(cam, delta)
	_rect.visible = _rays > 0.004 or _rush > 0.002 or _turn.length() > 0.0008
	if _rect.visible:
		_mat.set_shader_parameter(&"turn", _turn)
		_mat.set_shader_parameter(&"rush", _rush)
		_mat.set_shader_parameter(&"rays", _rays)
		_mat.set_shader_parameter(&"aspect", get_viewport().get_visible_rect().size.aspect())


func _blur(p: Player, cam: Camera3D, delta: float) -> void:
	var b := cam.global_basis
	var moved := _was.inverse() * -b.z        # where the view points now, as the last frame saw it
	_was = b
	var steady: bool = p.firearm.scoped or p.firearm.is_up() or not allowed("graphics/motion_blur") or Settings.get_value("ui/reduced_motion")
	var half := tan(deg_to_rad(cam.fov * 0.5)) * 2.0
	var t := Vector2(moved.x, -moved.y) / half if moved.z < -0.5 else Vector2.ZERO
	# a shutter open for half the frame, whatever the frame rate
	_turn = Vector2.ZERO if steady or t.length() > 0.25 else (t * 0.5 * clampf(0.0167 / maxf(delta, 0.001), 0.3, 1.0)).limit_length(MOST_TURN)
	var speed := 0.0
	if p.vehicle:
		speed = p.vehicle.linear_velocity.length() if p.vehicle is RigidBody3D else 0.0
	elif p.saddle.on:
		speed = Vector2(p.velocity.x, p.velocity.z).length()
	_rush = lerpf(_rush, 0.0 if steady else smoothstep(9.0, 34.0, speed) * 0.045, minf(1.0, delta * 3.0))


func _shafts(cam: Camera3D, delta: float) -> void:
	var want := 0.0
	var to_sun := rojan._sun.global_basis.z
	if allowed("graphics/sun_rays") and rojan._sun.light_energy > 0.05 and to_sun.y > 0.0 and WildAir.weather not in ["rain", "storm", "snow", "fog"]:
		var ahead := (-cam.global_basis.z).dot(to_sun)
		if ahead > 0.35:
			var at := cam.unproject_position(cam.global_position + to_sun * 1000.0) / get_viewport().get_visible_rect().size
			_mat.set_shader_parameter(&"sun", at)
			_mat.set_shader_parameter(&"ray_colour", rojan._sun.light_color)
			want = RAYS * strength(to_sun.y) * smoothstep(0.35, 0.7, ahead) * (1.0 - smoothstep(0.55, 0.9, maxf(absf(at.x - 0.5), absf(at.y - 0.5))))
	_rays = lerpf(_rays, want, minf(1.0, delta * 4.0))


## The lower the sun, the more air its light crosses.
static func strength(height: float) -> float:
	return (1.0 - smoothstep(0.25, 0.75, height)) * smoothstep(-0.02, 0.06, height)
