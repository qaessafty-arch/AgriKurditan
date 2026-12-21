extends TestCase
## DeviceProfile: one graphics budget is not forced on every device. Weak
## phones start low, flagship phones high, PCs with a graphics card ultra;
## the choice is made once, and only when the player has not chosen.

const S25_ULTRA := {"mobile": true, "ram_gb": 11.2, "cores": 8, "gpu": "Adreno (TM) 830", "type": RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU}

var _saved := {}
var _path := ""


func before_each() -> void:
	_path = Settings.path
	for key: String in ["graphics/quality", "graphics/resolution_scale", "graphics/fps_cap"]:
		_saved[key] = Settings.get_value(key)
	Settings.path = "user://test_device_profile.cfg"


func after_each() -> void:
	for key: String in _saved:
		Settings._values[key] = _saved[key]
	Settings.apply()
	Settings.path = _path
	Settings.detected_profile = ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_device_profile.cfg"))


func test_phones_by_gpu_and_memory() -> void:
	assert_eq(DeviceProfile.classify(S25_ULTRA), "android_high", "Samsung S25 Ultra (Adreno 830, 12 GB): flagship")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 7.4, "gpu": "Mali-G715-Immortalis MC11"}), "android_high", "Immortalis, 8 GB: flagship")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 7.5, "gpu": "Adreno (TM) 642L"}), "android_mid", "Adreno 642L, 8 GB: mid range")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 5.6, "gpu": "Mali-G68 MC4"}), "android_mid", "Mali-G68, 6 GB: mid range")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 3.7, "gpu": "Mali-G57 MC2"}), "android_low", "Mali-G57, 4 GB: entry level")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 3.6, "gpu": "Adreno (TM) 830"}), "android_low", "a fast GPU with 4 GB still runs out of memory first")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 3.0, "gpu": "PowerVR Rogue GE8320"}), "android_low", "PowerVR: entry level")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 8.0, "gpu": "Some Future GPU"}), "android_mid", "unknown GPU, 8 GB: mid range")
	assert_eq(DeviceProfile.classify({"mobile": true, "ram_gb": 4.6, "gpu": ""}), "android_low", "unknown GPU, little memory: entry level")


func test_pcs_by_adapter_type() -> void:
	var rtx := {"mobile": false, "ram_gb": 31.8, "gpu": "NVIDIA GeForce RTX 4070", "type": RenderingDevice.DEVICE_TYPE_DISCRETE_GPU}
	assert_eq(DeviceProfile.classify(rtx), "pc_ultra", "graphics card, 32 GB: ultra")
	rtx.ram_gb = 7.9
	assert_eq(DeviceProfile.classify(rtx), "pc_high", "graphics card, 8 GB: high")
	assert_eq(DeviceProfile.classify({"mobile": false, "ram_gb": 15.7, "gpu": "Intel(R) Iris(R) Xe Graphics", "type": RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU}), "pc_mid", "integrated graphics: medium")
	assert_eq(DeviceProfile.classify({"mobile": false, "ram_gb": 64.0, "gpu": "llvmpipe (LLVM 17.0.6, 256 bits)", "type": RenderingDevice.DEVICE_TYPE_CPU}), "pc_low", "software rendering: low")
	assert_eq(DeviceProfile.classify({"mobile": false, "ram_gb": 16.0, "gpu": "AMD Radeon RX 6600", "type": RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU}), "pc_high", "a known card behind a virtual adapter: high")
	assert_eq(DeviceProfile.classify({}), "pc_mid", "nothing known: medium")


func test_every_profile_is_a_valid_setting() -> void:
	for profile: String in DeviceProfile.PRESETS:
		assert_true(DeviceProfile.NAMES.has(profile), "%s has a name" % profile)
		var values: Dictionary = DeviceProfile.PRESETS[profile]
		for key: String in values:
			assert_true(Settings.validate(key, values[key]) != null, "%s: %s = %s is valid" % [profile, key, values[key]])


func test_profile_sets_and_saves_the_graphics_settings() -> void:
	Settings.apply_device_profile("android_high")
	assert_eq(Settings.get_value("graphics/quality"), "high", "flagship phone: high preset")
	assert_near(float(Settings.get_value("graphics/resolution_scale")), 0.9, 0.001, "flagship phone: 90% render scale")
	assert_eq(Settings.detected_profile, "android_high", "the profile is remembered")
	var cfg := ConfigFile.new()
	assert_eq(cfg.load(Settings.path), OK, "settings saved")
	assert_eq(cfg.get_value("graphics", "quality", ""), "high", "the preset is saved, so it is chosen once")
	Settings.apply_device_profile("android_low")
	assert_eq(Settings.get_value("graphics/quality"), "low", "entry-level phone: low preset")
	assert_eq(Settings.get_value("graphics/fps_cap"), 30, "entry-level phone: 30 FPS cap")
	Settings.apply_device_profile("no_such_profile")
	assert_eq(Settings.get_value("graphics/quality"), "low", "an unknown profile changes nothing")


func test_headless_runs_keep_the_defaults() -> void:
	# the test runner is headless: Settings must not have picked a profile
	assert_eq(DisplayServer.get_name(), "headless", "tests run headless")
	assert_eq(Settings.detected_profile, "", "no profile picked without a display")
