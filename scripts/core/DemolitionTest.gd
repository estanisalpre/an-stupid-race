extends Node3D
## Week-1 demolition mechanics test: one player-controlled car plus a passive
## dummy target, both dropped into the track's first two SpawnPoints, so ram
## damage / wheel-loss elimination can be validated before per-player input or
## P2P networking exist (that's the next milestone). The dummy is a real
## dynamic vehicle with its driver-input nodes turned off, not a frozen prop
## — it still reacts physically and takes damage exactly like the real thing
## when rammed.
##
## Known limitation: unlike RaceTest.gd, there's no Reset here yet (two
## vehicles instead of one makes "rebuild everything" a bit more bookkeeping)
## — restart the scene to try again for now.

const VEHICLE_CAMERA_SCENE := "res://scenes/vehicle/VehicleCamera.tscn"
const DEBUG_HUD_SCENE := "res://scenes/ui/DebugHUD.tscn"
const LANDING_STABILIZE_FRAMES := 30
const ARENA_RADIUS := 45.0 ## matches the arena Floor's own radius (see WarriorArena.tscn)

var _judge := DemolitionJudge.new()
var _player_vehicle: RigidBody3D

func _ready() -> void:
	add_child(_judge)

	var match_state: Node = get_node("/root/MatchState")
	var track: Node3D = load(match_state.track_scene_path).instantiate()
	add_child(track)

	var spawn_points: Node3D = track.get_node("Map/SpawnPoints")
	var spawn_1: Node3D = spawn_points.get_child(0)
	var spawn_2: Node3D = spawn_points.get_child(1)
	var chosen_parts: Dictionary = match_state.chosen_parts

	_player_vehicle = _spawn_vehicle(chosen_parts, spawn_1.global_transform, true)
	_spawn_vehicle(chosen_parts, spawn_2.global_transform, false)

	_judge.round_over.connect(_on_round_over)
	_judge.start_round()

func _spawn_vehicle(chosen_parts: Dictionary, spawn_transform: Transform3D, is_player: bool) -> RigidBody3D:
	var controller: Node3D = VehicleBuilder.build(chosen_parts)
	add_child(controller)
	var vehicle: RigidBody3D = controller.vehicle_node
	vehicle.global_transform = spawn_transform

	if not is_player:
		## Stops gevp's own driver-input relay (steer/throttle/brake/handbrake)
		## plus the two controllers that separately read global Input on top of
		## it — everything else (damage, suspension, fuel) keeps running so the
		## dummy still settles and reacts physically like a real vehicle.
		controller.set_physics_process(false)
		for controller_name in ["PerformanceController", "PropulsionController"]:
			var input_node: Node = vehicle.get_node_or_null(controller_name)
			if input_node:
				input_node.set_physics_process(false)

		## Drives gevp's own throttle_input/steering_input directly, so the
		## dummy actually wanders around instead of sitting still.
		var driver := DummyDriverAI.new()
		vehicle.add_child(driver)
		driver.setup(vehicle, ARENA_RADIUS)

	_stabilize_landing(vehicle)

	if is_player:
		var camera: Camera3D = load(VEHICLE_CAMERA_SCENE).instantiate()
		camera.target_path = vehicle.get_path()
		add_child(camera)
		camera.current = true

		var hud: CanvasLayer = load(DEBUG_HUD_SCENE).instantiate()
		hud.vehicle_path = vehicle.get_path()
		add_child(hud)

	return vehicle

## See RaceTest.gd's identical stabilizer for why this exists (gevp's
## first-physics-frame velocity spike on spawn).
func _stabilize_landing(vehicle: RigidBody3D) -> void:
	for i in range(LANDING_STABILIZE_FRAMES):
		await get_tree().physics_frame
		vehicle.linear_velocity = Vector3.ZERO
		vehicle.angular_velocity = Vector3.ZERO

	var damage: VehicleDamageController = vehicle.get_node("DamageController")
	damage.begin_monitoring()
	_judge.register_vehicle(vehicle, damage)

func _on_round_over(winner: RigidBody3D) -> void:
	if winner == _player_vehicle:
		print("GANASTE")
	elif winner == null:
		print("EMPATE - todos eliminados")
	else:
		print("PERDISTE")
