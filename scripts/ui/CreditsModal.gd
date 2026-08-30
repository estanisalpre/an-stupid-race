extends Control
## Full-screen credits overlay: the whole panel slides up from below the
## screen, then its content scrolls upward on its own like a movie's end
## crawl. Doesn't touch MusicManager — the main menu's music just keeps
## playing underneath the whole time, on purpose.

signal closed

const CREDITS_PATH := "res://data/ui/credits.json"
const SLIDE_DURATION := 0.45
const SCROLL_SPEED := 26.0

@onready var _dim: ColorRect = %Dim
@onready var _panel: Control = %Panel
@onready var _crawl: VBoxContainer = %Crawl
@onready var _close_button: Button = %CloseButton

var _scrolling := false
var _closing := false

func _ready() -> void:
	var viewport_size := get_viewport_rect().size
	_panel.offset_bottom = viewport_size.y
	_panel.position.y = viewport_size.y
	_dim.modulate.a = 0.0
	_close_button.pressed.connect(_close)

	_build_crawl()
	_crawl.position.y = viewport_size.y

	_animate_in()

func _build_crawl() -> void:
	var file := FileAccess.open(CREDITS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	for section in parsed.get("sections", []):
		var title := Label.new()
		title.text = str(section.get("title", ""))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 26)
		_crawl.add_child(title)

		for line in section.get("lines", []):
			var label := Label.new()
			label.text = str(line)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_crawl.add_child(label)

		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(0, 36)
		_crawl.add_child(spacer)

func _animate_in() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 0.75, SLIDE_DURATION)
	tween.tween_property(_panel, "position:y", 0.0, SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.chain().tween_callback(func(): _scrolling = true)

func _process(delta: float) -> void:
	if not _scrolling:
		return
	_crawl.position.y -= SCROLL_SPEED * delta
	if _crawl.position.y < -_crawl.size.y:
		_crawl.position.y = _panel.size.y

func _close() -> void:
	if _closing:
		return
	_closing = true
	_scrolling = false

	var viewport_size := get_viewport_rect().size
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 0.0, SLIDE_DURATION)
	tween.tween_property(_panel, "position:y", viewport_size.y, SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_on_closed)

func _on_closed() -> void:
	closed.emit()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
