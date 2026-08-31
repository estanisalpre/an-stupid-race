extends CanvasLayer
## Minimal debug readout for Phase 1: speed + control hints, plus a health
## panel (one row per registered part — see VehicleDamageController) built in
## code since the number of parts varies per vehicle. Ride-height control
## used to live here; it's now a Garage (workshop) control instead, set once
## before the race and locked in for the run (see VehicleSuspensionController
## and VehicleBuilder.build()).

@export var vehicle_path: NodePath

const BROKEN_TINT := Color(0.4, 0.4, 0.4)

var _vehicle: RigidBody3D
var _damage: VehicleDamageController
var _fuel: VehicleFuelSystem
var _fuel_bar: ProgressBar
var _propulsion: VehiclePropulsionController
var _boost_label: Label
var _low_fuel_alert_label: Label
var _low_fuel_alert_until_msec: int = 0

const LOW_FUEL_ALERT_TEXT := "No tienes suficiente combustible para usar el boost :("
const LOW_FUEL_ALERT_DURATION_MSEC := 2500

## Speed-line-style screen distortion (see shaders/speed_distortion.gdshader)
## — nothing below the threshold, ramping to full intensity by the ceiling.
const SPEED_DISTORTION_THRESHOLD_KMH := 120.0
const SPEED_DISTORTION_FULL_KMH := 220.0
@onready var _speed_distortion: ColorRect = %SpeedDistortion
## Keyed by index into get_health_snapshot()'s array, not by the part's
## display label — two parts in different categories could plausibly share
## a display_name, which would silently collide if the label itself were
## the key. The snapshot's order/size never changes after the panel is
## built (a broken part just flips `attached`, it doesn't disappear from
## the array), so index-based keying stays valid for the whole race.
var _health_bars: Dictionary = {} ## int index -> ProgressBar

func _ready() -> void:
	_vehicle = get_node_or_null(vehicle_path)
	%HintLabel.text = "WASD / ARROWS: drive     SPACE: brake     X: boost     R: reset     MOUSE: orbit camera (ESC: release mouse)"

	if _vehicle != null:
		_damage = _vehicle.get_node_or_null("DamageController")
		_fuel = _vehicle.get_node_or_null("FuelSystem")
		_propulsion = _vehicle.get_node_or_null("PropulsionController")
	if _damage != null:
		_build_health_panel()
	if _fuel != null:
		_build_fuel_gauge()
	if _propulsion != null:
		_propulsion.boost_denied_low_fuel.connect(_on_boost_denied_low_fuel)

func _process(_delta: float) -> void:
	if _vehicle == null:
		return
	var speed_kmh: float = _vehicle.linear_velocity.length() * 3.6
	%SpeedLabel.text = "SPEED: %d km/h   GEAR: %s" % [int(round(speed_kmh)), _gear_label()]

	var distortion_range := SPEED_DISTORTION_FULL_KMH - SPEED_DISTORTION_THRESHOLD_KMH
	var distortion := clampf((speed_kmh - SPEED_DISTORTION_THRESHOLD_KMH) / distortion_range, 0.0, 1.0)
	_speed_distortion.material.set_shader_parameter("intensity", distortion)

	if _fuel != null and _fuel_bar != null:
		_fuel_bar.value = _fuel.get_fuel_fraction()

	if _propulsion != null and _boost_label != null:
		_boost_label.visible = _propulsion.is_boosting()

	if _low_fuel_alert_label != null and _low_fuel_alert_label.visible and Time.get_ticks_msec() > _low_fuel_alert_until_msec:
		_low_fuel_alert_label.visible = false

	if _damage == null:
		return
	var snapshot := _damage.get_health_snapshot()
	for i in range(snapshot.size()):
		var bar: ProgressBar = _health_bars.get(i)
		if bar == null:
			continue
		bar.value = snapshot[i]["health"]
		bar.modulate = BROKEN_TINT if not snapshot[i]["attached"] else Color.WHITE

