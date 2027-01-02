extends Node
const ScreenGeometry=preload("res://game/scripts/physical_screen_geometry.gd")
const FollowPick=preload("res://game/scripts/asset_pick.gd")
## Observational developer-preview startup probe. No state/stock/time changes.
## Included only in isolated developer APK stage. Runs once, then yields no work.
## Linux verification may opt in to --preview-probe-exit; normal app remains open.
const TIMEOUT_MS:=180000
const MAX_REPORT_SAMPLES:=256
# Godot's Android print transport can truncate around 1024 bytes before
# logcat's own (larger) record limit. Keep complete JSON messages below it.
const STARTUP_LOG_MAX_BYTES:=950
const FOLLOW_MARKER:="ORIGINFALL_FOLLOW_STATE "
const MAX_FOLLOW_UI_NODES:=1024
const MAX_FOLLOW_WORLD_CANDIDATES:=12000
const MAX_FOLLOW_TRIES:=3
const CATALOG_MARKER:="ORIGINFALL_CATALOG "
const CATALOG_IDS_MARKER:="ORIGINFALL_CATALOG_IDS "
const CATALOG_IDS_PER_PART:=32
const CATALOG_MAX_IDS:=100000
const STARTUP_MARKER:="ORIGINFALL_PREVIEW_PROBE_RESULT "
const DIAGNOSTIC_MARKER:="ORIGINFALL_PREVIEW_PROBE_DIAGNOSTICS "
const STARTUP_DIAGNOSTICS:=["world_elapsed_ms","settled_ms","max_chunk_apply_ms","max_decoration_apply_ms","process_frame_samples","p95_process_frame_ms","static_memory_bytes","static_memory_peak_bytes","engine"]
const WINDOW_REQUIRED:=["render_window_km","coarse_loaded","coarse_requested","coarse_pending","coarse_bounds_m"]
var _startup_result_line:=""
var _startup_diagnostic_line:=""
var _started:int
var _ready_at:int=-1
var _reported:=false
var _exit_after:=false
var _frame_ms:Array[float]=[]
var _last_sample:int=0
var _last_frame:int=0
var _menu_sig:=""
var _world_started:int=-1
var _world_requested:int=-1
var _qa_phase:=0
var _world_seed_text:=""
var _has_menu:=false
var _render_frames:=0
var _pending_menu_sig:=""
var _pending_menu_at:=0
var _map_probe_enabled:=false
var _map_seen_expanded:=false
var _map_probe_done:=false
var _map_last_sig:=""
var _map_last_at:=0
var _map_sequence:=0
var _map_deadline:=0
var _camp_reported:=false
var _planning_sig:=""
var _planning_seen_open:=false
var _planning_sequence:=0
var _direct_preview_orientation:=-1
var _direct_preview_site:Array=[]
var _direct_rotated_site:Array=[]
var _catalog_state:=""
var _catalog_navigation_sig:=""
var _pending_catalog:=""
var _catalog_frame:=0
var _catalog_sequence:=0
var _camp_button:Array=[]
var _follow_probe_enabled:=false
var _follow_state:=""
var _follow_sequence:=0
var _follow_expected:=""
var _follow_last:Dictionary={}
var _follow_last_try:=-1000
var _follow_tries:=0

func _ready()->void:
	_started=Time.get_ticks_msec()
	if OS.get_name()=="Android":RenderingServer.frame_post_draw.connect(func():_render_frames+=1)
	_exit_after="--preview-probe-exit" in OS.get_cmdline_user_args()
	_follow_probe_enabled=OS.get_name()=="Android" or "--preview-follow-probe" in OS.get_cmdline_user_args()
	_map_probe_enabled=_follow_probe_enabled or "--preview-map-probe" in OS.get_cmdline_user_args()
	print("ORIGINFALL_PREVIEW_PROBE_START ",JSON.stringify({"schema":1,"renderer_requested":"gl_compatibility","os":OS.get_name(),"debug":OS.is_debug_build(),"engine":str(Engine.get_version_info().get("string",""))}))

func _safe_count(value)->int:
	if value is Array or value is Dictionary:return value.size()
	return -1

func _p(value:Object,key:String,default_value=null):
	if value==null:return default_value
	for item in value.get_property_list():
		if str(item.get("name",""))==key:return value.get(key)
	return default_value

func _center(control:Control)->Array[int]:
	return ScreenGeometry.center(control)

func _menu_ready(sig:String,now:int)->bool:
	if OS.get_name()!="Android":return true
	# Activity launch and UI node creation precede the first visible rendered
	# menu. Require real render frames and a stable menu layout before ADB tap.
	if now-_started<2500 or _render_frames<3:return false
	if sig!=_pending_menu_sig:
		_pending_menu_sig=sig;_pending_menu_at=now;return false
	return now-_pending_menu_at>=240

func _menu_page(menu:Control,now:int)->void:
	if now-_last_sample<180:return
	_last_sample=now
	var play=menu.find_child("PlayButton",true,false)
	var settings=menu.find_child("SettingsButton",true,false)
	var exit_button=menu.find_child("ExitButton",true,false)
	if play is Button and settings is Button and exit_button is Button and play.visible and play.size.x>1 and settings.size.x>1 and exit_button.size.x>1:
		var payload={"schema":1,"play":_center(play),"settings":_center(settings),"exit":_center(exit_button),"window_px":[get_window().size.x,get_window().size.y],"screen_geometry":ScreenGeometry.diagnostic(menu)}
		var sig="home:"+JSON.stringify(payload)
		if sig!=_menu_sig and _menu_ready(sig,now):
			_menu_sig=sig;print("ORIGINFALL_MENU_HOME ",JSON.stringify(payload))
		if _exit_after and _qa_phase==0:
			_qa_phase=1;play.pressed.emit()
		return
	var seed=menu.find_child("WorldSeed",true,false)
	var start=menu.find_child("StartNewButton",true,false)
	if seed is LineEdit and start is Button and seed.visible and seed.size.x>1 and start.size.x>1:
		if not start.button_down.is_connected(_mark_world_request):
			start.button_down.connect(_mark_world_request)
		var payload={"schema":1,"seed":_center(seed),"start":_center(start),"reference_seed_entered":seed.text=="20261227","start_enabled":not start.disabled,"window_px":[get_window().size.x,get_window().size.y],"screen_geometry":ScreenGeometry.diagnostic(menu)}
		var sig="play:"+JSON.stringify(payload)
		if sig!=_menu_sig and _menu_ready(sig,now):
			_menu_sig=sig;print("ORIGINFALL_MENU_PLAY ",JSON.stringify(payload))
		if _exit_after and _qa_phase==1:
			_qa_phase=2;seed.text="20261227";seed.text_changed.emit(seed.text);_mark_world_request();start.pressed.emit()

