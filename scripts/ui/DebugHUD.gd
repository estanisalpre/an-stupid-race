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
## Keyed by index into get_health_snapshot()'s array, not by the part's
## display label — two parts in different categories could plausibly share
## a display_name, which would silently collide if the label itself were
## the key. The snapshot's order/size never changes after the panel is
## built (a broken part just flips `attached`, it doesn't disappear from
## the array), so index-based keying stays valid for the whole race.
var _health_bars: Dictionary = {} ## int index -> ProgressBar

func _ready() -> void:
	_vehicle = get_node_or_null(vehicle_path)
	%HintLabel.text = "WASD / ARROWS: drive     SPACE: brake     R: reset"

	if _vehicle != null:
		_damage = _vehicle.get_node_or_null("DamageController")
	if _damage != null:
		_build_health_panel()

func _process(_delta: float) -> void:
	if _vehicle == null:
		return
	var speed_kmh: float = _vehicle.linear_velocity.length() * 3.6
	%SpeedLabel.text = "SPEED: %d km/h" % int(round(speed_kmh))

	if _damage == null:
		return
	var snapshot := _damage.get_health_snapshot()
	for i in range(snapshot.size()):
		var bar: ProgressBar = _health_bars.get(i)
		if bar == null:
			continue
		bar.value = snapshot[i]["health"]
		bar.modulate = BROKEN_TINT if not snapshot[i]["attached"] else Color.WHITE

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
