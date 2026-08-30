extends Node3D
## Landing scene after Garage's FINISH button. Builds the vehicle from
## MatchState.chosen_parts (see VehicleBuilder.gd) and drops it on
## TestTrack at its SpawnPoint, drivable with the same controls as
## Main.gd's Phase-1 prototype.

const TEST_TRACK_SCENE := "res://scenes/world/TestTrack.tscn"
const VEHICLE_CAMERA_SCENE := "res://scenes/vehicle/VehicleCamera.tscn"
const DEBUG_HUD_SCENE := "res://scenes/ui/DebugHUD.tscn"

## gevp's Vehicle explodes into a violent (hundreds of m/s) spurious
## velocity spike on its very first live physics frame whenever the wheels
## aren't already resting on the ground at spawn — reproduced even with
## gevp's own unmodified demo car, so it's an upstream quirk, not something
## particular to our builds. Pinning linear/angular velocity to zero for
## this many physics frames right after spawn absorbs that spike; by then
## the suspension has settled and the vehicle behaves normally.
const LANDING_STABILIZE_FRAMES := 30

## Relative to this node, once VehicleController/camera/HUD are all its
## direct children. Set on the camera/HUD BEFORE add_child(), since their
## own @onready vars resolve target_path/vehicle_path at _ready() time.
const VEHICLE_NODE_PATH := NodePath("../VehicleController/Vehicle")

func _ready() -> void:
	get_node("/root/MusicManager").play_race()

	var track: Node3D = load(TEST_TRACK_SCENE).instantiate()
	add_child(track)

	var spawn_point: Marker3D = track.get_node("SpawnPoint")

	var chosen_parts: Dictionary = get_node("/root/MatchState").chosen_parts
	var vehicle_controller := VehicleBuilder.build(chosen_parts)
	vehicle_controller.name = "VehicleController"
	add_child(vehicle_controller)
	vehicle_controller.vehicle_node.global_transform = spawn_point.global_transform
	_stabilize_landing(vehicle_controller.vehicle_node)

	var camera: Camera3D = load(VEHICLE_CAMERA_SCENE).instantiate()
	camera.target_path = VEHICLE_NODE_PATH
	add_child(camera)
	camera.current = true

	var hud: CanvasLayer = load(DEBUG_HUD_SCENE).instantiate()
	hud.vehicle_path = VEHICLE_NODE_PATH
	add_child(hud)

## Runs in the background (not awaited by _ready) so camera/HUD setup isn't
## delayed by it. See LANDING_STABILIZE_FRAMES.
func _stabilize_landing(vehicle: RigidBody3D) -> void:
	for i in range(LANDING_STABILIZE_FRAMES):
		await get_tree().physics_frame
		vehicle.linear_velocity = Vector3.ZERO
		vehicle.angular_velocity = Vector3.ZERO

	## Only now does a sudden velocity change actually mean "the vehicle hit
	## something" instead of "the landing stabilizer is still forcing it".
	var damage: VehicleDamageController = vehicle.get_node("DamageController")
	damage.begin_monitoring()