func _mark_world_request()->void:
	_world_requested=Time.get_ticks_msec()

func _find_button(n:Node,caption:String)->Button:
	if n is Button and n.text==caption and n.is_visible_in_tree():return n
	for child in n.get_children():
		var found:=_find_button(child,caption)
		if found!=null:return found
	return null

# A completed camp can be represented by exact animated individuals and
# exact batched rest-pose residents. Temporary silhouettes are not proof
# of finished artwork. This observation never issues a gameplay command.
static func camp_presence(view,residents:Array)->Dictionary:
	if not is_instance_valid(view) or residents.size()!=30 or not view.has_method("v1_metrics") or not view.has_method("inspection_candidates") or not view._arriving.is_empty():return {}
	var metrics:Dictionary=view.v1_metrics()
	var individuals:int=int(metrics.individual_actors);var crowd:int=int(metrics.crowd_instances)
	if individuals not in [view.V1_PERFORMANCE_ANIMATED_LIMIT,residents.size()] or int(metrics.individual_close)>4 or individuals+crowd!=residents.size() or int(metrics.visible_total)!=residents.size() or int(metrics.fallback_instances)!=0 or individuals!=int(metrics.desired_individuals) or crowd!=int(metrics.desired_crowd):return {}
	var expected:Dictionary={}
	for resident in residents:
		var id:String=str(resident.entity_id)
		if id.is_empty() or expected.has(id):return {}
		expected[id]=resident
	var picks:Array=view.inspection_candidates();var observed:Dictionary={}
	if picks.size()!=residents.size():return {}
	for pick in picks:
		var id:String=str(pick.get("id",""));var evidence:Dictionary=pick.get("observed",{})
		if not expected.has(id) or observed.has(id) or pick.get("kind")!="citizen" or evidence.get("Resident ID")!=id or evidence.get("Name")!=expected[id].display_name or evidence.get("Sex")!=expected[id].sex or evidence.get("Render tier")=="Temporary silhouette":return {}
		observed[id]=true
	var ids:Array=observed.keys();ids.sort()
	return {"actors":individuals,"visible_residents":ids.size(),"resident_ids_sha256":JSON.stringify(ids).sha256_text(),"citizen_lod":metrics}

# The emulator taps the real confirmation button and waits for every
# exact imported resident, even with the lower animation budget.
func _observe_camp(scene:Node)->void:
	if _camp_reported:return
	var picker=scene.camp_picker
	var session=scene.workshop
	if session==null or not session.ready:return
	if is_instance_valid(picker):
		if not picker.is_visible_in_tree() or picker.confirm.disabled:return
		var at:=_center(picker.confirm)
		if at==_camp_button:return
		_camp_button=at
		print("ORIGINFALL_CAMP_READY ",JSON.stringify({"button":at,"empty":session.camp==null and session.production.inventory_snapshot().is_empty(),"paused":scene.living.game_speed==0}))
		return
	var view=scene.settler_view
	if session.camp==null:return
	var report:=camp_presence(view,session.camp.residents)
	if report.is_empty():return
	var men:=0
	var women:=0
	for person in session.camp.residents:
		if person.sex=="male":men+=1
		if person.sex=="female":women+=1
	report.merge(view.founding_flag_report())
	report.merge({"men":men,"women":women,"branches":session.production.available("oak_branch"),"build":scene.workshop_button.is_visible_in_tree(),"build_button":_center(scene.workshop_button)})
	var line:="ORIGINFALL_CAMP_SETTLED "+JSON.stringify(report)
	if line.to_utf8_buffer().size()>STARTUP_LOG_MAX_BYTES:
		push_error("Camp presence receipt exceeds bounded Android log")
		return
	_camp_reported=true
	print(line)

# The catalog grew past Android's ~1024-byte per-print transport. Send
# the full ordered ID set in bounded parts and the summary as a final
# commit marker. A receiver must not accept a partially published receipt.
func catalog_receipt_lines(report:Dictionary,ids:Array,sequence:int)->Array[String]:
	var lines:Array[String]=[]
	if sequence<=0 or ids.size()>CATALOG_MAX_IDS:return lines
	if report.get("state","")=="closed":
		if not ids.is_empty() or report.has("cards"):return lines
	elif report.get("cards",-1)!=ids.size():return lines
	for key in ["schema","sequence","ids_count","ids_parts","ids_sha256","matched_ids"]:
		if report.has(key):return lines
	var unique:Dictionary={}
	for id in ids:
		if not id is String or id.is_empty() or unique.has(id):return []
		unique[id]=true
	var parts:=ceili(float(ids.size())/CATALOG_IDS_PER_PART)
	for i in parts:
		lines.append(CATALOG_IDS_MARKER+JSON.stringify({"schema":1,"sequence":sequence,"index":i,"parts":parts,"ids":ids.slice(i*CATALOG_IDS_PER_PART,(i+1)*CATALOG_IDS_PER_PART)}))
	var payload:Dictionary=report.duplicate()
	payload.merge({"schema":1,"sequence":sequence,"ids_count":ids.size(),"ids_parts":parts,"ids_sha256":JSON.stringify(ids).sha256_text()})
	lines.append(CATALOG_MARKER+JSON.stringify(payload))
	for line in lines:
		if line.to_utf8_buffer().size()>STARTUP_LOG_MAX_BYTES:return []
	return lines

