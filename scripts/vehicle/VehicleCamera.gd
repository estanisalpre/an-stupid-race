extends Camera3D
## Smooth third-person chase camera. Sits behind the vehicle and swings
## around to the front while reversing, so you can see where you're backing
## into (checks Vehicle.current_gear == -1, gevp's own reverse-gear flag).
##
## Vehicle forward is local -Z (Godot's usual convention — confirmed by
## gevp's own wheel_base math in vehicle.gd, which only comes out positive
## when the front wheels sit at negative Z). "Behind" the car is therefore
## +Z, which is where this camera sits normally.
##
## Deliberately NOT a child of the vehicle: if it were, it would inherit the
## chassis's roll/pitch from suspension bounce and every camera would feel
## seasick. Instead it tracks the target's position/heading independently.

@export var target_path: NodePath
@export var follow_distance: float = 6.0
@export var follow_height: float = 2.5
@export var follow_speed: float = 6.0
@export var look_ahead: float = 2.0
## How fast the camera swings from behind to in front (and back) when the
## reverse gear engages/disengages, in facing-sign units per second.
@export var reverse_flip_speed: float = 3.0

## Just moving the mouse orbits the camera around the vehicle — no button to
## hold. Mouse is captured (hidden, can't leave the window) the whole time
## this camera is active; ESC releases it back to normal in case something
## needs the cursor again.
@export var orbit_sensitivity: float = 0.01 ## radians of orbit per pixel of mouse motion

## GTA-style speed pullback: distance grows a little with raw speed, plus a
## small extra step per forward gear (so 1st->2nd->3rd each read as a tiny
## "camera kicks back" moment, not just a smooth continuous slide), both
## capped by max_speed_pullback so it never gets so far you lose sight of
## the car. Deliberately subtle per spec ("es mínimo pero hace un efecto de
## velocidad") — this nudges follow_distance, nothing else about the rig.
@export var speed_pullback_per_kmh: float = 0.015
@export var gear_pullback_step: float = 0.15
@export var max_speed_pullback: float = 0.5

var _target: Node3D
## +1 = camera behind the car (normal), -1 = camera in front (reversing).
var _facing_sign := 1.0
## Extra yaw around the vehicle on top of "behind", driven directly by mouse
## motion — never auto-recenters, same as any normal look-around camera.
var _orbit_yaw := 0.0

func _ready() -> void:
	_target = get_node_or_null(target_path)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit_yaw -= event.relative.x * orbit_sensitivity
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	var target_transform: Transform3D = _target.global_transform

	var is_reversing: bool = _target is Vehicle and _target.current_gear == -1
	var target_facing_sign := -1.0 if is_reversing else 1.0
	_facing_sign = move_toward(_facing_sign, target_facing_sign, reverse_flip_speed * delta)

	var behind: Vector3 = (target_transform.basis.z.normalized() * _facing_sign).rotated(Vector3.UP, _orbit_yaw)

	var speed_kmh: float = _target.linear_velocity.length() * 3.6 if _target is RigidBody3D else 0.0
	var gear: int = maxi(0, (_target as Vehicle).current_gear) if _target is Vehicle else 0
	var pullback: float = minf(
		speed_kmh * speed_pullback_per_kmh + gear * gear_pullback_step, max_speed_pullback
	)

	var desired_position: Vector3 = (
		target_transform.origin
		+ behind * (follow_distance + pullback)
		+ Vector3.UP * follow_height
	)
	var follow_weight: float = 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired_position, follow_weight)

	var look_target: Vector3 = (
		target_transform.origin
		+ Vector3.UP * 0.5
		- behind * look_ahead
	)
	look_at(look_target, Vector3.UP)
