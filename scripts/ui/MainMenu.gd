extends Control
## Entry point screen. PLAY kicks off the container draft flow
## (Loading -> ContainerSelect -> Garage). OPTIONS/CREDITS open as
## overlays on top of this scene (ModalLayer) without touching the menu
## music; QUIT closes the game outright.

const OPTIONS_MODAL_SCENE := "res://scenes/ui/OptionsModal.tscn"
const CREDITS_MODAL_SCENE := "res://scenes/ui/CreditsModal.tscn"

@onready var _play_button: Button = %PlayButton
@onready var _options_button: Button = %OptionsButton
@onready var _credits_button: Button = %CreditsButton
@onready var _quit_button: Button = %QuitButton
@onready var _debug_vehicle_button: Button = %DebugVehicleButton
@onready var _modal_layer: CanvasLayer = %ModalLayer

func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_options_button.pressed.connect(_on_options_pressed)
	_credits_button.pressed.connect(_on_credits_pressed)
	_quit_button.pressed.connect(_on_quit_pressed)
	_debug_vehicle_button.pressed.connect(_on_debug_vehicle_pressed)
	get_node("/root/MusicManager").play_menu()

func _on_play_pressed() -> void:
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

func _on_debug_vehicle_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
