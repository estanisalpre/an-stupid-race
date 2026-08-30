class_name VehicleBuilder
extends RefCounted
## Builds an actually-drivable vehicle from the player's Garage selections,
## on top of the "Godot Easy Vehicle Physics" addon (addons/gevp). See
## PLAN "FINISH -> drivable vehicle on the test track" for the research
## behind these exact values (Vehicle/Wheel requirements aren't guessed).
##
## Deliberately simple for this first pass: wheel radius comes from the
## chosen wheel part, everything else (steering/motor/drivetrain/assists)
## stays at gevp's own arcade defaults. Real PartDefinition stats
## (engine_power/grip/etc.) aren't wired into the physics yet.

const WHEEL_RAY_CLEARANCE := 0.2
const CHASSIS_COLLISION_SIZE := Vector3(4.8, 0.4, 3.7)
const VEHICLE_CONTROLLER_SCENE := "res://addons/gevp/scenes/vehicle_controller.tscn"

const WHEEL_SOCKET_TO_EXPORT := {
	"WHEEL_SOCKET_FRONT_LEFT": "front_left_wheel",
	"WHEEL_SOCKET_FRONT_RIGHT": "front_right_wheel",
	"WHEEL_SOCKET_REAR_LEFT": "rear_left_wheel",
	"WHEEL_SOCKET_REAR_RIGHT": "rear_right_wheel",
}

## selections: category String -> PartDefinition (same shape Garage.gd builds).
## Returns the VehicleController root, ready to add_child() into a scene.
static func build(selections: Dictionary) -> Node3D:
	var base_part: PartDefinition = selections.get("base")
	var base_instance: Node3D = base_part.visual_scene.instantiate()

	var vehicle := Vehicle.new()
	vehicle.name = "Vehicle"
	vehicle.torque_curve = _build_torque_curve()
	vehicle.add_child(base_instance)

	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = CHASSIS_COLLISION_SIZE
	collision.shape = box
	vehicle.add_child(collision)

	var wheel_part: PartDefinition = selections.get("wheels")
	if wheel_part != null:
		for socket_name in WHEEL_SOCKET_TO_EXPORT:
			_build_wheel(vehicle, base_instance, socket_name, wheel_part)

	for category in selections:
		if category == "base" or category == "wheels":
			continue
		PartAttacher.attach(base_instance, category, selections[category])

	var controller: Node3D = load(VEHICLE_CONTROLLER_SCENE).instantiate()
	controller.add_child(vehicle)
	controller.vehicle_node = vehicle
	return controller


static func _build_wheel(vehicle: Vehicle, base_instance: Node3D, socket_name: String, wheel_part: PartDefinition) -> void:
	var socket := base_instance.find_child(socket_name, true, false)
	if socket == null:
		return

	var wheel := Wheel.new()
	wheel.name = socket_name
	wheel.position = socket.position + Vector3(0, WHEEL_RAY_CLEARANCE, 0)
	vehicle.add_child(wheel)

	var wheel_visual_anchor := Node3D.new()
	wheel_visual_anchor.name = "WheelVisual"
	wheel.add_child(wheel_visual_anchor)
	wheel.wheel_node = wheel_visual_anchor

	if wheel_part.visual_scene != null:
		var visual: Node3D = wheel_part.visual_scene.instantiate()
		wheel_visual_anchor.add_child(visual)

	vehicle.set(WHEEL_SOCKET_TO_EXPORT[socket_name], wheel)


static func _build_torque_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.49))
	curve.add_point(Vector2(0.62, 1.0))
	curve.add_point(Vector2(1.0, 0.69))
	return curve
