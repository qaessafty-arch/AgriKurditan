class_name RegionOcean
extends Node
## The open sea of a region (P1 ocean and coastline), kept out of region.gd:
##  - one WaterVolume over the whole sea, so the player swims anywhere off
##    the beach and can dive (PlayerTraversal); a current turns swimmers
##    back far out;
##  - the swell clock shared by the sea shader and the swimmer's bob;
##  - the underwater view: when the camera goes under, a blue-green fog
##    closes in, a tint covers the screen and the sound is muffled;
##  - splashes and bubbles where bodies cross the surface, and a wake
##    behind a swimmer (WaterFx);
##  - the HUD's swim buttons (DIVE / RISE) and breath meter;
##  - the surf sound, louder near the shore.

const UNDER_FOG := Color(0.05, 0.26, 0.3)
const UNDER_DENSITY := 0.14

var region: Node
var sea: WaterVolume
var under := false
var _saved := {}
var _tint: ColorRect
var _amb_under: AudioStreamPlayer
var _amb_shore: AudioStreamPlayer
var _lowpass_idx := -1
var _was_swimming := false
var _was_head_under := false
var _bubble_t := 0.0
var _wake_d := 0.0
## Wake beats made (tests).
var wakes := 0


func setup(p_region: Node) -> void:
	region = p_region
	var b: RegionBuilder = region.builder
	var size := 900.0
	sea = WaterVolume.make(Vector3(0, RegionBuilder.SEA_LEVEL - 10.0, 0), Vector3(size, 20.0, size), false)
	sea.name = "Sea"
	sea.waves = true
	sea.ground_at = b.height_at
	add_child(sea)
	region.player.traversal.sea_limit = float(b.data.size) * 0.5 + 26.0
	# a full-screen tint under the HUD
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	_tint = ColorRect.new()
	_tint.color = Color(0.03, 0.28, 0.34, 0.32)
	_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint.visible = false
	cl.add_child(_tint)
	_amb_under = _loop(&"amb_underwater", -6.0)
	_amb_shore = _loop(&"amb_shore", -60.0)
	_amb_shore.play()


