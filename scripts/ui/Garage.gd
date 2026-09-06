extends Control
## Build flow: pick the base by click (it defines the placeholder area and
## rest height everything else drops onto), then every other part in the
## drafted container shows up as a draggable chip (PartDragChip). Drops (and
## re-drags of already-placed parts) are ray-cast into the 3D scene and land
## exactly where the cursor points — nothing snaps to a fixed spot. A part
## previews green while it's over open space on the base and red while it's
## off the placeholder or overlapping another part; only a green drop is
## accepted. While a part is actively grabbed (either fresh from the palette
## or an already-placed one being re-dragged), Q/E rotate it and Shift/Ctrl
## raise/lower it. Wheels don't rotate, and use their own (usually wider)
## placement area since a wheel stance wider than the base's own footprint
## is normal — Shift/Ctrl still raises/lowers them, but capped so they
## never rise above the base itself (the base is their ceiling, the mirror
## of the floor everything else rests on). Wheels' front/rear + left/right role
## (needed by VehicleBuilder's physics rig) is inferred from which quadrant
## of the base they land in, not from a fixed socket. FINISH lights up once
## every mandatory category (all 4 wheel roles included) is filled, and
## hands the picks off to DemolitionTest.tscn via MatchState.

const BATTLE_SCENE := "res://scenes/race/DemolitionTest.tscn"
const BLINK_COUNT := 3
const BLINK_INTERVAL := 0.08

## How close (in screen pixels) a click needs to land to an already-placed
## part before it counts as "grab this one to move it".
const GRAB_RADIUS_PX := 40.0

const GHOST_VALID_COLOR := Color(0.3, 1.0, 0.3, 0.55)
const GHOST_INVALID_COLOR := Color(1.0, 0.25, 0.25, 0.55)

## GeometryInstance3D.transparency, not opacity — 0.8 transparency = 20%
## opacity. Wheels sit at floor height, effectively "inside" a tall base
## (like a lifeboat hull) rather than obviously beside it, so fading the
## base while a wheel is actively being placed/moved is what actually lets
## you see where it's landing underneath.
const WHEEL_PLACEMENT_TRANSPARENCY := 0.8

## Q/E rotation speed and Shift/Ctrl height speed while a part is grabbed.
const ROTATE_SPEED := deg_to_rad(90.0)
const HEIGHT_SPEED := 1.0

## Same step as VehicleSuspensionController.STEP — kept as its own constant
## here rather than referencing that class, since this is a one-off Garage
## control (set once, then locked for the race) and not worth a cross-file
## dependency for a single shared number.
const RIDE_HEIGHT_STEP := 0.01

const WHEEL_ROLES: Array[String] = ["FRONT_LEFT", "FRONT_RIGHT", "REAR_LEFT", "REAR_RIGHT"]

## base first (it defines the placeholder everything else drops onto), then
## the rest of PartCategories.MANDATORY, then whatever secondary parts
## showed up. Brakes aren't offered as a part: every vehicle brakes by
## default (gevp's Vehicle handles braking itself), so there's nothing to
## drag or attach for that category. Fuel IS offered — every container's
## pool only ever contains the one gas_tank part, but the player still has
## to drag it on like anything else for FINISH to unlock (see PartCategories.FUEL).
const STEP_ORDER: Array[String] = [
	"base", "wheels", "steering", "seats", "engines", "propulsion", "fuel",
	"bodies", "suspension", "accessories",
]

@onready var _prompt: Label = %PromptLabel
@onready var _options_row: HBoxContainer = %OptionsRow
@onready var _next_button: Button = %NextButton
@onready var _vehicle_anchor: Node3D = %VehicleAnchor

var _container: ContainerDefinition
var _steps: Array[String] = []
var _vehicle_root: Node3D = null
var _base_part: PartDefinition = null
var _in_freeform := false

## Everything currently placed on the base. Keyed by category for non-wheel
## parts (only one active placement per category — a fresh drop replaces
## the old one), or "wheel:<ROLE>" for wheels. Each value:
## {category, role, part, instance, position (local to _vehicle_root)}.
var _placed: Dictionary = {}

