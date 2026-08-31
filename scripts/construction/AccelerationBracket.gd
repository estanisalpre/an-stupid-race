class_name AccelerationBracket
extends Resource
## One weight bracket: any vehicle weighing up to max_mass_kg (base included,
## every part's mass summed — see VehicleBuilder) takes time_0_100_seconds to
## go from a dead stop to 100 km/h. See AccelerationCurve,
## data/tuning/acceleration_by_weight.tres — edit the numbers there, not here.

@export var max_mass_kg: float = 100.0
@export var time_0_100_seconds: float = 5.0