func _emit_catalog_receipt(report:Dictionary,ids:Array)->void:
	_catalog_sequence+=1
	var lines:=catalog_receipt_lines(report,ids,_catalog_sequence)
	if lines.is_empty():
		push_error("Invalid bounded catalog receipt")
		print("ORIGINFALL_CATALOG_ERROR ",JSON.stringify({"sequence":_catalog_sequence}))
		return
	for line in lines:print(line)

# Observational input ticket. The city strip hides its legacy category
# tabs; is_visible_in_tree alone also fails to detect ScrollContainer
# clipping. Only name a real actionable visible control and its current
# physical center. Outside the dock, the old visible tab is supported.
static func catalog_navigation(catalog,hud,target:String="roads")->Dictionary:
	if not is_instance_valid(catalog) or target not in ["roads","build"] or (target=="roads" and not catalog.is_visible_in_tree()):return {}
	var active:Button
	var action:=target
	var mode:="tabs"
	var scroll:=0
	if is_instance_valid(hud) and is_instance_valid(hud._city_dock_scroll) and hud._city_dock_scroll.is_visible_in_tree():
		var dock:ScrollContainer=hud._city_dock_scroll
		var button:=dock.find_child("BuildCategoryRoads",true,false) as Button if target=="roads" else catalog.build_toggle as Button
		if not is_instance_valid(button) or not dock.is_ancestor_of(button) or not button.is_visible_in_tree() or button.disabled:return {}
		mode="dock";scroll=dock.scroll_horizontal
		var clip:=dock.get_global_rect()
		var center:=button.get_global_rect().get_center()
		if clip.has_point(center):active=button
		elif center.x>=clip.end.x:action="next";active=hud._dock_next
		elif center.x<clip.position.x:action="previous";active=hud._dock_prev
	else:
		active=catalog.tabs[catalog.GROUPS.find("Roads")] if target=="roads" else catalog.build_toggle
	if not is_instance_valid(active) or not active.is_visible_in_tree() or active.disabled or active.size.x<=1 or active.size.y<=1:return {}
	var window:=active.get_window()
	var origin:=window.position if OS.get_name()=="Android" else Vector2i.ZERO
	var point:=ScreenGeometry.center(active)
	if not Rect2(Vector2(origin),Vector2(window.size)).has_point(Vector2(point[0],point[1])):return {}
	return {"mode":mode,"action":action,"point":point,"scroll":scroll,"window":[window.size.x,window.size.y],"origin":[origin.x,origin.y]}

func _observe_catalog(scene:Node)->void:
	if not _camp_reported:return
	var catalog=scene.build_catalog
	if not catalog.is_visible_in_tree():
		if not _catalog_state.is_empty() and _catalog_state!="closed":
			_catalog_state="closed";_catalog_navigation_sig="";_pending_catalog=""
			_emit_catalog_receipt({"state":"closed"},[])
		return
	var strip:ScrollContainer=catalog.scroll
	if strip.size.x<100 or catalog.close_button.size.x<10 or catalog.grid.get_child_count()==0:return
	var state:String=catalog.group
	if state=="All" and strip.scroll_horizontal>30:state="scrolled"
	var navigation:=catalog_navigation(catalog,_p(scene,"hud_layout"))
	if navigation.is_empty():return # Wait for the actual actionable layout, not a clipped/stale position.
	# The catalog entries do not change when the separate HUD dock pages.
	# Republish the same state only when its real navigation ticket changes.
	var navigation_sig:=JSON.stringify(navigation)
	var pending:=state+":"+navigation_sig
	if _catalog_state==state and _catalog_navigation_sig==navigation_sig:return
	# Android continues to require two actual rendered frames. A host
	# headless fixture can exercise the same observational protocol after
	# two actual process frames, without pretending it rendered on Android.
	var observed_frame:=_render_frames if OS.get_name()=="Android" else Engine.get_process_frames()
	if pending!=_pending_catalog:
		_pending_catalog=pending
		_catalog_frame=observed_frame
		return
	if observed_frame<_catalog_frame+2:return
	var road_ready:=false
	var road_locked:=false
	var v1:bool=catalog._v1_mode
	var art=preload("res://game/ui/colony_art.gd")
	for tile in catalog._active_tiles.values():
		if tile.data.id=="BLD-000038" and tile.picture is AtlasTexture:
			var expected:=art.v1_picture("BLD-000038") as AtlasTexture if v1 else art.exterior(0) as AtlasTexture
			road_ready=expected!=null and tile.picture.atlas!=null and tile.picture.atlas.resource_path==expected.atlas.resource_path and tile.picture.region==expected.region
			road_locked=bool(tile.restricted)
	var houses:=0
	for row in catalog.entries:
		if row.role=="shelter":houses+=1
	var owner=scene.workshop.construction
	var eligible:Array=[];var expected_homes:=0
	for definition in owner.definitions():
		if preload("res://game/scripts/city_playability.gd").building(definition,scene.workshop.catalog,owner).status!="playable":continue
		if not scene.workshop.research.locked_building(str(definition.id)).is_empty():continue
		var age:String=preload("res://game/scripts/settler_camp.gd").required(definition,owner.ERA_ORDER,true)
		if owner.ERA_ORDER.find(scene.workshop.current_era())<owner.ERA_ORDER.find(age):continue
		if not definition.techs.all(func(tech):return tech in scene.workshop.current_techs()):continue
		eligible.append(definition.id)
		if definition.role=="shelter":expected_homes+=1
	var forbidden_visible:int=catalog.entries.filter(func(d):return d.id not in eligible).size()
	var hidden_road:bool=catalog.entries.all(func(d):return d.id!="BLD-000038")
	var footpath:bool=catalog.entries.any(func(d):return d.id=="BLD-920001")
	var start:=ScreenGeometry.point(strip,strip.size*Vector2(.83,.4))
	var end:=ScreenGeometry.point(strip,strip.size*Vector2(.2,.4))
	_catalog_state=state;_catalog_navigation_sig=navigation_sig
	_emit_catalog_receipt({
		"state":state,"cards":catalog.matches.size(),"live":catalog.entries.size(),
		"tiles":catalog.grid.get_child_count(),"road_ready":road_ready,"road_locked":road_locked,
		"v1":v1,"houses":houses,"gallery_cards":catalog.exteriors.size(),"expected_unlocked":eligible.size(),"expected_houses":expected_homes,"catalog_total":owner.definitions().size(),"forbidden_visible":forbidden_visible,"hidden_road":hidden_road,"footpath":footpath,"road_art_available":art.v1_picture("BLD-000038") is AtlasTexture,"road_research_locked":not scene.workshop.research.locked_building("BLD-000038").is_empty(),
		"swipe":[roundi(start.x),roundi(start.y),roundi(end.x),roundi(end.y)],
		"navigation":navigation,"close":_center(catalog.close_button)},catalog.matches.map(func(d):return str(d.id)))

