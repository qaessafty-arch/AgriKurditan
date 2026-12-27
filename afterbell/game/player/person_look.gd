class_name PersonLook
extends RefCounted
## Who a player is on the Rojan map, chosen in the fitting room (FittingRoom):
## a face, how it is shaped, hair, beard, colours and the dyes of the clothes.
## Only small whole numbers, written as a short code of letters and digits, so
## the same thing goes into the saved profile and to friends in co-op, and
## anything out of range is put back in range on the way in (`read`).
## An empty code is "as before": the face that comes with the clothes.

const VERSION := "1"
const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"
## A slider's furthest step either way.
const REACH := 6
## What can be shaped, in the order it is written. New ones go at the end.
const SLIDERS := ["face_width", "jaw", "chin_length", "cheekbones", "cheeks", "brow_ridge", "eye_size", "eye_apart",
	"eye_tilt", "nose_length", "nose_width", "nose_hump", "mouth_width", "lips", "ear_size", "weight"]
## field -> how many choices. Written in this order; new ones go at the end.
const FIELDS := {"woman": 2, "face": 36, "tone": 10, "age": 11, "hair": 14, "hair_color": 12, "brow": 7, "beard": 10,
	"eyes": 8, "mark": 4, "bare": 2, "jacket": 13, "trousers": 13, "sash": 13, "scarf": 7}

## 0: the face that comes with the clothes. 1 and up: FaceRecipes, by sex.
var face := 0
var woman := 0
var tone := 0
var age := 0                 ## 0 (about twenty) .. 10 (old)
var hair := 0                ## FaceKit.HAIRS; seen when the head is bare
var hair_color := 0
var brow := 0
var beard := 0
var eyes := 0
var mark := 0
var bare := 0                ## 1: no headscarf or cap
var jacket := 0              ## 0: the clothes' own dye; 1 and up: FaceKit's dyes
var trousers := 0
var sash := 0
var scarf := 0
var shaped := PackedInt32Array()     ## one step a slider, -REACH .. REACH


func _init() -> void:
	shaped.resize(SLIDERS.size())


## True when nothing differs from what the clothes bring by themselves.
func plain() -> bool:
	return face == 0 and bare == 0 and jacket == 0 and trousers == 0 and sash == 0 and scarf == 0


## The look as text: "" when plain.
func code() -> String:
	if plain():
		return ""
	var out := VERSION
	for f: String in FIELDS:
		out += DIGITS[int(get(f))]
	for s in shaped:
		out += DIGITS[s + REACH]
	return out


## A look from text that may come from a file or another player. Every value is
## checked; what cannot be read at all is the plain look.
static func read(text: Variant) -> PersonLook:
	var p := PersonLook.new()
	if not text is String:
		return p
	var t: String = text
	if t.length() < 1 + FIELDS.size() or t.length() > 80 or t[0] != VERSION:
		return p
	var i := 1
	for f: String in FIELDS:
		p.set(f, clampi(DIGITS.find(t[i]), 0, int(FIELDS[f]) - 1))
		i += 1
	for k in SLIDERS.size():
		var n := DIGITS.find(t[i + k]) if i + k < t.length() else REACH
		p.shaped[k] = clampi((n if n >= 0 else REACH) - REACH, -REACH, REACH)
	return p.settled()


## The same text put in order: "" for anything that is not a look.
static func clean(text: Variant) -> String:
	return read(text).code()


## Puts right what does not go together: a face that sex has not got, a
## woman's beard, a hairstyle only the other sex has.
func settled() -> PersonLook:
	face = clampi(face, 0, FaceRecipes.count(woman == 1))
	if face == 0:
		# the clothes' own face has its own hair painted on and nothing to shape
		bare = 0
		woman = 0
		beard = 0
		shaped.fill(0)
	if woman == 1:
		beard = 0
	if not (hair in FaceKit.hairs(woman == 1)):
		hair = 0
	return self


func copy() -> PersonLook:
	return read(code())


## Whether they are a man in clothes `outfit`, look `i`.
func is_man(outfit: String, i: int) -> bool:
	return FieldClothes.man_of(outfit, i) != "" if face == 0 else woman == 0


## Takes a ready face: its shape, and the colours, hair and brows that suit it.
## The clothes stay as they are.
func take_face(is_woman: bool, i: int) -> PersonLook:
	if face == 0 or woman != int(is_woman):
		bare = 1 - int(is_woman)      # a man starts bare-headed, a woman with her scarf
	woman = int(is_woman)
	face = clampi(i, 0, FaceRecipes.count(is_woman))
	shaped.fill(0)
	if face > 0:
		var r := FaceRecipes.of(is_woman, face)
		for f in ["tone", "age", "hair", "hair_color", "brow", "beard", "eyes", "mark"]:
			set(f, int(r.get(f, 0)))
	return settled()


## A person made up by chance: a ready face, moved a little every way. The
## clothes, and whether it is a man or a woman, stay.
func shuffle(rng: RandomNumberGenerator) -> PersonLook:
	var w := woman == 1
	take_face(w, rng.randi_range(1, FaceRecipes.count(w)))
	for i in shaped.size():
		shaped[i] = clampi(roundi(rng.randfn(0.0, 1.7)), -4, 4)
	tone = clampi(tone + rng.randi_range(-1, 1), 0, int(FIELDS.tone) - 1)
	age = clampi(age + rng.randi_range(-2, 2), 0, int(FIELDS.age) - 1)
	brow = rng.randi_range(0, int(FIELDS.brow) - 1)
	eyes = rng.randi_range(0, 5) if rng.randf() < 0.85 else rng.randi_range(0, int(FIELDS.eyes) - 1)
	var choices := FaceKit.hairs(w)
	hair = choices[rng.randi_range(0, choices.size() - 1)]
	if not w:
		beard = rng.randi_range(0, int(FIELDS.beard) - 1)
	# mostly dark, as most people's is; the lighter ones with fairer skin
	hair_color = rng.randi_range(8, 10) if age >= 7 else rng.randi_range(0, 3) if tone > 4 or rng.randf() < 0.75 else rng.randi_range(4, 7)
	mark = rng.randi_range(1, int(FIELDS.mark) - 1) if rng.randf() < 0.2 else 0
	return settled()
