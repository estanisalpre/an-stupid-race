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