# Keep the historical QA marker, but observe the new actual direct-build
# sequence. No Plan button, hidden test control, placement or stock injection.
func _observe_planning(scene:Node)->void:
	if not _camp_reported:return
	var hud=_p(scene,"hud_layout")
	var pause=_p(hud,"_pause_button")
	var catalog=scene.build_catalog
	var desk=scene.construction_panel
	if not pause is Button or not is_instance_valid(catalog) or not is_instance_valid(desk):return
	var planning=_p(scene,"planning_panel")
	var removed:bool=not is_instance_valid(_p(hud,"_planning_button")) and (not is_instance_valid(planning) or not planning.is_visible_in_tree())
	var state:Dictionary={"state":"closed" if _planning_seen_open else "ready","paused":scene.living.game_speed==0.0,"settled":scene._economy_settled(),"catalog_closed":_catalog_state=="closed","planning_removed":removed}
	if state.paused and state.settled:
		state["site_count"]=scene.workshop.construction.instance_count(true)
		state["stock_sha256"]=JSON.stringify(scene.workshop.production.inventory_snapshot(),"",true).sha256_text()
	if catalog.is_visible_in_tree():
		# Only advertise a real visible operational fixed-card hit, away from
		# strip clipping. The browser's ordinary tap handler performs selection.
		var indices:Array=catalog._active_tiles.keys();indices.sort()
		var card
		for i in indices:
			var tile=catalog._active_tiles[i]
			var id:String=str(tile.data.id)
			if tile.data.has("cell") or tile.data.get("playability")!="playable" or tile.data.get("survey_only",false) or catalog.locked.has(id) or preload("res://game/scripts/livestock_plot_catalog.gd").is_plot(id) or preload("res://game/scripts/pedestrian_path_catalog.gd").is_route(id):continue
			if not catalog.scroll.get_global_rect().has_point(tile.get_global_rect().get_center()):continue
			card=tile;break
		if not is_instance_valid(card):return
		state["state"]="browsing"
		state["card"]=_center(card);state["definition"]=str(card.data.id)
	elif desk.is_visible_in_tree() and desk._review_mode:
		var review=desk._review_card
		var marker=scene.site_footprint.marker
		var quote:Dictionary=scene.site_footprint.current
		if not is_instance_valid(marker) or not marker.is_visible_in_tree() or quote.get("definition_id","")!=desk._current_def or review.current.get("definition_id","")!=desk._current_def:return
		var rotate:Button=review.rotate_button
		var close:Button=desk._review_close
		if rotate.disabled or not rotate.is_visible_in_tree() or not close.is_visible_in_tree():return
		var orientation:int=quote.orientation_deg
		var site:Array=[float(quote.lat),float(quote.lon)]
		if not _planning_seen_open:
			_planning_seen_open=true;_direct_preview_orientation=orientation;_direct_preview_site=site.duplicate()
		# Tile-center parity can change when a rectangular footprint rotates.
		# Establish a separate rotated baseline; only a subsequent terrain
		# tap that actually changes that center is relocation evidence.
		if orientation!=_direct_preview_orientation and _direct_rotated_site.is_empty():_direct_rotated_site=site.duplicate()
		state["state"]="opened" if _direct_rotated_site.is_empty() else ("moved" if site!=_direct_rotated_site else "rotated")
		state["definition"]=desk._current_def;state["orientation"]=orientation;state["site"]=site
		state["rotate"]=_center(rotate);state["close"]=_center(close)
		state["build_label"]=review.plan_button.text
		state["close_px_height"]=roundi(close.size.y*ScreenGeometry.window_from_local(close).y.length())
		state["rotate_px_height"]=roundi(rotate.size.y*ScreenGeometry.window_from_local(rotate).y.length())
		state["preview_visible"]=true
		var first:=ScreenGeometry.point(desk,Vector2.ZERO);var last:=ScreenGeometry.point(desk,desk.size)
		state["bounds"]=[roundi(first.x),roundi(first.y),roundi(last.x),roundi(last.y)]
		var window:Window=desk.get_window()
		state["window"]=[window.size.x,window.size.y];state["window_origin"]=[window.position.x,window.position.y] if OS.get_name()=="Android" else [0,0]
		state["move"]=_preview_move_point(scene)
	else:
		if desk.is_visible_in_tree():return
		# The prior Roads smoke can legitimately leave the bottom dock
		# paged away from Build; publish only a real current input ticket.
		var navigation:=catalog_navigation(catalog,hud,"build")
		if navigation.is_empty():return
		state["build_navigation"]=navigation
		if navigation.action=="build":state["button"]=navigation.point
		state["pause"]=_center(pause)
		state["preview_hidden"]=not scene.site_footprint.marker.is_visible_in_tree()
	var sig:=JSON.stringify(state)
	if sig==_planning_sig:return
	_planning_sig=sig;_planning_sequence+=1;state["sequence"]=_planning_sequence
	print("ORIGINFALL_PLANNING_STATE ",JSON.stringify(state))

func _preview_move_point(scene:Node)->Array[int]:
	# Read the actual unobstructed world viewport. A slight offset from the
	# current camera center lets the player's ordinary tap reposition the quote
	# without jumping far away from the settlement/citizens.
	var camera:Camera3D=scene.camera
	var view:Viewport=camera.get_viewport()
	var visible:=view.get_visible_rect()
	var transform:Transform2D=view.get_final_transform()
	var blockers:=_follow_blockers(scene.ui_root)
	if not blockers.ok:return []
	for fraction in [Vector2(.42,.45),Vector2(.42,.55),Vector2(.38,.5),Vector2(.47,.4),Vector2(.47,.6)]:
		var p:Vector2=visible.position+visible.size*Vector2(fraction)
		if blockers.rects.any(func(r):return r.grow(2.0).has_point(p)):continue
		if camera.project_ray_normal(p).y>=-.05:continue
		var screen:Vector2=transform*p
		if OS.get_name()=="Android":screen+=Vector2(camera.get_window().position)
		return [roundi(screen.x),roundi(screen.y)]
	return []

