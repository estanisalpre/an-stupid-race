class_name ContainerDefinition
extends Resource
## A pre-built, balanced bundle of parts. Players draft one of these instead
## of picking freely from the whole catalog, so a match stays fair even
## though every player ends up with different parts. See PARTS_CATALOG.md
## ("El taller: pool de piezas por partida") and ContainerPoolGenerator.

@export var id: String = ""

## Cached by ContainerPoolGenerator: sum of the best power_value per
## mandatory category, plus a discounted sum for secondary parts included.
## Used to keep every container in the pool within the same power band.
@export var total_score: float = 0.0

@export var base: Array[PartDefinition] = []
@export var wheels: Array[PartDefinition] = []
@export var steering: Array[PartDefinition] = []
@export var seats: Array[PartDefinition] = []
@export var engines: Array[PartDefinition] = []
@export var propulsion: Array[PartDefinition] = []
@export var brakes: Array[PartDefinition] = []
@export var fuel: Array[PartDefinition] = []
@export var bodies: Array[PartDefinition] = []
@export var suspension: Array[PartDefinition] = []
@export var accessories: Array[PartDefinition] = []

## Returns this container's parts for a given PartCategories.* constant.
func get_parts(category: String) -> Array[PartDefinition]:
	match category:
		PartCategories.BASE: return base
		PartCategories.WHEELS: return wheels
		PartCategories.STEERING: return steering
		PartCategories.SEATS: return seats
		PartCategories.ENGINES: return engines
		PartCategories.PROPULSION: return propulsion
		PartCategories.BRAKES: return brakes
		PartCategories.FUEL: return fuel
		PartCategories.BODIES: return bodies
		PartCategories.SUSPENSION: return suspension
		PartCategories.ACCESSORIES: return accessories
		_: return []

## Sets this container's parts for a given PartCategories.* constant.
func set_parts(category: String, parts: Array[PartDefinition]) -> void:
	match category:
		PartCategories.BASE: base = parts
		PartCategories.WHEELS: wheels = parts
		PartCategories.STEERING: steering = parts
		PartCategories.SEATS: seats = parts
		PartCategories.ENGINES: engines = parts
		PartCategories.PROPULSION: propulsion = parts
		PartCategories.BRAKES: brakes = parts
		PartCategories.FUEL: fuel = parts
		PartCategories.BODIES: bodies = parts
		PartCategories.SUSPENSION: suspension = parts
		PartCategories.ACCESSORIES: accessories = parts
