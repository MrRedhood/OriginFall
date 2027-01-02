extends Node3D
## Connects the standalone ecology owner to the geographic preview and the
## render-only animation presenter. No OriginAI or cloud dependency.
signal vegetation_changed(ids:Array)
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const V1Roster=preload("res://game/scripts/v1_roster_policy.gd")
const V1FaunaLOD=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const PlantEcology=preload("res://plant_ecology.gd")
const PlantVisual=preload("res://vegetation_state.gd")
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const RenderMotion=preload("res://game/scripts/animal_render_motion.gd")
const ViewSource=preload("res://game/scripts/living_view_source.gd")
var _view_source:=ViewSource.new()
var world
var ecology
var plants
var journal
var presenter
var focus_job:Thread
var requested:Dictionary={}
var focus_lat:=0.0
var focus_lon:=0.0
var focus_key:=""
var tick_target:=0
const SettlementCalendar=preload("res://game/scripts/settlement_calendar.gd")
var city_calendar_credit:=0.0
var time_debt:=0.0
var game_speed:=1.0:
	set(value):
		game_speed=SettlementCalendar.player_speed(value)
var _application_calendar_held:=false
var _discard_resume_delta:=false
# Non-authoritative animated environment clock follows the selected rate;
# wall-time display retries and completed tree-fall transitions remain
# separate so cosmetic assets can still materialize while paused.
var environment_seconds:=0.0

func effective_speed()->float:
	return 0.0 if startup_calendar_held or _application_calendar_held else game_speed

func restore_city_calendar_credit(value:float)->void:
	if ecology==null:return
	city_calendar_credit=minf(SettlementCalendar.day_seconds(int(ecology.tick)/Ecology.DAY_TICKS),maxf(0.0,value)) if is_finite(value) else 0.0

func render_solar_tick()->int:
	if ecology==null:return 0
	var tick:int=ecology.tick
	var current:int=tick/Ecology.DAY_TICKS
	if world==null or not world.has_method("virtual_contract") or world.virtual_contract() not in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] or calendar_target>current:return tick
	# Smooth day/night projection from the same paid civil-clock credit.
	# It cannot advance any ecology, production, birth, ration or building.
	if ecology.fast_day>0:return (current+1)*Ecology.DAY_TICKS-1
	var fraction:=clampf(city_calendar_credit/SettlementCalendar.day_seconds(current),0.0,1.0)
	return maxi(tick,current*Ecology.DAY_TICKS+mini(Ecology.DAY_TICKS-1,floori(fraction*Ecology.DAY_TICKS)))

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_application_calendar_held=true
	elif what==NOTIFICATION_APPLICATION_RESUMED and _application_calendar_held:
		_application_calendar_held=false
		_discard_resume_delta=true
# The actual world-entry curtain owns only the clock gate. Keep the chosen
# speed, accrued credit and pending work unchanged until first interactive
# view; focus/asset publication and validated restore still run.
var startup_calendar_held:=false
var visual_seconds:=0.0
var _virtual_view_zoom:=260.0
var actor_snapshots:Array[Dictionary]=[]
var displays:Dictionary={}
var display_tracks:Dictionary={}
var visual_retry_after:Dictionary={}
# Small render-only receipt per currently represented actor: no authoritative
# state, no retained model resources, no extra simulation snapshots.
var _visual_receipts:Dictionary={}
var _visual_publication:=0
var visual_reuses:=0
var visual_applications:=0
# Render-only prior camera signature. Exact equality is intentional: any
# pan, zoom, content-tier change or new publication takes the full path.
var _paused_view_center:=Vector2(INF,INF)
var _paused_view_zoom:=-1.0
var _paused_view_v1:=false
var _paused_view_compact:=false
var watched_by_chunk:Dictionary={}
var watched_candidates:Dictionary={}
var visual_stages:Dictionary={}
var visual_scales:Dictionary={}
var pending_cut:=false
var pending_save:="none"
var message:="Initializing ecology"
var climate:Dictionary={}
var last_published:=-1
var placed_animals:=0
var ready_for_life:=false
var harvest_id:=""
var calendar_target:=0
var calendar_gate:Callable
var fall_ids:Dictionary={}
var close_inspection_id:=""
var close_inspection_focus:=Vector2.ZERO
const CLOSE_INSPECTION_DISTANCE_M:=45.0