## Non-empty while an already-placed part is being re-dragged: {id,
## category, part, instance, original_position, pending_position, pending_valid}.
var _moving: Dictionary = {}

var _new_part_ghost: Node3D = null
var _ghost_committed := false
var _new_part_category := ""
var _new_part_part: PartDefinition = null

## Accumulated while a part is grabbed (either a fresh ghost or an existing
## one via _moving): rotation.y and height-above-rest-height, driven by
## Q/E/Shift/Ctrl in _process. Seeded from the part's current values when
## you pick up something already adjusted, so re-grabbing it doesn't snap it
## back to unrotated/base height.
var _drag_rotation_y := 0.0
var _drag_height_offset := 0.0

## Ride height chosen in the Garage, carried into VehicleBuilder.build() and
## locked for the race (see VehicleSuspensionController — this replaces the
## old in-race +/- HUD control). Only adjustable once all 4 wheels are
## placed, since the cap depends on which wheels got mounted.
var _ride_height_offset := 0.0
var _ride_height_max := 0.0
var _ride_height_row: HBoxContainer = null
var _ride_height_value_label: Label = null

var _valid_material: StandardMaterial3D
var _invalid_material: StandardMaterial3D

## Snapshot of the base model's OWN nodes (taken right after instancing it,
## before any placed part/arrow/ghost becomes a sibling under _vehicle_root)
## — so fading "the base" only fades the base's own meshes, never whatever
## else has been dropped onto it.
var _base_visual_nodes: Array[Node] = []

func _ready() -> void:
	get_node("/root/MusicManager").play_workshop()
	_container = get_node("/root/MatchState").player_container
	_next_button.pressed.connect(_on_next_pressed)
	_next_button.visible = false

	_valid_material = _make_tint_material(GHOST_VALID_COLOR)
	_invalid_material = _make_tint_material(GHOST_INVALID_COLOR)
	_build_ride_height_control()

	if _container == null:
		_prompt.text = "NO CONTAINER SELECTED."
		return

	for category in STEP_ORDER:
		if not _container.get_parts(category).is_empty():
			_steps.append(category)

	if _steps.is_empty():
		_prompt.text = "THIS CONTAINER WAS EMPTY. (That's a bug, not a feature.)"
		return

	_show_base_options()

func _show_base_options() -> void:
	_prompt.text = "SELECT YOUR BASE"
	for part in _container.get_parts("base"):
		var button := Button.new()
		button.text = part.display_name
		button.pressed.connect(_on_base_chosen.bind(part))
		_options_row.add_child(button)

## Built in code, the same way _show_base_options() builds its Button.new()s
## — this is a debug-adjacent utility control, not worth hand-editing
## Garage.tscn's node tree for. Hidden until all 4 wheel roles are placed
## (see _update_ride_height_control), since the cap depends on which wheels
## end up mounted.
func _build_ride_height_control() -> void:
	_ride_height_row = HBoxContainer.new()
	_ride_height_row.name = "RideHeightRow"
	_ride_height_row.visible = false
	_ride_height_row.anchor_left = 1.0
	_ride_height_row.anchor_top = 1.0
	_ride_height_row.anchor_right = 1.0
	_ride_height_row.anchor_bottom = 1.0
	_ride_height_row.offset_left = -320.0
	_ride_height_row.offset_top = -108.0
	_ride_height_row.offset_right = -22.0
	_ride_height_row.offset_bottom = -68.0
	_ride_height_row.add_theme_constant_override("separation", 10)
	add_child(_ride_height_row)

	var caption := Label.new()
	caption.text = "RIDE HEIGHT"
	_ride_height_row.add_child(caption)

	var minus_button := Button.new()
	minus_button.text = "-"
	minus_button.custom_minimum_size = Vector2(36, 36)
	minus_button.pressed.connect(_on_ride_height_minus_pressed)
	_ride_height_row.add_child(minus_button)

	_ride_height_value_label = Label.new()
	_ride_height_value_label.custom_minimum_size = Vector2(110, 0)
	_ride_height_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ride_height_row.add_child(_ride_height_value_label)

	var plus_button := Button.new()
	plus_button.text = "+"
	plus_button.custom_minimum_size = Vector2(36, 36)
	plus_button.pressed.connect(_on_ride_height_plus_pressed)
	_ride_height_row.add_child(plus_button)

