class_name CharacterAppearance
extends Resource
## What a character looks like: one hair style plus a tint per paper-doll layer.
## Used by the player and every NPC; serialisable for saves and multiplayer.

const SKIN_TONES: Array[Color] = [
	Color("f3d2b8"), Color("e8b894"), Color("c98f66"), Color("a26a47"), Color("7a4b32"), Color("5a3626"),
]
const HAIR_COLORS: Array[Color] = [
	Color("2b2220"), Color("5a3a28"), Color("8a5a34"), Color("c89a5a"), Color("e0c48a"), Color("a33a2a"),
	Color("6a6a74"), Color("3a5a8a"),
]
const CLOTH_COLORS: Array[Color] = [
	Color("c4463c"), Color("2f7f7a"), Color("d9a441"), Color("3a4f7a"), Color("4a6a3a"), Color("6a4a8a"),
	Color("e8e2d4"), Color("34323c"), Color("8a5a3a"), Color("d07890"),
]

@export var hair_style: String = "short"
@export var skin: Color = SKIN_TONES[1]
@export var hair: Color = HAIR_COLORS[1]
@export var top: Color = CLOTH_COLORS[0]
@export var bottom: Color = CLOTH_COLORS[3]
@export var shoes: Color = Color("3a3640")


func tint_for(layer: String) -> Color:
	match layer:
		"body":
			return skin
		"torso":
			return top
		"legs":
			return bottom
		"shoes":
			return shoes
		"hair":
			return hair
	return Color.WHITE


func to_dict() -> Dictionary:
	return {
		"hair_style": hair_style, "skin": skin.to_html(false), "hair": hair.to_html(false),
		"top": top.to_html(false), "bottom": bottom.to_html(false), "shoes": shoes.to_html(false),
	}


static func from_dict(d: Dictionary, styles: Array = []) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	var style := str(d.get("hair_style", a.hair_style))
	if styles.is_empty() or styles.has(style):
		a.hair_style = style
	for field in ["skin", "hair", "top", "bottom", "shoes"]:
		var html := str(d.get(field, ""))
		if Color.html_is_valid(html):
			a.set(field, Color.html(html))
	return a


## A deterministic random appearance (NPC generation, seeded by id).
static func random(rng: RandomNumberGenerator, styles: Array) -> CharacterAppearance:
	var a := CharacterAppearance.new()
	a.hair_style = styles[rng.randi() % styles.size()]
	a.skin = SKIN_TONES[rng.randi() % SKIN_TONES.size()]
	a.hair = HAIR_COLORS[rng.randi() % HAIR_COLORS.size()]
	a.top = CLOTH_COLORS[rng.randi() % CLOTH_COLORS.size()]
	a.bottom = CLOTH_COLORS[rng.randi() % CLOTH_COLORS.size()]
	return a
