extends Node
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
## Passive observation in isolated native-enabled developer APK; no commands,
## stock, clock or menu control. CI drives actual on-screen buttons via adb.
var _last_sig:=""
var _last_at:=0
var _sequence:=0
const FrameObservation=preload("res://game/scripts/native_frame_observation.gd")
var _frame_observation:=FrameObservation.new()
var _started:=0
var _render_frames:=0
var _menu_candidate:=""
var _menu_candidate_at:=0
var _last_relief_key:Array=[]
var _last_expansion_sig:=""
var _last_weather_sig:=""

func _ready()->void:
	_started=Time.get_ticks_msec()
	if OS.get_name()=="Android":RenderingServer.frame_post_draw.connect(func():_render_frames+=1)


func _center(c:Control)->Array[int]:
	return ScreenGeometry.center(c)

func _button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var result:=_button(child,caption)
		if result!=null:return result
	return null

func _emit(marker:String,report:Dictionary)->void:
	var sig:=marker+JSON.stringify(report)
	if OS.get_name()=="Android" and marker in ["ORIGINFALL_NATIVE_HOME ","ORIGINFALL_NATIVE_PLAY "]:
		var now:=Time.get_ticks_msec()
		if now-_started<2500 or _render_frames<3:return
		if sig!=_menu_candidate:
			_menu_candidate=sig;_menu_candidate_at=now;return
		if now-_menu_candidate_at<240:return
	if sig==_last_sig:return
	_last_sig=sig
	_sequence+=1
	report["sequence"]=_sequence
	print(marker,JSON.stringify(report))

func _observe_frames()->void:
	# Only the Android developer APK's real restored close inspection.
	if OS.get_name()!="Android":return
	var active:=get_tree().current_scene
	if active==null or not str(active.scene_file_path).ends_with("world_menu_controller.tscn") or active.world==null:
		_frame_observation.reset();return
	var world:Node=active.world
	if not str(world.scene_file_path).ends_with("native_canonical_preview.tscn"):
		_frame_observation.reset();return
	var state:Dictionary=world.session.last_state
	if state.is_empty() or not world.inspect_close or world.pending_step or world.time_controller.is_advancing() or world.visual_nodes.is_empty() or not world.terrain_stream.pending.is_empty():
		_frame_observation.reset();return
	var key:="%s:%s"%[state.hash,world.selected_id]
	var result:=_frame_observation.sample(key,Time.get_ticks_usec())
	if result.is_empty():return
	result.hash=state.hash;result.day=state.day;result.renderer=RenderingServer.get_current_rendering_method()
	result.draw_calls=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	result.rendered_primitives=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	result.static_memory_bytes=Performance.get_monitor(Performance.MEMORY_STATIC)
	print("ORIGINFALL_NATIVE_FRAME_SAMPLE ",JSON.stringify(result))

