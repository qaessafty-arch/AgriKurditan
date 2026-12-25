class_name WorldPackets
extends RefCounted
## The two small packets of the world server, sent many times a second.
##
## Up (a player's step), 19 bytes: u16 number, 3 x f32 position, u16 yaw,
## u16 speed in cm/s, u8 flags.
## Down (who is near): u16 number, 3 x f32 middle, u8 count, then 11 bytes
## each: u16 who, 3 x i16 place from the middle in 1/32 m, u8 yaw, u8 speed
## in 1/8 m/s, u8 flags. Up to 1000 m from the middle fits.

const UP := 19
const HEAD := 15
const EACH := 11
const NEAR_MOST := 48                    ## in one packet, so it is never split

const ON_GROUND := 1


static func up(number: int, pos: Vector3, yaw: float, speed: float, flags: int) -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(UP)
	b.encode_u16(0, number & 0xffff)
	b.encode_float(2, pos.x)
	b.encode_float(6, pos.y)
	b.encode_float(10, pos.z)
	b.encode_u16(14, int(fposmod(yaw, TAU) / TAU * 65535.0))
	b.encode_u16(16, clampi(int(speed * 100.0), 0, 65535))
	b.encode_u8(18, flags)
	return b


## {} for anything that is not one.
static func read_up(b: PackedByteArray) -> Dictionary:
	if b.size() != UP:
		return {}
	var pos := Vector3(b.decode_float(2), b.decode_float(6), b.decode_float(10))
	if not pos.is_finite():
		return {}
	return {"n": b.decode_u16(0), "pos": pos, "yaw": b.decode_u16(14) / 65535.0 * TAU, "speed": b.decode_u16(16) / 100.0, "flags": b.decode_u8(18)}


## `who`: rows [eid, pos, yaw, speed, flags].
static func down(number: int, middle: Vector3, who: Array) -> PackedByteArray:
	var n := mini(who.size(), NEAR_MOST)
	var b := PackedByteArray()
	b.resize(HEAD + n * EACH)
	b.encode_u16(0, number & 0xffff)
	b.encode_float(2, middle.x)
	b.encode_float(6, middle.y)
	b.encode_float(10, middle.z)
	b.encode_u8(14, n)
	for i in n:
		var at := HEAD + i * EACH
		var r: Array = who[i]
		var d: Vector3 = ((r[1] as Vector3) - middle) * 32.0
		b.encode_u16(at, r[0])
		b.encode_s16(at + 2, clampi(roundi(d.x), -32767, 32767))
		b.encode_s16(at + 4, clampi(roundi(d.y), -32767, 32767))
		b.encode_s16(at + 6, clampi(roundi(d.z), -32767, 32767))
		b.encode_u8(at + 8, int(fposmod(r[2], TAU) / TAU * 255.0))
		b.encode_u8(at + 9, clampi(int(float(r[3]) * 8.0), 0, 255))
		b.encode_u8(at + 10, r[4])
	return b


static func read_down(b: PackedByteArray) -> Dictionary:
	if b.size() < HEAD or b.size() != HEAD + b.decode_u8(14) * EACH:
		return {}
	var middle := Vector3(b.decode_float(2), b.decode_float(6), b.decode_float(10))
	var who: Array = []
	for i in b.decode_u8(14):
		var at := HEAD + i * EACH
		who.append([b.decode_u16(at), middle + Vector3(b.decode_s16(at + 2), b.decode_s16(at + 4), b.decode_s16(at + 6)) / 32.0,
			b.decode_u8(at + 8) / 255.0 * TAU, b.decode_u8(at + 9) / 8.0, b.decode_u8(at + 10)])
	return {"n": b.decode_u16(0), "middle": middle, "who": who}


## Whether number `a` comes after `b`, counting round past 65535.
static func after(a: int, b: int) -> bool:
	return ((a - b) & 0xffff) in range(1, 0x8000)
