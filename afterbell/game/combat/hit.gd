class_name Hit
extends RefCounted
## One landed blow. Built by the attacker, applied by the defender's
## take_hit(); the defender decides (i-frames, death) and reports back.

enum Kind { LIGHT, HEAVY, PULSE }

var amount := 0.0
var kind := Kind.LIGHT
var knockback := Vector3.ZERO     # world-space impulse (m/s), horizontal
var stagger := 0.0                # seconds the defender loses control
var source: Node3D
var point := Vector3.ZERO         # where to draw the impact
## Status effects the hit applies: burn / bleed (seconds of damage over
## time), slow / root / stun (seconds). Enemies read this; the player
## ignores it.
var status := {}
var crit := false
## A shot from a firearm (co-op: checked by the host for range and sight
## rather than for melee reach).
var ranged := false
## The gun it left (co-op: a round may land after its gun was put away).
var gun := ""


static func make(p_amount: float, p_kind: Kind, p_source: Node3D, p_knockback := Vector3.ZERO, p_stagger := 0.3) -> Hit:
	var h := Hit.new()
	h.amount = p_amount
	h.kind = p_kind
	h.source = p_source
	h.knockback = p_knockback
	h.stagger = p_stagger
	return h