func set_virtual_view_zoom(value:float)->void:
	# Scene/camera input only; never triggers ecology or changes the clock.
	if is_finite(value) and value>0.0:_virtual_view_zoom=clampf(value,35.0,16000.0)

func set_close_inspection(id:String,focus:Vector2)->void:
	close_inspection_id=id if focus.is_finite() and not V1Roster.applies(world) else ""
	close_inspection_focus=focus
	# Only the currently published representative can be eligible. This is
	# a display position, never an ecology query during materialization.
	var eligible:=""
	if focus_job==null and presenter!=null and not close_inspection_id.is_empty():
		for row in actor_snapshots:
			if row.id==close_inspection_id and displays.has(row.id):
				var pos:Vector3=displays[row.id]
				if Vector2(pos.x,pos.z).distance_to(focus)<=CLOSE_INSPECTION_DISTANCE_M:eligible=id
				break
	if presenter!=null:presenter.set_close_inspection(eligible)



func _ready()->void:
	presenter=Presenter.new();presenter.max_entities=24;presenter.set_detail_limit(12);presenter.async_pack_loading=true;add_child(presenter)

func focus(w,lat:float,lon:float)->void:
	# Queue the latest requested region. No render-only input creates repeated
	# baseline cohorts. The simulation owner is exclusively used by worker or main.
	if ecology!=null and w==world:
		var key:String=ecology.key(ecology.tile(lat,lon))
		if key==focus_key and requested.is_empty():
			if focus_job==null and w.distance_m(focus_lat,focus_lon,lat,lon)>32:
				focus_lat=lat;focus_lon=lon;last_published=-1
			return
	requested={"world":w,"lat":lat,"lon":lon}

func _reset(w)->bool:
	world=w;plants=PlantEcology.new(world.world_seed);journal=PlantVisual.new(world.world_seed)
	ecology=Ecology.new()
	if not ecology.initialize(w,plants,null,false):
		message="Life catalog failed";return false
	if not _view_source.configure(world,ecology,plants):
		message="Life view catalog failed";return false
	presenter.clear_entities();presenter.set_detail_limit(mini(presenter.max_near,6) if world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] else presenter.max_near);actor_snapshots.clear();_clear_display_tracks();visual_stages.clear();visual_scales.clear();watched_by_chunk.clear();watched_candidates.clear();fall_ids.clear()
	ready_for_life=false;tick_target=0;calendar_target=0;time_debt=0;city_calendar_credit=0.0;last_published=-1;focus_key="";message="Materializing seeded wildlife and vegetation"
	return true

func _at_boundary()->bool:
	return ecology!=null and ecology.pending.is_empty() and not plants.pending and ecology.fast_day==0

func _begin_focus()->void:
	var q:=requested;requested={}
	if world==null or world!=q.world:
		if not _reset(q.world):return
	focus_lat=q.lat;focus_lon=q.lon
	focus_key=ecology.key(ecology.tile(focus_lat,focus_lon))
	var s:Dictionary=world.sample(focus_lat,focus_lon,180+ecology.tick/Ecology.DAY_TICKS);climate=s.get("climate",{})
	# Only pure RefCounted geography/stock state runs here; no SceneTree, nodes or GPU.
	focus_job=Thread.new()
	presenter.set_close_inspection("")
	presenter.visible=false
	focus_job.start(_materialize.bind(ecology,focus_lat,focus_lon))
	message="Preparing local life"

func _materialize(e,lat:float,lon:float)->int:
	return e.activate_region(lat,lon)

