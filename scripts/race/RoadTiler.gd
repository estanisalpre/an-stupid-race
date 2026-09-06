@tool
extends Node3D
## Lays real road_assets tiles end-to-end along +Z at their native scale
## (no stretched textures) — purely decorative, the flat Floor underneath
## still provides the actual collision. Toggle `rebuild` in the inspector
## after changing any export below to regenerate.

@export var tile_mesh: Mesh = preload("res://assets/tracks/road_assets/Road1.obj")
@export var tile_material: Material = preload("res://assets/materials/road_tile_dotted_white.tres")
@export var tile_size: float = 12.0
@export var lanes_across: int = 2
@export var tile_count: int = 30
@export var start_z: float = 156.0 ## near the spawn end of the floor
@export var rebuild: bool = false:
	set(value):
		if value:
			_generate()

func _generate() -> void:
	for child in get_children():
		child.queue_free()

	var edited_root := get_tree().edited_scene_root if Engine.is_editor_hint() else null
	var half_lanes := lanes_across / 2.0
	for lane in range(lanes_across):
		var x := (lane - half_lanes + 0.5) * tile_size
		for i in range(tile_count):
			var tile := MeshInstance3D.new()
			tile.mesh = tile_mesh
			tile.material_override = tile_material
			tile.position = Vector3(x, 0, start_z - i * tile_size)
			add_child(tile)
			if edited_root:
				tile.owner = edited_root