func _on_ride_height_minus_pressed() -> void:
	_ride_height_offset = clampf(_ride_height_offset - RIDE_HEIGHT_STEP, 0.0, _ride_height_max)
	_vehicle_anchor.position.y = _ride_height_offset
	_refresh_ride_height_label()

func _on_ride_height_plus_pressed() -> void:
	_ride_height_offset = clampf(_ride_height_offset + RIDE_HEIGHT_STEP, 0.0, _ride_height_max)
	_vehicle_anchor.position.y = _ride_height_offset
	_refresh_ride_height_label()

func _refresh_ride_height_label() -> void:
	_ride_height_value_label.text = "%.2fm / %.2fm" % [_ride_height_offset, _ride_height_max]

## Only visible once all 4 wheel roles are placed — the cap (the smallest
## mounted wheel's max_ride_height_boost) isn't meaningful before then.
func _update_ride_height_control() -> void:
	var min_boost := INF
	for role in WHEEL_ROLES:
		var entry: Dictionary = _placed.get("wheel:%s" % role, {})
		if entry.is_empty():
			_ride_height_row.visible = false
			return
		var wheel_part: PartDefinition = entry["part"]
		min_boost = minf(min_boost, wheel_part.max_ride_height_boost)

	_ride_height_max = min_boost
	_ride_height_row.visible = true
	_refresh_ride_height_label()

func _on_base_chosen(part: PartDefinition) -> void:
	for child in _options_row.get_children():
		child.queue_free()

	_base_part = part
	_place_base(part)

	_next_button.text = "NEXT ->"
	_next_button.visible = true

func _place_base(part: PartDefinition) -> void:
	if part.visual_scene == null:
		return
	_vehicle_root = part.visual_scene.instantiate()
	_vehicle_anchor.add_child(_vehicle_root)
	_base_visual_nodes = _vehicle_root.get_children()
	## Shifts the base's own VISUAL children up by base_ride_height — NOT
	## _vehicle_root itself, which has to stay anchored at true y = 0,
	## since every placement calculation (_project_to_base, the wheel
	## ceiling in _check_placement, ...) measures local space relative to
	## _vehicle_root. Moving _vehicle_root instead would drag that whole
	## reference frame along with the mesh and cancel the gap out to
	## nothing (found this the hard way — the first version of this fix
	## moved _vehicle_root and produced a gap of exactly zero).
	for node in _base_visual_nodes:
		node.position.y += part.base_ride_height
	_blink_in(_vehicle_root)
	_add_forward_arrow(part)

## Free placement means nothing about a build inherently looks "front" or
## "rear" — this paints an arrow on the base pointing local -Z (the
## direction VehicleCamera.gd/_wheel_role_for both treat as forward) so the
## player builds with orientation in mind instead of finding out only once
## they're driving.
func _add_forward_arrow(base_part: PartDefinition) -> void:
	var length: float = maxf(base_part.base_footprint.y * 0.4, 0.6)
	var half_width := length * 0.3

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	surface.add_vertex(Vector3(0, 0, -length))
	surface.add_vertex(Vector3(-half_width, 0, 0))
	surface.add_vertex(Vector3(half_width, 0, 0))

	var arrow_material := StandardMaterial3D.new()
	arrow_material.albedo_color = Color(1.0, 0.85, 0.1)
	arrow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(arrow_material)

	var arrow := MeshInstance3D.new()
	arrow.mesh = surface.commit()
	arrow.position = Vector3(0, base_part.base_ride_height + base_part.base_surface_height + 0.02, 0)
	_vehicle_root.add_child(arrow)

func _on_next_pressed() -> void:
	if not _in_freeform:
		_start_freeform()
		return
	_finish_build()

func _start_freeform() -> void:
	_in_freeform = true

	for child in _options_row.get_children():
		child.queue_free()

	_prompt.text = "DRAG PARTS ONTO YOUR VEHICLE"

	for category in _steps:
		if category == "base":
			continue
		for part in _container.get_parts(category):
			var chip := PartDragChip.new()
			chip.category = category
			chip.part = part
			chip.drag_ended.connect(_on_chip_drag_ended)
			_options_row.add_child(chip)

	_next_button.text = "FINISH"
	_next_button.visible = true
	_update_finish_button()

