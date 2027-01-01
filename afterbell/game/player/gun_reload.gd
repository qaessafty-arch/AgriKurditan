class_name GunReload
extends RefCounted
## How each kind of gun is loaded: what the loading hand does, which way the
## muzzle goes and what is in the hand. Only the picture; how long a reload
## takes is Firearm.KINDS. All times are shares (0..1) of that reload.
##
##   magazine  the other hand changes the magazine, then the bolt is drawn
##   bolt      bolt open, rounds pressed down from above, bolt home
##   clip      the same without opening it: the last shot left it open
##   break     the barrels tip down, two shells go in, they snap shut
##   slide     a pistol: magazine from below, then the slide is drawn
##   cylinder  muzzle up to drop the cases, down to load, shut again

## hand: which one loads. path: [when, where]: 0 its own place on the gun,
## 1 where rounds go in, 2 the belt. tip: [when, radians the muzzle is up].
## work: [from, to, hand] of drawing the bolt or slide. carries: [from, to]
## the new rounds are in the hand; what: their size in metres.
const WAYS := {
	"magazine": {"hand": "l", "path": [[0.0, 0.0], [0.12, 1.0], [0.2, 1.0], [0.38, 2.0], [0.46, 2.0], [0.62, 1.0], [0.7, 1.0], [0.8, 0.0]],
		"tip": [[0.0, 0.0], [0.15, 0.22], [0.7, 0.22], [0.85, 0.0]], "work": [[0.78, 1.0, "r"]], "carries": [0.42, 0.66], "what": Vector3(0.026, 0.16, 0.06)},
	"bolt": {"hand": "r", "path": [[0.0, 0.0], [0.2, 0.0], [0.36, 2.0], [0.42, 2.0], [0.55, 1.0], [0.72, 1.0], [0.8, 0.0]],
		"tip": [[0.0, 0.0], [0.2, -0.1], [0.75, -0.1], [0.9, 0.0]], "work": [[0.0, 0.2, "r"], [0.78, 1.0, "r"]], "carries": [0.39, 0.7], "what": Vector3(0.012, 0.03, 0.07)},
	"clip": {"hand": "r", "path": [[0.0, 0.0], [0.22, 2.0], [0.3, 2.0], [0.46, 1.0], [0.68, 1.0], [0.78, 0.0]],
		"tip": [[0.0, 0.0], [0.2, -0.1], [0.7, -0.1], [0.85, 0.0]], "work": [[0.76, 1.0, "r"]], "carries": [0.26, 0.66], "what": Vector3(0.012, 0.03, 0.09)},
	"break": {"hand": "r", "path": [[0.0, 0.0], [0.14, 0.0], [0.32, 2.0], [0.4, 2.0], [0.55, 1.0], [0.68, 1.0], [0.8, 0.0]],
		"tip": [[0.0, 0.0], [0.16, -0.62], [0.74, -0.62], [0.86, 0.12], [1.0, 0.0]], "work": [], "carries": [0.36, 0.66], "what": Vector3(0.045, 0.022, 0.06)},
	"slide": {"hand": "l", "path": [[0.0, 0.0], [0.12, 1.0], [0.3, 2.0], [0.38, 2.0], [0.56, 1.0], [0.64, 1.0], [0.74, 0.0]],
		"tip": [[0.0, 0.0], [0.12, 0.35], [0.62, 0.35], [0.75, 0.0]], "work": [[0.7, 1.0, "l"]], "carries": [0.34, 0.6], "what": Vector3(0.022, 0.1, 0.032)},
	"cylinder": {"hand": "l", "path": [[0.0, 0.0], [0.08, 0.0], [0.3, 1.0], [0.44, 2.0], [0.5, 2.0], [0.64, 1.0], [0.76, 1.0], [0.88, 0.0]],
		"tip": [[0.0, 0.0], [0.14, 0.95], [0.28, 0.95], [0.45, -0.45], [0.78, -0.45], [0.92, 0.0]], "work": [], "carries": [0.47, 0.72], "what": Vector3(0.03, 0.03, 0.03)},
}
const OF := {"rifle": "bolt", "old_rifle": "bolt", "automatic": "magazine", "carbine": "clip", "shotgun": "break", "sidearm": "slide", "compact": "slide", "revolver": "cylinder"}


static func way(gun: String) -> Dictionary:
	return WAYS[OF.get(gun, "bolt")]


## A track's value, `at` (0..1) through; it eases from point to point.
static func along(track: Array, at: float) -> float:
	for i in range(1, track.size()):
		if at <= float(track[i][0]):
			return lerpf(track[i - 1][1], track[i][1], smoothstep(track[i - 1][0], track[i][0], at))
	return track[-1][1]


## How far through drawing the bolt or slide hand `s` is, or -1.
static func working(w: Dictionary, s: String, at: float) -> float:
	for k: Array in w.work:
		if k[2] == s and at >= float(k[0]) and at <= float(k[1]):
			return (at - float(k[0])) / (float(k[1]) - float(k[0]))
	return -1.0


static func carrying(w: Dictionary, at: float) -> bool:
	return at > float(w.carries[0]) and at < float(w.carries[1])


## The rounds in the hand: a plain steel or brass block of their size.
static func rounds(gun: String) -> Mesh:
	var m := BoxMesh.new()
	m.size = way(gun).what
	var mat := StandardMaterial3D.new()
	var steel: bool = OF.get(gun, "bolt") in ["magazine", "slide"]
	mat.albedo_color = Color(0.1, 0.1, 0.11) if steel else (Color(0.42, 0.09, 0.06) if gun == "shotgun" else Color(0.55, 0.4, 0.17))
	mat.roughness = 0.55
	mat.metallic = 0.4 if steel else 0.2
	m.material = mat
	return m
