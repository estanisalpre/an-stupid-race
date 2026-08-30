class_name PartDragChip
extends Button
## Draggable palette chip for the Garage's free-form build step (see
## Garage.gd). Carries the category/part it represents so the root Control's
## _drop_data can figure out where it lands. Shows the part's icon (when it
## has one) above a small display_name label.

signal drag_ended

const FONT_SIZE := 14
const MIN_SIZE := Vector2(96, 96)
const ICON_MAX_WIDTH := 48

var category: String
var part: PartDefinition

func _ready() -> void:
	text = part.display_name
	custom_minimum_size = MIN_SIZE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", FONT_SIZE)

	if part.icon != null:
		icon = part.icon
		expand_icon = true
		icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		add_theme_constant_override("icon_max_width", ICON_MAX_WIDTH)

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := Label.new()
	preview.text = text
	preview.modulate = Color(1, 1, 1, 0.85)
	set_drag_preview(preview)
	Input.set_default_cursor_shape(Input.CURSOR_DRAG)
	return {"category": category, "part": part}

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END:
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		drag_ended.emit()
