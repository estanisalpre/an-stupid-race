class_name AccelerationCurve
extends Resource
## Ordered list of AccelerationBracket, ascending by max_mass_kg — "heavier
## vehicle, slower off the line" as a lookup table instead of a hardcoded
## formula, so it's just numbers in an inspector (data/tuning/
## acceleration_by_weight.tres) rather than something you'd need to touch
## code to retune. See VehiclePerformanceController for where this actually
## gets used.
@export var brackets: Array[AccelerationBracket] = []


## Heavier than every bracket's max_mass_kg: extrapolate the slope between
## the last two brackets instead of clamping, so "even heavier" is always
## even slower rather than becoming free past whatever the top bracket is.
func get_time_0_100(total_mass_kg: float) -> float:
	if brackets.is_empty():
		return 5.0

	for bracket in brackets:
		if total_mass_kg <= bracket.max_mass_kg:
			return bracket.time_0_100_seconds

	var last: AccelerationBracket = brackets[brackets.size() - 1]
	if brackets.size() < 2:
		return last.time_0_100_seconds

	var prev: AccelerationBracket = brackets[brackets.size() - 2]
	var slope := (last.time_0_100_seconds - prev.time_0_100_seconds) / (last.max_mass_kg - prev.max_mass_kg)
	return last.time_0_100_seconds + slope * (total_mass_kg - last.max_mass_kg)
