extends Node
## Autoload. Two-layer scene music:
## - "Music" bus: main menu = one fixed looping track; workshop/race =
##   a playlist that starts at a random track and then keeps playing
##   through the rest of the group in order, wrapping back to the start
##   (never a hard stop, never re-shuffled mid-session).
## - "Ambience" bus: a single quieter looping bg_*.mp3 under the music.
## The overall ceiling (nothing ever painfully loud) is the Master bus
## volume itself, set in default_bus_layout.tres — not handled here.

const MUSIC_DIR := "res://assets/audio/music/"

var _music_player := AudioStreamPlayer.new()
var _ambience_player := AudioStreamPlayer.new()
var _playlist: Array[String] = []
var _playlist_index := 0

func _ready() -> void:
	_music_player.bus = "Music"
	_ambience_player.bus = "Ambience"
	add_child(_music_player)
	add_child(_ambience_player)
	_music_player.finished.connect(_on_music_finished)

func play_menu() -> void:
	_playlist = []
	_play_looping(_music_player, "main_menu.mp3")
	_play_looping(_ambience_player, "bg_white_noise.mp3")

func play_workshop() -> void:
	_start_playlist("workshop")
	_play_looping(_ambience_player, "bg_workshop.mp3")

func play_race() -> void:
	_start_playlist("race")
	_play_looping(_ambience_player, "bg_white_noise.mp3")

func _play_looping(player: AudioStreamPlayer, file_name: String) -> void:
	var stream := load(MUSIC_DIR + file_name)
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = true
	player.stream = stream
	player.play()

func _start_playlist(prefix: String) -> void:
	_playlist = _find_tracks(prefix)
	if _playlist.is_empty():
		return
	_playlist_index = randi() % _playlist.size()
	_play_current_playlist_track()

func _play_current_playlist_track() -> void:
	var stream := load(MUSIC_DIR + _playlist[_playlist_index])
	if stream == null:
		return
	if "loop" in stream:
		stream.loop = false
	_music_player.stream = stream
	_music_player.play()

func _on_music_finished() -> void:
	if _playlist.is_empty():
		return
	_playlist_index = (_playlist_index + 1) % _playlist.size()
	_play_current_playlist_track()

func _find_tracks(prefix: String) -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(MUSIC_DIR)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if file_name.begins_with(prefix) and file_name.ends_with(".mp3"):
				result.append(file_name)
			file_name = dir.get_next()
		dir.list_dir_end()
	result.sort()
	return result