func watch_chunk(c:Vector2i,items:Array)->void:
	# A canonical geographic plant belongs to exactly one visible chunk.
	# Replace a duplicate watch instead of leaving stale candidate projections.
	if watched_by_chunk.has(c):unwatch_chunk(c)
	var ids:Dictionary={}
	for row in items:
		if str(row.id).begins_with("PLANT:"):
			ids[row.id]=row.asset;watched_candidates[row.id]=row
	watched_by_chunk[c]=ids
	if plants!=null and focus_job==null:
		var changes:Array=[]
		_refresh_plant_ids(ids,changes)
		if not changes.is_empty():vegetation_changed.emit(changes)

func unwatch_chunk(c:Vector2i)->void:
	for id in watched_by_chunk.get(c,{}):
		watched_candidates.erase(id)
		# These are derived render snapshots only. The actual PlantEcology
		# record and ongoing falling state/journal remain authoritative.
		visual_stages.erase(id)
		visual_scales.erase(id)
	watched_by_chunk.erase(c)

func clear_watches()->void:
	watched_by_chunk.clear();watched_candidates.clear()
	visual_stages.clear();visual_scales.clear()

func vegetation_visual(id:String,asset:String)->Dictionary:
	if not id.begins_with("PLANT:"):return {"visible":true,"state":"mature","mesh":asset+"_R1","fall_angle":0.0}
	if fall_ids.has(id) and journal!=null:
		return journal.visual(id,asset,visual_seconds,"R1")
	var state:String=visual_stages.get(id,"mature")
	if state in ["removed","felled","seed"]:return {"visible":false,"state":state,"mesh":asset+"_R1","fall_angle":0.0}
	return {"visible":true,"state":state,"mesh":asset+("_R1" if state=="mature" else "_"+state),"fall_angle":0.0,"growth_scale":visual_scales.get(id,1.0)}

func _refresh_plants()->void:
	if plants==null:return
	var changes:Array=[]
	for key in watched_by_chunk:
		_refresh_plant_ids(watched_by_chunk[key],changes)
	if not changes.is_empty():vegetation_changed.emit(changes)

func _refresh_plant_ids(ids:Dictionary,changes:Array)->void:
	# Watch additions only require this new chunk's immutable IDs. Full
	# refresh remains necessary on authoritative ecology publications.
	var supports_scale:bool=plants.has_method("visual_scale")
	for id in ids:
		var state:String=plants.visual_stage(id)
		if state.is_empty():state="mature"
		var old:String=visual_stages.get(id,"mature")
		var scale:float=plants.visual_scale(id) if supports_scale and plants.plants.has(id) else 1.0
		if old!=state or absf(scale-float(visual_scales.get(id,1.0)))>.01:
			visual_stages[id]=state;visual_scales[id]=scale;changes.append(id)

func cut_nearest()->void:
	pending_cut=true;message="Tree harvest queued"

func request_days(days:int)->void:
	if ecology==null:return
	calendar_target=maxi(calendar_target,ecology.tick/Ecology.DAY_TICKS)+clampi(days,1,365)
	message="Advancing simulated calendar"

func request_save()->void:
	pending_save="save";message="Life save queued"

func request_restore()->void:
	pending_save="restore";message="Life restore queued"

