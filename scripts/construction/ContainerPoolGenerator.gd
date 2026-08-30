class_name ContainerPoolGenerator
extends RefCounted
## Builds the pool of balanced ContainerDefinition resources that a match
## draws 8 from. Re-run generate_pool() whenever data/parts/ changes.
## See PARTS_CATALOG.md ("El taller: pool de piezas por partida").

const POOL_SIZE := 100
const TOLERANCE := 0.10
const MAX_RETRIES_PER_CONTAINER := 200
const MANDATORY_PICK_MIN := 3
const MANDATORY_PICK_MAX := 5
const SECONDARY_PICK_MIN := 1
const SECONDARY_PICK_MAX := 3

const PARTS_DIR := "res://data/parts/"
const OUTPUT_DIR := "res://data/containers/pool/"


## Regenerates the whole pool on disk. Deterministic in shape, random in
## contents — call randomize() beforehand if you want a fresh shuffle.
static func generate_pool() -> void:
	var parts_by_category := load_all_parts()
	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)

	var accepted_scores: Array[float] = []

	for i in range(POOL_SIZE):
		var container: ContainerDefinition
		var attempts := 0
		while true:
			attempts += 1
			container = _build_random_container(parts_by_category)
			var running_mean := _mean(accepted_scores)
			var within_band := true
			if running_mean > 0.0:
				within_band = absf(container.total_score - running_mean) <= TOLERANCE * running_mean
			if within_band or attempts >= MAX_RETRIES_PER_CONTAINER:
				if not within_band:
					push_warning("ContainerPoolGenerator: container %d accepted outside tolerance after %d attempts (score=%.2f, mean=%.2f)" % [i, attempts, container.total_score, running_mean])
				break

		container.id = "container_%03d" % (i + 1)
		accepted_scores.append(container.total_score)
		var save_path := OUTPUT_DIR + container.id + ".tres"
		var err := ResourceSaver.save(container, save_path)
		if err != OK:
			push_error("ContainerPoolGenerator: failed to save %s (error %d)" % [save_path, err])

	print("ContainerPoolGenerator: generated %d containers in %s (mean score %.2f)" % [accepted_scores.size(), OUTPUT_DIR, _mean(accepted_scores)])


static func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += v
	return total / values.size()


## Not underscore-prefixed: also used by MainMenu.gd's debug vehicle
## shortcut to find modeled parts across the whole catalog, not just
## whatever one random container happened to draw.
static func load_all_parts() -> Dictionary:
	var result := {}
	for category in PartCategories.ALL:
		var parts: Array[PartDefinition] = []
		var dir_path := PARTS_DIR + category
		var dir := DirAccess.open(dir_path)
		if dir:
			dir.list_dir_begin()
			var file_name := dir.get_next()
			while file_name != "":
				if file_name.ends_with(".tres"):
					var part := load(dir_path + "/" + file_name) as PartDefinition
					if part:
						parts.append(part)
				file_name = dir.get_next()
			dir.list_dir_end()
		result[category] = parts
	return result


static func _build_random_container(parts_by_category: Dictionary) -> ContainerDefinition:
	var container := ContainerDefinition.new()
	var score := 0.0

	for category in PartCategories.MANDATORY:
		var pool: Array[PartDefinition] = parts_by_category.get(category, [])
		var picked := _pick_random_subset(pool, MANDATORY_PICK_MIN, MANDATORY_PICK_MAX)
		container.set_parts(category, picked)
		score += _max_power(picked)

	# Secondary/decorative parts: a handful drawn from any secondary category,
	# no guarantee every secondary category is represented.
	var secondary_pool: Array[PartDefinition] = []
	for category in PartCategories.SECONDARY:
		secondary_pool.append_array(parts_by_category.get(category, []))
	var secondary_count := randi_range(SECONDARY_PICK_MIN, SECONDARY_PICK_MAX)
	var picked_secondary := _pick_random_subset(secondary_pool, secondary_count, secondary_count)
	for part in picked_secondary:
		var existing := container.get_parts(part.category)
		existing.append(part)
		container.set_parts(part.category, existing)
		score += part.power_value * 0.5

	container.total_score = score
	return container


static func _pick_random_subset(pool: Array[PartDefinition], min_count: int, max_count: int) -> Array[PartDefinition]:
	if pool.is_empty():
		return []
	var shuffled := pool.duplicate()
	shuffled.shuffle()
	var count: int = clampi(randi_range(min_count, max_count), 1, shuffled.size())
	var result: Array[PartDefinition] = []
	for i in range(count):
		result.append(shuffled[i])
	return result


static func _max_power(parts: Array[PartDefinition]) -> float:
	var best := 0.0
	for part in parts:
		best = maxf(best, part.power_value)
	return best
