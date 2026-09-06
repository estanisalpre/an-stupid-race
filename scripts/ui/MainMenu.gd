extends Control
## Entry point screen. PLAY kicks off the container draft flow
## (Loading -> ContainerSelect -> Garage). OPTIONS/CREDITS open as
## overlays on top of this scene (ModalLayer) without touching the menu
## music; QUIT closes the game outright. DEBUG: VEHICLE TEST skips the whole
## draft/build flow and drops straight onto the track with a fixed vehicle
## (see _on_debug_vehicle_pressed) — for iterating on vehicle physics/feel
## without re-placing parts by hand every time.

const OPTIONS_MODAL_SCENE := "res://scenes/ui/OptionsModal.tscn"
const CREDITS_MODAL_SCENE := "res://scenes/ui/CreditsModal.tscn"
const RACE_TEST_SCENE := "res://scenes/race/RaceTest.tscn"
const DEBUG_CONTAINER := "res://data/containers/pool/container_001.tres"

## Local to the base's own frame (see Garage.gd's _wheel_role_for): forward
## is -Z, left is -X. Inset from container_001's base_wooden_floor's default
## wheel_footprint (6.0, 3.6) so the wheels sit inside it, not right on the
## edge.
const DEBUG_WHEEL_OFFSETS := {
	"FRONT_LEFT": Vector3(-2.25, 0.0, -1.35),
	"FRONT_RIGHT": Vector3(2.25, 0.0, -1.35),
	"REAR_LEFT": Vector3(-2.25, 0.0, 1.35),
	"REAR_RIGHT": Vector3(2.25, 0.0, 1.35),
}

## x/z offset for every other category (y is the base's rest height, filled
## in at runtime once the base part is known). Exact spacing mostly doesn't
## matter yet — bodies/suspension/accessories have no models at all in the
## catalog today, so they render as nothing regardless of where they sit.
const DEBUG_PART_OFFSETS := {
	"steering": Vector2(0.0, -1.0),
	"seats": Vector2(0.0, -0.3),
	"engines": Vector2(0.0, 0.6),
	"propulsion": Vector2(0.0, 1.3),
	"fuel": Vector2(0.0, 1.9),
	"bodies": Vector2(0.0, 0.0),
	"suspension": Vector2(1.5, 0.0),
	"accessories": Vector2(-1.5, 0.0),
}

@onready var _play_button: Button = %PlayButton
@onready var _options_button: Button = %OptionsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _debug_vehicle_button: Button = %DebugVehicleButton
@onready var _modal_layer: CanvasLayer = %ModalLayer

func _ready() -> void:
	## Defensive: VehicleCamera captures the mouse during a race (for
	## look-around) and only releases it on ESC — if the player somehow
	## lands back here without pressing that, the menu buttons would be
	## unclickable with a hidden cursor.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play_button.pressed.connect(_on_play_pressed)
	_options_button.pressed.connect(_on_options_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_debug_vehicle_button.pressed.connect(_on_debug_vehicle_pressed)
	get_node("/root/MusicManager").play_menu()

func _on_play_pressed() -> void:
	## Undoes any leftover DEBUG: VEHICLE TEST track override (see
	## _on_debug_vehicle_pressed) so a real match never lands on the tuning
	## track by accident.
	get_node("/root/MatchState").track_scene_path = "res://scenes/race/tracks/WarriorArena.tscn"
	get_tree().change_scene_to_file("res://scenes/main/Loading.tscn")

func _on_options_pressed() -> void:
	_open_modal(OPTIONS_MODAL_SCENE)

func _on_credits_pressed() -> void:
	_open_modal(CREDITS_MODAL_SCENE)

func _open_modal(scene_path: String) -> void:
	if _modal_layer.get_child_count() > 0:
		return
	_modal_layer.add_child(load(scene_path).instantiate())

func _on_quit_pressed() -> void:
	get_tree().quit()

## Skips Loading/ContainerSelect/Garage entirely: always the same
## parts/positions, straight onto the track — every category filled in
## (base, wheels, and every DEBUG_PART_OFFSETS entry), not just whatever
## container_001 happens to include. Prefers a modeled part from the WHOLE
## catalog per category (see _best_modeled_part) so the test car actually
## looks like something wherever a model exists yet, rather than being
## limited to one random container's draw.
func _on_debug_vehicle_pressed() -> void:
	var container: ContainerDefinition = load(DEBUG_CONTAINER)
	var catalog: Dictionary = ContainerPoolGenerator.load_all_parts()
	var base_part := _best_modeled_part(PartCategories.BASE, catalog, container.base)
	var rest_y := base_part.base_ride_height + base_part.base_surface_height

	var wheel_data := {}
	var wheel_part := _best_modeled_part(PartCategories.WHEELS, catalog, container.wheels)
	for role in DEBUG_WHEEL_OFFSETS:
		wheel_data[role] = {"part": wheel_part, "position": DEBUG_WHEEL_OFFSETS[role]}

	var selections := {"base": base_part, "wheels": wheel_data}
	for category in DEBUG_PART_OFFSETS:
		var part := _best_modeled_part(category, catalog, container.get_parts(category))
		if part == null:
			continue
		var offset: Vector2 = DEBUG_PART_OFFSETS[category]
		selections[category] = {
			"part": part, "position": Vector3(offset.x, rest_y, offset.y), "rotation_y": 0.0,
		}

	get_node("/root/MatchState").player_container = container
	get_node("/root/MatchState").chosen_parts = selections
	## Long, flat, zero obstacles — see scenes/world/TuningTrack.tscn — so
	## tweaking a part's stats (mass, engine_power, wheel_top_speed_kmh, drag,
	## the AccelerationCurve/VehiclePerformanceFormulas constants...) and
	## re-testing means editing a number and hitting Play again, not fighting
	## speed bumps just to see a straight-line result.
	get_node("/root/MatchState").track_scene_path = "res://scenes/world/TuningTrack.tscn"
	get_tree().change_scene_to_file(RACE_TEST_SCENE)

## Prefers a modeled part from the whole catalog (a single container's draw
## is random and might not include one), then falls back to container_001's
## own pick for this category, then to the catalog's first entry — only
## null if the category has no parts defined anywhere at all.
func _best_modeled_part(category: String, catalog: Dictionary, container_parts: Array[PartDefinition]) -> PartDefinition:
	var catalog_parts: Array[PartDefinition] = catalog.get(category, [])
	for part in catalog_parts:
		if part.visual_scene != null:
			return part
	if not container_parts.is_empty():
		return container_parts[0]
	if not catalog_parts.is_empty():
		return catalog_parts[0]
	return null
