extends Node3D
## Phase 1 entry point. No game loop yet (that's Phase 4) — this just
## drops one vehicle onto the test track and lets you drive it and reset it.

@onready var vehicle: VehicleBody3D = $Vehicle
@onready var spawn_point: Marker3D = $TestTrack/SpawnPoint

var _spawn_transform: Transform3D

func _ready() -> void:
	_spawn_transform = spawn_point.global_transform
	_reset_vehicle()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_R:
			_reset_vehicle()

func _reset_vehicle() -> void:
	vehicle.linear_velocity = Vector3.ZERO
	vehicle.angular_velocity = Vector3.ZERO
	vehicle.global_transform = _spawn_transform
