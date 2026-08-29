extends CanvasLayer
## Minimal debug readout for Phase 1: speed + control hints.
## Real per-part debug tooling (sockets, center of mass, stats) comes later.

@export var vehicle_path: NodePath

var _vehicle: VehicleBody3D

func _ready() -> void:
	_vehicle = get_node_or_null(vehicle_path)
	%HintLabel.text = "WASD / ARROWS: drive     SPACE: brake     R: reset"

func _process(_delta: float) -> void:
	if _vehicle == null:
		return
	var speed_kmh: float = _vehicle.linear_velocity.length() * 3.6
	%SpeedLabel.text = "SPEED: %d km/h" % int(round(speed_kmh))
