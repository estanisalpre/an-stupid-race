class_name GameVehicle
extends Vehicle
## Thin wrapper around gevp's own Vehicle so gameplay-specific rules can hook
## in without editing the addon directly.

var fuel_system: VehicleFuelSystem = null

## Set by VehicleBuilder before this enters the tree. Keyed by wheel node
## name ("FRONT_LEFT", etc. — see VehicleBuilder._build_wheel), each value
## already combines that corner's own PartDefinition.grip with the rear
## axle's oversteer bias (see VehicleBuilder.REAR_GRIP_MULTIPLIER) — this
## class doesn't care where the number came from, just applies it per wheel.
## 1.0 (the default for any role not present) = no change from gevp's own
## per-surface grip values.
var wheel_grip_multipliers: Dictionary = {}


## no fuel means no engine, full stop — see VehicleFuelSystem. throttle_input
## has to be zeroed here, in this node's own _physics_process, because that's
## the only point that's guaranteed to run after VehicleController assigns
## throttle_input for this frame and before Vehicle's own logic (the real
## super call) consumes it — a sibling/child node's _physics_process would
## always be one frame late instead.
##
## Handbrake also disables gevp's own stability_yaw assist for as long as
## it's held: that assist actively steers the car back straight the instant
## it starts to yaw, which is exactly what was killing every drift almost as
## soon as it started — holding the handbrake is a deliberate "let it slide"
## input, so the correction that fights an accidental spin shouldn't also be
## fighting an intentional one.
func _physics_process(delta: float) -> void:
	if fuel_system != null and fuel_system.current_fuel <= 0.0:
		throttle_input = 0.0
	enable_stability = handbrake_input <= 0.0
	super._physics_process(delta)


## gevp's own initialize() (called from Vehicle._ready(), via super._ready()
## below) copies THIS node's tire_stiffnesses/coefficient_of_friction dicts
## by reference onto every wheel — so a per-wheel grip difference can't be
## set any earlier than right after that copy happens, or initialize() would
## just overwrite it. This is the only point that's guaranteed to run right
## after.
func _ready() -> void:
	super._ready()
	if not wheel_grip_multipliers.is_empty():
		_apply_wheel_grip()


func _apply_wheel_grip() -> void:
	for wheel in [front_left_wheel, front_right_wheel, rear_left_wheel, rear_right_wheel]:
		if wheel == null:
			continue
		var multiplier: float = wheel_grip_multipliers.get(wheel.name, 1.0)
		if multiplier != 1.0:
			wheel.tire_stiffnesses = _scaled_dict(tire_stiffnesses, multiplier)
			wheel.coefficient_of_friction = _scaled_dict(coefficient_of_friction, multiplier)


func _scaled_dict(source: Dictionary, factor: float) -> Dictionary:
	var result := {}
	for key in source:
		result[key] = source[key] * factor
	return result
