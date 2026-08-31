class_name VehiclePerformanceController
extends Node
## Weight-aware forward thrust, layered on top of whatever gevp's own
## engine/drivetrain already contributes. gevp's torque curve/gears were
## tuned assuming a fixed ~1500kg car — it has no idea our vehicles range
## from a 15kg skateboard to a 250kg+ industrial platform stacked with heavy
## parts, so it can't honor an explicit "X kg takes Y seconds to 100 km/h"
## contract on its own. This controller supplies that contract directly as a
## calibrated force instead of fighting gevp's curve to reverse-engineer it:
## see AccelerationCurve (data/tuning/acceleration_by_weight.tres) for the
## per-weight-bracket target time, and VehiclePerformanceFormulas for how top
## speed falls out of the mounted parts instead of being set directly.
##
## The applied acceleration tapers to zero as speed approaches top_speed_ms
## (like drag naturally would), so normal throttle settles at top speed
## instead of blowing past it — boost (VehiclePropulsionController) still can,
## since it's an entirely separate additive force.

const KMH_TO_MS := 1.0 / 3.6
const TARGET_SPEED_KMH := 100.0

## The AccelerationCurve's brackets assume an engine putting out roughly this
## much torque — engine_kart.tres's 35 Nm, a deliberately unremarkable
## "reliable, boringly so" middle-of-the-road pick. A part with exactly this
## torque reproduces the bracket's time_0_100 exactly; more torque shortens
## it, less stretches it. This is the actual "shove behind acceleration" (see
## PartDefinition.torque's own doc comment) — engine_power does NOT touch
## acceleration at all, only the top-speed ceiling (see
## VehiclePerformanceFormulas), so a huge-HP/low-torque engine tops out high
## but still gets there sluggishly, and a low-HP/huge-torque one launches
## hard but plateaus early. Clamped loosely, just to keep a torque of 0 (or
## some absurd typo'd edit) from producing zero or infinite acceleration.
const REFERENCE_TORQUE := 35.0
const MIN_TORQUE_MULTIPLIER := 0.1
const MAX_TORQUE_MULTIPLIER := 20.0

## The engine's own drawback: a monster-torque engine launches hard and tops
## out high, but past this speed it starts chugging extra fuel proportional
## to how far above REFERENCE_TORQUE it is — the same engine that wins the
## start can run the tank dry mid-race if you hold that speed. A reference
## (or weaker) engine never pays this at all (excess_torque clamps at 0), so
## there's nothing to tune per-part here; it's purely a consequence of how
## much torque a part already has.
const HIGH_SPEED_PENALTY_KMH := 150.0
const HIGH_SPEED_FUEL_BURN_PER_EXCESS_TORQUE := 0.02 ## fuel/sec per Nm above REFERENCE_TORQUE

## Past HIGH_SPEED_PENALTY_KMH, steering gets literally heavier: the wheels
## physically can't turn as far, not just "respond slower" (gevp's own
## steering_speed_decay already does the "slower" part continuously at every
## speed — this is a separate, harder cutoff on top of that). Applies to
## every vehicle at that speed regardless of engine, unlike the fuel penalty
## above — real cars firm up steering at speed no matter what's under the
## hood.
const HIGH_SPEED_STEERING_FACTOR := 0.7

var vehicle: RigidBody3D = null
var fuel_system: VehicleFuelSystem = null

var _base_accel: float = 0.0
var _top_speed_ms: float = 0.0
var _excess_torque: float = 0.0
var _full_max_steering_angle: float = 0.0


func setup(p_vehicle: RigidBody3D, p_fuel_system: VehicleFuelSystem, total_mass_kg: float, acceleration_curve: AccelerationCurve, top_speed_kmh: float, engine_part: PartDefinition = null) -> void:
	vehicle = p_vehicle
	fuel_system = p_fuel_system
	_top_speed_ms = top_speed_kmh * KMH_TO_MS
	_full_max_steering_angle = (vehicle as Vehicle).max_steering_angle

	var time_0_100 := acceleration_curve.get_time_0_100(total_mass_kg) if acceleration_curve != null else 5.0
	var torque_multiplier := 1.0
	if engine_part != null and engine_part.torque > 0.0:
		torque_multiplier = clampf(engine_part.torque / REFERENCE_TORQUE, MIN_TORQUE_MULTIPLIER, MAX_TORQUE_MULTIPLIER)
		_excess_torque = maxf(0.0, engine_part.torque - REFERENCE_TORQUE)

	## Constant acceleration that would cross 100 km/h at exactly time_0_100
	## (scaled by torque_multiplier), ignoring tapering — good enough since
	## top_speed is normally well above 100 km/h, so tapering barely bites yet
	## during that 0-100 stretch. A build whose top speed never even reaches
	## 100 km/h (small wheels are 90 km/h — see wheel_top_speed_kmh) just
	## approaches its own top speed more slowly instead, which is the correct
	## behavior, not a bug.
	_base_accel = (TARGET_SPEED_KMH * KMH_TO_MS) / maxf(time_0_100, 0.1) * torque_multiplier


func _physics_process(delta: float) -> void:
	if vehicle == null or _top_speed_ms <= 0.0:
		return

	## Speed-based steering cutoff applies regardless of throttle — you can
	## be coasting at 160 km/h with your foot off the gas and it should still
	## feel heavy, unlike the thrust/fuel-burn effects below which only make
	## sense while actually accelerating.
	var speed := vehicle.linear_velocity.length()
	var game_vehicle := vehicle as Vehicle
	game_vehicle.max_steering_angle = (
		_full_max_steering_angle * HIGH_SPEED_STEERING_FACTOR
		if speed * 3.6 > HIGH_SPEED_PENALTY_KMH
		else _full_max_steering_angle
	)

	if fuel_system != null and fuel_system.current_fuel <= 0.0:
		return

	var throttle := Input.get_action_strength("Throttle")
	if throttle <= 0.0:
		return

	var speed_ratio := clampf(speed / _top_speed_ms, 0.0, 1.0)
	var accel := _base_accel * (1.0 - speed_ratio) * throttle
	vehicle.apply_central_force(-vehicle.global_transform.basis.z * vehicle.mass * accel)

	if _excess_torque > 0.0 and fuel_system != null and speed * 3.6 > HIGH_SPEED_PENALTY_KMH:
		fuel_system.current_fuel = maxf(0.0, fuel_system.current_fuel - _excess_torque * HIGH_SPEED_FUEL_BURN_PER_EXCESS_TORQUE * delta)
