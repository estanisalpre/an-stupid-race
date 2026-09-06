class_name DemolitionJudge
extends Node
## Decides who's still "alive" in a demolition round. Two ways out, both
## already produced elsewhere: a vehicle that's lost every wheel with grip
## (VehicleDamageController's part_detached) can't fight back anymore, and
## one shoved into the arena's KillZone is gone outright — this just listens
## for both and keeps score, it doesn't invent new damage rules.
##
## Keyed by the vehicle's own RigidBody3D (not a player/peer id): that
## concept belongs to the multiplayer work landing next, and guessing its
## shape now would just mean redoing this later. Whoever owns matchmaking
## can map vehicle -> player once that exists.

signal vehicle_eliminated(vehicle: RigidBody3D)
signal round_over(winner: RigidBody3D) ## null if everyone's out at once

class Contestant:
	var vehicle: RigidBody3D
	var damage_controller: VehicleDamageController
	var alive := true

var _contestants: Dictionary = {} ## RigidBody3D -> Contestant
var _round_active := false

## Call once per vehicle right after VehicleDamageController.begin_monitoring()
## so a landing-stabilization "hit" can't falsely eliminate anyone before the
## round has actually started.
func register_vehicle(vehicle: RigidBody3D, damage_controller: VehicleDamageController) -> void:
	var contestant := Contestant.new()
	contestant.vehicle = vehicle
	contestant.damage_controller = damage_controller
	_contestants[vehicle] = contestant
	damage_controller.part_detached.connect(_on_part_detached.bind(contestant))

## Wire this to the arena's KillZone.vehicle_fell signal (it passes the body
## that fell straight through — same RigidBody3D used to register above).
func report_fell_off(vehicle: RigidBody3D) -> void:
	_eliminate(_contestants.get(vehicle))

func start_round() -> void:
	_round_active = true

func _on_part_detached(_category: String, contestant: Contestant) -> void:
	if not _round_active or not contestant.alive:
		return
	var wheels_left := 0
	for entry in contestant.damage_controller.get_health_snapshot():
		if entry.category == PartCategories.WHEELS and entry.attached:
			wheels_left += 1
	if wheels_left == 0:
		_eliminate(contestant)

func _eliminate(contestant: Contestant) -> void:
	if contestant == null or not contestant.alive:
		return
	contestant.alive = false
	vehicle_eliminated.emit(contestant.vehicle)
	_check_round_over()

func _check_round_over() -> void:
	if not _round_active:
		return
	var still_alive: Array = []
	for contestant: Contestant in _contestants.values():
		if contestant.alive:
			still_alive.append(contestant.vehicle)
	if still_alive.size() <= 1:
		_round_active = false
		round_over.emit(still_alive[0] if still_alive.size() == 1 else null)
