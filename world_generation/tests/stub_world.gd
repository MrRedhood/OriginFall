extends Node
signal world_return
signal world_saved(seed: int, day: int)
var requested_seed: int
var restore_requested := false
var configured := false
var entered_configured := false
var graphics_preferences:Dictionary={}
var entered_graphics_configured:=false
func set_requested_world(seed: int, restore: bool) -> void:
	requested_seed = seed
	restore_requested = restore
	configured = true
func set_graphics_preferences(preferences:Dictionary)->void:
	graphics_preferences=preferences.duplicate(true)
func _ready() -> void:
	entered_configured = configured
	entered_graphics_configured=not graphics_preferences.is_empty()
