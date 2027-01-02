extends CanvasLayer
## Explicit player-controlled bounded telemetry. Engine submissions and
## allocator estimates are not physical-device or GPU timing certification.
const FrameObservation=preload("res://game/scripts/frame_observation.gd")
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const SAMPLE_SECONDS:=[15,60,180]
const COUNTER_PERIOD_USEC:=500000
const MAX_COUNTER_SAMPLES:=362 # endpoint-inclusive, at most 180s / 500ms
const MAX_HISTORY:=12
const LOG_LIMIT_BYTES:=950
const METRICS_MARKER:="ORIGINFALL_BENCHMARK_METRICS "
const SAMPLE_MARKER:="ORIGINFALL_BENCHMARK_SAMPLE "
const ERROR_MARKER:="ORIGINFALL_BENCHMARK_ERROR "
const COUNTER_KEYS:=["fps","draw_calls","submitted_primitives","active_triangles","engine_static_bytes","engine_static_peak_bytes",
	"reported_vram_bytes","loaded_chunks","detailed_chunks","background_tick_usec","citizen_r0","citizen_r1","citizen_r2","active_citizens","allocated_citizen_r0","allocated_citizen_actors","allocated_citizen_triangles"]
var _provider:Callable
var _set_window:Callable
var _context_provider:Callable
var _window_choice:OptionButton
var _duration:OptionButton
var _sample:Button
var _copy_button:Button
var _observation=FrameObservation.new()
var _measurement:Dictionary={}
var _counter_stats:Dictionary={}
var _counter_samples:=0
var _last_counter_usec:=0
var _sample_started_usec:=0
var _sample_signature:Dictionary={}
var _sample_status:=""
var _samples_by_workload:Dictionary={}
var _history_order:Array[String]=[]
var _panel:PanelContainer
var _label:Label
var _toggle:Button
var _elapsed:float=0.0
var _interaction_enabled:=true
var _secondary_only:=false
var _latest:Dictionary={}

func bind(provider:Callable,window_setter:Callable=Callable(),context_provider:Callable=Callable())->void:
	_provider=provider;_set_window=window_setter;_context_provider=context_provider

func _ready()->void:
	layer=20
	var controls:=VBoxContainer.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	controls.grow_horizontal=Control.GROW_DIRECTION_BEGIN
	controls.grow_vertical=Control.GROW_DIRECTION_BOTH
	controls.offset_right=-12.0
	controls.offset_bottom=0.0
	controls.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(controls)
	_toggle=Button.new()
	_toggle.name="BenchmarkToggle"
	_toggle.text="Stats"
	_toggle.tooltip_text="Open performance benchmark and sampling"
	_toggle.custom_minimum_size=Vector2(48,48)
	_toggle.toggle_mode=true
	_toggle.toggled.connect(set_open)
	controls.add_child(_toggle)
	_toggle.visible=not _secondary_only
	_panel=PanelContainer.new()
	_panel.visible=false
	_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	controls.add_child(_panel)
	var rows:=VBoxContainer.new()
	_panel.add_child(rows)
	_label=Label.new()
	_label.add_theme_font_size_override("font_size",14)
	_label.text="Performance counters"
	rows.add_child(_label)
	if _set_window.is_valid():
		_window_choice=OptionButton.new()
		_window_choice.custom_minimum_size=Vector2(126,44)
		for size in [8,12]:_window_choice.add_item("%d km window"%size,size)
		_window_choice.item_selected.connect(_change_window)
		rows.add_child(_window_choice)
	var sampling:=HBoxContainer.new()
	rows.add_child(sampling)
	_duration=OptionButton.new()
	_duration.name="BenchmarkDuration"
	_duration.custom_minimum_size=Vector2(86,44)
	for seconds in SAMPLE_SECONDS:_duration.add_item("%d s"%seconds,seconds)
	_duration.select(0)
	sampling.add_child(_duration)
	_sample=Button.new()
	_sample.name="BenchmarkSample"
	_sample.custom_minimum_size=Vector2(126,44)
	_sample.text="Sample"
	_sample.pressed.connect(_start_sample)
	_sample.disabled=DisplayServer.get_name()=="headless"
	sampling.add_child(_sample)
	_copy_button=Button.new()
	_copy_button.name="BenchmarkCopyReport"
	_copy_button.text="Copy report"
	_copy_button.custom_minimum_size=Vector2(126,44)
	_copy_button.pressed.connect(_copy)
	rows.add_child(_copy_button)
	get_viewport().size_changed.connect(_adapt_touch)
	call_deferred("_adapt_touch")
	set_process(false)

