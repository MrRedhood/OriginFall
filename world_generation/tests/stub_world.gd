extends Node
signal world_return
signal world_saved(seed: int, day: int)
var requested_seed: int
var restore_requested := false
var configured := false
var entered_configured := false
func set_requested_world(seed: int, restore: bool) -> void:
	requested_seed = seed
	restore_requested = restore
	configured = true
func _ready() -> void:
	entered_configured = configured
