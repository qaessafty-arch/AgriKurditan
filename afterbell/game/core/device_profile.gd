class_name DeviceProfile
extends RefCounted
## Picks a starting graphics setup from what the device is, so one budget
## is not forced on every machine (owner decision, 2026-12-21): a weak
## phone gets the low preset and a lower render scale, a flagship phone
## (for example a Samsung S25 Ultra, Adreno 830, 12 GB) gets the high
## preset, and a PC with its own graphics card gets ultra.
##
## Pure rules: `classify` reads a plain dictionary, so the tests feed it
## any device. `probe` fills that dictionary from the engine. Settings uses
## the result only on a first run, before the player has chosen a quality
## preset; the player's own choice always wins afterwards.

## Profile -> starting values for the settings it covers.
const PRESETS := {
	"android_low": {"graphics/quality": "low", "graphics/resolution_scale": 0.7, "graphics/fps_cap": 30},
	"android_mid": {"graphics/quality": "medium", "graphics/resolution_scale": 0.8, "graphics/fps_cap": 60, "graphics/keep_cool": true},
	"android_high": {"graphics/quality": "high", "graphics/resolution_scale": 0.9, "graphics/fps_cap": 60, "graphics/keep_cool": true},
	"pc_low": {"graphics/quality": "low", "graphics/mode": "standard", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60},
	"pc_mid": {"graphics/quality": "medium", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60},
	"pc_high": {"graphics/quality": "high", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60},
	"pc_ultra": {"graphics/quality": "ultra", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60},
}

## The sets a player can pick by name (Settings, "Graphics profile"). The land,
## the animals and the rules are the same in all of them; what differs is how
## far and how finely it is drawn. "mobile" is for strong phones of the Galaxy
## S25's kind: high quality, a slightly smaller picture, no blur or rays, and
## FramePace to keep it from running hot.
const PROFILES := {
	"ultra": {"graphics/quality": "ultra", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60, "graphics/motion_blur": "auto", "graphics/sun_rays": "auto", "graphics/keep_cool": false},
	"high": {"graphics/quality": "high", "graphics/resolution_scale": 1.0, "graphics/fps_cap": 60, "graphics/motion_blur": "auto", "graphics/sun_rays": "auto", "graphics/keep_cool": false},
	"medium": {"graphics/quality": "medium", "graphics/resolution_scale": 0.9, "graphics/fps_cap": 60, "graphics/motion_blur": "off", "graphics/sun_rays": "off", "graphics/keep_cool": true},
	"low": {"graphics/quality": "low", "graphics/resolution_scale": 0.7, "graphics/fps_cap": 30, "graphics/motion_blur": "off", "graphics/sun_rays": "off", "graphics/keep_cool": true},
	"mobile": {"graphics/quality": "high", "graphics/resolution_scale": 0.85, "graphics/fps_cap": 60, "graphics/motion_blur": "off", "graphics/sun_rays": "off", "graphics/keep_cool": true},
}
const IN_PROFILE := ["graphics/quality", "graphics/resolution_scale", "graphics/fps_cap", "graphics/motion_blur", "graphics/sun_rays", "graphics/keep_cool"]

## Readable names for the log and the settings screen.
const NAMES := {
	"android_low": "Android, entry level",
	"android_mid": "Android, mid range",
	"android_high": "Android, flagship",
	"pc_low": "PC, software or very old graphics",
	"pc_mid": "PC, integrated graphics",
	"pc_high": "PC, graphics card",
	"pc_ultra": "PC, graphics card and 16 GB or more",
}


## What the engine says about this device: {mobile, ram_gb, cores, gpu, type}.
## `type` is a RenderingDevice.DeviceType (discrete, integrated, CPU...).
static func probe() -> Dictionary:
	var mem := OS.get_memory_info()
	return {
		"mobile": OS.has_feature("mobile"),
		"ram_gb": float(mem.get("physical", 0)) / 1073741824.0,
		"cores": OS.get_processor_count(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"type": int(RenderingServer.get_video_adapter_type()),
	}


## The profile key (a key of PRESETS) for a device description.
static func classify(info: Dictionary) -> String:
	var ram := float(info.get("ram_gb", 0.0))
	var gpu := str(info.get("gpu", ""))
	if bool(info.get("mobile", false)):
		var tier := mobile_gpu_tier(gpu)
		if ram > 0.0 and ram < 4.5:
			return "android_low"   # 4 GB phones run out of memory first
		if tier == "high" and (ram <= 0.0 or ram >= 7.0):
			return "android_high"
		if tier == "low":
			return "android_low"
		if tier == "unknown":
			return "android_mid" if ram >= 5.0 else "android_low"
		return "android_mid"
	var type := int(info.get("type", RenderingDevice.DEVICE_TYPE_OTHER))
	var lower := gpu.to_lower()
	if type == RenderingDevice.DEVICE_TYPE_CPU or lower.contains("llvmpipe") or lower.contains("swiftshader") \
			or lower.contains("lavapipe") or lower.contains("microsoft basic"):
		return "pc_low"
	if type == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
		return "pc_ultra" if ram >= 15.0 else "pc_high"
	if type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
		return "pc_mid"
	# virtual or unknown adapters: trust the name of the big vendors' cards
	if lower.contains("geforce") or lower.contains("rtx") or lower.contains("radeon rx") or lower.contains("arc a"):
		return "pc_high"
	return "pc_mid"


## "high", "mid", "low" or "unknown" for a phone GPU, by its marketing name.
## Thresholds: Adreno 730+ and Immortalis / Mali-G71x+ / Xclipse are the
## flagship chips of 2022 and later; Adreno 6xx below 650, Mali-G5x and
## PowerVR are entry level.
static func mobile_gpu_tier(gpu: String) -> String:
	var g := gpu.to_lower()
	var n := _number_after(g, "adreno")
	if n > 0:
		if n >= 730:
			return "high"
		if n >= 640:
			return "mid"   # Adreno 640-725
		return "low"
	if g.contains("immortalis") or g.contains("xclipse"):
		return "high"
	if g.contains("mali"):
		var m := _number_after(g, "mali-g")
		if m >= 710:
			return "high"
		if m >= 68 and m < 100 or m >= 610:
			return "mid"   # G68, G76-G78 and G610-G615
		return "low"       # G31-G57 and older
	if g.contains("powervr"):
		return "low"
	return "unknown"


## The first whole number after `word` in `s` (0 when there is none).
static func _number_after(s: String, word: String) -> int:
	var at := s.find(word)
	if at < 0:
		return 0
	var digits := ""
	for i in range(at + word.length(), s.length()):
		var c := s[i]
		if c >= "0" and c <= "9":
			digits += c
		elif not digits.is_empty():
			break
	return int(digits) if not digits.is_empty() else 0
