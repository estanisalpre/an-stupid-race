class_name VehicleSuspensionController
extends Node
## Applies the ride-height offset the player chose once in the Garage
## workshop (see Garage.gd's ride-height control and VehicleBuilder.gd,
## which seeds `offset` before the race and locks it in — no live in-race
## control anymore) — mainly to clear obstacles like the track's speed
## bumps. How far it can be raised is capped by the
## SMALLEST wheel currently mounted (PartDefinition.max_ride_height_boost)
## — small wheels can't lift the chassis at all, big wheels can lift it a
## bit more.
##
## Implemented as a steady upward thrust (scaled by the wheels' own spring
## rate, read live since gevp only computes it once Vehicle.initialize()
## runs) rather than by moving the wheels' own mount points: that was the
## first thing tried, and it doesn't work the way it looks like it should
## — gevp's suspension only cares about the ray's actual ground-contact
## geometry, so shifting the mount just eats into (or floods) the spring's
## travel budget and the chassis height converges back to the same
## equilibrium once contact is re-established, with a real risk of
## overshooting the wheel's ~0.15m travel entirely and losing ground
## contact for good. A calibrated upward force sidesteps that: it directly
## reduces how much weight the springs have to hold up, so they settle
## compressed less — which is the same physical effect, applied from a
## point where fighting the exact travel-budget limit isn't necessary.
##
## Purely functional for now — the wheels don't visually stretch to show
## the lift (gevp's own Wheel._process() drives that visual every frame on
## its own). Worth revisiting if it's confusing on screen.

const STEP := 0.01
## Empirically calibrated: 5145 (total spring rate * 0.03 * 1000) held the
## chassis up ~0.0234m without ever losing ground contact; going much past
## ~15000 in similar conditions unloaded the springs entirely and the
## chassis just climbed with nothing to stop it. Tuned together with
## PartDefinition.max_ride_height_boost — if it feels too weak, raise this
## a little; if wheels start losing ground contact (the car floats/won't
## come back down), lower it or the boost values instead of raising it.
const FORCE_PER_METER_PER_SPRING_RATE := 1000.0

var max_boost := 0.0
var offset := 0.0

var vehicle: RigidBody3D
var _wheels: Array[Wheel] = []
var _registered_count := 0

func setup(target_vehicle: RigidBody3D) -> void:
	vehicle = target_vehicle

func register_wheel(wheel: Wheel, wheel_part: PartDefinition) -> void:
	_wheels.append(wheel)
	_registered_count += 1
	max_boost = wheel_part.max_ride_height_boost if _registered_count == 1 else minf(max_boost, wheel_part.max_ride_height_boost)

## Returns false (and leaves everything unchanged) when already at the cap
## — including a flat "can't lift at all" cap of 0.0 for small wheels.
func raise() -> bool:
	if offset >= max_boost:
		return false
	offset = minf(offset + STEP, max_boost)
	return true

func lower() -> bool:
	if offset <= 0.0:
		return false
	offset = maxf(offset - STEP, 0.0)
	return true

func _physics_process(_delta: float) -> void:
	if offset <= 0.0 or vehicle == null:
		return
	var total_spring_rate := 0.0
	for wheel in _wheels:
		total_spring_rate += wheel.spring_rate
	vehicle.apply_central_force(Vector3.UP * total_spring_rate * offset * FORCE_PER_METER_PER_SPRING_RATE)