## Use physical pixels, not only logical canvas units, for touch targets.
## A 640×320 landscape viewport stretches the logical UI; keep controls
## accessible while retaining the compact right-hand panel.
func _adapt_touch()->void:
	for pair in [[_toggle,48.0],[_window_choice,126.0],[_duration,86.0],[_sample,126.0],[_copy_button,126.0]]:
		var control:Control=pair[0]
		if not is_instance_valid(control):continue
		var transform:=ScreenGeometry.window_from_local(control)
		var sx:=maxf(0.01,transform.x.length());var sy:=maxf(0.01,transform.y.length())
		control.custom_minimum_size=Vector2(maxf(pair[1],ceilf(48.0/sx)),maxf(36.0 if control==_toggle else 44.0,ceilf(48.0/sy)))

## Modal actions own touch input, and an interrupted sample is not a result.
func set_interaction_enabled(enabled:bool)->void:
	if enabled==_interaction_enabled:return
	_interaction_enabled=enabled
	if not enabled:set_open(false)
	visible=enabled

# In city mode diagnostics live behind a real secondary Status action.
func set_secondary_only(enabled:bool)->void:
	_secondary_only=enabled
	if is_instance_valid(_toggle):
		_toggle.visible=not enabled or (is_instance_valid(_panel) and _panel.visible)
		_toggle.text="Close stats" if enabled else "Stats"

func set_open(opened:bool)->void:
	if opened and not _interaction_enabled:return
	if _panel==null:return
	_panel.visible=opened
	_toggle.set_pressed_no_signal(opened)
	_toggle.visible=not _secondary_only or opened
	_toggle.text="Close stats" if _secondary_only else "Stats"
	set_process(opened)
	if opened:
		_elapsed=0.0;_refresh()
	else:_cancel_sample("Sample interrupted by closing the overlay.")

func _cheap_context()->Dictionary:
	if _context_provider.is_valid():
		var result:Variant=_context_provider.call()
		if result is Dictionary:return result
	return _latest.get("world_metrics",{})

static func workload_signature(context:Dictionary)->Dictionary:
	return {"world_seed":context.get("world_seed"),"game_speed":context.get("game_speed"),"quality":context.get("quality"),
		"fps_cap":context.get("fps_cap"),"auto_quality":context.get("auto_quality"),"render_window_km":context.get("render_window_km")}

func _process(delta:float)->void:
	var now:=Time.get_ticks_usec()
	if _observation.running:
		if workload_signature(_cheap_context())!=_sample_signature:
			_cancel_sample("Interrupted: speed, graphics or window changed.")
		elif _observation.sample(now):
			_finish_sample(now)
	_elapsed+=maxf(0.0,delta)
	if _elapsed<0.5:return
	_elapsed=0.0
	_refresh()

static func _positive_or_unknown(value:int)->Variant:
	return value if value>0 else null

static func citizen_counts(scene:Dictionary)->Dictionary:
	var lod:Variant=scene.get("citizen_lod")
	if not lod is Dictionary:return {"R0":null,"R1":null,"R2":null,"total":null}
	var individuals:Variant=lod.get("individual_actors")
	var close:Variant=lod.get("individual_close")
	var crowd:Variant=lod.get("crowd_instances")
	if not individuals is int or not close is int or not crowd is int or close<0 or individuals<close or crowd<0:
		return {"R0":null,"R1":null,"R2":null,"total":null}
	var legacy_batched:bool=lod.get("v1_enabled",true)==false
	return {"R0":close,"R1":individuals-close+(crowd if legacy_batched else 0),"R2":0 if legacy_batched else crowd,"total":individuals+crowd}

static func citizen_allocations(scene:Dictionary)->Dictionary:
	var lod:Variant=scene.get("citizen_lod")
	var result:Dictionary={"R0":null,"actors":null,"triangles":null}
	if not lod is Dictionary:return result
	for pair in [["R0","individual_allocated_close"],["actors","individual_allocated_actors"],["triangles","individual_allocated_triangles"]]:
		var value:Variant=lod.get(pair[1])
		if value is int and value>=0:result[pair[0]]=value
	return result

