extends Camera3D
## Subtle handheld-style drift for the Garage's build camera — like someone
## holding it on their shoulder, not a locked-off tripod shot. Purely
## additive on top of whatever base position/rotation the camera is placed
## at in the editor.

@export var position_drift: float = 0.06
@export var rotation_drift_degrees: float = 1.2
@export var drift_speed: float = 0.5

var _base_position: Vector3
var _base_rotation: Vector3
var _time := 0.0

func _ready() -> void:
	_base_position = position
	_base_rotation = rotation

func _process(delta: float) -> void:
	_time += delta

	position = _base_position + Vector3(
		sin(_time * drift_speed) * position_drift,
		sin(_time * drift_speed * 1.3 + 1.7) * position_drift * 0.6,
		cos(_time * drift_speed * 0.8 + 0.4) * position_drift
	)

	var rot_amount := deg_to_rad(rotation_drift_degrees)
	rotation = _base_rotation + Vector3(
		sin(_time * drift_speed * 0.9 + 0.9) * rot_amount,
		cos(_time * drift_speed * 0.7) * rot_amount,
		sin(_time * drift_speed * 0.6 + 2.1) * rot_amount * 0.4
	)
