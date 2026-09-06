class_name DummyDriverAI
extends Node
## Wanders a vehicle around inside a circular arena with no player input —
## not real AI, just enough movement so there's something to chase and ram
## while testing demolition mechanics. Drives gevp's own throttle_input/
## steering_input directly (the same properties the keyboard-reading wrapper
## would otherwise set), so it moves through gevp's real drivetrain/physics,
## not a fake teleport.

const RETARGET_INTERVAL := 3.0 ## seconds between picking a new wander direction
const EDGE_SAFETY_FRACTION := 0.8 ## start heading back to center past this fraction of arena_radius
const THROTTLE := 0.45
const STEER_GAIN := 1.5

var _vehicle: Vehicle
var _arena_radius: float = 40.0
var _target_angle: float = 0.0
var _retarget_timer: float = 0.0

func setup(vehicle: RigidBody3D, arena_radius: float) -> void:
	_vehicle = vehicle as Vehicle
	_arena_radius = arena_radius
	_pick_new_target()

func _physics_process(delta: float) -> void:
	if _vehicle == null:
		return

	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_pick_new_target()

	var position := _vehicle.global_position
	var offset_from_center := Vector2(position.x, position.z)
	var desired_direction: Vector2
	if offset_from_center.length() > _arena_radius * EDGE_SAFETY_FRACTION:
		## Too close to the edge — head straight back to the middle regardless
		## of the current wander target, so it never drives itself off.
		desired_direction = -offset_from_center.normalized()
	else:
		desired_direction = Vector2(sin(_target_angle), cos(_target_angle))

	var desired_direction_3d := Vector3(desired_direction.x, 0.0, desired_direction.y)
	var right := _vehicle.global_transform.basis.x
	## right_dot > 0 means the target is to the vehicle's right; steering_input
	## follows gevp's "steer_left - steer_right" convention (see
	## vehicle_controllergd.gd), so steering right is a negative value.
	var right_dot := right.dot(desired_direction_3d)
	_vehicle.steering_input = clampf(-right_dot * STEER_GAIN, -1.0, 1.0)
	_vehicle.throttle_input = THROTTLE

func _pick_new_target() -> void:
	_target_angle = randf_range(0.0, TAU)
	_retarget_timer = RETARGET_INTERVAL
