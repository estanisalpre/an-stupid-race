class_name VehicleBuilder
extends RefCounted
## Builds an actually-drivable vehicle from the player's Garage selections,
## on top of the "Godot Easy Vehicle Physics" addon (addons/gevp). See
## PLAN "FINISH -> drivable vehicle on the test track" for the research
## behind these exact values (Vehicle/Wheel requirements aren't guessed).
##
## Deliberately simple for this first pass: wheel radius comes from the
## chosen wheel part, everything else (steering/motor/drivetrain/assists)
## stays at gevp's own arcade defaults. Real PartDefinition stats
## (engine_power/grip/etc.) aren't wired into the physics yet.

const WHEEL_RAY_CLEARANCE := 0.2
## Kept short (Y) and lifted off the ground (see collision.position below) on
## purpose: this box is only meant to catch side/roof impacts (crashes,
## rollovers). Its old size had the belly sitting basically AT ground level
## — lower than the wheels' own suspension travel — so it rammed straight
## into any bump or ramp before the wheel's raycast ever got a chance to
## lift the suspension over it (confirmed by actually driving into one:
## the wheel would still be airborne while the chassis had already stopped
## the car dead). Ground-following is entirely the wheels' job; this box
## should never be what's touching the ground.
const CHASSIS_COLLISION_SIZE := Vector3(4.8, 0.2, 3.7)
const CHASSIS_COLLISION_Y_OFFSET := 0.1
const VEHICLE_CONTROLLER_SCENE := "res://addons/gevp/scenes/vehicle_controller.tscn"

const WHEEL_ROLE_TO_EXPORT := {
	"FRONT_LEFT": "front_left_wheel",
	"FRONT_RIGHT": "front_right_wheel",
	"REAR_LEFT": "rear_left_wheel",
	"REAR_RIGHT": "rear_right_wheel",
}

## Handling tuning: gevp's own defaults (center_of_gravity_height_offset=-0.2,
## stability_yaw_strength=6.0, stability_yaw_ground_multiplier=2.0) are tuned
## for a real car that's NOT supposed to fishtail or tip over — CoG well
## below the wheel centerline, and a strong yaw auto-correction actively
## fighting any slide back straight. That's the opposite of what CLAUDE.md
## wants ("debe... derrapar... volcar"), so these override gevp's defaults:
## a CoG at/slightly above wheel level makes hard weight transfer (rapid
## left-right-left-right) genuinely able to tip the car, and a weaker yaw
## correction — especially the ground-specific multiplier, since 2.0x was
## actively working AGAINST a fishtail recovering into a spin — lets the
## rear end actually step out under quick direction reversals instead of
## snapping straight back. Tune these here, not per-part: this is chassis
## FEEL, not something any single placed part should own.
const CENTER_OF_GRAVITY_HEIGHT_OFFSET := 0.45
const STABILITY_YAW_STRENGTH := 0.50
const STABILITY_YAW_GROUND_MULTIPLIER := 1.0

## Tire grip for the lateral drift/fishtail feel. gevp's own
## lateral_grip_assist (an extra grip boost based on slip angle, meant to
## keep a real car from sliding indefinitely) actively fights a slide once
## it starts — dropped to 0 so a slide, once it happens, actually carries
## instead of snapping back. REAR_GRIP_MULTIPLIER (folded into each rear
## wheel's own grip multiplier below) gives the rear wheels less grip than
## the front — a real oversteer setup, so quick left-right-left-right
## actually steps the rear out (fishtail) instead of all 4 wheels sliding
## evenly (a flat, neutral slide reads as "loose", not "drifting").
const LATERAL_GRIP_ASSIST_ROAD := 0.0
const REAR_GRIP_MULTIPLIER := 0.50
const REAR_WHEEL_ROLES: Array[String] = ["REAR_LEFT", "REAR_RIGHT"]

## Loaded once and reused for every vehicle — see AccelerationCurve,
## data/tuning/acceleration_by_weight.tres for the actual tunable numbers.
const ACCELERATION_CURVE := preload("res://data/tuning/acceleration_by_weight.tres")