func _apply_cut()->void:
	pending_cut=false
	var best:=INF;var selected:=""
	for id in ecology.plant_locations:
		var row:Dictionary=ecology.plant_locations[id];var state:Dictionary=plants.view(id)
		if state.get("stage","")!="mature" or state.get("wood",0)<=0:continue
		var binding:Dictionary=journal.bindings.get(row.asset,{})
		if not binding.get("can_fell",false):continue
		var d:float=world.distance_m(focus_lat,focus_lon,row.lat,row.lon)
		if d<best and d<160:best=d;selected=id
	# Explicit player harvest can materialize a genuine seeded visible tree
	# that has not yet been materialized by the simulation interest patch.
	if selected.is_empty():
		for id in watched_candidates:
			var row:Dictionary=watched_candidates[id]
			if not row.has("lat") or not journal.bindings.get(row.asset,{}).get("can_fell",false):continue
			if plants.plants.has(id):continue
			var d:float=world.distance_m(focus_lat,focus_lon,row.lat,row.lon)
			if d<best and d<160:best=d;selected=id
		if not selected.is_empty() and not ecology.register_plant(watched_candidates[selected]):selected=""
	if selected.is_empty():message="No mature harvestable tree within 160 metres";return
	var units:int=ecology.fell_tree(selected)
	if units<=0:message="Tree could not be harvested";return
	var asset:String=ecology.plant_locations[selected].asset
	# Journal records a visual-only fall after the finite wood transaction.
	if journal.transition_accepted(selected,asset,"fell",visual_seconds,1.4):
		fall_ids[selected]=asset
		harvest_id=selected;vegetation_changed.emit([selected])
	message="Tree felled: %d wood units recovered"%units
	_refresh_plants()

func _save_path()->String:
	return "user://originfall_life_%s.json"%world.world_seed

func _apply_save()->void:
	var operation:=pending_save;pending_save="none"
	if operation=="save":
		message="Life saved" if ecology.save(_save_path())==OK else "Life save failed"
	elif operation=="restore":
		if ecology.load_save(_save_path()):
			journal=PlantVisual.new(world.world_seed);fall_ids.clear();tick_target=ecology.tick;time_debt=0
			presenter.clear_entities();_clear_display_tracks();_publish()
			message="Life restored"
		else:message="No compatible life save"

func _publish()->void:
	if ecology==null:return
	_visual_publication+=1
	# The host owns scheduling; the drawing provider receives only a safe
	# read window. The presenter and asset UI never query entity ownership.
	var projection:Dictionary=_view_source.wildlife_snapshot(focus_lat,focus_lon,450,24)
	if not projection.get("ok",false) or projection.get("version")!=ViewSource.API_VERSION or projection.get("world_seed")!=str(world.world_seed):
		actor_snapshots.clear();presenter.clear_entities();_clear_display_tracks();return
	actor_snapshots=projection.rows
	presenter.visible=true
	last_published=ecology.tick
	_refresh_plants()
	var s:Dictionary=world.sample(focus_lat,focus_lon,180+ecology.tick/Ecology.DAY_TICKS);climate=s.get("climate",{})
	ready_for_life=true
	if message in ["Preparing local life","Initializing ecology","Materializing seeded wildlife and vegetation"]:
		message="Living world active"

## Read-only UI path: published animal rows even while materialization is
## running, and live plant scalars only when the host owns the safe window.
func inspect_observed(kind:String,id:String)->Dictionary:
	if kind=="animal":
		for actor in actor_snapshots:
			if actor.id==id:return ViewSource.animal_observed(actor)
	elif kind=="natural" and focus_job==null:
		return _view_source.plant_observed(id)
	return {}

func _clear_display_tracks()->void:
	close_inspection_id=""
	if presenter!=null:presenter.set_close_inspection("")
	displays.clear();display_tracks.clear();visual_retry_after.clear();_visual_receipts.clear()

func _reanchor_after_calendar_jump()->void:
	# An explicit multi-day advance is a discontinuity, not a route to
	# animate. Keep existing presenter nodes and adopt the final actual
	# positions/bearings; no fabricated long-distance straight-line travel.
	for actor in actor_snapshots:
		if displays.has(actor.id):
			var position:Vector3=actor.render_position
			displays[actor.id]=position
			display_tracks[actor.id]=RenderMotion.initial(position,PI-float(actor.bearing),last_published)

