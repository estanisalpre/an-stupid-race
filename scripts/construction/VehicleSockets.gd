class_name VehicleSockets
extends RefCounted
## Maps a PartCategories.* category to the Marker3D socket name(s) on a
## base/chassis prefab where that category's parts get parented. `base`
## itself has no entry — it's the piece that defines the sockets, not one
## that plugs into them. See CLAUDE.md ("Sistema de construcción / sockets")
## and prefabs/parts/base/base_wooden_floor.tscn for the reference sockets.

const SOCKET_NAMES := {
	"wheels": ["WHEEL_SOCKET_FRONT_LEFT", "WHEEL_SOCKET_FRONT_RIGHT", "WHEEL_SOCKET_REAR_LEFT", "WHEEL_SOCKET_REAR_RIGHT"],
	"steering": ["STEERING_SOCKET"],
	"seats": ["SEAT_SOCKET"],
	"engines": ["ENGINE_SOCKET"],
	"propulsion": ["PROPULSION_SOCKET"],
	"brakes": ["BRAKE_SOCKET"],
	"bodies": ["BODY_SOCKET"],
	"suspension": ["SUSPENSION_SOCKET"],
	"accessories": ["ACCESSORY_SOCKET"],
}

static func get_socket_names(category: String) -> Array:
	return SOCKET_NAMES.get(category, [])