func _loop(id: StringName, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = &"SFX"
	a.stream = Sfx.stream(id)
	a.volume_db = db
	add_child(a)
	return a


func _process(delta: float) -> void:
	SeaWaves.advance(delta)
	var cam := get_viewport().get_camera_3d()
	if cam == null or region.player == null:
		return
	var in_vault: bool = region.vault != null and region.vault.inside
	var cp := cam.global_position
	var u := not in_vault and cp.y < RegionBuilder.SEA_LEVEL + sea.wave_at(cp) - 0.05
	if u != under:
		_set_under(u)
	if under:
		# region._apply_time rewrites the fog colour every frame
		var env: Environment = region._env
		env.fog_light_color = UNDER_FOG * (0.45 + 0.55 * clampf(env.ambient_light_energy, 0.0, 1.0))
	_update_swimmer(delta)
	_update_shore()


func _set_under(u: bool) -> void:
	under = u
	var env: Environment = region._env
	if u:
		_saved = {"fog_enabled": env.fog_enabled, "fog_density": env.fog_density,
			"fog_sky_affect": env.fog_sky_affect, "fog_height_density": env.fog_height_density}
		env.fog_enabled = true
		env.fog_density = UNDER_DENSITY
		env.fog_sky_affect = 1.0
		env.fog_height_density = 0.0
		_amb_under.play()
	else:
		for k: String in _saved:
			env.set(k, _saved[k])
		_amb_under.stop()
	_tint.visible = u
	_set_muffled(u)


## Muffles everything but the UI with a low-pass on the SFX bus.
func _set_muffled(on: bool) -> void:
	var bus := AudioServer.get_bus_index(&"SFX")
	if bus < 0:
		return
	if _lowpass_idx < 0:
		var f := AudioEffectLowPassFilter.new()
		f.cutoff_hz = 700.0
		AudioServer.add_bus_effect(bus, f)
		_lowpass_idx = AudioServer.get_bus_effect_count(bus) - 1
	AudioServer.set_bus_effect_enabled(bus, _lowpass_idx, on)


func _update_swimmer(delta: float) -> void:
	var p: Player = region.player
	var tr := p.traversal
	if p.mount_rider.riding():
		# in the saddle the mount's buttons stand; only the breath shows
		# (a sea mount under the water)
		_was_swimming = false
		var hu2 := p.mount_rider.rider_under()
		if hu2 != _was_head_under:
			splash(p.global_position + Vector3.UP * 1.5, 0.6)
		_was_head_under = hu2
		if hu2:
			_bubble_t -= delta
			if _bubble_t <= 0.0:
				_bubble_t = randf_range(0.6, 1.4)
				_bubbles(p.global_position + Vector3.UP * HEAD_OFFSET)
		region.hud.set_breath(tr.breath / PlayerTraversal.BREATH_MAX)
		return
	var sw := tr.swimming
	var hu := tr.head_under()
	var size := p.bulk()
	if sw != _was_swimming and sw:
		splash(p.global_position + Vector3.UP * 1.1, size)
	if hu != _was_head_under:
		splash(p.global_position + Vector3.UP * 1.5, 0.5 * size)
	# A wake while swimming at the surface: a beat per ~0.8 m travelled.
	if sw and not hu:
		var v := Vector2(p.velocity.x, p.velocity.z).length()
		_wake_d += v * delta
		if _wake_d >= 0.8 * size:
			_wake_d = 0.0
			var at := p.global_position
			WaterFx.wake(self, Vector3(at.x, RegionBuilder.SEA_LEVEL + sea.wave_at(at), at.z), p.velocity, size)
			wakes += 1
	_was_swimming = sw
	_was_head_under = hu
	if hu:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			_bubble_t = randf_range(0.6, 1.4)
			_bubbles(p.global_position + Vector3.UP * HEAD_OFFSET)
	region.hud.set_swim("dive" if tr.diving else ("surface" if sw else ""), tr.breath / PlayerTraversal.BREATH_MAX)


const HEAD_OFFSET := 1.6


## Surf gets louder on the beach and fades inland and far out at sea.
func _update_shore() -> void:
	var p: Vector3 = region.player.global_position
	var g: float = region.builder.height_at(p.x, p.z)
	var near := 1.0 - clampf(absf(g - 0.5) / 6.0, 0.0, 1.0)
	_amb_shore.volume_db = lerpf(-40.0, -9.0, near) - (12.0 if under else 0.0)


## A burst of spray and a ring on the surface; bigger `scale` for bigger
## bodies (a giant or a creature throws a bigger splash). See WaterFx.
func splash(at: Vector3, scale := 1.0) -> void:
	WaterFx.splash(self, Vector3(at.x, RegionBuilder.SEA_LEVEL + sea.wave_at(at), at.z), scale)


func _bubbles(at: Vector3) -> void:
	var cp := CPUParticles3D.new()
	cp.one_shot = true
	cp.amount = 6
	cp.lifetime = 1.6
	cp.explosiveness = 0.6
	cp.direction = Vector3.UP
	cp.spread = 15.0
	cp.initial_velocity_min = 0.8
	cp.initial_velocity_max = 1.4
	cp.gravity = Vector3(0, 0.6, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.04
	sm.height = 0.08
	sm.radial_segments = 6
	sm.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.97, 1.0, 0.6)
	sm.material = m
	cp.mesh = sm
	add_child(cp)
	cp.global_position = at
	cp.emitting = true
	get_tree().create_timer(2.0).timeout.connect(cp.queue_free)


func _exit_tree() -> void:
	if under and region and region._env:
		_set_under(false)
	var bus := AudioServer.get_bus_index(&"SFX")
	if _lowpass_idx >= 0 and bus >= 0 and _lowpass_idx < AudioServer.get_bus_effect_count(bus):
		AudioServer.remove_bus_effect(bus, _lowpass_idx)
	_lowpass_idx = -1
