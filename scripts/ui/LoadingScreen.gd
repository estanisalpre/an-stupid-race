extends Control
## Loads the container pool, drafts 8 for this match into MatchState, then
## moves on. Shows for a minimum time so it doesn't just flash.

const CONTAINERS_PER_MATCH := 8
const MIN_DISPLAY_SECONDS := 0.6
const POOL_DIR := "res://data/containers/pool/"

## Debug/testing hook: forces slot 1 ("CONTAINER 01" in ContainerSelect) to
## always be this hand-picked container while we're wiring up real assets,
## so the same pick is reproducible run after run. Remove once the build
## system no longer needs a fixed target to test against.
const FORCED_FIRST_CONTAINER := "res://data/containers/test_container.tres"

func _ready() -> void:
	_load_and_draft()
	await get_tree().create_timer(MIN_DISPLAY_SECONDS).timeout
	get_tree().change_scene_to_file("res://scenes/main/ContainerSelect.tscn")

func _load_and_draft() -> void:
	var pool: Array[ContainerDefinition] = []
	var dir := DirAccess.open(POOL_DIR)
	if dir:
		dir.list_dir_begin()
		var file_name := dir.get_next()
		while file_name != "":
			if file_name.ends_with(".tres"):
				var container := load(POOL_DIR + file_name) as ContainerDefinition
				if container:
					pool.append(container)
			file_name = dir.get_next()
		dir.list_dir_end()

	pool.shuffle()
	var draft_count: int = mini(CONTAINERS_PER_MATCH, pool.size())
	var drafted: Array[ContainerDefinition] = pool.slice(0, draft_count)

	var forced := load(FORCED_FIRST_CONTAINER) as ContainerDefinition
	if forced and not drafted.is_empty():
		drafted[0] = forced

	get_node("/root/MatchState").containers_in_play = drafted