func _finish_build() -> void:
	var selections: Dictionary = {"base": _base_part, "ride_height_offset": _ride_height_offset}
	var wheel_data: Dictionary = {}

	for id in _placed:
		var entry: Dictionary = _placed[id]
		if entry["category"] == "wheels":
			wheel_data[entry["role"]] = {"part": entry["part"], "position": entry["position"]}
		else:
			selections[entry["category"]] = {
				"part": entry["part"],
				"position": entry["position"],
				"rotation_y": entry.get("rotation_y", 0.0),
			}

	if not wheel_data.is_empty():
		selections["wheels"] = wheel_data

	get_node("/root/MatchState").chosen_parts = selections
	get_tree().change_scene_to_file(BATTLE_SCENE)

## ---------------------------------------------------------------------
## Dragging a brand-new part in from the palette (Godot's Control drag&drop:
## _can_drop_data fires continuously with the live cursor position while a
## drag is in progress, which is what lets the ghost track the cursor and
## turn red/green in real time — not just a one-shot check on release).
## ---------------------------------------------------------------------

func _can_drop_data(at_position: Vector2, data: Variant) -> bool:
	if not _in_freeform or _vehicle_root == null:
		return false
	if typeof(data) != TYPE_DICTIONARY or not data.has("category") or not data.has("part"):
		return false

	var category: String = data["category"]
	var part: PartDefinition = data["part"]
	_set_base_transparency(WHEEL_PLACEMENT_TRANSPARENCY if category == "wheels" else 0.0)

	if _new_part_ghost == null:
		_drag_rotation_y = 0.0
		_drag_height_offset = 0.0

	var local_pos = _project_to_base(at_position, _rest_height_for(category, part))
	if local_pos == null:
		_clear_new_part_ghost()
		return false
	local_pos.y = _rest_height_for(category, part) + _drag_height_offset

	var valid := _check_placement(category, part, local_pos, null)
	_update_new_part_ghost(category, part, local_pos, valid)
	return valid

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if _new_part_ghost == null:
		return
	var instance := _new_part_ghost
	_clear_tint(instance)
	_new_part_ghost = null
	_ghost_committed = true
	_commit_placement(data["category"], data["part"], instance, instance.position)

func _on_chip_drag_ended() -> void:
	if _new_part_ghost != null and not _ghost_committed:
		_new_part_ghost.queue_free()
	_new_part_ghost = null
	_ghost_committed = false
	_new_part_category = ""
	_new_part_part = null
	_set_base_transparency(0.0)

func _update_new_part_ghost(category: String, part: PartDefinition, local_position: Vector3, valid: bool) -> void:
	if _new_part_ghost == null:
		if part.visual_scene == null:
			return
		_new_part_ghost = part.visual_scene.instantiate()
		_vehicle_root.add_child(_new_part_ghost)
		_ghost_committed = false
		_new_part_category = category
		_new_part_part = part

	_new_part_ghost.position = local_position
	_new_part_ghost.rotation.y = _drag_rotation_y
	_tint_subtree(_new_part_ghost, valid)

func _clear_new_part_ghost() -> void:
	if _new_part_ghost != null:
		_new_part_ghost.queue_free()
	_new_part_ghost = null

## ---------------------------------------------------------------------
## Re-dragging an already-placed part. Placed parts are plain 3D nodes, not
## Controls, so they can't use Godot's Control drag&drop — this is a small
## hand-rolled equivalent driven by _gui_input.
## ---------------------------------------------------------------------