func _present(delta:float)->void:
	if world==null:return
	set_close_inspection(close_inspection_id,close_inspection_focus)
	var desired:Dictionary={}
	var newly_created:=0
	# This is strictly a presentation gate. Wind, UI and accepted tree
	# falls keep their existing visual_seconds behavior. Manual calendar
	# skips hold biological poses until the final authoritative snapshot.
	var calendar_busy:bool=ecology!=null and (calendar_target>ecology.tick/Ecology.DAY_TICKS or ecology.fast_day>0)
	var visual_paused:bool=effective_speed()<=0.0 or calendar_busy
	var focus_xy:Array=world.local_xy(focus_lat,focus_lon)
	var visual_center:=Vector2(float(focus_xy[0]),float(focus_xy[1]))
	var v1_lod:bool=V1Roster.applies(world) and ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1"
	var compact_lod:bool=v1_lod and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"]
	var stable_view:=visual_center==_paused_view_center and _virtual_view_zoom==_paused_view_zoom and v1_lod==_paused_view_v1 and compact_lod==_paused_view_compact
	_paused_view_center=visual_center;_paused_view_zoom=_virtual_view_zoom;_paused_view_v1=v1_lod;_paused_view_compact=compact_lod
	for actor in actor_snapshots:
		desired[actor.id]=true
		var next:Vector3=actor.render_position
		var bearing:float=PI-float(actor.bearing)
		if not displays.has(actor.id):
			if newly_created>=1 or float(visual_retry_after.get(actor.id,0.0))>visual_seconds:continue
			displays[actor.id]=next
			display_tracks[actor.id]=RenderMotion.initial(next,bearing,last_published)
			newly_created+=1
		elif not display_tracks.has(actor.id):
			display_tracks[actor.id]=RenderMotion.initial(displays[actor.id],bearing,last_published)
		var track:Dictionary=display_tracks[actor.id]
		var previous:Variant=_visual_receipts.get(actor.id)
		# On an unchanged paused publication RenderMotion.step would set
		# this same in_motion=false and return without moving or turning.
		# Keep the presenter's actual wrapper/token/LOD admission validation,
		# so eviction, camera transitions, resumed motion and new endpoints
		# still use the original full interpolation/application path.
		if stable_view and visual_paused and close_inspection_id.is_empty() and previous is Dictionary and previous.publication==_visual_publication and previous.paused and not previous.in_motion and track.target==next and track.position==previous.position and track.bearing==previous.bearing and not track.in_motion and displays[actor.id]==track.position and presenter.retains_normal_visual(actor.id,previous.want_near,previous.token):
			visual_reuses+=1
			continue
		RenderMotion.step(track,next,bearing,last_published,delta,game_speed,Ecology.TICK_SECONDS,visual_paused,str(actor.action))
		displays[actor.id]=track.position
		var drawn:Vector3=displays[actor.id]
		var heading:float=float(track.bearing)
		var in_motion:bool=track.in_motion
		if actor.id==close_inspection_id and Vector2(drawn.x,drawn.z).distance_to(close_inspection_focus)>CLOSE_INSPECTION_DISTANCE_M:presenter.set_close_inspection("")
		var prior_detail:String=str(previous.get("detail","")) if previous is Dictionary else ""
		var distance:=Vector2(drawn.x,drawn.z).distance_to(visual_center)
		var detail:String=V1FaunaLOD.choose(v1_lod,_virtual_view_zoom,distance,prior_detail,compact_lod)
		if compact_lod and detail=="near" and V1FaunaLOD.static_only(str(actor.species_id)):detail="mid"
		var want_near:bool=detail=="near"
		# AnimationPlayer continues to advance its own authored clip. Skip
		# only repeated identical transform/resolution writes, not the render
		# interpolation or any biological tick. An active close inspection
		# always follows the original replacement/async loading path.
		if close_inspection_id.is_empty() and previous!=null and previous.publication==_visual_publication and previous.position==drawn and previous.bearing==heading and previous.want_near==want_near and previous.get("detail","near" if want_near else "far")==detail and previous.paused==visual_paused and previous.get("rate",1.0)==effective_speed() and previous.in_motion==in_motion and presenter.retains_normal_visual(actor.id,want_near,previous.token):
			visual_reuses+=1
			continue
		var snap:Dictionary=actor.duplicate()
		snap.visual_detail=detail
		snap.low_poly=compact_lod
		snap.visual_paused=visual_paused
		snap.visual_speed=effective_speed()
		snap.visual_in_motion=in_motion
		visual_applications+=1
		if not presenter.show_entity(snap,drawn,heading,actor.action):
			displays.erase(actor.id);display_tracks.erase(actor.id);_visual_receipts.erase(actor.id)
			visual_retry_after[actor.id]=visual_seconds+(0.12 if presenter.get_last_error().begins_with("Preparing") else 2.0)
		else:
			visual_retry_after.erase(actor.id)
			_visual_receipts[actor.id]={"publication":_visual_publication,"position":drawn,"bearing":heading,"want_near":want_near,"detail":detail,"paused":visual_paused,"rate":effective_speed(),"in_motion":in_motion,"token":presenter.normal_visual_token(actor.id)}
	for id in visual_retry_after.keys():
		if not desired.has(id):visual_retry_after.erase(id)
	for id in displays.keys():
		if not desired.has(id):presenter.remove_entity(id);displays.erase(id);display_tracks.erase(id);_visual_receipts.erase(id)
	placed_animals=displays.size()

