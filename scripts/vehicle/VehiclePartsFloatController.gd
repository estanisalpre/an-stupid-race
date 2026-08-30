class_name VehiclePartsFloatController
extends Node
## Purely cosmetic "loose parts" effect: everything mounted on top of the
## base lifts a touch while airborne (more at higher speed) and settles back
## down the instant a wheel touches again. Independently, the same parts
## lean/pitch a little while driving — roll from steering (turning "throws"
## them to the outside of the turn) and pitch from throttle/brake (inertia
## on accel/brake) — using gevp's own smoothed steering/throttle/brake
## values so this doesn't jitter on raw input noise. Wheels are excluded
## from both effects: they already have their own gevp suspension travel.
##
## Lean/pitch build up "weight" from how long the current turn/throttle/
## brake has been held in the SAME direction — a quick tap of the wheel
## shouldn't throw anything, but holding a turn (or the brake) for a while
## should progressively lean harder, up to HOLD_RAMP_TIME where it caps at
## full strength. That hold-time build-up keeps accruing regardless of
## speed, but the effect is also gated off entirely below
## MIN_SPEED_FOR_LEAN — below that, the "weight" you've built up is just
## held in reserve and applies the instant you cross the threshold, rather
## than restarting from zero then.
##
## Releasing the key, reversing direction, or dropping below
## MIN_SPEED_FOR_LEAN all reset the underlying hold-time counter (so
## re-pressing starts a genuinely fresh ramp, not a continuation) — but
## that's bookkeeping only. The actual on-screen rotation (`_lean`/`_pitch`)
## never jumps: every frame it just eases toward wherever the target
## currently is, at TILT_SPEED, from wherever it currently sits — so letting
## go settles back to neutral gently instead of snapping, same as easing
## into a lean in the first place.

const FLOAT_HEIGHT_BASE := 0.12 ## meters, airborne lift at a standstill
const SPEED_LIFT_FACTOR := 0.01 ## extra meters of lift per m/s of speed
const MAX_EXTRA_LIFT := 0.25 ## cap on the speed-based extra lift
const LIFT_SPEED := 0.5 ## m/s, same both directions

const MAX_LEAN_ANGLE := deg_to_rad(8.0) ## roll from steering
const MAX_PITCH_ANGLE := deg_to_rad(6.0) ## pitch from throttle/brake
## rad/s easing toward the current lean/pitch target — this has to stay
## slow (not just "smoothed"): at the old 6.0 it cleared the whole
## MAX_LEAN_ANGLE range in ~0.02s, indistinguishable from an instant snap
## the moment you let go of the wheel/brake. This governs both easing IN
## and easing back OUT to neutral, since it's the same move_toward call
## either way.
const TILT_SPEED := 1.0
const HOLD_RAMP_TIME := 1.5 ## seconds of sustained same-direction input to reach full weight
const HOLD_DEADZONE := 0.05 ## below this normalized input, the hold resets to 0
const MIN_SPEED_FOR_LEAN := 30.0 / 3.6 ## m/s (30 km/h) — no lean/pitch at all below this

var vehicle: Vehicle
## [{node, base_y, base_rotation: Vector3, parent}]. `parent` is captured at
## registration so a part VehicleDamageController later reparents under its
## own debris RigidBody3D on breaking off is recognized and skipped instead
## of fighting the debris' own physics.
var _parts: Array = []
var _lift := 0.0
var _lean := 0.0
var _pitch := 0.0

var _steer_hold_time := 0.0
var _steer_hold_sign := 0.0
var _pitch_hold_time := 0.0
var _pitch_hold_sign := 0.0

func setup(target_vehicle: Vehicle) -> void:
	vehicle = target_vehicle

func register_part(node: Node3D) -> void:
	_parts.append({
		"node": node, "base_y": node.position.y,
		"base_rotation": node.rotation, "parent": node.get_parent(),
	})

func _physics_process(delta: float) -> void:
	var speed := vehicle.linear_velocity.length()
	var extra_lift := clampf(speed * SPEED_LIFT_FACTOR, 0.0, MAX_EXTRA_LIFT)
	var grounded := vehicle.get_wheel_contact_count() > 0
	var target_lift := 0.0 if grounded else (FLOAT_HEIGHT_BASE + extra_lift)
	_lift = move_toward(_lift, target_lift, LIFT_SPEED * delta)

	var speed_gate := 1.0 if speed >= MIN_SPEED_FOR_LEAN else 0.0

	var steer_raw := -vehicle.true_steering_amount / maxf(vehicle.max_steering_angle, 0.001)
	_steer_hold_time = _advance_hold(steer_raw, _steer_hold_time, _steer_hold_sign, delta)
	_steer_hold_sign = _sign_or_zero(steer_raw)
	var lean_target := steer_raw * MAX_LEAN_ANGLE * (_steer_hold_time / HOLD_RAMP_TIME) * speed_gate
	_lean = move_toward(_lean, lean_target, TILT_SPEED * delta)

	var pitch_raw := vehicle.brake_amount - vehicle.throttle_amount
	_pitch_hold_time = _advance_hold(pitch_raw, _pitch_hold_time, _pitch_hold_sign, delta)
	_pitch_hold_sign = _sign_or_zero(pitch_raw)
	var pitch_target := pitch_raw * MAX_PITCH_ANGLE * (_pitch_hold_time / HOLD_RAMP_TIME) * speed_gate
	_pitch = move_toward(_pitch, pitch_target, TILT_SPEED * delta)

	for entry in _parts:
		var node: Node3D = entry["node"]
		if not is_instance_valid(node) or not node.is_inside_tree():
			continue
		if node.get_parent() != entry["parent"]:
			continue
		node.position.y = entry["base_y"] + _lift
		var base_rot: Vector3 = entry["base_rotation"]
		node.rotation.z = base_rot.z + _lean
		node.rotation.x = base_rot.x + _pitch

func _sign_or_zero(value: float) -> float:
	return signf(value) if absf(value) >= HOLD_DEADZONE else 0.0

## Resets to 0 the instant `raw` crosses the deadzone or flips sign from
## what it was held at (`previous_sign`, from last frame); otherwise ramps
## toward HOLD_RAMP_TIME.
func _advance_hold(raw: float, hold_time: float, previous_sign: float, delta: float) -> float:
	var current_sign := _sign_or_zero(raw)
	if current_sign == 0.0 or current_sign != previous_sign:
		return 0.0
	return minf(hold_time + delta, HOLD_RAMP_TIME)
