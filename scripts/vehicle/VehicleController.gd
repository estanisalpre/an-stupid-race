extends VehicleBody3D
## Arcade driving controller for a single vehicle.
##
## Phase 1: stats below are plain @export fields tuned by hand. Phase 2 will
## replace them with values computed from the vehicle's attached
## PartDefinition resources (engine, wheels, chassis) instead of hardcoding
## them here, so keep this script ignorant of *what* the vehicle is made of.

@export var engine_power: float = 1000.0
@export var reverse_power: float = 500.0
@export var max_steer_angle: float = 0.5 # radians
@export var steer_speed: float = 3.0 # radians/sec, how fast steering reacts
@export var brake_force: float = 40.0

var _steer_target: float = 0.0

func _physics_process(delta: float) -> void:
	_handle_throttle()
	_handle_steering(delta)
	_handle_brake()

func _handle_throttle() -> void:
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		engine_force = engine_power
	elif Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		engine_force = -reverse_power
	else:
		engine_force = 0.0

func _handle_steering(delta: float) -> void:
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		_steer_target = max_steer_angle
	elif Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		_steer_target = -max_steer_angle
	else:
		_steer_target = 0.0
	steering = move_toward(steering, _steer_target, steer_speed * delta)

func _handle_brake() -> void:
	brake = brake_force if Input.is_physical_key_pressed(KEY_SPACE) else 0.0
