class_name PerfStats
extends RefCounted
## Turns the frame times of one stretch of play into the numbers a device
## test asks for. Pure, so it is tested without a device.

const JANK := 33.4            ## ms: a frame that misses 30 a second
const STUTTER := 100.0        ## ms: a hitch anyone sees
const SPIKE := 2.5            ## times the middle frame


## `ms` holds every frame's time in order. {} when there are none.
static func summary(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty():
		return {}
	var total := 0.0
	var jank := 0
	var stutter := 0
	for v in ms:
		total += v
		jank += int(v > JANK)
		stutter += int(v > STUTTER)
	var sorted := ms.duplicate()
	sorted.sort()
	var middle := sorted[sorted.size() / 2]
	var spikes := 0
	for v in ms:
		spikes += int(v > middle * SPIKE)
	# the slowest hundredth of the frames, as frames a second
	var worst := maxi(1, sorted.size() / 100)
	var slow := 0.0
	for i in worst:
		slow += sorted[sorted.size() - 1 - i]
	return {
		"frames": ms.size(), "seconds": total / 1000.0,
		"fps": 1000.0 * ms.size() / total,
		"low": 1000.0 * worst / slow,
		"middle_ms": middle, "worst_ms": sorted[-1],
		"jank": jank, "stutter": stutter, "spikes": spikes,
		"first": _fps_between(ms, 0.0, minf(60000.0, total * 0.5)),
		"last": _fps_between(ms, maxf(total - 60000.0, total * 0.5), total),
	}


## Frames a second between two moments (ms from the start).
static func _fps_between(ms: PackedFloat32Array, from: float, to: float) -> float:
	var t := 0.0
	var n := 0
	var span := 0.0
	for v in ms:
		t += v
		if t > from and t <= to + 0.01:
			n += 1
			span += v
	return 1000.0 * n / span if span > 0.0 else 0.0


## One place's lines in the report.
static func lines(place: String, s: Dictionary) -> String:
	if s.is_empty():
		return "%s: no frames recorded" % place
	return "\n".join(["%s (%d s)" % [place, roundi(s.seconds)],
		"  average %.1f fps, slowest 1%% %.1f fps" % [s.fps, s.low],
		"  middle frame %.1f ms, worst %.0f ms" % [s.middle_ms, s.worst_ms],
		"  over 33 ms: %d, over 100 ms: %d, spikes: %d of %d frames" % [s.jank, s.stutter, s.spikes, s.frames],
		"  first minute %.1f fps, last minute %.1f fps" % [s.first, s.last]])
