extends CanvasLayer
## Minimal debug readout for Phase 1: speed + control hints, plus a live
## ride-height control (see VehicleSuspensionController) so the player can
## try to clear obstacles like the track's speed bumps. How far you can
## raise it depends on the smallest wheel mounted — small wheels can't
## raise it at all, which the +/- buttons make clear by just refusing and
## showing why, rather than hiding themselves.

@export var vehicle_path: NodePath

const BLOCKED_HINT_HOLD := 2.0

var _vehicle: RigidBody3D
var _suspension: VehicleSuspensionController

func _ready() -> void:
	_vehicle = get_node_or_null(vehicle_path)
	%HintLabel.text = "WASD / ARROWS: drive     SPACE: brake     R: reset"
	%SuspensionHintLabel.text = ""

	if _vehicle != null:
		_suspension = _vehicle.get_node_or_null("SuspensionController")

	%RaiseButton.pressed.connect(_on_raise_pressed)
	%LowerButton.pressed.connect(_on_lower_pressed)
	_update_suspension_label()

func _process(_delta: float) -> void:
	if _vehicle == null:
		return
	var speed_kmh: float = _vehicle.linear_velocity.length() * 3.6
	%SpeedLabel.text = "SPEED: %d km/h" % int(round(speed_kmh))

func _on_raise_pressed() -> void:
	if _suspension == null:
		return
	if _suspension.max_boost <= 0.0:
		_show_suspension_hint("RUEDAS MUY CHICAS PARA LEVANTAR LA SUSPENSIÓN")
	elif not _suspension.raise():
		_show_suspension_hint("YA ESTÁ AL MÁXIMO PARA ESTAS RUEDAS")
	_update_suspension_label()

func _on_lower_pressed() -> void:
	if _suspension == null:
		return
	if not _suspension.lower():
		_show_suspension_hint("YA ESTÁ AL MÍNIMO")
	_update_suspension_label()

func _update_suspension_label() -> void:
	if _suspension == null:
		%ValueLabel.text = "—"
		return
	%ValueLabel.text = "%.2fm / %.2fm" % [_suspension.offset, _suspension.max_boost]

func _show_suspension_hint(text: String) -> void:
	%SuspensionHintLabel.text = text
	var tween := create_tween()
	tween.tween_interval(BLOCKED_HINT_HOLD)
	tween.tween_callback(func(): %SuspensionHintLabel.text = "")