# A one-shot read-only world pick: the same visible mesh bounds/ray test as
# the player's world inspection. Never dispatch input, inspect profiles,
# change the camera, or invoke a world/session command from the probe.
func _follow_blockers(root:Control)->Dictionary:
	var stack:Array[Node]=[root]
	var rects:Array[Rect2]=[]
	var visited:=0
	while not stack.is_empty():
		var node:Node=stack.pop_back()
		visited+=1
		if visited>MAX_FOLLOW_UI_NODES:return {"ok":false,"rects":[]}
		if node is CanvasItem and not node.is_visible_in_tree():continue
		if node is Control and node.mouse_filter!=Control.MOUSE_FILTER_IGNORE and node.size.x>0 and node.size.y>0:
			var trans:Transform2D=node.get_global_transform_with_canvas()
			var rect:=Rect2(trans*Vector2.ZERO,Vector2.ZERO)
			for corner in [Vector2(node.size.x,0),Vector2(0,node.size.y),node.size]:rect=rect.expand(trans*corner)
			rects.append(rect)
		for child in node.get_children():stack.append(child)
	return {"ok":true,"rects":rects}

func _follow_window(scene:Node)->Dictionary:
	var window:Window=scene.camera.get_window()
	return {"window":[window.size.x,window.size.y],"window_origin":[window.position.x,window.position.y] if OS.get_name()=="Android" else [0,0]}