func _refresh()->void:
	var scene:Dictionary={}
	if _provider.is_valid():
		var value:Variant=_provider.call()
		if value is Dictionary:scene=value
	var backend:=DisplayServer.get_name()
	var graphics_available:=backend!="headless"
	var vram:=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	var citizens:=citizen_counts(scene)
	var allocations:=citizen_allocations(scene)
	_latest={
		"schema":2,"engine":str(Engine.get_version_info().get("string","")),"os":OS.get_name(),
		"display_backend":backend,"renderer":RenderingServer.get_current_rendering_method(),
		"fps":Engine.get_frames_per_second() if graphics_available else null,
		"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)) if graphics_available else null,
		"submitted_primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) if graphics_available else null,
		"engine_static_bytes":_positive_or_unknown(int(Performance.get_monitor(Performance.MEMORY_STATIC))),
		"engine_static_peak_bytes":_positive_or_unknown(int(OS.get_static_memory_peak_usage())),
		"reported_vram_bytes":_positive_or_unknown(vram) if graphics_available else null,
		"active_window_km":scene.get("active_window_km",scene.get("render_window_km")),
		"loaded_chunks":scene.get("loaded_chunks"),"detailed_chunks":scene.get("detailed_chunks"),
		"active_triangles":scene.get("active_triangles"),"background_tick_usec":scene.get("background_tick_usec"),
		"game_speed":scene.get("game_speed"),"game_day":scene.get("game_day"),
		"citizen_r0":citizens.R0,"citizen_r1":citizens.R1,"citizen_r2":citizens.R2,"active_citizens":citizens.total,
		"citizen_loading_silhouettes":scene.get("citizen_lod",{}).get("fallback_instances") if scene.get("citizen_lod") is Dictionary else null,
		"allocated_citizen_r0":allocations.R0,"allocated_citizen_actors":allocations.actors,"allocated_citizen_triangles":allocations.triangles,
		"world_metrics":scene.duplicate(true),"physical_device_verified":false,
		"frame_observation":_measurement.duplicate(true),
		"interpretation":"Process-frame intervals and engine submissions are not GPU timings. Static bytes are not total RSS/PSS; unsupported or zero VRAM is unknown. Active triangles count resident visible geometry, not GPU submissions. Counter peaks below are sampled, not continuous hardware maxima."
	}
	if _observation.running:_observe_counters(Time.get_ticks_usec())
	_label.text="FPS %s | Draws %s\nPrimitives %s | Triangles %s\nCitizens %s • R0/R1/R2 %s/%s/%s\nStatic %s | VRAM %s\nWindow %s km | Chunks %s • %s×\nBackground tick %s ms"%[
		_display(_latest.fps),_display(_latest.draw_calls),_display(_latest.submitted_primitives),_display(_latest.active_triangles),
		_display(_latest.active_citizens),_display(_latest.citizen_r0),_display(_latest.citizen_r1),_display(_latest.citizen_r2),
		_memory_text(_latest.engine_static_bytes),_memory_text(_latest.reported_vram_bytes),
		_display(_latest.active_window_km),_display(_latest.loaded_chunks),_display(_latest.game_speed),_display_tick(_latest.background_tick_usec)]
	if _latest.citizen_loading_silhouettes is int and int(_latest.citizen_loading_silhouettes)>0:
		_label.text+="\nCitizens loading: "+str(_latest.citizen_loading_silhouettes)
	var ledger:Dictionary=scene.get("ledger_capacity",{})
	var ledger_warnings:Array=ledger.get("warnings",[])
	if not ledger_warnings.is_empty():
		var name_key:String=ledger_warnings[0]
		var remaining:int=ledger.owners[name_key].remaining
		_label.text+=("\nLedger full: %d left" if remaining==0 else "\nLedger warning: %d left")%remaining
		_label.text+="\n"+name_key.replace("_"," ")
		if ledger_warnings.size()>1:_label.text+=" (+%d)"%(ledger_warnings.size()-1)
	if is_instance_valid(_window_choice) and _latest.active_window_km!=null:
		var idx:=_window_choice.get_item_index(int(_latest.active_window_km))
		if idx>=0:_window_choice.select(idx)
	if _observation.running:
		_sample.text="%.0f / %d s"%[float(Time.get_ticks_usec()-_sample_started_usec)/1000000.0,_duration.get_selected_id()]
	elif not _measurement.is_empty():
		_label.text+="\np95 %.2f ms | p99 %.2f ms • %s×"%[_measurement.p95_interval_ms,_measurement.p99_interval_ms,_display(_measurement.start_workload.game_speed)]
	if not _sample_status.is_empty():_label.text+="\n"+_sample_status
	_sample.disabled=_observation.running or not graphics_available or not bool(_cheap_context().get("ready",false))
	_duration.disabled=_observation.running
	if is_instance_valid(_window_choice):_window_choice.disabled=_observation.running