## Q/E rotate and Shift/Ctrl raise/lower whichever part is currently
## grabbed (a fresh palette drag or an existing part being re-dragged).
## Wheels don't rotate (spinning a wheel model in place makes no sense),
## but they DO move vertically now — just capped the other way around from
## everything else: normal parts rest ON the base and can't sink below its
## floor; wheels sit AT/BELOW the base's own reference plane (floor level)
## and can't rise back UP THROUGH it — the base is effectively their
## ceiling, so a wheel can be tucked arbitrarily far below a tall,
## hull-shaped base without ever poking up inside it. Runs every frame
## rather than on discrete key-press events so holding a key gives smooth
## control.
func _process(delta: float) -> void:
	if not _in_freeform:
		return

	var instance: Node3D = null
	var part: PartDefinition = null
	var category := ""
	var ignore_instance: Node3D = null
	if not _moving.is_empty():
		instance = _moving["instance"]
		part = _moving["part"]
		category = _moving["category"]
		ignore_instance = instance
	elif _new_part_ghost != null and get_viewport().gui_is_dragging():
		instance = _new_part_ghost
		part = _new_part_part
		category = _new_part_category

	if instance == null or category == "" or part == null:
		return

	var is_wheel := category == "wheels"

	var rotate_dir := 0.0
	if not is_wheel:
		if Input.is_physical_key_pressed(KEY_E):
			rotate_dir += 1.0
		if Input.is_physical_key_pressed(KEY_Q):
			rotate_dir -= 1.0

	var height_dir := 0.0
	if Input.is_physical_key_pressed(KEY_SHIFT):
		height_dir += 1.0
	if Input.is_physical_key_pressed(KEY_CTRL):
		height_dir -= 1.0

	if rotate_dir == 0.0 and height_dir == 0.0:
		return

	_drag_rotation_y += rotate_dir * ROTATE_SPEED * delta
	_drag_height_offset += height_dir * HEIGHT_SPEED * delta
	## Clamp right here (not just via _check_placement's red tint) so
	## Shift/Ctrl physically stop the part at its limit instead of letting
	## it visibly sink/rise through while merely turning red.
	if is_wheel:
		_drag_height_offset = minf(_drag_height_offset, -_rest_height_for(category, part))
	else:
		_drag_height_offset = maxf(_drag_height_offset, part.ground_clearance - _rest_height_for(category, part))

	var new_pos := instance.position
	new_pos.y = _rest_height_for(category, part) + _drag_height_offset
	instance.position = new_pos
	if not is_wheel:
		instance.rotation.y = _drag_rotation_y

	var valid := _check_placement(category, part, new_pos, ignore_instance)
	_tint_subtree(instance, valid)
	if not _moving.is_empty():
		_moving["pending_position"] = new_pos
		_moving["pending_valid"] = valid

