extends SceneTree
## Host entry point; the identical Node harness is also used by the isolated
## Android telemetry QA APK, never by a player export.
const Harness=preload("res://tests/virtual_benchmark_soak_harness.gd")
func _initialize()->void:call_deferred("_start")
func _start()->void:
	root.add_child(Harness.new())
