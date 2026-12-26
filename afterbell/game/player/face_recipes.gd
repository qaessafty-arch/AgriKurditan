class_name FaceRecipes
extends RefCounted
## The ready faces of the fitting room: how much of each of FaceShapes' shapes
## a face has, and the skin, hair and brows it starts with. All invented; none
## is taken from a person or a picture. Order matters: a saved look and a
## friend's message name a face by its place here, so new ones go at the end.

## Under every face: a little stronger than the average person MakeHuman has.
const BASE := [
	{"eye_size": 0.25, "eye_open": 0.2, "brow_height": 0.12, "neck_width": 0.15},
	{"eye_size": 0.45, "eye_open": 0.25, "lips": 0.4, "nose_width": -0.25, "nose_length": -0.12, "jaw": -0.25, "chin_width": -0.2,
		"brow_ridge": -0.35, "brow_height": 0.2, "neck_width": -0.2, "cheeks": 0.1},
]

## tone 0 fair .. 9 deep; age 0 .. 10; hair FaceKit.HAIRS; hair_color
## FaceKit.HAIR_COLORS; brow FaceKit.BROWS; beard FaceKit.BEARDS; eyes FaceKit.IRIS
const MEN: Array[Dictionary] = [
	{"shape": {"square": 0.35, "jaw": 0.7, "chin_width": 0.35, "brow_ridge": 0.6, "cheekbones": 0.5, "nose_hump": 0.35, "nose_length": 0.1, "eye_size": 0.35, "lips": 0.1, "hollow": 0.3},
		"tone": 3, "age": 2, "hair": 3, "hair_color": 0, "brow": 2, "beard": 7, "eyes": 1},
	{"shape": {"oval": 0.4, "nose_hump": 0.6, "nose_length": 0.35, "nose_width": -0.3, "brow_ridge": 0.35, "eye_size": 0.3, "cheeks": -0.4, "jaw": 0.1, "mouth_width": 0.1},
		"tone": 2, "age": 1, "hair": 5, "hair_color": 1, "brow": 5, "beard": 5, "eyes": 2},
	{"shape": {"rectangular": 0.5, "face_length": 0.3, "chin_length": 0.4, "chin_out": 0.3, "brow_ridge": 0.8, "brow_height": -0.4, "nose_out": 0.3, "nose_width": 0.2, "hollow": 0.6, "cheekbones": 0.6},
		"tone": 4, "age": 5, "hair": 0, "hair_color": 0, "brow": 4, "beard": 4, "eyes": 0},
	{"shape": {"round": 0.5, "weight": 0.45, "cheeks": 0.4, "nose_width": 0.35, "nose_length": -0.2, "eye_size": 0.2, "lips": 0.3, "chin_width": 0.3, "neck_width": 0.4},
		"tone": 3, "age": 3, "hair": 4, "hair_color": 1, "brow": 2, "beard": 8, "eyes": 2},
	{"shape": {"triangular": 0.3, "jaw": 0.9, "chin_width": 0.7, "face_width": 0.35, "nose_width": 0.4, "nose_hump": 0.2, "brow_ridge": 0.7, "eye_open": -0.25, "neck_width": 0.6},
		"tone": 5, "age": 4, "hair": 1, "hair_color": 0, "brow": 0, "beard": 2, "eyes": 0, "mark": 3},
	{"shape": {"invertedtriangular": 0.5, "chin_width": -0.4, "cheekbones": 0.7, "eye_size": 0.55, "eye_tilt": 0.35, "nose_width": -0.4, "nose_tip": 0.2, "lips": 0.25, "jaw": -0.2},
		"tone": 1, "age": 0, "hair": 6, "hair_color": 2, "brow": 6, "eyes": 5},
	{"shape": {"rectangular": 0.3, "nose_hump": 0.8, "nose_length": 0.5, "nose_tip": -0.5, "brow_ridge": 0.4, "eye_bags": 0.3, "hollow": 0.5, "ear_size": 0.4, "lines": 0.4},
		"tone": 3, "age": 9, "hair": 2, "hair_color": 10, "brow": 4, "beard": 8, "eyes": 2},
	{"shape": {"square": 0.5, "weight": 0.2, "jaw": 0.6, "nose_width": 0.5, "nose_length": 0.1, "eye_apart": 0.3, "brow_height": -0.3, "lips": -0.2, "mouth_width": 0.35},
		"tone": 4, "age": 6, "hair": 0, "hair_color": 8, "brow": 2, "beard": 3, "eyes": 1},
	{"from": {"african": 0.35}, "shape": {"jaw": 0.4, "cheekbones": 0.5, "nose_width": 0.1, "lips": 0.35, "brow_ridge": 0.4, "eye_size": 0.3, "face_length": 0.1},
		"tone": 7, "age": 2, "hair": 8, "hair_color": 0, "brow": 0, "beard": 6, "eyes": 0},
	{"shape": {"diamond": 0.5, "cheekbones": 0.9, "hollow": 0.8, "chin_length": 0.2, "eye_tilt": 0.3, "brow_angle": 0.3, "nose_length": 0.2, "nose_width": -0.2, "eye_open": -0.15},
		"tone": 2, "age": 3, "hair": 3, "hair_color": 3, "brow": 5, "beard": 1, "eyes": 6, "mark": 2},
	{"shape": {"oval": 0.6, "brow_height": 0.35, "eye_size": 0.45, "nose_length": -0.15, "nose_hump": -0.2, "lips": 0.2, "cheeks": 0.2, "chin_length": -0.2},
		"tone": 1, "age": 0, "hair": 5, "hair_color": 4, "brow": 1, "beard": 1, "eyes": 7, "mark": 1},
	{"from": {"asian": 0.4}, "shape": {"square": 0.2, "cheekbones": 0.5, "jaw": 0.4, "nose_hump": 0.2, "eye_tilt": 0.2, "brow_ridge": 0.3, "face_width": 0.15},
		"tone": 3, "age": 3, "hair": 3, "hair_color": 0, "brow": 0, "beard": 9, "eyes": 0},
	{"shape": {"rectangular": 0.6, "face_length": 0.5, "nose_length": 0.6, "nose_hump": 0.45, "nose_width": -0.2, "cheeks": -0.5, "chin_length": 0.5, "eye_apart": -0.2},
		"tone": 2, "age": 7, "hair": 2, "hair_color": 9, "brow": 1, "beard": 6, "eyes": 4},
	{"shape": {"square": 0.7, "jaw": 0.8, "chin_out": 0.5, "chin_width": 0.5, "brow_ridge": 0.9, "brow_height": -0.5, "nose_width": 0.25, "nose_hump": 0.5, "neck_width": 0.7, "eye_open": -0.2},
		"tone": 5, "age": 4, "hair": 0, "hair_color": 1, "brow": 4, "beard": 8, "eyes": 1, "mark": 2},
	{"shape": {"round": 0.3, "eye_size": 0.5, "eye_apart": 0.2, "nose_width": 0.15, "nose_tip": 0.3, "lips": 0.45, "mouth_width": 0.25, "cheeks": 0.15, "jaw": 0.2},
		"tone": 4, "age": 1, "hair": 4, "hair_color": 0, "brow": 2, "beard": 3, "eyes": 2},
	{"shape": {"invertedtriangular": 0.3, "brow_ridge": 0.5, "nose_hump": 0.3, "nose_length": 0.2, "eye_size": 0.15, "eye_tilt": -0.25, "brow_angle": -0.3, "ear_out": 0.4, "mouth_corners": -0.2},
		"tone": 2, "age": 5, "hair": 2, "hair_color": 7, "brow": 6, "beard": 2, "eyes": 7},
	{"from": {"african": 0.7}, "shape": {"square": 0.25, "jaw": 0.5, "chin_width": 0.2, "cheekbones": 0.3, "nose_width": -0.1, "brow_ridge": 0.3, "eye_size": 0.2},
		"tone": 8, "age": 4, "hair": 1, "hair_color": 0, "brow": 2, "beard": 7, "eyes": 0},
	{"shape": {"oval": 0.3, "nose_out": 0.5, "nose_hump": 0.7, "nose_width": 0.1, "eye_bags": 0.6, "brow_height": -0.2, "hollow": 0.4, "lines": 0.6, "ear_size": 0.6, "chin_out": 0.3},
		"tone": 4, "age": 10, "hair": 2, "hair_color": 11, "brow": 4, "beard": 4, "eyes": 6},
	{"shape": {"diamond": 0.3, "jaw": 0.3, "eye_size": 0.4, "eye_tilt": 0.2, "nose_width": -0.25, "nose_length": 0.05, "lips": 0.1, "cheekbones": 0.6, "brow_ridge": 0.25, "chin_length": 0.15},
		"tone": 3, "age": 1, "hair": 8, "hair_color": 2, "brow": 5, "beard": 6, "eyes": 4},
	{"from": {"african": 0.2, "asian": 0.15}, "shape": {"triangular": 0.4, "weight": 0.3, "cheeks": 0.3, "nose_width": 0.3, "nose_hump": 0.1, "lips": 0.2, "eye_apart": 0.2, "neck_width": 0.4},
		"tone": 6, "age": 6, "hair": 0, "hair_color": 8, "brow": 0, "beard": 5, "eyes": 1},
]
const WOMEN: Array[Dictionary] = [
	{"shape": {"oval": 0.5, "eye_size": 0.35, "cheekbones": 0.4, "nose_hump": 0.25, "nose_width": -0.2, "lips": 0.2},
		"tone": 2, "age": 1, "hair": 11, "hair_color": 1, "brow": 1, "eyes": 1},
	{"shape": {"diamond": 0.4, "cheekbones": 0.8, "eye_tilt": 0.35, "nose_length": 0.15, "nose_hump": 0.45, "hollow": 0.3, "lips": 0.1},
		"tone": 3, "age": 2, "hair": 9, "hair_color": 0, "brow": 5, "eyes": 0},
	{"shape": {"round": 0.5, "cheeks": 0.35, "eye_size": 0.45, "nose_length": -0.25, "nose_width": 0.1, "lips": 0.35, "chin_length": -0.2},
		"tone": 1, "age": 0, "hair": 10, "hair_color": 2, "brow": 6, "eyes": 5, "mark": 1},
	{"shape": {"oval": 0.3, "jaw": -0.25, "chin_width": -0.2, "nose_width": -0.05, "nose_hump": 0.2, "eye_size": 0.25, "mouth_width": 0.2, "cheekbones": 0.6, "lips": 0.35, "brow_height": 0.1},
		"tone": 4, "age": 4, "hair": 8, "hair_color": 0, "brow": 1, "eyes": 1},
	{"shape": {"invertedtriangular": 0.5, "chin_width": -0.4, "eye_size": 0.55, "eye_apart": 0.15, "nose_width": -0.4, "nose_tip": 0.3, "lips": 0.4},
		"tone": 2, "age": 0, "hair": 12, "hair_color": 3, "brow": 1, "eyes": 4},
	{"shape": {"oval": 0.55, "face_length": 0.05, "nose_length": 0.05, "nose_hump": 0.35, "nose_width": -0.25, "cheekbones": 0.7, "cheeks": -0.1, "chin_length": -0.1, "chin_width": -0.35, "jaw": -0.45, "eye_size": 0.35, "eye_tilt": 0.2, "lips": 0.3, "brow_ridge": -0.4, "neck_width": -0.3, "lines": 0.15},
		"tone": 3, "age": 6, "hair": 8, "hair_color": 8, "brow": 3, "eyes": 2},
	{"from": {"african": 0.4}, "shape": {"oval": 0.3, "cheekbones": 0.5, "eye_size": 0.3, "lips": 0.3, "nose_width": -0.1},
		"tone": 6, "age": 2, "hair": 8, "hair_color": 0, "brow": 6, "eyes": 0},
	{"shape": {"oval": 0.5, "invertedtriangular": 0.25, "eye_bags": 0.1, "lines": 0.15, "nose_hump": 0.1, "nose_length": -0.2, "nose_width": -0.3, "cheekbones": 0.75, "jaw": -0.65, "chin_width": -0.5, "chin_length": -0.25, "eye_size": 0.45, "eye_open": 0.15, "lips": 0.45, "brow_ridge": -0.6, "brow_height": 0.2, "neck_width": -0.45},
		"tone": 3, "age": 8, "hair": 8, "hair_color": 10, "brow": 3, "eyes": 2},
	{"from": {"asian": 0.4}, "shape": {"oval": 0.3, "cheekbones": 0.4, "eye_tilt": 0.2, "nose_hump": 0.2, "lips": 0.15, "jaw": -0.2},
		"tone": 2, "age": 1, "hair": 10, "hair_color": 0, "brow": 0, "eyes": 1},
	{"shape": {"triangular": 0.2, "jaw": 0.3, "cheeks": 0.1, "eye_size": 0.2, "brow_height": -0.2, "nose_hump": 0.3, "nose_width": 0.2, "lips": 0.5, "mouth_width": 0.2},
		"tone": 5, "age": 3, "hair": 11, "hair_color": 0, "brow": 2, "eyes": 0, "mark": 3},
	{"shape": {"oval": 0.7, "face_length": 0.2, "eye_size": 0.3, "eye_apart": -0.1, "nose_width": -0.35, "nose_length": 0.2, "lips": -0.1, "cheekbones": 0.5},
		"tone": 1, "age": 3, "hair": 9, "hair_color": 5, "brow": 1, "eyes": 7, "mark": 1},
	{"shape": {"round": 0.35, "weight": 0.25, "cheeks": 0.45, "cheekbones": 0.4, "nose_width": -0.05, "nose_length": -0.25, "nose_tip": 0.2, "eye_size": 0.4, "jaw": -0.4, "chin_width": -0.35, "chin_length": -0.15, "lips": 0.45, "mouth_corners": 0.25, "brow_ridge": -0.5, "brow_height": 0.15, "neck_width": -0.25},
		"tone": 4, "age": 7, "hair": 10, "hair_color": 9, "brow": 1, "eyes": 3},
	{"from": {"african": 0.75}, "shape": {"cheekbones": 0.3, "jaw": -0.1, "eye_size": 0.25, "nose_width": -0.15},
		"tone": 8, "age": 2, "hair": 8, "hair_color": 0, "brow": 1, "eyes": 0},
	{"shape": {"diamond": 0.3, "chin_out": 0.2, "brow_angle": 0.35, "eye_tilt": 0.5, "nose_hump": 0.1, "cheekbones": 0.6, "hollow": 0.5, "eye_open": -0.1},
		"tone": 2, "age": 4, "hair": 6, "hair_color": 4, "brow": 5, "eyes": 6, "mark": 2},
]


static func all(woman: bool) -> Array[Dictionary]:
	return WOMEN if woman else MEN


static func count(woman: bool) -> int:
	return all(woman).size()


## The recipe of face `i` (1 and up).
static func of(woman: bool, i: int) -> Dictionary:
	return all(woman)[clampi(i, 1, count(woman)) - 1]