func _gui_input(event: InputEvent) -> void:
	if not _in_freeform or _vehicle_root == null:
		return

	if event is InputEventMouseMotion:
		if _moving.is_empty():
			if not get_viewport().gui_is_dragging():
				_update_hover_cursor(event.position)
		else:
			_update_move(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _moving.is_empty():
			_try_begin_move(event.position)
		elif not event.pressed and not _moving.is_empty():
			_end_move()

func _update_hover_cursor(screen_pos: Vector2) -> void:
	var nearest := _find_nearest_placed(screen_pos)
	if not nearest.is_empty() and nearest["distance"] <= GRAB_RADIUS_PX:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		mouse_default_cursor_shape = Control.CURSOR_ARROW

func _try_begin_move(screen_pos: Vector2) -> void:
	var nearest := _find_nearest_placed(screen_pos)
	if nearest.is_empty() or nearest["distance"] > GRAB_RADIUS_PX:
		return

	var entry: Dictionary = _placed[nearest["id"]]
	_moving = {
		"id": nearest["id"],
		"category": entry["category"],
		"part": entry["part"],
		"instance": entry["instance"],
		"original_position": entry["position"],
		"original_rotation_y": entry.get("rotation_y", 0.0),
	}
	_drag_rotation_y = entry.get("rotation_y", 0.0)
	_drag_height_offset = entry["position"].y - _rest_height_for(entry["category"], entry["part"])
	_set_base_transparency(WHEEL_PLACEMENT_TRANSPARENCY if entry["category"] == "wheels" else 0.0)
	mouse_default_cursor_shape = Control.CURSOR_DRAG

func _update_move(screen_pos: Vector2) -> void:
	var category: String = _moving["category"]
	var part: PartDefinition = _moving["part"]
	var local_pos = _project_to_base(screen_pos, _rest_height_for(category, part))
	if local_pos == null:
		return
	local_pos.y = _rest_height_for(category, part) + _drag_height_offset

	var valid := _check_placement(category, _moving["part"], local_pos, _moving["instance"])
	_moving["instance"].position = local_pos
	_moving["instance"].rotation.y = _drag_rotation_y
	_moving["pending_position"] = local_pos
	_moving["pending_valid"] = valid
	_tint_subtree(_moving["instance"], valid)

func _end_move() -> void:
	if _moving.is_empty():
		return
	var instance: Node3D = _moving["instance"]
	_clear_tint(instance)

	if _moving.get("pending_valid", false):
		var new_local: Vector3 = _moving["pending_position"]
		instance.position = new_local
		_placed.erase(_moving["id"])
		_commit_placement(_moving["category"], _moving["part"], instance, new_local)
	else:
		instance.position = _moving["original_position"]
		instance.rotation.y = _moving["original_rotation_y"]

	_moving = {}
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_set_base_transparency(0.0)

func _find_nearest_placed(screen_pos: Vector2) -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return {}

	var nearest_id := ""
	var nearest_distance := INF
	for id in _placed:
		var instance: Node3D = _placed[id]["instance"]
		var screen := camera.unproject_position(instance.global_position)
		var distance := screen.distance_to(screen_pos)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = id

	if nearest_id == "":
		return {}
	return {"id": nearest_id, "distance": nearest_distance}

## ---------------------------------------------------------------------
## Shared placement logic
## ---------------------------------------------------------------------

## Casts the camera ray through screen_pos onto a horizontal plane at the
## given local rest height (above the base's own origin) and returns the
## hit point in the base's local space — this is what lets a drop land
## exactly under the cursor instead of snapping to a fixed spot. A single
## screen position can't determine 3D depth on its own, which is why the
## plane height has to be supplied rather than derived from the ray itself.
func _project_to_base(screen_pos: Vector2, rest_height: float):
	var camera := get_viewport().get_camera_3d()
	if camera == null or _vehicle_root == null:
		return null

	var ray_origin := camera.project_ray_origin(screen_pos)
	var ray_direction := camera.project_ray_normal(screen_pos)
	var world_height := _vehicle_root.global_position.y + rest_height
	var plane := Plane(Vector3.UP, world_height)
	var hit = plane.intersects_ray(ray_origin, ray_direction)
	if hit == null:
		return null
	return _vehicle_root.to_local(hit)

## The height a part comes to rest at: the base's normal "table top", or
## higher still if this specific part's own model needs more clearance to
## keep its (possibly center-pivoted) mesh from sinking into the floor.
func _rest_height_for(category: String, part: PartDefinition) -> float:
	if category == "wheels":
		return 0.0
	return maxf(_base_part.base_ride_height + _base_part.base_surface_height, part.ground_clearance)

func _wheel_role_for(local_pos: Vector3) -> String:
	## Vehicle forward is local -Z (Godot's usual convention, and gevp's own
	## wheel_base math needs the front wheels at negative Z to come out
	## positive) — see VehicleCamera.gd's matching note.
	var front := local_pos.z < 0.0
	var left := local_pos.x < 0.0
	if front:
		return "FRONT_LEFT" if left else "FRONT_RIGHT"
	return "REAR_LEFT" if left else "REAR_RIGHT"

## Valid when local_pos is inside the relevant placeholder footprint (wheels
## get their own, usually wider, area — see wheel_footprint) AND doesn't
## overlap any other placed part's sphere — except whichever part this exact
## drop would replace (the current occupant of the same category, or of the
## same wheel role), since that one's about to be swapped out anyway. Full
## 3D distance (not just flat XZ) so raising a part with Shift can lift it
## clear of something below it instead of staying blocked forever.
##
## Wheels get one extra rule: they can't land inside the base's own
## footprint at all. Everything else rests ON TOP of the floor
## (base_surface_height), so overlapping that area is the whole point — but
## wheels sit at floor height, so a wheel inside the floor's own footprint
## would be poking straight through it instead of sitting beside it.
##
## Non-wheel parts can't go below the floor's own top surface (y = 0)
## minus their own ground_clearance: that's Ctrl pushing a part down far
## enough to sink into/through the solid floor instead of resting on it.
## Wheels get the mirrored rule instead — they can't go ABOVE y = 0: that's
## Shift pushing a wheel up far enough to poke through the base from
## below. Below y = 0 is wide open for wheels (however far a tall,
## hull-shaped base needs them tucked under it).
func _check_placement(category: String, part: PartDefinition, local_pos: Vector3, ignore_instance) -> bool:
	if category == "wheels":
		if local_pos.y > 0.0:
			return false
	elif local_pos.y < maxf(_base_part.base_ride_height + _base_part.base_surface_height, part.ground_clearance):
		return false

	var footprint: Vector2 = _base_part.wheel_footprint if category == "wheels" else _base_part.base_footprint
	var half := footprint * 0.5
	if abs(local_pos.x) > half.x or abs(local_pos.z) > half.y:
		return false

	if category == "wheels":
		var base_half: Vector2 = _base_part.base_footprint * 0.5
		if abs(local_pos.x) <= base_half.x and abs(local_pos.z) <= base_half.y:
			return false

	var replacing_id := ("wheel:%s" % _wheel_role_for(local_pos)) if category == "wheels" else category

	for id in _placed:
		var other: Dictionary = _placed[id]
		if other["instance"] == ignore_instance or id == replacing_id:
			continue
		var other_pos: Vector3 = other["position"]
		if local_pos.distance_to(other_pos) < (part.placement_radius + other["part"].placement_radius):
			return false

	return true

func _commit_placement(category: String, part: PartDefinition, instance: Node3D, local_pos: Vector3) -> void:
	var role := _wheel_role_for(local_pos) if category == "wheels" else ""
	var id := ("wheel:%s" % role) if category == "wheels" else category

	if _placed.has(id):
		_placed[id]["instance"].queue_free()

	_placed[id] = {
		"category": category,
		"role": role,
		"part": part,
		"instance": instance,
		"position": local_pos,
		"rotation_y": instance.rotation.y,
	}

	if category != "wheels":
		_remove_chips_for_category(category)

	_update_finish_button()
	_update_ride_height_control()

## Non-wheel categories only ever have one active placement, so once it's
## filled the alternative options for that category (and the one just used)
## have nowhere left to go. Wheel chips stay — you place up to 4 of them.
func _remove_chips_for_category(category: String) -> void:
	for child in _options_row.get_children():
		if child is PartDragChip and child.category == category:
			child.queue_free()

func _update_finish_button() -> void:
	_next_button.disabled = not _is_build_complete()

func _is_build_complete() -> bool:
	for category in _steps:
		if category == "base" or category not in PartCategories.MANDATORY:
			continue
		if category == "wheels":
			for role in WHEEL_ROLES:
				if not _placed.has("wheel:%s" % role):
					return false
		elif not _placed.has(category):
			return false
	return true

## ---------------------------------------------------------------------
## Green/red tint (an unshaded overlay pass, so it works regardless of the
## part's own materials without permanently altering them)
## ---------------------------------------------------------------------

func _make_tint_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat

func _tint_subtree(root: Node, valid: bool) -> void:
	var mat := _valid_material if valid else _invalid_material
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		node.material_overlay = mat
	if root is GeometryInstance3D:
		root.material_overlay = mat

func _clear_tint(root: Node) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		node.material_overlay = null
	if root is GeometryInstance3D:
		root.material_overlay = null

## See _base_visual_nodes — only fades the base's own meshes.
func _set_base_transparency(transparency: float) -> void:
	for node in _base_visual_nodes:
		if node is GeometryInstance3D:
			node.transparency = transparency
		for child in node.find_children("*", "GeometryInstance3D", true, false):
			child.transparency = transparency

func _blink_in(node: Node3D) -> void:
	for i in range(BLINK_COUNT):
		node.visible = false
		await get_tree().create_timer(BLINK_INTERVAL).timeout
		node.visible = true
		await get_tree().create_timer(BLINK_INTERVAL).timeout
