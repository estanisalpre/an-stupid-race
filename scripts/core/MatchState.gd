extends Node
## Autoload. Carries data between the menu -> loading -> container select ->
## garage scenes. Deliberately thin — match phases/timers (Build/Test/Race)
## are a future GameManager/MatchManager's job (Phase 4), not this one's.

## The 8 containers drafted for the current match.
var containers_in_play: Array[ContainerDefinition] = []

## The container the local player picked in ContainerSelect.
var player_container: ContainerDefinition = null

## The parts the player picked in the Garage build wizard, category -> PartDefinition.
var chosen_parts: Dictionary = {}

## Which track DemolitionTest.gd loads. Normal Garage -> FINISH play always
## uses the demolition arena; MainMenu's "DEBUG: VEHICLE TEST" points this at
## TuningTrack instead (long, flat, no obstacles) for iterating on part stats
## without the arena getting in the way. Reset to the default on every normal
## PLAY so a leftover debug session never leaks into it.
var track_scene_path: String = "res://scenes/race/tracks/WarriorArena.tscn"
