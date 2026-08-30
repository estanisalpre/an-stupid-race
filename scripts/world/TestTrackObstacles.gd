extends Node3D
## Procedurally scatters chaos along the test track: curb strips running its
## whole length, speed bumps crossing it periodically, poles staggered
## along the edges, and loose balls that get knocked around. Everything
## here is a StaticBody3D except the balls (RigidBody3D, so they actually
## roll/fly when hit) — no part-breakage/destruction system yet, that's a
## separate, much bigger feature (see CLAUDE.md Phase 3 — "Physics/damage").
##
## All spacing/extent numbers are @export so the layout can be retuned from
## the Inspector without touching this script.

@export var track_start_z: float = -50.0
@export var track_end_z: float = 200.0
@export var track_half_width: float = 45.0 ## keep in sync with Ground's width

@export var speed_bump_spacing: float = 45.0
@export var pole_spacing: float = 14.0
@export var ball_spacing: float = 22.0

func _ready() -> void:
	_scatter_curbs()
	_scatter_speed_bumps()
	_scatter_poles()
	_scatter_balls()

func _scatter_curbs() -> void:
	var length: float = track_end_z - track_start_z
	var center_z: float = track_start_z + length * 0.5
	for side in [-1, 1]:
		var curb := _make_box_static(Vector3(1.2, 0.3, length), Color(0.9, 0.15, 0.15))
		curb.position = Vector3(side * (track_half_width - 1.0), 0.15, center_z)
		add_child(curb)

## A flat-topped box with 90° walls doesn't work as a "speed bump" here: the
## chassis rides low enough that its belly rams straight into the vertical
## face before a wheel ever gets a chance to climb it (confirmed by actually
## driving a vehicle into one — it just stops dead). Two shallow ramps
## meeting at a peak — the same tilted-box trick as the jump ramps below —
## let the wheel's raycast see a gradually rising floor instead, so the
## suspension compresses smoothly and the chassis actually rides up and
## over it.
const SPEED_BUMP_RISE := 0.15
const SPEED_BUMP_RUN := 1.0 ## horizontal length of each ramp half (up, then down)
const SPEED_BUMP_THICKNESS := 0.12

func _scatter_speed_bumps() -> void:
	var width: float = track_half_width * 1.8
	var angle := atan(SPEED_BUMP_RISE / SPEED_BUMP_RUN)
	## The ramp box has real thickness, so its top face sits higher than the
	## box's own center by roughly half that thickness — shift the center
	## down by that much so the LOW end of the ramp's top face actually
	## meets y=0 (flat ground) instead of stepping up onto it.
	var center_y := SPEED_BUMP_RISE * 0.5 - (SPEED_BUMP_THICKNESS * 0.5) * cos(angle)
	var z := track_start_z + speed_bump_spacing
	while z < track_end_z:
		add_child(_make_bump_ramp(width, angle, Vector3(0, center_y, z + SPEED_BUMP_RUN * 0.5), 1))
		add_child(_make_bump_ramp(width, angle, Vector3(0, center_y, z - SPEED_BUMP_RUN * 0.5), -1))
		z += speed_bump_spacing

func _make_bump_ramp(width: float, angle: float, center: Vector3, direction: int) -> StaticBody3D:
	var ramp := _make_box_static(Vector3(width, SPEED_BUMP_THICKNESS, SPEED_BUMP_RUN), Color(0.9, 0.75, 0.1))
	ramp.position = center
	ramp.rotation.x = angle * direction
	return ramp

func _scatter_poles() -> void:
	var z := track_start_z + pole_spacing * 0.5
	var side := -1
	while z < track_end_z:
		var pole := _make_cylinder_static(0.15, 2.0, Color(0.9, 0.4, 0.05))
		pole.position = Vector3(side * (track_half_width - 4.0), 1.0, z)
		add_child(pole)
		side *= -1
		z += pole_spacing

func _scatter_balls() -> void:
	var z := track_start_z + ball_spacing * 0.75
	var side := 1
	while z < track_end_z:
		var ball := _make_ball_rigid(0.5, Color(0.85, 0.2, 0.2))
		ball.position = Vector3(side * track_half_width * 0.35, 0.5, z)
		add_child(ball)
		side *= -1
		z += ball_spacing

func _make_box_static(size: Vector3, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh_instance := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_instance.mesh = box
	mesh_instance.set_surface_override_material(0, _make_material(color))
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	return body

func _make_cylinder_static(radius: float, height: float, color: Color) -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh_instance := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	mesh_instance.mesh = cylinder
	mesh_instance.set_surface_override_material(0, _make_material(color))
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	body.add_child(collision)
	return body

func _make_ball_rigid(radius: float, color: Color) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.mass = 3.0
	var mesh_instance := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mesh_instance.mesh = sphere
	mesh_instance.set_surface_override_material(0, _make_material(color))
	body.add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)
	return body

func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
