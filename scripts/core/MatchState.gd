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
