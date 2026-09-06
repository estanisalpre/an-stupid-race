extends Node3D
## Landing scene after Garage's FINISH button. Builds the vehicle from
## MatchState.chosen_parts (see VehicleBuilder.gd) and drops it on
## TestTrack at its SpawnPoint, drivable with the same controls as
## Main.gd's Phase-1 prototype.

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

var _spawn_transform: Transform3D
var _vehicle_controller: Node3D
var _camera: Camera3D
var _hud: CanvasLayer

func _ready() -> void:
	get_node("/root/MusicManager").play_race()

	var track: Node3D = load(get_node("/root/MatchState").track_scene_path).instantiate()
	add_child(track)

	## Tracks with a single fixed grid ("SpawnPoint") keep using it; tracks
	## built for up to 8 players (a "SpawnPoints" container of loose,
	## hand-placed spots) fall back to the first one until real multiplayer
	## grid assignment exists.
	var spawn_point: Node3D = track.get_node_or_null("SpawnPoint")
	if not spawn_point:
		spawn_point = track.get_node("SpawnPoints").get_child(0)
	_spawn_transform = spawn_point.global_transform

	_spawn_vehicle()

func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("Reset"):
		_reset_vehicle()

## Full reset, not just "back on the road": repaired parts, full tank, no
## leftover debris — going off-track or wrecking the build shouldn't force
## closing and reopening the game. Rebuilding from scratch (instead of
## trying to surgically un-detach/repair individual parts) is the simplest
## way to actually get every part back to its original visual and health,
## since a detached part's node is already gone from the vehicle by the time
## it's debris (see VehicleDamageController._detach) — there's nothing left
## to reattach in place.
func _reset_vehicle() -> void:
	remove_child(_vehicle_controller)
	_vehicle_controller.queue_free()
	remove_child(_camera)
	_camera.queue_free()
	remove_child(_hud)
	_hud.queue_free()
	for debris in get_tree().get_nodes_in_group(VehicleDamageController.DEBRIS_GROUP):
		debris.queue_free()

	_spawn_vehicle()

## Builds the vehicle (from the same MatchState.chosen_parts every time —
## Reset intentionally rebuilds the SAME build, not a new draft) plus its
## camera and HUD, and drops it at the spawn point. Shared by _ready() and
## _reset_vehicle() so both take the exact same path.
func _spawn_vehicle() -> void:
	var chosen_parts: Dictionary = get_node("/root/MatchState").chosen_parts
	_vehicle_controller = VehicleBuilder.build(chosen_parts)
	_vehicle_controller.name = "VehicleController"
	add_child(_vehicle_controller)
	_vehicle_controller.vehicle_node.global_transform = _spawn_transform
	_stabilize_landing(_vehicle_controller.vehicle_node)

	_camera = load(VEHICLE_CAMERA_SCENE).instantiate()
	_camera.target_path = VEHICLE_NODE_PATH
	add_child(_camera)
	_camera.current = true

	_hud = load(DEBUG_HUD_SCENE).instantiate()
	_hud.vehicle_path = VEHICLE_NODE_PATH
	add_child(_hud)

## Runs in the background (not awaited by callers) so camera/HUD setup isn't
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
