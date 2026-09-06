@tool
extends Node3D
## A real dashed centerline made of discrete white segments instead of a
## painted line texture — any texture with a line drawn at a fixed width
## warps the moment it gets stretched to fit a different floor width.
## Plain geometry, sized in meters, never stretches. Toggle `rebuild` in
## the inspector after changing any export below to regenerate.

@export var dash_length: float = 6.0
@export var gap_length: float = 6.0
@export var dash_width: float = 0.4
@export var line_color: Color = Color(1, 1, 1)
@export var start_z: float = 170.0 ## near the spawn end of the floor
@export var end_z: float = -170.0 ## near the finish end of the floor
@export var y_offset: float = 0.02 ## just above the floor surface, avoids z-fighting
@export var rebuild: bool = false:
	set(value):
		if value:
			_generate()

func _generate() -> void:
	for child in get_children():
		child.queue_free()

	var edited_root := get_tree().edited_scene_root if Engine.is_editor_hint() else null
	var material := StandardMaterial3D.new()
	material.albedo_color = line_color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var step := dash_length + gap_length
	var z := start_z
	while z > end_z:
		var dash := MeshInstance3D.new()
		var dash_mesh := BoxMesh.new()
		dash_mesh.size = Vector3(dash_width, 0.02, dash_length)
		dash.mesh = dash_mesh
		dash.material_override = material
		dash.position = Vector3(0, y_offset, z - dash_length / 2.0)
		add_child(dash)
		if edited_root:
			dash.owner = edited_root
		z -= step
