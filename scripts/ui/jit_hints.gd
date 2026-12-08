class_name JitHints
extends RefCounted
## Just-in-time hints: a short prompt shown only at the moment it applies
## (cheese in paw near a teammate, at base with scrap to spend, gear just put
## on, a fall with the Paper Airplane folded, a teammate manning a cannon).
## Each is retired for good once the player has done what it asks
## Config.HINT_RETIRE_USES times (counted in user://career.cfg, hints_seen).

const PASS := "pass"          # [G / Hold L3] Pass to a teammate
const WORKSHOP := "workshop"  # [B / View] Open Workshop
const GEAR := "gear"          # [Tab / X] Use Gear (3 s over the gear badge)
const GLIDE := "glide"        # [Tab / X] Open the Paper Airplane to glide
const BARREL := "barrel"      # [F / X] Hop in barrel!
const ALL := [PASS, WORKSHOP, GEAR, GLIDE, BARREL]
const GEAR_CALLOUT_S := 3.0

## id -> seconds it has been showing (only the ones on screen now)
var showing: Dictionary = {}
## the gear callout's time left, and the gear it was for
var gear_t := 0.0
var _gear_seen := ""


static func retired(id: String) -> bool:
	return Career.hint_uses(id) >= Config.HINT_RETIRE_USES


func want(id: String, applies: bool, dt: float) -> bool:
	## Whether the hint shows this frame: its moment is now and it isn't retired.
	var on := applies and not retired(id)
	if on:
		showing[id] = float(showing.get(id, 0.0)) + dt
	else:
		showing.erase(id)
	return on


func used(id: String) -> void:
	## The player did what the hint asked while it was up: one use counted.
	if showing.has(id) and not retired(id):
		Career.hint_used(id)
		showing.erase(id)


func gear_changed(gear: String, dt: float) -> bool:
	## The gear callout: 3 s each time new gear goes on (until retired).
	if gear != _gear_seen:
		_gear_seen = gear
		gear_t = GEAR_CALLOUT_S if gear != "" else 0.0
	gear_t = maxf(0.0, gear_t - dt)
	return want(GEAR, gear_t > 0.0, dt)
