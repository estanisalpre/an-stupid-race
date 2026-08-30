extends Control
## Entry point screen. PLAY kicks off the container draft flow
## (Loading -> ContainerSelect -> Garage). Placeholder visuals on purpose.

@onready var _play_button: Button = %PlayButton
@onready var _debug_vehicle_button: Button = %DebugVehicleButton

func _ready() -> void:
	_play_button.pressed.connect(_on_play_pressed)
	_debug_vehicle_button.pressed.connect(_on_debug_vehicle_pressed)
	get_node("/root/MusicManager").play_menu()

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Loading.tscn")

func _on_debug_vehicle_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/Main.tscn")
