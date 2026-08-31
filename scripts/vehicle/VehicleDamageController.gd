class_name VehicleDamageController
extends Node
## Watches the vehicle's own velocity for a sudden, hard deceleration (an
## impact) and, when one is severe enough, chips away at each still-attached
## part's own health (see BreakablePart.health) in proportion to the hit's
## severity against that part's PartDefinition.durability — health hitting
## 0.0 is what actually knocks it loose, not a single per-hit dice roll.
## A part that breaks free stops being a rigidly-attached
## visual and becomes its own independent RigidBody3D that tumbles away
## with velocity inherited from the exact point on the vehicle it was
## attached to (plus a bit of random kick for extra chaos) — arcade-style
## destruction, not a structural simulation (see CLAUDE.md: "visualmente
## divertida, no físicamente precisa").
##
## Wheels are a special case: gevp's Vehicle hard-assumes exactly 4 wheels
## wired into fixed front/rear axle pairs everywhere in its per-frame math
## (addons/gevp/scripts/vehicle.gd), so truly removing one mid-simulation
## risks crashing the whole physics rig. Instead, a "detached" wheel keeps
## existing inside gevp (silently, contributing nothing) but has its
## collision_mask zeroed so its raycast can never touch the ground again —
## that corner just drags with zero grip, which is the actual gameplay
## effect of losing a wheel — while a free copy of its visual mesh is what
## actually flies off.
##
## Disabled by default (see begin_monitoring): RaceTest.gd's landing
## stabilization briefly forces the vehicle's velocity around right after
## spawn, and that's not a "hit".

signal part_detached(category: String)

## RaceTest.gd's full Reset clears everything tagged with this at once.
const DEBRIS_GROUP := "debris"

const BREAK_VELOCITY_THRESHOLD := 6.0 ## m/s of sudden delta-v to count as a hit at all
const BREAK_SEVERITY_DIVISOR := 10.0 ## how much harder than the threshold before a durability-1.0 part is a guaranteed pop
const RANDOM_KICK_STRENGTH := 3.0
## Angular kick is intentionally modest: enough for a bit of chaotic tumble
## on impact, not so much that — combined with DEBRIS_ANGULAR_DAMP — it
## takes forever to visibly settle down and read as spinning in slow motion
## indefinitely instead of coming to rest like a normal fallen object.
const RANDOM_ANGULAR_KICK_STRENGTH := 2.5
const DEBRIS_LINEAR_DAMP := 0.3
const DEBRIS_ANGULAR_DAMP := 3.0

class BreakablePart:
	var node: Node3D
	var category: String
	var part: PartDefinition
	var collision_radius: float
	var wheel: Wheel ## null unless this entry is a wheel's visual
	var attached := true
	var health := 1.0 ## 0.0-1.0, depletes per hit; 0.0 triggers detach

var vehicle: RigidBody3D
var debris_root: Node
var _parts: Array[BreakablePart] = []
var _previous_velocity := Vector3.ZERO

func _ready() -> void:
	set_physics_process(false)

func setup(target_vehicle: RigidBody3D) -> void:
	vehicle = target_vehicle

## category: PartCategories.* string. wheel: pass the Wheel node when node
## is a wheel's visual anchor, so it can be blinded on detach instead of
## removed from gevp's axle arrays.
func register_part(node: Node3D, category: String, part: PartDefinition, collision_radius: float, wheel: Wheel = null) -> void:
	var entry := BreakablePart.new()
	entry.node = node
	entry.category = category
	entry.part = part
	entry.collision_radius = collision_radius
	entry.wheel = wheel
	_parts.append(entry)

## Call once the vehicle has actually settled (see RaceTest.gd) — starting
## this while the landing stabilization is still forcing velocity around
## would read as one huge false "impact".
func begin_monitoring() -> void:
	debris_root = get_tree().current_scene
	_previous_velocity = vehicle.linear_velocity
	set_physics_process(true)

