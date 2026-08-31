class_name PartDefinition
extends Resource
## Data-driven definition of a single vehicle part. Adding a new part should
## mean creating one of these (+ a model, later) — not writing new gameplay
## code. See ASSET_PIPELINE.md and PARTS_CATALOG.md.

@export var id: String = ""
@export var display_name: String = ""
## One of PartCategories.ALL.
@export var category: String = ""
## Self-aware flavor text shown in the workshop, e.g. "It's a banana. We
## don't know why it works as a body either."
@export_multiline var flavor_text: String = ""

## Hand-authored, 1.0-5.0. Used only by ContainerPoolGenerator to keep
## container pools balanced — not a real physics stat.
@export_range(0.0, 5.0, 0.1) var power_value: float = 1.0

## Real physics stats. mass adds up across every placed part (including the
## base) into the vehicle's total weight — everything else here belongs to
## a single category, see each field's own comment. Neutral defaults for
## now; VehicleBuilder will wire these into gevp's Vehicle instead of its
## current arcade defaults (see "Sistema de físicas por pieza" in
## CLAUDE.md/PARTS_CATALOG.md for the full per-category breakdown).
@export var mass: float = 1.0
## How much punishment this part takes before it breaks loose (see
## VehicleDamageController) — higher survives harder hits. Not a category-
## specific stat: every part has one, but individual parts can be set way
## above/below the 1.0 default (e.g. a seat deliberately set high so it's
## the last thing to ever detach).
@export var durability: float = 1.0
## Only meaningful for category == "engines": horsepower.
@export var engine_power: float = 0.0
## Only meaningful for category == "engines": torque (Nm) — the actual
## shove behind acceleration, more than engine_power alone.
@export var torque: float = 0.0
@export var grip: float = 1.0
## Only meaningful for category == "bodies": aerodynamic drag coefficient
## — higher fights top speed (and fuel efficiency) harder. A sleek body
## should be LOWER than the 1.0 default, a boxy/banana-shaped one higher.
@export var drag: float = 1.0

## Only meaningful for category == "wheels": how many seconds this wheel
## size takes the vehicle from 0 to 100 km/h. Small wheels spin up fast
## (low number), big wheels take longer (high number) but reach a higher
## wheel_top_speed_kmh once there.
@export var wheel_accel_0_100_seconds: float = 6.0

## Only meaningful for category == "wheels": the vehicle's top speed (km/h)
## with this wheel size mounted.
@export var wheel_top_speed_kmh: float = 120.0

## Only meaningful for categories "engines" and "propulsion": how much
## fuel (per second, while running/active) this part burns from the
## vehicle's shared fuel tank (see FuelSystem — one gauge per vehicle, not
## per part). A basic engine or a plain exhaust can be 0 (no real cost to
## running them); a big engine or a rocket should burn real fuel. Engine
## consumption applies continuously while driving; propulsion consumption
## only while its boost is actually engaged.
@export var fuel_consumption: float = 0.0

## Only meaningful for category == "propulsion": extra forward force this
## part adds when its boost is engaged (see fuel_consumption — using this
## is what actually burns fuel). 0.0 for a part that's purely cosmetic
## (a normal exhaust pipe does nothing but look/sound like an exhaust).
@export var boost_force: float = 0.0

## Only meaningful for category == "propulsion": how many seconds a single
## boost burst (X, see VehiclePropulsionController) lasts once triggered —
## the whole point of a per-part field instead of one hardcoded constant is
## that future propulsors don't all have to feel the same: a rocket can be a
## short brutal shove (low boost_duration, high boost_force, high
## fuel_consumption) while something goofier can be a long weak wheeze.
## 0.0 for a part that can't boost at all (matches boost_force == 0.0).
@export var boost_duration: float = 0.0

## Only meaningful for category == "brakes": braking force. How long it
## actually takes the vehicle to stop from a given speed also depends on
## the vehicle's total weight (mass) — the same brake force stops a light
## kart faster than a heavy one, same as real trucks vs. cars.
@export var brake_force: float = 3000.0

## Only meaningful for category == "suspension": stiffness. Higher holds
## the chassis flatter/more stable through corners but transmits more of
## every bump straight to the vehicle; lower soaks up rough terrain better
## but leans/bounces more.
@export var suspension_stiffness: float = 1.0

## Only meaningful for category == "fuel": how much fuel this tank holds
## (see FuelSystem). Every vehicle uses the same single gas_tank part, so
## in practice this is one fixed number rather than a real per-part choice
## — it's still a PartDefinition field (not a hardcoded constant somewhere
## in gameplay code) so the tank's capacity stays as tunable as everything
## else here.
@export var fuel_capacity: float = 100.0

## Optional — null until real models exist. When null, placeholder UI
## (e.g. Garage) should just show display_name/flavor_text as text.
@export var visual_scene: PackedScene = null

## Optional small preview image for palette/inventory UI (e.g. the Garage's
## draggable part chips). Null until real icons exist — UI should just show
## display_name as text in that case, same as visual_scene.
@export var icon: Texture2D = null

## Arcade footprint radius (meters), used only for the Garage's placement
## collision check (two placed parts can't have overlapping circles) — not a
## real physics shape.
@export_range(0.1, 2.0, 0.05) var placement_radius: float = 0.35

## Not every model's origin sits at its own visual bottom (center-pivoted
## models like an engine block or a turbine have half their mesh below
## y = 0). This is how far below this part's own origin its geometry
## reaches, so the Garage can lift it exactly enough to rest ON the floor
## instead of sinking into it. 0.0 for a bottom-pivoted model (the common
## case — most parts don't need this touched at all).
@export var ground_clearance: float = 0.0

## Only meaningful for category == "base": XZ size (meters) of the
## placeholder area other parts can be dropped anywhere within, centered on
## the base's own origin.
@export var base_footprint: Vector2 = Vector2(4.0, 3.2)

## Only meaningful for category == "base": local Y offset from the base's
## origin where dropped parts come to rest (its "table top" height). Wheels
## ignore this and always rest at the base's own floor level (y = 0).
@export var base_surface_height: float = 0.2

## Only meaningful for category == "base": how high (meters) this base's
## own bottom sits above the true ground. A real car's body sits above its
## axles with the wheels visibly hanging below it, not flush with the
## ground — this is what actually creates that gap for wheels to occupy
## (see Garage.gd's wheel ceiling: y = 0 is this base's own bottom, so
## anything below that is empty space up to this height). A tall,
## hull-shaped base (a lifeboat, say) would want a bigger value here than a
## flat go-kart floor, so a normal-sized wheel still fits underneath it.
@export var base_ride_height: float = 0.3

## Only meaningful for category == "base": XZ size (meters) of the area
## wheels specifically are allowed to be placed within. Separate from (and
## normally wider than) base_footprint — a wheel stance wider than the
## base's own visual footprint is a completely normal thing to want, so
## wheels ignore base_footprint entirely and use this instead.
@export var wheel_footprint: Vector2 = Vector2(6.0, 3.6)

## Only meaningful for category == "wheels": how much (meters) the player
## can raise ride height with this wheel mounted, chosen once in the Garage
## workshop and locked in for the race (see VehicleSuspensionController and
## Garage.gd's ride-height control) — 0.0 means this wheel can't lift the
## chassis at all. A flat per-part number
## rather than a formula off wheel size, so it's easy to hand-tune. When a
## vehicle has wheels of different sizes on different corners, the
## smallest wheel's value is what limits the whole car.
@export var max_ride_height_boost: float = 0.0
