class_name VehiclePropulsionController
extends Node
## Boost burst, triggered by the "Boost" action (X). What a boost DOES (force,
## how long it lasts, how much fuel it burns) is per-part — see
## PartDefinition.boost_force/boost_duration/fuel_consumption — so future
## propulsion parts don't all have to behave the same. Cooldown and the
## low-fuel cutoff below are deliberately NOT per-part: the same rule for
## every vehicle, regardless of what propulsor got mounted.

## Same for every propulsion part — you can boost again 10s after the last one
## started, no matter which propulsor is mounted.
const COOLDOWN := 10.0
## Below this fraction of the tank, boost refuses to start at all (an
## in-progress boost that drains past this line is NOT cut short by this
## check — only fuel hitting exactly empty does that, see _physics_process).
const MIN_FUEL_FRACTION_TO_BOOST := 0.2

## Where the "exhaust" pushes from, relative to the vehicle's own center of
## mass: below it (THRUST_HEIGHT_OFFSET) and behind it (THRUST_REAR_OFFSET).
## Applying the thrust there instead of at the center of mass isn't a
## separate hand-tuned pitch effect — it's just real torque = offset × force,
## so a bigger boost_force automatically noses up harder at the exact same
## offset, no extra scaling needed. That's the actual answer to "un cohete de
## 2000 te va a hacer volar": it does, on its own, because the same physics
## that pushes you forward also has more leverage to flip you over backward.
const THRUST_HEIGHT_OFFSET := 0.4 ## meters below center of mass
const THRUST_REAR_OFFSET := 1.5 ## meters behind center of mass

## Emitted when the player presses Boost but the tank is too low to start one
## (see MIN_FUEL_FRACTION_TO_BOOST) — DebugHUD listens for this to flash
## "No tienes suficiente combustible para usar el boost :(".
signal boost_denied_low_fuel

var vehicle: RigidBody3D = null
var fuel_system: VehicleFuelSystem = null

var boost_force: float = 0.0
var boost_duration: float = 0.0
var fuel_consumption: float = 0.0

## Seconds left in the current burst. Ticks down every physics frame while
## > 0.0; boost force only applies during that window, not on every X press.
var _boost_time_left: float = 0.0
## Seconds left before another boost can be triggered (see COOLDOWN).
var _cooldown_left: float = 0.0


func setup(p_vehicle: RigidBody3D, p_fuel_system: VehicleFuelSystem, part: PartDefinition) -> void:
	vehicle = p_vehicle
	fuel_system = p_fuel_system
	boost_force = part.boost_force
	boost_duration = part.boost_duration
	fuel_consumption = part.fuel_consumption


func _physics_process(delta: float) -> void:
	if vehicle == null or boost_force <= 0.0:
		return

	if _cooldown_left > 0.0:
		_cooldown_left = maxf(0.0, _cooldown_left - delta)

	if _boost_time_left <= 0.0 and Input.is_action_just_pressed("Boost"):
		if _cooldown_left <= 0.0:
			var fuel_fraction := fuel_system.get_fuel_fraction() if fuel_system != null else 1.0
			if fuel_fraction > MIN_FUEL_FRACTION_TO_BOOST:
				_boost_time_left = boost_duration
				_cooldown_left = COOLDOWN
			else:
				boost_denied_low_fuel.emit()

	if _boost_time_left <= 0.0:
		return

	## Raw RigidBody3D force, independent of gevp's own engine/drivetrain —
	## this is what lets boost push the vehicle past whatever top speed its
	## engine/wheels alone could sustain, and (since nothing here clamps
	## velocity directly) why losing the boost just lets drag decelerate it
	## back down progressively instead of snapping to a lower speed.
	_boost_time_left = maxf(0.0, _boost_time_left - delta)
	var force := -vehicle.global_transform.basis.z * boost_force
	var offset := vehicle.global_transform.basis * Vector3(0.0, -THRUST_HEIGHT_OFFSET, THRUST_REAR_OFFSET)
	vehicle.apply_force(force, offset)

	if fuel_system != null:
		fuel_system.current_fuel = maxf(0.0, fuel_system.current_fuel - fuel_consumption * delta)
		if fuel_system.current_fuel <= 0.0:
			_boost_time_left = 0.0


func is_boosting() -> bool:
	return _boost_time_left > 0.0
