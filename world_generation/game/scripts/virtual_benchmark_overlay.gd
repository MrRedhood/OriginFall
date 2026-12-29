extends CanvasLayer
## Player-controlled, read-only performance diagnostic. Counters are engine
## submissions/allocator estimates, not a physical device certification.
var _provider: Callable
var _set_window: Callable
var _window_choice: OptionButton
var _sample: Button
var _sample_start: int = 0
var _sample_previous: int = 0
var _intervals := PackedFloat64Array()
var _measurement: Dictionary = {}
const SAMPLE_DURATION_USEC := 15000000
const MAX_SAMPLES := 2400
var _panel: PanelContainer
var _label: Label
var _toggle: Button
var _elapsed: float = 0.0
var _interaction_enabled := true
var _latest: Dictionary = {}

func bind(provider: Callable, window_setter: Callable = Callable()) -> void:
	_provider = provider
	_set_window = window_setter

func _ready() -> void:
	layer = 20
	var controls := VBoxContainer.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	controls.grow_vertical = Control.GROW_DIRECTION_BOTH
	controls.offset_right = -12.0
	controls.offset_bottom = 0.0
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(controls)
	_toggle = Button.new()
	_toggle.text = "Benchmark"
	_toggle.custom_minimum_size = Vector2(126, 48)
	_toggle.toggle_mode = true
	_toggle.toggled.connect(set_open)
	controls.add_child(_toggle)
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	controls.add_child(_panel)
	var rows := VBoxContainer.new()
	_panel.add_child(rows)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 14)
	_label.text = "Performance counters"
	rows.add_child(_label)
	if _set_window.is_valid():
		_window_choice = OptionButton.new()
		_window_choice.custom_minimum_size = Vector2(126, 48)
		for size in [8, 12, 16]:
			_window_choice.add_item("%d km window" % size, size)
		_window_choice.item_selected.connect(_change_window)
		rows.add_child(_window_choice)
	_sample = Button.new()
	_sample.custom_minimum_size = Vector2(126, 48)
	_sample.text = "Sample 15 seconds"
	_sample.pressed.connect(_start_sample)
	_sample.disabled = DisplayServer.get_name() == "headless"
	rows.add_child(_sample)
	var copy := Button.new()
	copy.text = "Copy report"
	copy.custom_minimum_size = Vector2(126, 48)
	copy.pressed.connect(_copy)
	rows.add_child(copy)
	set_process(false)

## Modal placement, menus, or map drawers own their touch region. Hiding
## this layer also cancels profiling; it cannot intercept Place Campfire.
func set_interaction_enabled(enabled: bool) -> void:
	if enabled == _interaction_enabled:
		return
	_interaction_enabled = enabled
	if not enabled:
		set_open(false)
	visible = enabled

func set_open(opened: bool) -> void:
	if opened and not _interaction_enabled:
		return
	if _panel == null:
		return
	_panel.visible = opened
	_toggle.set_pressed_no_signal(opened)
	set_process(opened)
	if opened:
		_refresh()
	else:
		_cancel_sample()

func _process(delta: float) -> void:
	if _sample_start != 0:
		var now := Time.get_ticks_usec()
		if now > _sample_previous:
			_intervals.append(float(now - _sample_previous) / 1000.0)
			_sample_previous = now
		if now - _sample_start >= SAMPLE_DURATION_USEC or _intervals.size() >= MAX_SAMPLES:
			_finish_sample(now)
	_elapsed += delta
	if _elapsed < 0.5:
		return
	_elapsed = 0.0
	_refresh()

func _positive_or_unknown(value: int) -> Variant:
	return value if value > 0 else null

