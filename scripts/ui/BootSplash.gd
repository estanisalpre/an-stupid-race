extends Control
## First thing the game shows on boot: a short "developed by" credit before
## MainMenu. Not a legal requirement (Godot doesn't need one, and none of the
## project's own assets do either) — just a personal touch, so it's
## skippable with any input rather than forcing you through it every time
## you playtest.

const MAIN_MENU_SCENE := "res://scenes/main/MainMenu.tscn"
const FADE_DURATION := 0.6
const HOLD_DURATION := 2.0

var _tween: Tween
var _transitioned := false

func _ready() -> void:
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_DURATION)
	_tween.tween_interval(HOLD_DURATION)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_DURATION)
	_tween.tween_callback(_go_to_main_menu)

func _unhandled_input(event: InputEvent) -> void:
	if _transitioned:
		return
	var is_relevant_event := event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch
	var is_skip: bool = is_relevant_event and event.pressed
	if is_skip:
		_tween.kill()
		_go_to_main_menu()

func _go_to_main_menu() -> void:
	if _transitioned:
		return
	_transitioned = true
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
