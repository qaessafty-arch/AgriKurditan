class_name CarPanel
extends RefCounted
## What a vehicle tells the driving panel (RideHud) and the touch controls.


static func state(c: Offroader, v: float) -> Dictionary:
	var names := {"road": "Road", "": "Firm ground", "dust": "Dry ground", "mud": "Mud", "snow": "Snow", "rock": "Rock", "water": "Water"}
	return {"title": str(c.def().name), "speed": absf(v) * 3.6, "gear": c.drive.gear_name() if c.drive.running else "-", "health": c.health / Offroader.HULL,
		"top": float(c.def().max_speed) * 3.6, "rev": c.drive.rpm / c.drive.redline, "low": c.drive.in_low(), "flat": c.hurt.flat,
		"steer": -c.feel.share, "hold": c.held_still, "mode": str(names.get(c.on, "")), "warn": c.hurt.word() if c.drive.running or c._starting > 0.0 else ("Broken down" if c.dead else ("Engine flooded" if c.drowned > 0.0 else "Engine off")),
		"chips": [["Engine", c.drive.running], ["Lights", c.lamps], ["Handbrake", c.handbrake]],
		"words": {"jump": "HANDBRAKE", "dodge": "LIGHTS", "reload": "HORN", "shoot": "GO", "attack": "BRAKE"}}
