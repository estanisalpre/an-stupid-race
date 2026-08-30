extends Control
## Tabbed options overlay (General / Gráficos / Sonido / Controles), slides
## up the same way CreditsModal does. Tab contents are built here in code
## rather than hand-laid-out in the scene — simpler than four nested
## sub-scenes for what's currently a handful of rows each.
##
## GUARDAR pushes the edited values into SettingsManager, applies them
## immediately (audio bus volumes, fullscreen, vsync) and persists them to
## disk, then shows the "GUARDADO" toast. VOLVER just discards whatever was
## changed since the modal opened (SettingsManager itself was never
## touched) and closes.

signal closed

const SLIDE_DURATION := 0.4
const TOAST_HOLD := 1.4
const TOAST_FADE := 0.4

@onready var _dim: ColorRect = %Dim
@onready var _panel: Control = %Panel
@onready var _tabs: TabContainer = %Tabs
@onready var _back_button: Button = %BackButton
@onready var _save_button: Button = %SaveButton
@onready var _saved_toast: Label = %SavedToast

var _language_option: OptionButton
var _fullscreen_toggle: CheckButton
var _vsync_toggle: CheckButton
var _volume_sliders: Dictionary = {}

func _ready() -> void:
	var settings := get_node("/root/SettingsManager")

	_build_general_tab(settings)
	_build_graphics_tab(settings)
	_build_sound_tab(settings)
	_build_controls_tab()
	_tabs.current_tab = 0

	_back_button.pressed.connect(_close)
	_save_button.pressed.connect(_on_save_pressed)

	var viewport_size := get_viewport_rect().size
	_panel.offset_bottom = viewport_size.y
	_panel.position.y = viewport_size.y
	_dim.modulate.a = 0.0
	_saved_toast.modulate.a = 0.0

	_animate_in()

func _make_row(label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var label := Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	row.add_child(label)
	return row

func _build_general_tab(settings: Node) -> void:
	var tab := VBoxContainer.new()
	tab.name = "GENERAL"
	tab.add_theme_constant_override("separation", 12)
	_tabs.add_child(tab)

	var row := _make_row("Idioma")
	_language_option = OptionButton.new()
	_language_option.add_item("Español", 0)
	_language_option.add_item("English", 1)
	_language_option.select(0 if settings.language == "es" else 1)
	row.add_child(_language_option)
	tab.add_child(row)

func _build_graphics_tab(settings: Node) -> void:
	var tab := VBoxContainer.new()
	tab.name = "GRÁFICOS"
	tab.add_theme_constant_override("separation", 12)
	_tabs.add_child(tab)

	var fullscreen_row := _make_row("Pantalla completa")
	_fullscreen_toggle = CheckButton.new()
	_fullscreen_toggle.button_pressed = settings.fullscreen
	fullscreen_row.add_child(_fullscreen_toggle)
	tab.add_child(fullscreen_row)

	var vsync_row := _make_row("V-Sync")
	_vsync_toggle = CheckButton.new()
	_vsync_toggle.button_pressed = settings.vsync
	vsync_row.add_child(_vsync_toggle)
	tab.add_child(vsync_row)

func _build_sound_tab(settings: Node) -> void:
	var tab := VBoxContainer.new()
	tab.name = "SONIDO"
	tab.add_theme_constant_override("separation", 12)
	_tabs.add_child(tab)

	for bus_name in ["Master", "Music", "Ambience"]:
		var row := _make_row(bus_name)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = settings.bus_volumes.get(bus_name, 1.0)
		slider.custom_minimum_size = Vector2(260, 0)
		row.add_child(slider)
		tab.add_child(row)
		_volume_sliders[bus_name] = slider

## Read-only for now — just so the player can see what's bound to what.
## Rebinding is a real feature on its own; not part of this pass.
func _build_controls_tab() -> void:
	var tab := ScrollContainer.new()
	tab.name = "CONTROLES"
	_tabs.add_child(tab)

	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	tab.add_child(list)

	for action in InputMap.get_actions():
		var action_name := String(action)
		if action_name.begins_with("ui_"):
			continue
		var events := InputMap.action_get_events(action)
		if events.is_empty():
			continue

		var key_strings: Array[String] = []
		for event in events:
			key_strings.append(event.as_text())

		var row := _make_row(action_name)
		var keys_label := Label.new()
		keys_label.text = ", ".join(key_strings)
		row.add_child(keys_label)
		list.add_child(row)

func _animate_in() -> void:
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 0.75, SLIDE_DURATION)
	tween.tween_property(_panel, "position:y", 0.0, SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _close() -> void:
	var viewport_size := get_viewport_rect().size
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_dim, "modulate:a", 0.0, SLIDE_DURATION)
	tween.tween_property(_panel, "position:y", viewport_size.y, SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(_on_closed)

func _on_closed() -> void:
	closed.emit()
	queue_free()

func _on_save_pressed() -> void:
	var settings := get_node("/root/SettingsManager")
	settings.language = "es" if _language_option.selected == 0 else "en"
	settings.fullscreen = _fullscreen_toggle.button_pressed
	settings.vsync = _vsync_toggle.button_pressed
	for bus_name in _volume_sliders:
		settings.bus_volumes[bus_name] = _volume_sliders[bus_name].value

	settings.apply()
	settings.save_to_disk()
	_show_saved_toast()

func _show_saved_toast() -> void:
	_saved_toast.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_interval(TOAST_HOLD)
	tween.tween_property(_saved_toast, "modulate:a", 0.0, TOAST_FADE)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
