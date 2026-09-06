extends Area3D
## Falling off the track (or through a gap) is comedic, not a hard fail —
## this just catches anything that drops below the map. Debris (loose
## wheels, detached parts) gets cleaned up here directly; the vehicle
## itself is left to whoever owns the reset flow (see vehicle_fell).

signal vehicle_fell(body: Node3D)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(VehicleDamageController.DEBRIS_GROUP):
		body.queue_free()
	else:
		vehicle_fell.emit(body)
