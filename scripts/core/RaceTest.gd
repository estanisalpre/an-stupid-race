extends Node3D
## Landing scene after Garage's FINISH button. Builds the vehicle from
## MatchState.chosen_parts (see VehicleBuilder.gd) and drops it on
## TestTrack at its SpawnPoint, drivable with the same controls as
## Main.gd's Phase-1 prototype.

const TEST_TRACK_SCENE := "res://scenes/world/TestTrack.tscn"
const VEHICLE_CAMERA_SCENE := "res://scenes/vehicle/VehicleCamera.tscn"
const DEBUG_HUD_SCENE := "res://scenes/ui/DebugHUD.tscn"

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

	var camera: Camera3D = load(VEHICLE_CAMERA_SCENE).instantiate()
	camera.target_path = VEHICLE_NODE_PATH
	add_child(camera)
	camera.current = true

	var hud: CanvasLayer = load(DEBUG_HUD_SCENE).instantiate()
	hud.vehicle_path = VEHICLE_NODE_PATH
	add_child(hud)
