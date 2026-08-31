class_name VehiclePerformanceFormulas
extends RefCounted
## Pure "how do parts combine into vehicle performance" formulas, kept in one
## obvious place instead of buried inside VehicleBuilder. Top speed is NOT
## something a player sets directly — it falls out of whichever parts got
## mounted, same spirit as everything else in PARTS_CATALOG.md's stat list:
## some parts help it, some hurt it, that's the trade-off. Tune the constants
## below as parts get added/rebalanced.

## Floor so even a rough combo still crawls along (defensive — wheels are
## mandatory, so wheel_avg should never actually be missing).
const BASE_TOP_SPEED_KMH := 20.0
## km/h of top speed gained per horsepower of the mounted engine.
const ENGINE_POWER_TOP_SPEED_FACTOR := 0.6
## km/h of top speed lost per full point of body drag above the 1.0 baseline
## (see PartDefinition.drag — a sleek body is below 1.0, boxy/banana above).
const DRAG_TOP_SPEED_PENALTY := 30.0


## wheel_parts: whichever wheels actually got mounted (up to 4, mismatched
## sizes allowed — see Garage.gd) averaged instead of assumed to always be
## exactly 4, so an unusual build still gets a sane number. engine_part/
## body_part may be null (body is a secondary, optional category).
static func compute_top_speed_kmh(wheel_parts: Array[PartDefinition], engine_part: PartDefinition, body_part: PartDefinition) -> float:
	var wheel_avg := BASE_TOP_SPEED_KMH
	if not wheel_parts.is_empty():
		var wheel_speed_sum := 0.0
		for wheel in wheel_parts:
			wheel_speed_sum += wheel.wheel_top_speed_kmh
		wheel_avg = wheel_speed_sum / wheel_parts.size()

	var engine_bonus := 0.0
	if engine_part != null:
		engine_bonus = engine_part.engine_power * ENGINE_POWER_TOP_SPEED_FACTOR

	var drag_penalty := 0.0
	if body_part != null:
		drag_penalty = maxf(0.0, body_part.drag - 1.0) * DRAG_TOP_SPEED_PENALTY

	return maxf(BASE_TOP_SPEED_KMH, wheel_avg + engine_bonus - drag_penalty)
