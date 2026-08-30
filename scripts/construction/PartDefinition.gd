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

## Real physics stats. Neutral defaults for now; Phase 2/3 will wire these
## into VehicleController instead of its current hardcoded @export fields.
@export var mass: float = 1.0
@export var durability: float = 1.0
@export var engine_power: float = 0.0
@export var torque: float = 0.0
@export var grip: float = 1.0
@export var drag: float = 1.0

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
