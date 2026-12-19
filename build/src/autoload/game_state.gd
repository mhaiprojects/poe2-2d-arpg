extends Node
## Session flags and high-level game mode (campaign / map).

enum GameMode { CAMPAIGN, MAP_INSTANCE, HUB }

var mode: GameMode = GameMode.CAMPAIGN
var world_frozen: bool = false


func set_world_frozen(frozen: bool) -> void:
	world_frozen = frozen