# Automatic fast-forward is presentation-frame budgeted. Additional
# deterministic ecology work slices never cross the requested day or bypass
# the connected workshop gate. Slow frames retain the original single slice.
const CITY_FAST_SLICE_WORK:=48
const CITY_FAST_WORK_USEC:=2500
func _advance_automatic_city_day(target_day:int,delta:float)->void:
	var slices:=1
	if game_speed>=3.0 and delta<=.025:
		slices=3 if game_speed>=5.0 else 2
	var start:=Time.get_ticks_usec()
	for i in slices:
		var step:Dictionary=ecology.advance_days(target_day,CITY_FAST_SLICE_WORK)
		if int(step.get("remaining",0))<=0 or Time.get_ticks_usec()-start>=CITY_FAST_WORK_USEC:break

func _process(delta:float)->void:
	if _discard_resume_delta:
		_discard_resume_delta=false
		delta=0.0
	visual_seconds+=delta
	environment_seconds+=maxf(0.0,delta)*effective_speed()
	var city_clock:bool=world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"]
	for id in fall_ids.keys():
		var v:Dictionary=journal.visual(id,fall_ids[id],visual_seconds)
		if v.state=="felled":
			journal.transition_accepted(id,fall_ids[id],"remove",visual_seconds)
			fall_ids.erase(id);vegetation_changed.emit([id])
	if focus_job!=null:
		if focus_job.is_alive():return
		focus_job.wait_to_finish();focus_job=null;_publish()
	if not requested.is_empty() and (ecology==null or _at_boundary()):
		_begin_focus();return
	if ecology==null:return
	if _at_boundary() and pending_cut and not startup_calendar_held:_apply_cut()
	# Actual saved-world restore and the pure focus worker must complete
	# behind the loading surface. Do not start a new day, spend saved credit,
	# advance a queued order or grant any new production while input is held.
	if _at_boundary() and pending_save!="none" and (not startup_calendar_held or pending_save=="restore"):_apply_save()
	if startup_calendar_held or _application_calendar_held:
		_present(delta)
		return
	# A connected independent workshop/loose-source adapter must finish the
	# previous game day before ecology advances another one. No skipped daily
	# regeneration, regardless of frame or work-budget chunk size.
	if calendar_gate.is_valid() and not bool(calendar_gate.call(int(ecology.tick)/Ecology.DAY_TICKS)):
		_present(delta)
		return
	var calendar_completed:=false
	if calendar_target>ecology.tick/Ecology.DAY_TICKS:
		if not ecology.pending.is_empty():
			ecology.advance_to(ecology.tick+1,24)
		else:
			ecology.advance_days(mini(calendar_target,int(ecology.tick)/Ecology.DAY_TICKS+1),48)
		if ecology.tick/Ecology.DAY_TICKS>=calendar_target:
			tick_target=ecology.tick;time_debt=0;city_calendar_credit=0.0;calendar_target=0;message="Calendar advance completed";calendar_completed=true
	elif city_clock:
		var completed_day:int=int(ecology.tick)/Ecology.DAY_TICKS
		if ready_for_life and game_speed>0.0:
			city_calendar_credit=SettlementCalendar.live_credit(completed_day,city_calendar_credit,delta,game_speed)
		# Each paid day uses the existing bounded coarse-day simulation.
		# Never jump the calendar or skip construction/crop/stock reconciliation.
		if not ecology.pending.is_empty():
			ecology.advance_to(ecology.tick+1,24)
		elif ecology.fast_day>0:
			_advance_automatic_city_day(completed_day+1,delta)
		elif game_speed>0.0 and city_calendar_credit+0.000001>=SettlementCalendar.day_seconds(completed_day):
			city_calendar_credit=maxf(0.0,city_calendar_credit-SettlementCalendar.day_seconds(completed_day))
			_advance_automatic_city_day(completed_day+1,delta)
	else:
		time_debt+=delta*game_speed
		var due:=floori(time_debt/Ecology.TICK_SECONDS)
		if due>0:tick_target+=due;time_debt-=due*Ecology.TICK_SECONDS
		if tick_target>ecology.tick:ecology.advance_to(mini(tick_target,(int(ecology.tick)/Ecology.DAY_TICKS+1)*Ecology.DAY_TICKS),12)
	if ecology.tick!=last_published:_publish()
	if calendar_completed:_reanchor_after_calendar_jump()
	_present(delta)