func _change_window(index:int)->void:
	if _set_window.is_valid() and is_instance_valid(_window_choice):
		_cancel_sample("Sample interrupted by changing the window.")
		_measurement.clear()
		_set_window.call(_window_choice.get_item_id(index))
		_refresh()

func _start_sample()->void:
	_begin_sample(false)

## Headless verification uses the identical process sampler explicitly;
## the actual player control is disabled there and no GPU/FPS is claimed.
func _begin_sample(headless_test:bool=false)->void:
	if (DisplayServer.get_name()=="headless" and not headless_test) or _observation.running or not _interaction_enabled or not _panel.visible:return
	_refresh()
	var context:=_cheap_context()
	var now:=Time.get_ticks_usec()
	if not _observation.begin(now,context,_duration.get_selected_id()*1000000):return
	_counter_stats.clear();_counter_samples=0;_last_counter_usec=0;_sample_started_usec=now
	_sample_signature=workload_signature(context);_sample_status=""
	_sample.disabled=true;_duration.disabled=true
	if is_instance_valid(_window_choice):_window_choice.disabled=true
	_observe_counters(now)

static func accumulate_counters(stats:Dictionary,values:Dictionary)->void:
	for key in COUNTER_KEYS:
		var value:Variant=values.get(key)
		if not (value is int or value is float) or not is_finite(float(value)) or float(value)<0.0:continue
		var row:Dictionary=stats.get(key,{"count":0,"min":value,"max":value,"sum":0.0,"last":value})
		row.count+=1;row.min=minf(row.min,value);row.max=maxf(row.max,value);row.sum+=float(value);row.last=value
		stats[key]=row

static func counter_summary(stats:Dictionary)->Dictionary:
	var result:Dictionary={}
	for key in COUNTER_KEYS:
		if not stats.has(key):result[key]=null;continue
		var row:Dictionary=stats[key]
		result[key]={"count":row.count,"min":row.min,"max":row.max,"mean":row.sum/float(row.count),"last":row.last}
	return result

func _observe_counters(now:int,force:=false)->void:
	if _counter_samples>=MAX_COUNTER_SAMPLES or (not force and _counter_samples>0 and now-_last_counter_usec<COUNTER_PERIOD_USEC):return
	_counter_samples+=1;_last_counter_usec=now
	accumulate_counters(_counter_stats,_latest)

func _finish_sample(now:int)->void:
	var context:=_cheap_context()
	if workload_signature(context)!=_sample_signature:
		_cancel_sample("Interrupted: speed, graphics or window changed.")
		return
	var samples_before:=_counter_samples
	_refresh()
	if _counter_samples==samples_before:_observe_counters(now,true)
	if not _observation.finish(now,context,FrameObservation.platform_observation()):
		_cancel_sample("Incomplete sample. Try again.")
		return
	_measurement=_observation.report.duplicate(true)
	_measurement["kind"]="virtual_world_soak_sample"
	_measurement["sample_id"]=str(_sample_started_usec)
	_measurement["counter_samples"]=_counter_samples
	_measurement["counter_summary"]=counter_summary(_counter_stats)
	_measurement["counter_scope"]="At most one snapshot per 500 ms plus endpoint; background time is the last observed completed regional tick, not a complete tick distribution. No Android PSS/thermal inside Godot."
	_store_sample(_measurement)
	if OS.is_debug_build():_log_sample(_measurement)
	_sample_status="Sample complete · %d retained."%_history_order.size()
	_reset_sample_controls()
	_refresh()

## Same window/speed can be measured under different quality or frame caps.
## Keep the latest full sample per exact workload/duration; bounded to 12.
static func history_key(measurement:Dictionary)->String:
	var start:Dictionary=measurement.get("start_workload",{})
	var signature:=workload_signature(start)
	return JSON.stringify([signature.world_seed,signature.render_window_km,signature.game_speed,
		signature.quality,signature.fps_cap,signature.auto_quality,measurement.get("requested_duration_seconds")])

