extends Camera3D
## Smooth third-person chase camera.
##
## Deliberately NOT a child of the vehicle: if it were, it would inherit the
## chassis's roll/pitch from suspension bounce and every camera would feel
## seasick. Instead it tracks the target's position/heading independently.

@export var target_path: NodePath
@export var follow_distance: float = 6.0
@export var follow_height: float = 2.5
@export var follow_speed: float = 6.0
@export var look_ahead: float = 2.0

var _target: Node3D

func _ready() -> void:
	_target = get_node_or_null(target_path)

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	var target_transform: Transform3D = _target.global_transform
	var behind: Vector3 = target_transform.basis.z.normalized() # vehicle forward is -Z

	var desired_position: Vector3 = (
		target_transform.origin
		+ behind * follow_distance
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