func status_text()->String:
	if ecology==null or focus_job!=null:return message
	return "%s  |  game day %d  |  life models %d  |  animal entities %d  |  plants %d  |  births %d  |  harvested wood %d"%[message,ecology.tick/Ecology.DAY_TICKS,placed_animals,ecology.entities.size(),plants.plants.size(),ecology.event_counts.births,ecology.wood_harvested]

func _exit_tree()->void:
	if focus_job!=null:focus_job.wait_to_finish()

# Atomic multi-system restore supplies already validated fresh owners.
func apply_independent_restore(restored:Dictionary)->bool:
	if focus_job!=null or not restored.has("ecology") or not restored.has("plants") or restored.ecology.world!=world:return false
	var next_view:=ViewSource.new()
	if not next_view.configure(world,restored.ecology,restored.plants):return false
	ecology=restored.ecology;plants=restored.plants;_view_source=next_view
	journal=PlantVisual.new(world.world_seed);fall_ids.clear()
	presenter.clear_entities();actor_snapshots.clear();_clear_display_tracks()
	visual_stages.clear();visual_scales.clear()
	tick_target=ecology.tick;time_debt=0;city_calendar_credit=0.0;calendar_target=0;pending_cut=false;pending_save="none"
	message="World restored";_publish()
	var ids:Array=[]
	for group in watched_by_chunk.values():ids.append_array(group.keys())
	vegetation_changed.emit(ids)
	return true

func accept_gather_visual(source_id:String,asset_id:String,kind:String)->void:
	# Called only after authoritative source + inventory receipt commit.
	if kind=="wood" and journal.transition_accepted(source_id,asset_id,"fell",visual_seconds,1.4):
		fall_ids[source_id]=asset_id
		harvest_id=source_id;vegetation_changed.emit([source_id])
	_refresh_plants()

func reset_visual_focus()->void:
	# Geodetic anchor changes invalidate render-local positions only.
	if presenter!=null:presenter.clear_entities()
	_clear_display_tracks();actor_snapshots.clear();placed_animals=0;last_published=-1
