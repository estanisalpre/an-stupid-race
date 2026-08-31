class_name VehicleFuelSystem
extends Node
## Vehicle-wide fuel gauge. max_fuel comes from the placed gas_tank part
## (see PartDefinition.fuel_capacity); drains continuously while the player
## is on the throttle, at the placed engine's fuel_consumption rate. See
## CLAUDE.md "Sistema de físicas por pieza" — propulsion's fuel_consumption
## (only while boost is engaged) isn't wired in yet since boost itself has
## no input binding or force application in VehicleBuilder yet.

var max_fuel: float = 100.0
var current_fuel: float = 100.0
var engine_consumption_rate: float = 0.0


func setup(tank_capacity: float, engine_fuel_consumption: float) -> void:
	max_fuel = tank_capacity
	current_fuel = tank_capacity
	engine_consumption_rate = engine_fuel_consumption


func _physics_process(delta: float) -> void:
	if current_fuel <= 0.0 or engine_consumption_rate <= 0.0:
		return
	if Input.is_action_pressed("Throttle"):
		current_fuel = maxf(0.0, current_fuel - engine_consumption_rate * delta)


func get_fuel_fraction() -> float:
	if max_fuel <= 0.0:
		return 0.0
	return current_fuel / max_fuel
