class_name VehicleLandingBounceController
extends Node
## gevp's own suspension is tuned with asymmetric bump/rebound damping
## (rear_rebound_damp_multiplier/front_rebound_damp_multiplier at 1.5x vs.
## 0.6667x for bump) — a realistic choice meant to KILL bounce after an
## impact, not produce one. So landing a jump normally just settles dead
## with no rebound. Rather than fight that tuning (retuning gevp's damping
## ratios would affect ride quality everywhere, not just jump landings),
## this adds a deliberate, separately-tunable upward impulse the instant a
## fully-airborne vehicle regains ground contact, scaled by how hard the
## fall was — a designed arcade "bounce", not an emergent physics one. The
## harder the fall, the more exaggerated the bounce (see BOUNCE_RESPONSE_SQ
## — growth is quadratic, not linear, on purpose: a big jump should feel
## dramatically bouncier, not just proportionally so).
##
## A fall hard enough (BIG_FALL_DAMAGE_THRESHOLD) also hurts the car, same
## as slamming into a wall — see VehicleDamageController.apply_impact_damage
## for why that needs a separate trigger here instead of just relying on the
## generic per-frame delta-v hit detection.

const MIN_FALL_SPEED := 3.0 ## m/s of downward speed before a landing counts as one worth bouncing at all
const BOUNCE_RESPONSE := 0.6 ## fraction of fall speed converted into upward rebound velocity (linear term)
const BOUNCE_RESPONSE_SQ := 0.05 ## extra rebound per (m/s)^2 of fall speed — makes big falls disproportionately bouncier
const MAX_BOUNCE_DELTA_V := 10.0 ## m/s cap on the rebound, however hard the fall

const BIG_FALL_DAMAGE_THRESHOLD := 12.0 ## m/s of fall speed before a landing also damages parts, not just bounces
const FALL_DAMAGE_SEVERITY_DIVISOR := 8.0 ## same role as VehicleDamageController.BREAK_SEVERITY_DIVISOR, tuned separately

var vehicle: Vehicle
var damage: VehicleDamageController
var _was_grounded := true
## The velocity read at the END of the previous physics frame — while
## _was_grounded was still false, i.e. genuinely mid-fall, before this
## frame's landing contact (and gevp's own suspension response to it) could
## have already changed it.
var _previous_vertical_velocity := 0.0

func setup(target_vehicle: Vehicle, damage_controller: VehicleDamageController) -> void:
	vehicle = target_vehicle
	damage = damage_controller

func _physics_process(_delta: float) -> void:
	var grounded := vehicle.get_wheel_contact_count() > 0
	if grounded and not _was_grounded:
		var fall_speed := maxf(-_previous_vertical_velocity, 0.0)
		if fall_speed >= MIN_FALL_SPEED:
			var bounce_delta_v := minf(
				fall_speed * BOUNCE_RESPONSE + fall_speed * fall_speed * BOUNCE_RESPONSE_SQ,
				MAX_BOUNCE_DELTA_V,
			)
			vehicle.apply_central_impulse(Vector3.UP * vehicle.mass * bounce_delta_v)
		if fall_speed >= BIG_FALL_DAMAGE_THRESHOLD:
			var severity := (fall_speed - BIG_FALL_DAMAGE_THRESHOLD) / FALL_DAMAGE_SEVERITY_DIVISOR
			damage.apply_impact_damage(severity)
	_was_grounded = grounded
	_previous_vertical_velocity = vehicle.linear_velocity.y