func _process(_delta:float)->void:
	_observe_frames()
	var now:=Time.get_ticks_msec()
	if now-_last_at<180:return
	_last_at=now
	var active:=get_tree().current_scene
	if active==null or not str(active.scene_file_path).ends_with("world_menu_controller.tscn"):return
	var world:Node=active.world
	var canonical:=ClassDB.class_exists("OriginAICanonicalWorld")
	var workforce:=ClassDB.class_exists("OriginAIWorkforce")
	if world==null:
		_last_relief_key.clear();_last_expansion_sig="";_last_weather_sig=""
		var menu:Control=active.menu
		var play:=menu.find_child("PlayButton",true,false)
		if play is Button and play.is_visible_in_tree() and play.size.x>1:
			_emit("ORIGINFALL_NATIVE_HOME ",{"play":_center(play),"screen_geometry":ScreenGeometry.diagnostic(menu),"canonical_extension":canonical,"workforce_extension":workforce,"os":OS.get_name()})
			return
		var native_button:=menu.find_child("NativeSettlementButton",true,false)
		if native_button is Button and native_button.is_visible_in_tree() and native_button.size.x>1:
			var scroll:ScrollContainer=menu.scroll
			var view:=scroll.get_global_rect()
			var center:Vector2=native_button.get_global_rect().get_center()
			var upper:=ScreenGeometry.point(scroll,Vector2(scroll.size.x*0.5,scroll.size.y*0.24))
			var lower:=ScreenGeometry.point(scroll,Vector2(scroll.size.x*0.5,scroll.size.y*0.80))
			var payload:Dictionary={"native_button":_center(native_button),"screen_geometry":ScreenGeometry.diagnostic(menu),"enabled":not native_button.disabled,"in_scroll_view":view.has_point(center),"swipe_start":[roundi(lower.x),roundi(lower.y)],"swipe_end":[roundi(upper.x),roundi(upper.y)]}
			var seeded:=menu.find_child("SeededNativeSettlementButton",true,false)
			if seeded is Button and seeded.is_visible_in_tree() and seeded.size.x>1:
				payload["seeded_button"]=_center(seeded);payload["seeded_enabled"]=not seeded.disabled
				payload["seeded_in_scroll_view"]=view.has_point(seeded.get_global_rect().get_center())
			_emit("ORIGINFALL_NATIVE_PLAY ",payload)
		return
	var scene_name:=str(world.scene_file_path).get_file().get_basename()
	if not scene_name in ["native_canonical_preview","native_mapped_preview","native_generated_geographic_preview"]:return
	var buttons:Dictionary={}
	for caption in ["New founders","Verify & start mapped","Generate & start","+1 day","Save","Load","Inspect","Menu"]:
		var button:=_button(world,caption)
		if button!=null and button.is_visible_in_tree() and button.size.x>1 and not button.disabled:buttons[caption]=_center(button)
	var state:Dictionary=world.session.last_state
	var names:Array[String]=[]
	var ids:Array[String]=[]
	for id in world.rows:
		ids.append(str(id));names.append(str(world.rows[id].display_name))
	names.sort();ids.sort()
	var report:Dictionary={"schema":1,"canonical_extension":canonical,"workforce_extension":workforce,"scene":scene_name,"buttons":buttons,"population":int(state.get("humans",-1)),"day":int(state.get("day",-1)),"pending_days":int(state.get("pending_days",-1)),"hash":str(state.get("hash","")),"ids":ids,"names":names,"inspect_close":world.inspect_close,"terrain_chunks":world.terrain_nodes.size(),"terrain_expected":world.terrain_stream.wanted.size(),"terrain_pending":world.terrain_stream.pending.size(),"terrain_matches_plan":world.terrain_nodes.size()==world.terrain_stream.wanted.size() and world.terrain_stream.wanted.all(func(c):return world.terrain_nodes.has(c)),"visual_nodes":world.visual_nodes.size(),"status":str(world.last_status),"checkpoint_receipt":world.last_checkpoint_receipt.duplicate(true),"renderer":RenderingServer.get_current_rendering_method(),"os":OS.get_name()}
	if scene_name!="native_canonical_preview":
		# Godot Android logging truncates long individual records near 1KiB.
		# The mapped test already verifies current source/receipt/hash, not the
		# separate human-readable HUD status or inspect caption.
		report.erase("status");report.erase("inspect_close")
		var geo=world.geographic_binding
		var linked:bool=geo.is_bound() and world.session.is_local_terrain()
		var meta:Dictionary=geo.metadata if linked else {}
		report["geographic"]={"bound":linked,"source_digest":str(meta.get("source_digest","")),"planet_seed":str(meta.get("planet_seed","")),"mapped_chunks":geo.allowed.size() if linked else 0,"validating":world._geo_worker!=null}
		if world._seed.editable and world._seed.is_visible_in_tree():
			report["seed_input"]=_center(world._seed);report["seed_text"]=world._seed.text
	_emit("ORIGINFALL_NATIVE_STATE ",report)
	_observe_weather(world,state)
	if scene_name!="native_canonical_preview":
		_observe_mapped_relief(world,state,report)
		_observe_expansion_controls(world,report)