func _physics_process(_delta: float) -> void:
	var current_velocity := vehicle.linear_velocity
	var delta_v := (current_velocity - _previous_velocity).length()
	_previous_velocity = current_velocity

	if delta_v < BREAK_VELOCITY_THRESHOLD:
		return

	var severity := (delta_v - BREAK_VELOCITY_THRESHOLD) / BREAK_SEVERITY_DIVISOR
	apply_impact_damage(severity)

## Shared by the generic per-frame delta-v hit detection above AND by
## VehicleLandingBounceController — that one measures raw pre-impact fall
## speed directly instead of frame-to-frame velocity delta, since gevp's own
## suspension is specifically designed to spread a landing's impact across
## several frames (that's the whole point of a spring), which means a hard
## vertical landing can easily never produce a single-frame delta_v spike
## big enough to trip the check above no matter how high the fall was.
func apply_impact_damage(severity: float) -> void:
	for entry in _parts:
		if not entry.attached:
			continue
		## randf_range keeps some arcade chaos in it — two identical hits
		## don't drain the exact same amount — without going back to a
		## single all-or-nothing roll per hit.
		var damage_amount: float = (severity / maxf(entry.part.durability, 0.1)) * randf_range(0.7, 1.3)
		entry.health = maxf(entry.health - damage_amount, 0.0)
		if entry.health <= 0.0:
			_detach(entry)

func _detach(entry: BreakablePart) -> void:
	entry.attached = false

	var world_transform := entry.node.global_transform
	var point_velocity: Vector3 = (
		vehicle.linear_velocity
		+ vehicle.angular_velocity.cross(world_transform.origin - vehicle.global_position)
	)
	var kick := Vector3(
		randf_range(-1.0, 1.0), randf_range(0.2, 1.0), randf_range(-1.0, 1.0)
	).normalized() * RANDOM_KICK_STRENGTH

	if entry.wheel != null:
		entry.wheel.collision_mask = 0

	var visual := entry.node
	visual.get_parent().remove_child(visual)
	visual.transform = Transform3D.IDENTITY

	var debris := RigidBody3D.new()
	debris.global_transform = world_transform
	debris.linear_velocity = point_velocity + kick
	debris.angular_velocity = vehicle.angular_velocity + Vector3(
		randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)
	) * RANDOM_ANGULAR_KICK_STRENGTH
	## Without damping, a smooth sphere collider has almost nothing to push
	## back against pure spin, so it would keep visibly rotating for a very
	## long time after landing instead of settling like a dropped object —
	## this (plus Godot's own default sleep-on-rest behavior) is what
	## actually brings it to a stop.
	debris.linear_damp = DEBRIS_LINEAR_DAMP
	debris.angular_damp = DEBRIS_ANGULAR_DAMP
	debris.add_child(visual)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = entry.collision_radius
	collision.shape = shape
	debris.add_child(collision)

	## Permanent: stays wherever it comes to rest for the rest of the race,
	## it's not despawned on a timer anymore — except on a full Reset (see
	## RaceTest.gd), which clears everything in this group at once.
	debris.add_to_group(DEBRIS_GROUP)
	debris_root.add_child(debris)

	part_detached.emit(entry.category)

## One entry per registered part (wheels included, base excluded — the
## chassis itself can't take damage). `label` disambiguates the 4 wheel
## entries (all category "wheels") using the Wheel node's own name, which
## VehicleBuilder already sets to the corner role (FRONT_LEFT, etc.). Polled
## directly by DebugHUD each frame, same pattern it already uses for speed —
## no signal needed just to read a snapshot of current state.
func get_health_snapshot() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _parts:
		var label := entry.part.display_name
		if entry.wheel != null:
			label = "%s (%s)" % [label, entry.wheel.name]
		result.append({
			"category": entry.category, "label": label,
			"health": entry.health, "attached": entry.attached,
		})
	return result
