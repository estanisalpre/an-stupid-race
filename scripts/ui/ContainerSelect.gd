extends Control
## 8 blind containers, 20s to pick one. No content is shown before picking —
## if the timer runs out, a random one is auto-assigned so the flow never
## gets stuck. See PARTS_CATALOG.md ("pool de piezas por partida").

const CONTAINER_COUNT := 8

@onready var _grid: GridContainer = %ContainerGrid
@onready var _countdown_label: Label = %CountdownLabel
@onready var _timer: Timer = %SelectTimer

var _picked := false

func _ready() -> void:
	for i in range(_grid.get_child_count()):
		var button := _grid.get_child(i) as Button
		button.text = "CONTAINER %02d" % (i + 1)
		button.pressed.connect(_on_container_picked.bind(i))
	_timer.timeout.connect(_on_timer_timeout)

func _process(_delta: float) -> void:
	if not _picked:
		_countdown_label.text = "00:%02d" % ceili(_timer.time_left)

func _on_container_picked(index: int) -> void:
	if _picked:
		return
	_confirm_pick(index)

func _on_timer_timeout() -> void:
	if _picked:
		return
	_confirm_pick(randi() % CONTAINER_COUNT)

func _confirm_pick(index: int) -> void:
	_picked = true
	_timer.stop()
	var match_state := get_node("/root/MatchState")
	var containers: Array = match_state.containers_in_play
	if index >= 0 and index < containers.size():
		match_state.player_container = containers[index]
	get_tree().change_scene_to_file("res://scenes/workshop/Garage.tscn")
