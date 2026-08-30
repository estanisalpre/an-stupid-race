extends Node
## Autoload. Loads/saves user://settings.cfg and applies the in-memory
## values to the actual engine/window/audio state. The Options modal is the
## only thing that edits these values — everything else can just read them.

const SETTINGS_PATH := "user://settings.cfg"
const AUDIO_BUSES := ["Master", "Music", "Ambience"]

var language := "es"
var fullscreen := false
var vsync := true
var bus_volumes := {"Master": 1.0, "Music": 1.0, "Ambience": 1.0}

func _ready() -> void:
	load_from_disk()
	apply()

func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	language = config.get_value("general", "language", language)
	fullscreen = config.get_value("graphics", "fullscreen", fullscreen)
	vsync = config.get_value("graphics", "vsync", vsync)
	for bus_name in AUDIO_BUSES:
		bus_volumes[bus_name] = config.get_value("sound", bus_name.to_lower(), bus_volumes[bus_name])

func save_to_disk() -> void:
	var config := ConfigFile.new()
	config.set_value("general", "language", language)
	config.set_value("graphics", "fullscreen", fullscreen)
	config.set_value("graphics", "vsync", vsync)
	for bus_name in AUDIO_BUSES:
		config.set_value("sound", bus_name.to_lower(), bus_volumes[bus_name])
	config.save(SETTINGS_PATH)

## Pushes the current in-memory values into the window/audio server. Call
## after changing a value (Options calls this right before saving), and
## once on boot after load_from_disk().
func apply() -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)
	for bus_name in AUDIO_BUSES:
		var index := AudioServer.get_bus_index(bus_name)
		if index == -1:
			continue
		var value: float = bus_volumes[bus_name]
		AudioServer.set_bus_mute(index, value <= 0.0)
		if value > 0.0:
			AudioServer.set_bus_volume_db(index, linear_to_db(value))
