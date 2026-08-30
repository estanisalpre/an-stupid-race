extends Control
## Guided build wizard: steps through the drafted container's categories one
## at a time ("SELECT YOUR WHEELS" -> pick -> appears on the parked chassis
## with a teleport-blink -> next arrow -> next category...). The last step's
## button reads FINISH; pressing it hands the picks off to RaceTest.tscn via
## MatchState so the assembled vehicle can actually be driven there. Not
## free drag&drop yet (that's later in Phase 2) — this is the first real
## use of the socket system (see VehicleSockets.gd and PartAttacher.gd).

const BLINK_COUNT := 3
const BLINK_INTERVAL := 0.08
const RACE_TEST_SCENE := "res://scenes/race/RaceTest.tscn"

## base first (it defines the sockets everything else plugs into), then the
## rest of PartCategories.MANDATORY, then whatever secondary parts showed up.
## Brakes aren't a step: every vehicle brakes by default (gevp's Vehicle
## handles braking itself, no part-specific hookup needed), so there's
## nothing to choose or attach for that category.
const STEP_ORDER: Array[String] = [
	"base", "wheels", "steering", "seats", "engines", "propulsion",
	"bodies", "suspension", "accessories",
]

@onready var _prompt: Label = %PromptLabel
@onready var _options_row: HBoxContainer = %OptionsRow
@onready var _next_button: Button = %NextButton
@onready var _vehicle_anchor: Node3D = %VehicleAnchor

var _container: ContainerDefinition
var _steps: Array[String] = []
var _step_index := 0
var _vehicle_root: Node3D = null
var _selections: Dictionary = {}

func _ready() -> void:
	get_node("/root/MusicManager").play_workshop()
	_container = get_node("/root/MatchState").player_container
	_next_button.pressed.connect(_on_next_pressed)
	_next_button.visible = false

	if _container == null:
		_prompt.text = "NO CONTAINER SELECTED."
		return

	for category in STEP_ORDER:
		if not _container.get_parts(category).is_empty():
			_steps.append(category)

	if _steps.is_empty():
		_prompt.text = "THIS CONTAINER WAS EMPTY. (That's a bug, not a feature.)"
		return

	_show_step()

func _show_step() -> void:
	for child in _options_row.get_children():
		child.queue_free()
	_next_button.visible = false

	var category := _steps[_step_index]
	_prompt.text = "SELECT YOUR %s" % category.to_upper()

	for part in _container.get_parts(category):
		var button := Button.new()
		button.text = part.display_name
		button.pressed.connect(_on_option_chosen.bind(category, part))
		_options_row.add_child(button)

func _on_option_chosen(category: String, part: PartDefinition) -> void:
	for child in _options_row.get_children():
		child.disabled = true

	_selections[category] = part

	if category == "base":
		_place_base(part)
	else:
		for instance in PartAttacher.attach(_vehicle_root, category, part):
			_blink_in(instance)

	_next_button.text = "FINISH" if _step_index == _steps.size() - 1 else "NEXT ->"
	_next_button.visible = true

func _place_base(part: PartDefinition) -> void:
	if part.visual_scene == null:
		return
	_vehicle_root = part.visual_scene.instantiate()
	_vehicle_anchor.add_child(_vehicle_root)
	_blink_in(_vehicle_root)

func _blink_in(node: Node3D) -> void:
	for i in range(BLINK_COUNT):
		node.visible = false
		await get_tree().create_timer(BLINK_INTERVAL).timeout
		node.visible = true
		await get_tree().create_timer(BLINK_INTERVAL).timeout

func _on_next_pressed() -> void:
	if _step_index == _steps.size() - 1:
		get_node("/root/MatchState").chosen_parts = _selections
		get_tree().change_scene_to_file(RACE_TEST_SCENE)
		return

	_step_index += 1
	_show_step()