func _observe_weather(world:Node,state:Dictionary)->void:
	if state.is_empty() or int(state.get("pending_days",1))!=0:return
	var r:Dictionary=world.native_weather.receipt
	if r.is_empty() or r.get("day")!=state.get("day") or r.get("world_key")!=world.session.world_key:return
	if world.native_weather.query_key.size()!=4 or world.native_weather.query_key[3]!=world.session.local_terrain_hash:return
	var p=world.native_weather.effects.particles
	var count:int=0
	if is_instance_valid(p) and p.visible and p.multimesh!=null:
		count=p.multimesh.visible_instance_count if p.multimesh.visible_instance_count>=0 else p.multimesh.instance_count
	var data:Dictionary={"schema":r.schema,"day":int(r.day),"hash":str(state.hash),"source":world.session.local_terrain_hash,"x":int(r.x),"y":int(r.y),"temperature_deci_c":int(r.temperature_deci_c),"rainfall_mm":int(r.rainfall_mm),"wind_kmh":int(r.wind_kmh),"drought":r.drought,"storm":r.storm,"heat_exposure":int(r.heat_exposure),"cold_exposure":int(r.cold_exposure),"particles":count,"queries":world.session.weather_queries}
	var sig:=JSON.stringify(data)
	if sig==_last_weather_sig:return
	_last_weather_sig=sig
	data["state_sequence"]=_sequence
	print("ORIGINFALL_NATIVE_WEATHER ",JSON.stringify(data))

func _observe_expansion_controls(world:Node,report:Dictionary)->void:
	if not world._wide_available:return
	var drawer=world.management_panel
	var data:Dictionary={"schema":world.session.local_terrain_schema,"day":report.day,"source":report.geographic.source_digest,"parent":str(world.geographic_binding.metadata.get("parent_sha256","")),"validating":report.geographic.validating,"buttons":{}}
	for b in [drawer.open_button,drawer.tabs[2],world._load_wide_button,world._expand_button]:
		if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled or b.size.x<1:continue
		if b==world._expand_button and not drawer.scroll.get_global_rect().has_point(b.get_global_rect().get_center()):continue
		data.buttons[b.text]=_center(b)
	if drawer.panel.visible and drawer.active_page==2:
		var scroll:ScrollContainer=drawer.scroll
		var a:=ScreenGeometry.point(scroll,Vector2(scroll.size.x*.5,scroll.size.y*.82))
		var z:=ScreenGeometry.point(scroll,Vector2(scroll.size.x*.5,scroll.size.y*.24))
		data["swipe_start"]=[roundi(a.x),roundi(a.y)];data["swipe_end"]=[roundi(z.x),roundi(z.y)]
	var sig:=JSON.stringify(data)
	if sig==_last_expansion_sig:return
	_last_expansion_sig=sig
	print("ORIGINFALL_NATIVE_EXPANSION ",sig)

func _observe_mapped_relief(world:Node,state:Dictionary,report:Dictionary)->void:
	# Separate short marker avoids Android's 1KiB record limit. Inspect
	# actual installed mesh indices once per completed stable terrain receipt.
	if state.is_empty() or state.get("pending_days",1)>0 or not report.geographic.bound or report.geographic.validating or not report.terrain_matches_plan or report.terrain_pending!=0 or report.terrain_chunks<1 or report.visual_nodes<1:return
	var relief:RefCounted=world._presentation_relief()
	if relief==null or not relief.is_bound():return
	var key:Array=[world.session.world_key,state.hash,report.terrain_chunks,world.terrain_stream.wanted]
	if key==_last_relief_key:return
	_last_relief_key=key.duplicate(true)
	var actual:Dictionary=relief.snapshot()
	var triangles:=0
	var chunks:=0
	for node in world.terrain_nodes.values():
		if not node is MeshInstance3D or not node.mesh is ArrayMesh:continue
		var mesh:ArrayMesh=node.mesh
		if mesh.get_surface_count()!=1:continue
		var indices:PackedInt32Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		triangles+=int(indices.size()/3);chunks+=1
	print("ORIGINFALL_NATIVE_RELIEF ",JSON.stringify({"day":state.day,"hash":state.hash,"state_sequence":_sequence,"source_digest":actual.get("source_digest",""),"grid_sha256":actual.get("grid_sha256",""),"sample_count":actual.get("sample_count",0),"min_m":actual.get("min_m",0.0),"max_m":actual.get("max_m",0.0),"rendered_chunks":chunks,"triangles":triangles}))