func _find_follow_point(scene:Node)->Dictionary:
	var camera:Camera3D=scene.camera
	var viewport:Viewport=camera.get_viewport()
	var transform:Transform2D=viewport.get_final_transform()
	if absf(transform.determinant())<.000001:return {"reason":"invalid_viewport_transform"}
	var inv:=transform.affine_inverse()
	var visible:=viewport.get_visible_rect()
	var geometry:=_follow_window(scene)
	var origin:=Vector2(geometry.window_origin[0],geometry.window_origin[1])
	var window_rect:=Rect2(origin,Vector2(geometry.window[0],geometry.window[1]))
	var blockers:=_follow_blockers(scene.ui_root)
	if not blockers.ok:return {"reason":"ui_blocker_budget"}
	var picks:Array=scene.settler_view.inspection_candidates()
	if picks.size()!=30:return {"reason":"citizen_meshes_not_ready","resident_count":picks.size()}
	var full:Array=scene._inspect_candidates()
	if full.is_empty() or full.size()>MAX_FOLLOW_WORLD_CANDIDATES:return {"reason":"world_candidate_budget","candidate_count":full.size()}
	# Stable iteration; no random or guessed screen coordinates.
	picks.sort_custom(func(a,b):return str(a.id)<str(b.id))
	var tested:=0
	for hit in picks:
		if hit.get("kind")!="citizen":continue
		var center:Vector3=hit.transform*hit.bounds.get_center()
		if not center.is_finite() or camera.is_position_behind(center):continue
		var projected:=camera.unproject_position(center)
		if not projected.is_finite():continue
		var pixel:Vector2=(transform*projected+origin).round()
		if not window_rect.grow(-2).has_point(pixel):continue
		var points:Array[Vector2]=[]
		var safe:=true
		# A one-physical-pixel margin ensures rounded coordinates remain a
		# real unobstructed citizen hit despite integer adb touch coordinates.
		for offset in [Vector2.ZERO,Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
			var logical:Vector2=inv*(pixel+offset-origin)
			if not visible.has_point(logical) or blockers.rects.any(func(r):return r.has_point(logical)):
				safe=false;break
			points.append(logical)
		if not safe:continue
		tested+=1
		for point in points:
			var actual:Dictionary=FollowPick.nearest(camera.project_ray_origin(point),camera.project_ray_normal(point),full)
			if actual.get("kind")!="citizen" or str(actual.get("id",""))!=str(hit.id):
				safe=false;break
		if safe:
			return {"id":str(hit.id),"point":[roundi(pixel.x),roundi(pixel.y)],"resident_count":picks.size(),
				"candidate_count":full.size(),"tested_points":tested,"margin_px":1}
	return {"reason":"no_unobstructed_rendered_citizen","resident_count":picks.size(),"candidate_count":full.size(),"tested_points":tested}

func _follow_control_rect(control:Control)->Array[int]:
	var first:=ScreenGeometry.point(control,Vector2.ZERO)
	var last:=ScreenGeometry.point(control,control.size)
	return [roundi(first.x),roundi(first.y),roundi(last.x),roundi(last.y)]

func _emit_follow(state:String,data:Dictionary)->void:
	_follow_sequence+=1
	data["schema"]=1;data["sequence"]=_follow_sequence;data["state"]=state
	var line:=FOLLOW_MARKER+JSON.stringify(data)
	if line.to_utf8_buffer().size()>STARTUP_LOG_MAX_BYTES:
		data={"schema":1,"sequence":_follow_sequence,"state":"error","reason":"receipt_budget"}
		line=FOLLOW_MARKER+JSON.stringify(data)
	_follow_last=data.duplicate(true)
	_follow_state=str(data.state)
	print(line)

func _observe_follow(scene:Node,now:int)->void:
	if not _follow_probe_enabled or _follow_state in ["closed","error"]:return
	if not _camp_reported or not _planning_seen_open or scene.map_open or scene.planning_panel.visible or scene.build_catalog.visible or scene.construction_panel.visible:return
	if scene.living==null or scene.living.game_speed!=0.0 or not scene._economy_settled():return
	# Do not burden ordinary play: this developer probe only observes the
	# explicit fixed-seed smoke scenario after the real construction preview close.
	if str(scene.world.world_seed)!="20261227":return
	var profile=scene.profile_panel
	var button:Button=scene.follow_button
	var id:String=scene.followed_citizen_id
	if not is_instance_valid(profile) or not is_instance_valid(button):return
	var geometry:=_follow_window(scene)
	if _follow_state.is_empty():
		if not id.is_empty() or profile.is_visible_in_tree() or scene.zoom<=12.0:return
		if now-_follow_last_try<500:return
		_follow_last_try=now;_follow_tries+=1
		var candidate:=_find_follow_point(scene)
		if candidate.has("reason"):
			if _follow_tries>=MAX_FOLLOW_TRIES:_emit_follow("error",candidate)
			return
		_follow_expected=str(candidate.id)
		candidate.merge(geometry);candidate.merge({"paused":true,"settled":true,"planning_closed":true,
			"catalog_closed":_catalog_state=="closed","zoom_before":scene.zoom})
		_emit_follow("ready",candidate)
		return
	if _follow_state=="ready":
		if id.is_empty():return
		if id!=_follow_expected:
			_emit_follow("error",{"reason":"unexpected_citizen","expected_id":_follow_expected,"actual_id":id});return
		if not profile.is_visible_in_tree() or str(profile.current.get("instance_id",""))!=id or not button.is_visible_in_tree():return
		var sample:Dictionary=scene.settler_view.follow_sample(id)
		if sample.is_empty():return
		var readable:bool=profile.title_label.text==str(sample.name) and button.text.contains(str(sample.name)) and button.text.contains(str(sample.activity).get_slice(" · ",0))
		var target:Vector3=scene.target
		var position:Vector3=sample.position
		var camera:Camera3D=scene.camera
		var zoom:float=scene.zoom
		var target_error:=target.distance_to(position)
		var offset_error:=camera.position.distance_to(target+Vector3(0,zoom*.8,zoom*.78))
		var alignment:=(-camera.transform.basis.z.normalized()).dot((target-camera.position).normalized())
		if target_error>.1 or offset_error>.1 or alignment<.999:return
		var receipt:Dictionary={"id":id,"profile_id":str(profile.current.instance_id),"zoom":zoom,
			"target_error_m":target_error,"camera_offset_error_m":offset_error,"camera_alignment":alignment,
			"paused":true,"button_visible":true,"resident_label_visible":readable,"stop":_center(button),"stop_bounds":_follow_control_rect(button),
			"stop_px_height":roundi(button.size.y*ScreenGeometry.window_from_local(button).y.length()),
			"stop_px_width":roundi(button.size.x*ScreenGeometry.window_from_local(button).x.length())}
		receipt.merge(geometry)
		_emit_follow("following",receipt)
		return
	if _follow_state=="following":
		if not id.is_empty() or button.is_visible_in_tree():return
		if not profile.is_visible_in_tree() or str(profile.current.get("instance_id",""))!=_follow_expected:return
		var close:Button=profile.close_button
		if not is_instance_valid(close) or not close.is_visible_in_tree():return
		var receipt:Dictionary={"id":_follow_expected,"follow_id":id,"button_hidden":true,"profile_visible":true,
			"profile_close":_center(close),"paused":true}
		receipt.merge(geometry)
		_emit_follow("stopped",receipt)
		return
	if _follow_state=="stopped" and id.is_empty() and not button.is_visible_in_tree() and not profile.is_visible_in_tree():
		# A real follow can recenter the streamed horizon. The next map
		# smoke must wait for a fresh settled view, never reuse its earlier
		# valid receipt. Reset only the observer's deduplication signature.
		_emit_follow("closed",{"id":_follow_expected,"follow_id":id,"button_hidden":true,"profile_hidden":true,"paused":true,"map_sequence_floor":_map_sequence})
		_map_last_sig=""

func _observe_map()->void:
	if not _map_probe_enabled or _map_probe_done:return
	var now:=Time.get_ticks_msec()
	if now>_map_deadline:
		_map_probe_done=true;set_process(false);return
	if now-_map_last_at<180:return
	_map_last_at=now
	var controller:=get_tree().current_scene
	if controller==null or not str(controller.scene_file_path).ends_with("world_menu_controller.tscn"):return
	# A loading curtain can intercept taps even when terrain/owners are ready.
	# Publish physical control coordinates only after the actual UI unlock.
	if controller.has_method("is_loading_world") and controller.is_loading_world():return
	var scene=_p(controller,"world")
	if not scene is Node or not str(scene.scene_file_path).ends_with("planet_preview.tscn"):return
	var map=_p(scene,"map")
	if not map is TextureRect or map.texture==null:return
	var visible_map:bool=map.is_visible_in_tree()
	if not visible_map:
		_observe_camp(scene)
		_observe_catalog(scene)
		_observe_planning(scene)
		_observe_follow(scene,now)
	var world=_p(scene,"world")
	var data:Dictionary={"seed":str(_p(world,"world_seed","")),"map_visible":visible_map,"expanded":bool(map.expanded),"hidden_3d":map.get_viewport().disable_3d,"zoom":map.overview_zoom,"center":[map.center_uv.x,map.center_uv.y],"camera":[map.camera_uv.x,map.camera_uv.y],"accepted_points":map.accepted_points,"texture":[int(map.texture.get_width()),int(map.texture.get_height())],"chunks":_safe_count(_p(scene,"chunks",{})),"buttons":{}}
	var is_virtual:bool=world!=null and world.has_method("virtual_contract")
	if is_virtual:
		data["world_contract"]=world.virtual_contract()
		data["world_size_km"]=[int(world.side_length_m)/1000,int(world.side_length_m)/1000]
		var horizon:Dictionary=scene.virtual_horizon.metrics()
		data["render_window_km"]=horizon.render_window_km
		data["coarse_loaded"]=horizon.coarse_loaded
		data["coarse_requested"]=horizon.coarse_requested
		data["coarse_bounds_m"]=horizon.coarse_bounds_m
		data["origin_chunk"]=[world.origin_chunk.x,world.origin_chunk.y]
		data["view_local"]=[scene.target.x,scene.target.z]

	var globe:=_p(_p(scene,"hud_layout"),"_map_button") as Button
	if globe==null:globe=scene.find_child("WorldHUDMap",true,false) as Button
	var map_caption:="World map" if is_virtual else "Planet map"
	if globe==null:globe=_find_button(scene,map_caption)
	if globe!=null and globe.is_visible_in_tree() and not globe.disabled:data.buttons[map_caption]=_center(globe)
	if visible_map:
		for b in [map.expand_button,map.zoom_in,map.zoom_out,map.close_button]:
			if is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and b.size.x>1:data.buttons[b.text]=_center(b)
		var start_pos:=ScreenGeometry.point(map,Vector2(map.size.x*.55,map.size.y*.55))
		var end_pos:=ScreenGeometry.point(map,Vector2(map.size.x*.32,map.size.y*.48))
		data["swipe_start"]=[roundi(start_pos.x),roundi(start_pos.y)];data["swipe_end"]=[roundi(end_pos.x),roundi(end_pos.y)]
	var sig:=JSON.stringify(data)
	if sig==_map_last_sig:return
	_map_last_sig=sig
	_map_sequence+=1;data["sequence"]=_map_sequence
	if visible_map and map.expanded:_map_seen_expanded=true
	print("ORIGINFALL_MAP_STATE ",JSON.stringify(data))
	if _map_seen_expanded and not visible_map and not map.get_viewport().disable_3d:
		_map_probe_done=true;set_process(false)

func _process(_delta:float)->void:
	if _reported:
		_observe_map()
		return
	var now:=Time.get_ticks_msec()
	var active:=get_tree().current_scene
	var scene:Node=active
	# The startup bootstrap isn't a partially loaded planet. Measure world
	# entry from the genuine menu request, not the first opening frame.
	if active!=null and str(active.scene_file_path).ends_with("startup_bootstrap.tscn"):
		if _exit_after and now-_started>TIMEOUT_MS:
			_reported=true;set_process(false);print("ORIGINFALL_PREVIEW_PROBE_RESULT ",JSON.stringify({"schema":1,"ok":false,"reason":"startup_menu_timeout"}));get_tree().quit(1)
		return
	if active!=null and str(active.scene_file_path).ends_with("world_menu_controller.tscn"):
		_has_menu=true
		# A confirmed setup/quick-start/restore uses the same actual world
		# controller request. Capture that timestamp even when a new UI path
		# did not activate the legacy StartNewButton.
		var requested_at:int=int(_p(active,"_started_ms",0))
		var queued:Variant=_p(active,"_pending",{})
		if requested_at>0 and queued is Dictionary and not queued.is_empty() and _world_requested<0:
			_world_requested=requested_at
		var world_node=_p(active,"world")
		if world_node==null:
			var menu=_p(active,"menu")
			if menu is Control and menu.is_visible_in_tree():_menu_page(menu,now)
			# A normal user can remain in the menu indefinitely. Only an explicit
			# headless QA run has a bounded menu timeout.
			if _exit_after:
				var loading_requested:=_world_requested>=0
				var deadline:=TIMEOUT_MS if loading_requested else 30000
				var since:=_world_requested if loading_requested else _started
				if now-since>deadline or bool(_p(active,"_loading_failed",false)):
					_reported=true;set_process(false);print("ORIGINFALL_PREVIEW_PROBE_RESULT ",JSON.stringify({"schema":1,"ok":false,"reason":"world_scene_load_timeout_or_failure" if loading_requested else "menu_input_timeout"}));get_tree().quit(1)
			return
		if world_node is Node:scene=world_node
	# Integrated developer APK contains a second observational probe. This
	# one never starts an independent timer or declares a failure for native
	# gameplay; it resumes only when the independent planet scene is active.
	if scene!=null and str(scene.scene_file_path).get_file().get_basename() in ["native_canonical_preview","native_mapped_preview","native_generated_geographic_preview"]:
		_world_started=-1;_world_requested=-1;_ready_at=-1;_last_frame=0;_frame_ms.clear()
		return
	if scene!=null and _world_started<0:_world_started=_world_requested if _world_requested>=0 else now
	var chunk_count:=0
	var actor_count:=0
	var plant_count:=0
	var rendered:=0
	var needed_count:=0
	var missing_count:=0
	var decoration_count:=0
	var pending_count:=0
	var animal_pending_count:=0
	var animal_failed_count:=0
	var chunk_apply_max_ms:=0
	var decoration_apply_max_ms:=0
	var life_ready:=false
	var workshop_ready:=false
	var ui_ready:=false
	var virtual_contract:=""
	var virtual_size_km:int=0
	var virtual_window:Dictionary={}
	var virtual_art_ready:=false
	if scene!=null:
		var geography=_p(scene,"world")
		_world_seed_text=str(_p(geography,"world_seed",""))
		var living=_p(scene,"living")
		var work=_p(scene,"workshop")
		chunk_count=_safe_count(_p(scene,"chunks",{}))
		needed_count=_safe_count(_p(scene,"needed_cells",[]))
		missing_count=_safe_count(_p(scene,"pack_failures",{}))
		decoration_count=_safe_count(_p(scene,"decoration_queue",[]))
		pending_count=_safe_count(_p(scene,"pack_requests",{}))
		chunk_apply_max_ms=int(_p(scene,"max_chunk_apply_ms",0))
		decoration_apply_max_ms=int(_p(scene,"max_decoration_apply_ms",0))
		life_ready=bool(_p(living,"ready_for_life",false))
		var presenter=_p(living,"presenter")
		animal_pending_count=_safe_count(_p(presenter,"_pending_packs",{}))
		animal_failed_count=_safe_count(_p(presenter,"_failed_packs",{}))
		var ecology=_p(living,"ecology")
		var plants=_p(living,"plants")
		actor_count=_safe_count(_p(ecology,"entities",{}))
		plant_count=_safe_count(_p(plants,"plants",{}))
		rendered=int(_p(living,"placed_animals",0))
		workshop_ready=bool(_p(work,"ready",false))
		ui_ready=_p(scene,"camera")!=null and _p(scene,"profile_panel")!=null and _p(scene,"construction_panel")!=null and _p(scene,"recipe_book")!=null
		if geography!=null and geography.has_method("virtual_contract"):
			virtual_contract=geography.virtual_contract()
			virtual_size_km=int(geography.side_length_m)/1000
			var horizon=_p(scene,"virtual_horizon")
			if horizon!=null:virtual_window=horizon.metrics()
			virtual_art_ready=bool(_p(scene,"_virtual_citizen_art_ready",false))
	var scene_ready=scene!=null and needed_count>0 and chunk_count==needed_count and missing_count==0 and decoration_count==0 and pending_count==0 and animal_pending_count==0 and animal_failed_count==0 and life_ready and actor_count>0 and plant_count>0 and rendered>0 and workshop_ready and ui_ready
	if not virtual_contract.is_empty():
		var side:int=int(virtual_window.get("render_window_km",0))/2
		scene_ready=scene_ready and side>=4 and side<=6 and virtual_window.get("coarse_requested",-1)==side*side and virtual_window.get("coarse_loaded",-1)==side*side and virtual_window.get("coarse_pending",-1)==0
		if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":scene_ready=scene_ready and virtual_art_ready
	if scene_ready:
		if _ready_at<0:_ready_at=now;_last_frame=now
		elif _frame_ms.size()<MAX_REPORT_SAMPLES:
			_frame_ms.append(float(now-_last_frame));_last_frame=now
	var timeout:=_world_started>=0 and now-_world_started>=TIMEOUT_MS
	# Collect an actual steady startup window; not physical-phone FPS or game benchmark.
	if not timeout and (_ready_at<0 or now-_ready_at<2000 or _frame_ms.size()<16):return
	_reported=true
	_map_deadline=now+(210000 if _follow_probe_enabled else 180000)
	if not _map_probe_enabled or _exit_after:set_process(false)
	var ok=scene_ready and _ready_at>=0 and _frame_ms.size()>=16
	var sorted:=_frame_ms.duplicate();sorted.sort()
	var p95:=float(sorted[clampi(ceili(sorted.size()*0.95)-1,0,sorted.size()-1)]) if not sorted.is_empty() else -1.0
	var report={"schema":1,"ok":ok,"elapsed_ms":now-_started,"world_elapsed_ms":now-_world_started,"world_seed":_world_seed_text,"actual_menu":_has_menu,"settled_ms":_ready_at-_started if _ready_at>=0 else -1,"chunks":chunk_count,"expected_chunks":needed_count,"animal_entities":actor_count,"plant_entities":plant_count,"rendered_animals":rendered,"life_ready":life_ready,"workshop_ready":workshop_ready,"ui_ready":ui_ready,"missing_packs":missing_count,"pending_pack_requests":pending_count,"pending_animal_packs":animal_pending_count,"failed_animal_packs":animal_failed_count,"pending_decorations":decoration_count,"max_chunk_apply_ms":chunk_apply_max_ms,"max_decoration_apply_ms":decoration_apply_max_ms,"process_frame_samples":sorted.size(),"p95_process_frame_ms":p95,"static_memory_bytes":OS.get_static_memory_usage(),"static_memory_peak_bytes":OS.get_static_memory_peak_usage(),"renderer":RenderingServer.get_current_rendering_method(),"engine":str(Engine.get_version_info().get("string","")),"os":OS.get_name()}
	if not virtual_contract.is_empty():
		report["world_contract"]=virtual_contract;report["world_size_km"]=[virtual_size_km,virtual_size_km]
		report["virtual_window"]=virtual_window;report["v1_citizen_registry_ready"]=virtual_art_ready
		report["content_tier"]=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	var published_ok:=_publish_startup_report(report)
	if _exit_after:call_deferred("_finish_headless",ok and published_ok,active,scene)

# Keep acceptance fields in the primary marker, and preserve observational
# metrics in a separate compact record. No data is fabricated or truncated.
func _publish_startup_report(report:Dictionary)->bool:
	var primary:Dictionary=report.duplicate(true)
	var diagnostic:Dictionary={"schema":1}
	for k in STARTUP_DIAGNOSTICS:
		if primary.has(k):diagnostic[k]=primary[k];primary.erase(k)
	if primary.has("virtual_window"):
		var core:Dictionary={}
		var extra:Dictionary={}
		for k in primary.virtual_window:
			if k in WINDOW_REQUIRED:core[k]=primary.virtual_window[k]
			else:extra[k]=primary.virtual_window[k]
		primary.virtual_window=core;diagnostic["virtual_window_diagnostics"]=extra
	_startup_result_line=STARTUP_MARKER+JSON.stringify(primary)
	_startup_diagnostic_line=DIAGNOSTIC_MARKER+JSON.stringify(diagnostic)
	if _startup_result_line.to_utf8_buffer().size()>STARTUP_LOG_MAX_BYTES or _startup_diagnostic_line.to_utf8_buffer().size()>STARTUP_LOG_MAX_BYTES:
		# Explicit failed receipt rather than invalid/truncated success JSON.
		_startup_result_line=STARTUP_MARKER+JSON.stringify({"schema":1,"ok":false,"reason":"startup_probe_payload_exceeds_android_log_limit"})
		_startup_diagnostic_line=""
		print(_startup_result_line)
		return false
	# Diagnostics precede the primary receipt; the external reader can merge
	# both without waiting for a later rendering frame.
	print(_startup_diagnostic_line)
	print(_startup_result_line)
	return true

func _finish_headless(ok:bool,controller:Node,scene:Node)->void:
	# Exercise the ordinary menu-return lifetime instead of destroying the
	# entire scene tree while RenderServer/threaded resource work is unwinding.
	if ok and _has_menu and is_instance_valid(controller) and is_instance_valid(scene):
		var menu_button=_p(scene,"menu_button")
		var dialog=_p(scene,"leave_dialog")
		if menu_button is Button and dialog is ConfirmationDialog:
			menu_button.pressed.emit()
			await get_tree().process_frame
			if dialog.visible:dialog.confirmed.emit()
			await get_tree().process_frame
			await get_tree().process_frame
			if _p(controller,"world")!=null:
				print("ORIGINFALL_MENU_RETURN_ERROR")
				get_tree().quit(1)
				return
			print("ORIGINFALL_MENU_RETURN_OK")
	get_tree().quit(0 if ok else 1)