## gevp's current_gear: -1 reverse, 0 neutral, 1+ forward gears. _vehicle is
## typed RigidBody3D (not Vehicle) so this same HUD can serve any rigidbody
## in the future, not just gevp's — hence the "is Vehicle" check instead of
## just reading the property straight off.
func _gear_label() -> String:
	if not (_vehicle is Vehicle):
		return "-"
	var gear: int = (_vehicle as Vehicle).current_gear
	if gear == -1:
		return "R"
	if gear == 0:
		return "N"
	return str(gear)

func _on_boost_denied_low_fuel() -> void:
	if _low_fuel_alert_label == null:
		return
	_low_fuel_alert_label.visible = true
	_low_fuel_alert_until_msec = Time.get_ticks_msec() + LOW_FUEL_ALERT_DURATION_MSEC

## Single bar, top-left, next to the speed readout — fuel doesn't need a
## per-part breakdown like the health panel does, just one shared gauge.
## The low-fuel alert label sits in its own row directly above it (see
## _on_boost_denied_low_fuel), hidden until the player tries to boost dry.
func _build_fuel_gauge() -> void:
	_low_fuel_alert_label = Label.new()
	_low_fuel_alert_label.text = LOW_FUEL_ALERT_TEXT
	_low_fuel_alert_label.anchor_left = 0.0
	_low_fuel_alert_label.anchor_top = 0.0
	_low_fuel_alert_label.offset_left = 12.0
	_low_fuel_alert_label.offset_top = 24.0
	_low_fuel_alert_label.add_theme_font_size_override("font_size", 11)
	_low_fuel_alert_label.add_theme_color_override("font_color", Color.ORANGE_RED)
	_low_fuel_alert_label.visible = false
	add_child(_low_fuel_alert_label)

	var row := HBoxContainer.new()
	row.anchor_left = 0.0
	row.anchor_top = 0.0
	row.offset_left = 12.0
	row.offset_top = 40.0
	add_child(row)

	var label := Label.new()
	label.text = "FUEL"
	label.custom_minimum_size = Vector2(40, 0)
	label.add_theme_font_size_override("font_size", 11)
	row.add_child(label)

	_fuel_bar = ProgressBar.new()
	_fuel_bar.min_value = 0.0
	_fuel_bar.max_value = 1.0
	_fuel_bar.value = _fuel.get_fuel_fraction()
	_fuel_bar.show_percentage = false
	_fuel_bar.custom_minimum_size = Vector2(100, 12)
	row.add_child(_fuel_bar)

	_boost_label = Label.new()
	_boost_label.text = "BOOST"
	_boost_label.add_theme_font_size_override("font_size", 11)
	_boost_label.add_theme_color_override("font_color", Color.ORANGE)
	_boost_label.visible = false
	row.add_child(_boost_label)

## Built once from the snapshot at race start — the set of registered parts
## never changes after that (a broken part stays registered with health at
## 0.0 instead of disappearing), so only each bar's value/tint needs updating
## per frame, not the row structure itself.
func _build_health_panel() -> void:
	var panel := VBoxContainer.new()
	## Anchored to the bottom-left corner as a single point (not stretched),
	## growing upward as rows are added (GROW_DIRECTION_BEGIN) so it never
	## creeps below the screen's bottom edge regardless of how many parts a
	## given vehicle registers.
	panel.anchor_left = 0.0
	panel.anchor_right = 0.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = 12.0
	panel.offset_top = -12.0
	panel.add_theme_constant_override("separation", 2)
	add_child(panel)

	var snapshot := _damage.get_health_snapshot()
	for i in range(snapshot.size()):
		var entry: Dictionary = snapshot[i]
		var row := HBoxContainer.new()
		panel.add_child(row)

		var label := Label.new()
		label.text = entry["label"]
		label.custom_minimum_size = Vector2(70, 0)
		label.add_theme_font_size_override("font_size", 11)
		row.add_child(label)

		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 1.0
		bar.value = entry["health"]
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(50, 8)
		row.add_child(bar)

		_health_bars[i] = bar