## selections: category String -> {"part": PartDefinition, "position": Vector3
## (local to the base, from the Garage's free placement), "rotation_y":
## float}, except "base" (bare PartDefinition, it has no position/rotation of
## its own) and "wheels" (itself a role String -> {part, position} Dictionary
## — one entry per corner that got a wheel; each corner can hold a different
## part; wheels don't rotate).
## Returns the VehicleController root, ready to add_child() into a scene.
static func build(selections: Dictionary) -> Node3D:
	var base_part: PartDefinition = selections.get("base")
	var base_instance: Node3D = base_part.visual_scene.instantiate()

	## Total vehicle weight — every placed part's mass, base and wheels
	## included (see VehiclePerformanceController: heavier really is slower
	## off the line, not just flavor text).
	var total_mass := base_part.mass
	var wheel_data: Dictionary = selections.get("wheels", {})
	var wheel_parts: Array[PartDefinition] = []
	## Per-corner grip multiplier fed to GameVehicle: each wheel's own `grip`
	## stat (small=0.8/medium=1.0/big=1.3 — a big wheel really does hold on
	## better, not just look tougher) combined with the rear axle's
	## oversteer bias, so wheel choice actually changes handling, not just
	## top speed/weight.
	var wheel_grip_multipliers: Dictionary = {}
	for role in wheel_data:
		var wheel_entry: Dictionary = wheel_data[role]
		var wheel_part: PartDefinition = wheel_entry.get("part")
		if wheel_part != null:
			total_mass += wheel_part.mass
			wheel_parts.append(wheel_part)
			var axle_bias: float = REAR_GRIP_MULTIPLIER if role in REAR_WHEEL_ROLES else 1.0
			wheel_grip_multipliers[role] = wheel_part.grip * axle_bias
	for category in selections:
		if category == "base" or category == "wheels" or category == "ride_height_offset":
			continue
		var mass_entry: Dictionary = selections[category]
		var mass_part: PartDefinition = mass_entry.get("part")
		if mass_part != null:
			total_mass += mass_part.mass
	## Matches Garage.gd's _place_base: shift the base's own VISUAL children
	## up by base_ride_height, not base_instance itself — base_instance has
	## to stay at the vehicle's true origin, since wheels (siblings of
	## base_instance, not its children) and every other part's stored
	## position were all measured relative to that same unshifted frame in
	## the Garage. Moving base_instance would drag that frame along with it
	## and put everything back at zero gap.
	for child in base_instance.get_children():
		child.position.y += base_part.base_ride_height

	var vehicle: Vehicle = GameVehicle.new()
	vehicle.name = "Vehicle"
	vehicle.torque_curve = _build_torque_curve()
	## Real total_mass, not gevp's 1500kg arcade default — this alone already
	## makes lighter builds noticeably nimbler and heavier ones noticeably
	## more sluggish through gevp's own F=ma, on top of VehiclePerformanceController's
	## calibrated push below.
	vehicle.vehicle_mass = total_mass
	vehicle.center_of_gravity_height_offset = CENTER_OF_GRAVITY_HEIGHT_OFFSET
	vehicle.stability_yaw_strength = STABILITY_YAW_STRENGTH
	vehicle.stability_yaw_ground_multiplier = STABILITY_YAW_GROUND_MULTIPLIER
	vehicle.lateral_grip_assist["Road"] = LATERAL_GRIP_ASSIST_ROAD
	(vehicle as GameVehicle).wheel_grip_multipliers = wheel_grip_multipliers
	vehicle.add_child(base_instance)

	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = CHASSIS_COLLISION_SIZE
	collision.shape = box
	collision.position.y = CHASSIS_COLLISION_Y_OFFSET
	vehicle.add_child(collision)

	## gevp's Vehicle lazily recomputes and reassigns its own `inertia` on the
	## first physics frame it can read one back from the physics server (see
	## vehicle.gd: `if not vehicle_inertia: ... inertia = vehicle_inertia`).
	## Reassigning a RigidBody3D's inertia mid-simulation like that is what
	## was launching every freshly-built vehicle into the sky on frame 2 (a
	## huge angular->linear velocity spike from the sudden discontinuity) —
	## confirmed by isolating a bare RigidBody3D with the same collision box,
	## which settles fine on its own. Pre-seeding vehicle_inertia with a
	## same-ballpark box estimate (gevp's own solid-box formula, same
	## inertia_multiplier) satisfies that `if not vehicle_inertia` guard so
	## it never fires, while still giving gevp's stability-assist torque
	## code (which reads vehicle_inertia directly) a sane, non-placeholder
	## value instead of leaving it at Vector3.ZERO.
	var box_mass := vehicle.vehicle_mass
	var box_inertia := Vector3(
		box_mass * (box.size.y * box.size.y + box.size.z * box.size.z) / 12.0,
		box_mass * (box.size.x * box.size.x + box.size.z * box.size.z) / 12.0,
		box_mass * (box.size.x * box.size.x + box.size.y * box.size.y) / 12.0,
	)
	vehicle.vehicle_inertia = box_inertia * vehicle.inertia_multiplier

	var damage := VehicleDamageController.new()
	damage.name = "DamageController"
	damage.setup(vehicle)
	vehicle.add_child(damage)

	var suspension := VehicleSuspensionController.new()
	suspension.name = "SuspensionController"
	suspension.setup(vehicle)
	vehicle.add_child(suspension)

	var parts_float := VehiclePartsFloatController.new()
	parts_float.name = "PartsFloatController"
	parts_float.setup(vehicle)
	vehicle.add_child(parts_float)

	var landing_bounce := VehicleLandingBounceController.new()
	landing_bounce.name = "LandingBounceController"
	landing_bounce.setup(vehicle, damage)
	vehicle.add_child(landing_bounce)

	## Fuel tank capacity + the placed engine's burn rate feed the vehicle-wide
	## gauge (see VehicleFuelSystem, DebugHUD's fuel bar). Both parts are
	## mandatory (PartCategories.MANDATORY), so selections should always have
	## them by the time FINISH is reachable — the null fallbacks here are just
	## defensive, not an expected path.
	var fuel_part: PartDefinition = (selections.get("fuel", {}) as Dictionary).get("part")
	var engine_part: PartDefinition = (selections.get("engines", {}) as Dictionary).get("part")
	var fuel_system := VehicleFuelSystem.new()
	fuel_system.name = "FuelSystem"
	fuel_system.setup(
		fuel_part.fuel_capacity if fuel_part != null else 100.0,
		engine_part.fuel_consumption if engine_part != null else 0.0
	)
	vehicle.add_child(fuel_system)
	(vehicle as GameVehicle).fuel_system = fuel_system

	## Boost (X) uses whatever propulsion part got placed — see
	## VehiclePropulsionController, PartDefinition.boost_force/boost_duration.
	var propulsion_part: PartDefinition = (selections.get("propulsion", {}) as Dictionary).get("part")
	if propulsion_part != null:
		var propulsion := VehiclePropulsionController.new()
		propulsion.name = "PropulsionController"
		propulsion.setup(vehicle, fuel_system, propulsion_part)
		vehicle.add_child(propulsion)

	## Top speed falls out of the mounted parts (wheels/engine/body), never
	## set directly — see VehiclePerformanceFormulas. Body is a secondary,
	## optional category, so body_part may be null.
	var body_part: PartDefinition = (selections.get("bodies", {}) as Dictionary).get("part")
	var top_speed_kmh := VehiclePerformanceFormulas.compute_top_speed_kmh(wheel_parts, engine_part, body_part)
	var performance := VehiclePerformanceController.new()
	performance.name = "PerformanceController"
	performance.setup(vehicle, fuel_system, total_mass, ACCELERATION_CURVE, top_speed_kmh, engine_part)
	vehicle.add_child(performance)

	for role in WHEEL_ROLE_TO_EXPORT:
		var entry: Dictionary = wheel_data.get(role, {})
		var wheel_part: PartDefinition = entry.get("part")
		if wheel_part != null:
			_build_wheel(vehicle, role, wheel_part, entry.get("position", Vector3.ZERO), damage, suspension)

	## Ride height is chosen once in the Garage (see VehiclePartsFloatController's
	## sibling VehicleSuspensionController) and locked in for the race — no live
	## +/- control anymore. suspension.max_boost is only fully known once every
	## wheel above has registered, which is why this seeding has to happen here
	## rather than earlier.
	var stored_offset: float = selections.get("ride_height_offset", 0.0)
	suspension.offset = clampf(stored_offset, 0.0, suspension.max_boost)

	for category in selections:
		if category == "base" or category == "wheels" or category == "ride_height_offset":
			continue
		var entry: Dictionary = selections[category]
		var part: PartDefinition = entry.get("part")
		if part == null or part.visual_scene == null:
			continue
		var instance: Node3D = part.visual_scene.instantiate()
		base_instance.add_child(instance)
		instance.position = entry.get("position", Vector3.ZERO)
		instance.rotation.y = entry.get("rotation_y", 0.0)
		damage.register_part(instance, category, part, part.placement_radius)
		parts_float.register_part(instance)

	var controller: Node3D = load(VEHICLE_CONTROLLER_SCENE).instantiate()
	controller.add_child(vehicle)
	controller.vehicle_node = vehicle
	return controller


static func _build_wheel(vehicle: Vehicle, role: String, wheel_part: PartDefinition, local_position: Vector3, damage: VehicleDamageController, suspension: VehicleSuspensionController) -> void:
	var wheel := Wheel.new()
	wheel.name = role
	wheel.position = local_position + Vector3(0, WHEEL_RAY_CLEARANCE, 0)
	vehicle.add_child(wheel)

	var wheel_visual_anchor := Node3D.new()
	wheel_visual_anchor.name = "WheelVisual"
	wheel.add_child(wheel_visual_anchor)
	wheel.wheel_node = wheel_visual_anchor

	if wheel_part.visual_scene != null:
		var visual: Node3D = wheel_part.visual_scene.instantiate()
		wheel_visual_anchor.add_child(visual)

	vehicle.set(WHEEL_ROLE_TO_EXPORT[role], wheel)
	damage.register_part(wheel_visual_anchor, "wheels", wheel_part, wheel_part.placement_radius, wheel)
	suspension.register_wheel(wheel, wheel_part)


static func _build_torque_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.49))
	curve.add_point(Vector2(0.62, 1.0))
	curve.add_point(Vector2(1.0, 0.69))
	return curve
