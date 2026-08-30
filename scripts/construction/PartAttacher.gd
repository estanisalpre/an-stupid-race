class_name PartAttacher
extends RefCounted
## Instances a part's visual_scene onto the named socket(s) of an already-
## placed base (see VehicleSockets.gd). Shared by the Garage build wizard
## (which also plays a blink-in animation on the result) and
## VehicleAssembler (which builds the drivable version silently).

## Returns the newly created instances (empty if the part has no
## visual_scene or no matching socket was found).
static func attach(vehicle_root: Node, category: String, part: PartDefinition) -> Array[Node3D]:
	var created: Array[Node3D] = []
	if part.visual_scene == null:
		return created

	for socket_name in VehicleSockets.get_socket_names(category):
		var socket := vehicle_root.find_child(socket_name, true, false)
		if socket == null:
			continue
		var instance: Node3D = part.visual_scene.instantiate()
		socket.add_child(instance)
		created.append(instance)

	return created