func _refresh() -> void:
	var scene: Dictionary = {}
	if _provider.is_valid():
		var value: Variant = _provider.call()
		if value is Dictionary:
			scene = value
	var backend := DisplayServer.get_name()
	var graphics_available := backend != "headless"
	var vram := int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	var static_bytes := int(Performance.get_monitor(Performance.MEMORY_STATIC))
	_latest = {
		"schema": 1, "engine": str(Engine.get_version_info().get("string", "")), "os": OS.get_name(),
		"display_backend": backend, "renderer": RenderingServer.get_current_rendering_method(),
		"fps": Engine.get_frames_per_second() if graphics_available else null,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)) if graphics_available else null,
		"submitted_primitives": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) if graphics_available else null,
		"engine_static_bytes": _positive_or_unknown(static_bytes), "reported_vram_bytes": _positive_or_unknown(vram),
		"active_window_km": scene.get("active_window_km", scene.get("render_window_km")),
		"loaded_chunks": scene.get("loaded_chunks"), "active_triangles": scene.get("active_triangles"),
		"background_tick_usec": scene.get("background_tick_usec"),
		"world_metrics": scene.duplicate(true), "physical_device_verified": false, "frame_observation": _measurement.duplicate(true),
		"interpretation": "Engine FPS and submitted primitives are not GPU timings. Static bytes are not total RSS/PSS; zero or unavailable VRAM is reported as unknown. Active triangles are supplied by the renderer, not inferred from submitted primitives."
	}
	_label.text = "FPS %s | Draws %s\nPrimitives %s | Triangles %s\nStatic %s | VRAM %s\nWindow %s km | Chunks %s\nBackground tick %s ms" % [
		_display(_latest.fps), _display(_latest.draw_calls), _display(_latest.submitted_primitives), _display(_latest.active_triangles),
		_memory_text(_latest.engine_static_bytes), _memory_text(_latest.reported_vram_bytes),
		_display(_latest.active_window_km), _display(_latest.loaded_chunks), _display_tick(_latest.background_tick_usec)]
	if is_instance_valid(_window_choice) and _latest.active_window_km != null:
		var idx := _window_choice.get_item_index(int(_latest.active_window_km))
		if idx >= 0:_window_choice.select(idx)
	if _sample_start != 0:
		_sample.text = "Sampling %.0f / 15s" % (float(Time.get_ticks_usec() - _sample_start) / 1000000.0)
	elif not _measurement.is_empty():
		_label.text += "\nSample %.1f FPS • p95 %.2f ms" % [_measurement.observed_fps, _measurement.p95_interval_ms]

func _change_window(index: int) -> void:
	if _set_window.is_valid() and is_instance_valid(_window_choice):
		_cancel_sample()
		_measurement.clear()
		_set_window.call(_window_choice.get_item_id(index))
		_refresh()

func _start_sample() -> void:
	if DisplayServer.get_name() == "headless" or _sample_start != 0:
		return
	_measurement.clear()
	_intervals.clear()
	_sample_start = Time.get_ticks_usec()
	_sample_previous = _sample_start
	_sample.disabled = true

func _finish_sample(now: int) -> void:
	if _intervals.is_empty() or now <= _sample_start:
		_cancel_sample()
		return
	var sorted := _intervals.duplicate()
	sorted.sort()
	var seconds := float(now - _sample_start) / 1000000.0
	_measurement = {"seconds": seconds, "frames": sorted.size(), "observed_fps": sorted.size()/seconds,
		"p50_interval_ms": sorted[ceili(sorted.size()*0.50)-1], "p95_interval_ms": sorted[ceili(sorted.size()*0.95)-1],
		"p99_interval_ms": sorted[ceili(sorted.size()*0.99)-1], "max_interval_ms": sorted[-1],
		"sample_cap_reached": sorted.size()>=MAX_SAMPLES, "window_km": _latest.get("active_window_km")}
	_cancel_sample()

func _cancel_sample() -> void:
	_sample_start = 0
	_sample_previous = 0
	_intervals.clear()
	if is_instance_valid(_sample):
		_sample.text = "Sample 15 seconds"
		_sample.disabled = DisplayServer.get_name() == "headless"

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_cancel_sample()

func _display(value: Variant) -> String:
	return "N/A" if value == null else str(value)

func _memory_text(value: Variant) -> String:
	return "N/A" if value == null else "%.1f MiB" % (float(value) / 1048576.0)

func _display_tick(value: Variant) -> String:
	return "N/A" if value == null else "%.3f" % (float(value) / 1000.0)

func _copy() -> void:
	_refresh()
	DisplayServer.clipboard_set(JSON.stringify(_latest))

func report() -> Dictionary:
	return _latest.duplicate(true)