func _store_sample(measurement:Dictionary)->void:
	var key:=history_key(measurement)
	if not _samples_by_workload.has(key) and _history_order.size()>=MAX_HISTORY:_samples_by_workload.erase(_history_order.pop_front())
	_history_order.erase(key);_history_order.append(key);_samples_by_workload[key]=measurement.duplicate(true)
	if is_instance_valid(_copy_button):_copy_button.text="Copy report (%d)"%_history_order.size()

## Both complete compact records fit Android's bounded print transport.
## The detailed clipboard report retains min/mean/max/last and full context.
static func wire_lines(measurement:Dictionary)->Array[String]:
	var result:Array[String]=[]
	var sample_id:String=str(measurement.get("sample_id",""))
	if sample_id.is_empty():return result
	var start:Dictionary=measurement.get("start_workload",{})
	var stop:Dictionary=measurement.get("end_workload",{})
	var env:Dictionary=measurement.get("environment",{})
	var counters:Dictionary=measurement.get("counter_summary",{})
	var peaks:Dictionary={}
	for key in COUNTER_KEYS:
		var row:Variant=counters.get(key)
		peaks[key]=row.get("max") if row is Dictionary else null
	var metrics={"schema":1,"sample_id":sample_id,"counter_samples":measurement.get("counter_samples"),"sampled_peaks":peaks}
	var summary={"schema":1,"sample_id":sample_id,"speed":start.get("game_speed"),"window_km":start.get("render_window_km"),
		"start_day":start.get("game_day"),"end_day":stop.get("game_day"),"quality":start.get("quality"),"fps_cap":start.get("fps_cap"),"auto_quality":start.get("auto_quality"),
		"duration_seconds":measurement.get("duration_seconds"),"requested_seconds":measurement.get("requested_duration_seconds"),
		"frames":measurement.get("frame_intervals"),"observed_process_hz":measurement.get("observed_intervals_per_second"),
		"p50_ms":measurement.get("p50_interval_ms"),"p95_ms":measurement.get("p95_interval_ms"),"p99_ms":measurement.get("p99_interval_ms"),
		"max_ms":measurement.get("max_interval_ms"),"sample_cap_reached":measurement.get("sample_cap_reached"),
		"display_backend":env.get("display_backend"),"renderer":env.get("renderer"),"os":env.get("os"),"physical_device_verified":false}
	result=[METRICS_MARKER+JSON.stringify(metrics),SAMPLE_MARKER+JSON.stringify(summary)]
	for line in result:
		if line.to_utf8_buffer().size()>LOG_LIMIT_BYTES:return []
	return result

func _log_sample(measurement:Dictionary)->void:
	var lines:=wire_lines(measurement)
	if lines.is_empty():
		push_error("Invalid benchmark wire receipt")
		print(ERROR_MARKER+JSON.stringify({"sample_id":measurement.get("sample_id")}))
		return
	for line in lines:print(line)

func _cancel_sample(reason:String="")->void:
	if _observation.running:
		_observation.interrupt();_sample_status=reason
	_reset_sample_controls()

func _reset_sample_controls()->void:
	_sample_started_usec=0;_sample_signature={};_counter_stats.clear();_counter_samples=0;_last_counter_usec=0
	if is_instance_valid(_sample):
		_sample.text="Sample";_sample.disabled=DisplayServer.get_name()=="headless" or not bool(_cheap_context().get("ready",false))
	if is_instance_valid(_duration):_duration.disabled=false
	if is_instance_valid(_window_choice):_window_choice.disabled=false

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:_cancel_sample("Interrupted by app focus or pause.")

func _display(value:Variant)->String:return "N/A" if value==null else str(value)
func _memory_text(value:Variant)->String:return "N/A" if value==null else "%.1f MiB"%(float(value)/1048576.0)
func _display_tick(value:Variant)->String:return "N/A" if value==null else "%.3f"%(float(value)/1000.0)

func _copy()->void:
	_refresh()
	DisplayServer.clipboard_set(JSON.stringify(report(),"  "))

func report()->Dictionary:
	var result:Dictionary=_latest.duplicate(true)
	result["soak_samples"]=[]
	for key in _history_order:result.soak_samples.append(_samples_by_workload[key].duplicate(true))
	return result
