extends RefCounted
## Read-only reconciliation of verified completed native citizen pages.
## One marker per exact native cell, one representative rig per chosen cell,
## existing presenter owns immutable packs and checked triangle/material caps.
## No native Session or simulated movement. Optional checked actual cell
## trace replay changes only retained visual transforms, never native state.

const CELL_M:=100.0
const MAX_VISUALS:=8
const LOW_VISUALS:=4
const MAX_ROWS:=100
const MAX_FAILED_KEYS:=64

var markers:Dictionary={}
var actors:Dictionary={}
var jobs:Array[Dictionary]=[]
var _records:Dictionary={}
var _desired:Dictionary={}
var _failed:Dictionary={}
var _failed_order:Array[String]=[]
var _parent:Node3D
var _resolver:RefCounted
var _presenter:RefCounted
var _world_key:=""
var _origin:=Vector2i.ZERO
var _visible:=true
var _observed_day:=-1
var _observed_cells:Dictionary={}
var _observed_moves:Dictionary={}
var _observation_pending:=false
var _rendered_day:=-1

var build_count:=0
var reuse_count:=0
var drop_count:=0
var marker_build_count:=0
var marker_reuse_count:=0
var marker_drop_count:=0
var pack_requests:=0
var failed_jobs:=0
var walk_count:=0
var committed_replay_count:=0
var _replay_id:=""
var max_actors:=0
var max_jobs:=0
var max_markers:=0

func bind(parent:Node3D,resolver:RefCounted,presenter:RefCounted)->void:
	_parent=parent;_resolver=resolver;_presenter=presenter

static func limit_for(profile:String,close:bool)->int:
	if close:return 1
	return LOW_VISUALS if profile=="low" else MAX_VISUALS

var _relief:RefCounted
func set_relief(relief:RefCounted)->void:_relief=relief

func _position(cell:Vector2i)->Vector3:
	var local:=cell-_origin
	var h:float=_relief.height_at((float(cell.x)+0.5)*CELL_M,(float(cell.y)+0.5)*CELL_M) if _relief!=null else 0.0
	return Vector3((float(local.x)+0.5)*CELL_M,h,(float(local.y)+0.5)*CELL_M)

func _dispose(n:Variant)->void:
	if not is_instance_valid(n):return
	if n.get_parent()!=null:n.get_parent().remove_child(n)
	n.queue_free()

func _drop_actor(id:String)->void:
	if _replay_id==id:_replay_id=""
	if actors.has(id):
		if is_instance_valid(actors[id]):OriginFallCitizenVisualPresenter.retire_overrides(actors[id])
		_dispose(actors[id]);actors.erase(id);drop_count+=1
	_records.erase(id)

func _drop_marker(cell:Vector2i)->void:
	if markers.has(cell):
		_dispose(markers[cell]);markers.erase(cell);marker_drop_count+=1

func clear_world()->void:
	_replay_id=""
	for id in actors.keys():_drop_actor(str(id))
	for cell in markers.keys():_drop_marker(cell)
	jobs.clear();_desired.clear();_failed.clear();_failed_order.clear()
	_observed_cells.clear();_observed_moves.clear();_observation_pending=false
	_world_key="";_observed_day=-1;_rendered_day=-1

func reset_world(world_key:String,origin:Vector2i)->void:
	clear_world()
	_world_key=world_key;_origin=origin;_visible=true

func rebase(origin:Vector2i)->void:
	_cancel_actual_replay()
	_origin=origin
	for cell in markers:
		if is_instance_valid(markers[cell]):markers[cell].position=_position(cell)+Vector3(0,3,0)
	for id in actors:
		if _records.has(id) and is_instance_valid(actors[id]):actors[id].position=_position(_records[id].cell)

func _valid_rows(rows:Dictionary)->bool:
	if rows.size()>MAX_ROWS:return false
	for id in rows:
		var row:Variant=rows[id]
		if not id is String or not row is Dictionary or row.get("entity_id")!=id or not row.get("native_cell") is Vector2i or not row.get("display_name") is String:return false
		var cell:Vector2i=row.native_cell
		if cell.x< -20000000 or cell.x>=20000000 or cell.y< -20000000 or cell.y>=20000000:return false
	return true

## A native trace is eligible only with the immediately previous checked
## visible cell for this exact runtime world and individual.
func can_observe_committed(world_key:String,day:int,id:String)->bool:
	return _world_key==world_key and _observed_day>=0 and day==_observed_day+1 and _observed_cells.has(id)

func _checked_occupied_cells(trace:Dictionary,world_key:String,day:int,id:String,from:Vector2i,to:Vector2i)->Array[Vector2i]:
	var cells:Array[Vector2i]=[]
	if not trace.get("ok",false) or trace.get("kind")!="native_committed_movement" or trace.get("world_key")!=world_key or trace.get("day")!=day or trace.get("id")!=id or not trace.get("cells") is Array or trace.cells.size()<2 or trace.cells.size()>13:return cells
	if trace.cells.front()!=from or trace.cells.back()!=to:return cells
	for raw in trace.cells:
		if not raw is Vector2i or raw.x< -20000000 or raw.x>=20000000 or raw.y< -20000000 or raw.y>=20000000:return []
		if not cells.is_empty():
			var previous:Vector2i=cells.back()
			if absi(raw.x-previous.x)+absi(raw.y-previous.y)!=1:return []
		cells.append(raw)
	return cells

func observe_completed_page(world_key:String,day:int,rows:Dictionary,committed:Dictionary={})->Dictionary:
	# Called by the scene only after a validated native completed-day receipt.
	# Adjacent observations are necessary; coalesced/skipped page days are
	# never reconstructed. Same-day camera pages cannot create a motion event.
	_observed_moves.clear();_observation_pending=false
	if world_key.is_empty() or day<0 or not _valid_rows(rows):return {}
	if _world_key!=world_key:reset_world(world_key,_origin)
	if _observed_day>=0 and day<_observed_day:return {}
	var adjacent:=day==_observed_day+1 and _observed_day>=0
	var next:Dictionary={}
	for id in rows:
		var cell:Vector2i=rows[id].native_cell
		next[id]=cell
		if adjacent and _observed_cells.has(id) and _observed_cells[id]!=cell:
			_observed_moves[id]={"day":day,"from":_observed_cells[id],"to":cell}
			var occupied:=_checked_occupied_cells(committed,world_key,day,id,_observed_cells[id],cell)
			if not occupied.is_empty():_observed_moves[id]["occupied_cells"]=occupied
	_observed_cells=next;_observed_day=day;_observation_pending=true
	return _observed_moves.duplicate(true)

func _recipe_key(recipe:Dictionary,world_key:String)->String:
	var lod:Dictionary=recipe.lod
	# Exact actor-local geometry, tier, appearance and immutable session.
	# Display name is presentation metadata, not a model or appearance change.
	var scale:Vector3=recipe.get("scale",Vector3.ONE)
	var tint:Color=recipe.get("cloth_tint",Color.WHITE)
	return JSON.stringify([world_key,recipe.entity_id,recipe.asset_id,recipe.tier,recipe.visual_signature,recipe.get("appearance_hash",""),lod.path,lod.node,lod.get("visible_mesh",""),lod.get("sha256",""),int(lod.triangles),lod.get("animations",[]),recipe.get("cloth_materials",[]),tint.to_html(true),[scale.x,scale.y,scale.z]]).sha256_text()

func _marker(cell:Vector2i,ids:Array,rows:Dictionary)->void:
	var label:Label3D
	if markers.has(cell) and is_instance_valid(markers[cell]):
		label=markers[cell];marker_reuse_count+=1
	else:
		label=Label3D.new();label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.font_size=26;label.outline_size=3;label.pixel_size=0.06;label.modulate=Color.WHITE
		_parent.add_child(label);markers[cell]=label;marker_build_count+=1
	label.position=_position(cell)+Vector3(0,3,0)
	var names:Array[String]=[]
	for id in ids:names.append(str(rows[id].display_name))
	var text:="%d residents"%ids.size() if ids.size()>1 else names[0]
	label.set_meta("resident_names",names)
	if label.text!=text:label.text=text
	if label.get_meta("entity_ids",[])!=ids:label.set_meta("entity_ids",ids.duplicate())
	label.set_meta("native_cell",cell)
	label.set_meta("native_world_key",_world_key)
	label.set_meta("native_completed_day",_rendered_day)

func _clip_name(record:Dictionary,kind:String)->String:
	for original in record.animation_map:
		var key:=str(original).to_lower()
		if kind=="rest":
			if key=="idle_rest_breathing":return str(record.animation_map[original])
		elif key==kind or key.ends_with("_"+kind):
			return str(record.animation_map[original])
	return ""

func _player(actor:Node3D)->AnimationPlayer:
	return actor.get_node_or_null("CitizenMotion") as AnimationPlayer

func _sanitize_cell_tracks(actor:Node3D,record:Dictionary)->void:
	# The presenter already copied real clips into an actor-local library.
	# Remove only direct render-root tracks: the exact native centre or
	# separately controlled committed-trace visual replay must not be
	# overridden by imported gallery/root transforms. Bone tracks remain.
	var player:=_player(actor)
	if player==null:return
	for local in record.animation_map.values():
		if not player.has_animation(local):continue
		var clip:=player.get_animation(local)
		for i in range(clip.get_track_count()-1,-1,-1):
			var path:=clip.track_get_path(i)
			var names:=str(path.get_concatenated_names())
			if names not in ["","."]:continue
			if actor is Skeleton3D and path.get_subname_count()==1 and actor.find_bone(str(path.get_subname(0)))>=0:continue
			clip.remove_track(i)

func _play_idle(id:String,force:bool=false)->void:
	if not actors.has(id) or not _records.has(id):return
	var actor:Node3D=actors[id]
	if not is_instance_valid(actor):return
	var record:Dictionary=_records[id]
	var player:=_player(actor)
	var kind:="rest" if record.stage=="infant" else "idle"
	var clip:=_clip_name(record,kind)
	var mode:="resting" if kind=="rest" else "idle"
	if not _visible:
		if player!=null:player.stop()
		record.motion="hidden";actor.set_meta("native_motion","hidden")
		return
	if player==null or clip.is_empty() or not player.has_animation(clip) or player.get_animation(clip).get_track_count()==0:
		if player!=null:player.stop()
		record.motion="static";actor.set_meta("native_motion","static")
		return
	if force or record.get("motion","")!=mode:
		player.play(clip)
	record.motion=mode;actor.set_meta("native_motion",mode)

## At most one retained selected actor receives an actual completed-step
## replay. Its native_cell metadata, marker, record and camera stay at the
## final authoritative cell. Only the visible rig transform is interpolated.
func _cancel_actual_replay()->void:
	if _replay_id.is_empty():return
	var id:=_replay_id;_replay_id=""
	if not actors.has(id) or not _records.has(id):return
	var actor:Node3D=actors[id];var record:Dictionary=_records[id]
	if not is_instance_valid(actor):return
	record.erase("replay")
	var player:=_player(actor)
	var walk:String=str(record.get("walk_local",""))
	if player!=null and not walk.is_empty() and player.has_animation(walk):player.get_animation(walk).loop_mode=Animation.LOOP_NONE
	actor.position=_position(record.cell)
	_play_idle(id,true)

func discard_actual_traces()->void:
	_cancel_actual_replay()
	for id in _observed_moves:
		_observed_moves[id].erase("occupied_cells")
	# Max eight retained visuals, not a native or population scan.
	for id in _records:
		var record:Dictionary=_records[id]
		if not record.has("travel") or not record.travel.has("occupied_cells"):continue
		record.travel.erase("occupied_cells")
		if actors.has(id) and is_instance_valid(actors[id]):
			actors[id].set_meta("native_observed_travel",record.travel.duplicate(true))
			actors[id].remove_meta("native_committed_replay_day")

func service_actual_replay(delta:float)->void:
	if _replay_id.is_empty():return
	if not _visible or not actors.has(_replay_id) or not _records.has(_replay_id):
		_cancel_actual_replay();return
	var record:Dictionary=_records[_replay_id]
	var actor:Node3D=actors[_replay_id]
	if not is_instance_valid(actor) or not record.has("replay") or not is_finite(delta) or delta<0.0:
		_cancel_actual_replay();return
	var replay:Dictionary=record.replay
	# Limit presentation delta so a long frame/background resume cannot
	# extrapolate past an actual segment. Native time is entirely separate.
	replay.elapsed=minf(replay.duration,float(replay.elapsed)+minf(delta,0.1))
	if replay.elapsed>=replay.duration:
		_cancel_actual_replay();return
	var cells:Array=replay.cells
	var step_pos:float=float(replay.elapsed)/float(replay.duration)*float(cells.size()-1)
	var i:=clampi(floori(step_pos),0,cells.size()-2)
	var p:=_position(cells[i]).lerp(_position(cells[i+1]),step_pos-float(i))
	# Existing immutable sampled relief only; no slope or subcell passability
	# inference. Ordinary native presentation remains flat.
	if _relief!=null:p.y=_relief.height_at(p.x+float(_origin.x)*CELL_M,p.z+float(_origin.y)*CELL_M)
	actor.position=p

func _clear_travel(record:Dictionary,actor:Node3D)->void:
	record.erase("travel");record.erase("walk_local");record.erase("replay")
	actor.remove_meta("native_observed_travel")
	actor.remove_meta("native_walk_day")
	actor.remove_meta("native_committed_replay_day")

func _play_observed_travel(id:String,event:Dictionary,previous_cell:Vector2i)->void:
	var actor:Node3D=actors[id]
	var record:Dictionary=_records[id]
	if event.get("day")!=_rendered_day or event.get("from")!=previous_cell or event.get("to")!=record.cell or event.from==event.to:return
	record.travel=event.duplicate(true)
	actor.set_meta("native_observed_travel",event.duplicate(true))
	# A moved infant still cannot play walking; a static distant variant
	# never receives a fabricated clip. Never begin hidden-map motion.
	if record.stage=="infant" or not _visible:
		_play_idle(id);return
	var player:=_player(actor)
	var walk:=_clip_name(record,"walk")
	if player==null or walk.is_empty() or not player.has_animation(walk) or player.get_animation(walk).get_track_count()==0:
		_play_idle(id);return
	var occupied:Variant=event.get("occupied_cells")
	if occupied is Array and occupied.size()>=2 and occupied.size()<=13:
		# Exactly verified native adjacent cells, no future-plan nodes.
		_cancel_actual_replay()
		_replay_id=id
		record.replay={"cells":occupied.duplicate(),"elapsed":0.0,"duration":maxf(0.35,float(occupied.size()-1)*0.18)}
		actor.position=_position(occupied.front())
		player.get_animation(walk).loop_mode=Animation.LOOP_LINEAR
		player.stop();player.play(walk)
		record.motion="committed_walk_replay";record.walk_local=walk
		actor.set_meta("native_motion","committed_walk_replay");actor.set_meta("native_committed_replay_day",_rendered_day)
		walk_count+=1;committed_replay_count+=1
		return
	# One authored in-place cycle at the newly observed exact cell; no
	# interpolation, guessed heading/route, or endless motion after arrival.
	player.get_animation(walk).loop_mode=Animation.LOOP_NONE
	player.stop();player.play(walk)
	record.motion="last_day_walk";record.walk_local=walk
	actor.set_meta("native_motion","last_day_walk");actor.set_meta("native_walk_day",_rendered_day)
	walk_count+=1

func _animation_finished(name:StringName,id:String,signature:String,ref:WeakRef)->void:
	if not _records.has(id) or not actors.has(id) or ref.get_ref()!=actors[id]:return
	var record:Dictionary=_records[id]
	if record.key!=signature or record.get("motion")!="last_day_walk" or str(name)!=record.get("walk_local",""):return
	_play_idle(id,true)

## Stable orthographic text size in logical UI pixels, rather than metres.
## Close inspection already shows the selected name in the Residents drawer;
## hide 3D labels so a co-located group cannot cover the entire screen.
func set_marker_presentation(close:bool,metres_per_logical_pixel:float)->void:
	var scale:=clampf(metres_per_logical_pixel,0.001,4.0)
	for marker in markers.values():
		if is_instance_valid(marker):marker.visible=not close;marker.pixel_size=scale

func set_local_visible(enabled:bool)->void:
	if _visible==enabled:return
	_cancel_actual_replay()
	_visible=enabled
	# Hidden map consumes no skeletal playback. Closing it returns only
	# to authored idle/rest, never replays a previous movement event.
	for id in actors:
		_play_idle(str(id),true)

func reconcile(rows:Dictionary,world_key:String,day:int,selected_id:String,focus:Vector2i,close:bool,profile:String,appearance_namespace:String,moves:Dictionary={})->bool:
	if not is_instance_valid(_parent) or _resolver==null or _presenter==null or world_key.is_empty() or day<0 or not _valid_rows(rows):return false
	if world_key!=_world_key:reset_world(world_key,_origin)
	elif day<_rendered_day:return false
	# Only the exact just-observed receipt may trigger a walk; camera,
	# quality, selection or checkpoint rebuilds pass no matching moves.
	var verified_moves:Dictionary={}
	if _observation_pending and _observed_day==day and moves==_observed_moves:verified_moves=_observed_moves.duplicate(true)
	_observation_pending=false;_observed_moves.clear()
	_cancel_actual_replay()
	_rendered_day=day
	var grouped:Dictionary={}
	for id in rows:
		var cell:Vector2i=rows[id].native_cell
		if not grouped.has(cell):grouped[cell]=[]
		grouped[cell].append(id)
	for cell in markers.keys():
		if not grouped.has(cell):_drop_marker(cell)
	for cell in grouped:
		_marker(cell,grouped[cell],rows)
	var ordered:Array=grouped.keys()
	ordered.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(focus);var db:=b.distance_squared_to(focus)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	var desired:Dictionary={}
	for cell in ordered.slice(0,limit_for(profile,close)):
		var ids:Array=grouped[cell]
		var id:String=selected_id if selected_id in ids else str(ids[0])
		var recipe:Dictionary=_resolver.resolve(rows[id],appearance_namespace,"R0" if close else "R1")
		if recipe.get("ok",false):
			desired[id]={"id":id,"cell":cell,"recipe":recipe,"world":world_key,"day":day,"key":_recipe_key(recipe,world_key)}
	for id in actors.keys():
		if not desired.has(id) or not is_instance_valid(actors[id]) or not _records.has(id) or _records[id].key!=desired[id].key:
			_drop_actor(str(id))
	_desired=desired
	for id in actors:
		var actor:Node3D=actors[id];var record:Dictionary=_records[id];var want:Dictionary=desired[id]
		var old_day:int=int(record.day);var old_cell:Vector2i=record.cell
		record.cell=want.cell;record.day=day
		actor.position=_position(want.cell)
		actor.set_meta("native_cell",want.cell);actor.set_meta("native_completed_day",day)
		actor.set_meta("display_name",want.recipe.display_name)
		reuse_count+=1
		if day!=old_day:
			_clear_travel(record,actor)
			if verified_moves.has(id):_play_observed_travel(str(id),verified_moves[id],old_cell)
			else:_play_idle(str(id))
	# Pending jobs are small value receipts, not actor/model instances.
	# Rebuild only the bounded missing set with the latest actual cell, so
	# a finished async load can never install a departed/from-old-world actor.
	jobs.clear()
	for id in desired:
		if not actors.has(id) and not _failed.has(desired[id].key):jobs.append(desired[id])
	max_actors=maxi(max_actors,actors.size());max_jobs=maxi(max_jobs,jobs.size());max_markers=maxi(max_markers,markers.size())
	return true

func _fail_job(job:Dictionary)->void:
	failed_jobs+=1
	var key:String=job.key
	if _failed.has(key):return
	_failed[key]=true;_failed_order.append(key)
	while _failed_order.size()>MAX_FAILED_KEYS:_failed.erase(_failed_order.pop_front())

func service(allow_spawn:bool=true)->void:
	if _presenter==null:return
	if not _presenter.pending.is_empty():
		var loaded:Dictionary=_presenter.poll()
		if loaded.get("status")=="loading":return
		if not loaded.get("ok",false):
			for i in range(jobs.size()-1,-1,-1):
				if jobs[i].recipe.lod.path==loaded.get("path",""):
					_fail_job(jobs[i]);jobs.remove_at(i)
	if not allow_spawn or not _visible or jobs.is_empty() or not is_instance_valid(_parent):return
	var job:Dictionary=jobs[0];var id:String=job.id
	if job.world!=_world_key or not _desired.has(id) or _desired[id].key!=job.key or actors.has(id):
		jobs.pop_front();return
	var was_pending:bool=not _presenter.pending.is_empty()
	var req:Dictionary=_presenter.request(job.recipe)
	if not req.get("ok",false):
		if req.get("status")!="busy":_fail_job(job);jobs.pop_front()
		return
	if req.get("status")=="loading" and not was_pending:pack_requests+=1
	if req.get("status")!="ready":return
	var made:Dictionary=_presenter.instantiate_ready(job.recipe)
	if not made.get("ok",false):
		if made.get("reason","")!="Active citizen render budget reached":_fail_job(job);jobs.pop_front()
		return
	jobs.pop_front()
	var actor:Node3D=made.actor
	var record:Dictionary={"key":job.key,"world":job.world,"cell":job.cell,"day":job.day,"stage":job.recipe.visual_stage,"tier":job.recipe.tier,"animation_map":made.animation_map,"motion":""}
	actor.position=_position(job.cell);actor.set_meta("native_cell",job.cell);actor.set_meta("native_world_key",job.world);actor.set_meta("native_completed_day",job.day);actor.set_meta("native_visual_tier",job.recipe.tier);actor.set_meta("native_visual_pack",job.recipe.lod.path)
	_sanitize_cell_tracks(actor,record)
	_parent.add_child(actor);actors[id]=actor;_records[id]=record
	var player:=_player(actor)
	if player!=null:player.animation_finished.connect(_animation_finished.bind(id,job.key,weakref(actor)))
	_play_idle(id,true)
	build_count+=1;max_actors=maxi(max_actors,actors.size())

func motion_caption(id:String)->String:
	if not _records.has(id):return ""
	var record:Dictionary=_records[id]
	if not record.has("travel"):return ""
	var actor:Node3D=actors[id]
	if record.travel.has("occupied_cells"):
		var caption:="Actual completed day %d: %d committed adjacent steps."%[int(record.travel.day),record.travel.occupied_cells.size()-1]
		if actor.has_meta("native_committed_replay_day"):return caption+" Time-compressed visual replay only; marker is the current native cell."
		return caption+" No rig replay shown for this tier/state; marker is current."
	if actor.has_meta("native_walk_day"):
		return "Last-day motion (day %d): authored walk-in-place at observed cell; no exact route shown."%int(record.travel.day)
	return "Observed native cell change (day %d); no walk shown for this tier/state."%int(record.travel.day)

func stats()->Dictionary:
	var budget:Dictionary=_presenter.active_budget() if _presenter!=null else {"actors":0,"close":0,"triangles":0}
	return {"builds":build_count,"reuses":reuse_count,"drops":drop_count,"marker_builds":marker_build_count,"marker_reuses":marker_reuse_count,"marker_drops":marker_drop_count,"pack_requests":pack_requests,"failed_jobs":failed_jobs,"walks":walk_count,"committed_replays":committed_replay_count,"replay_active":not _replay_id.is_empty(),"actors":actors.size(),"markers":markers.size(),"jobs":jobs.size(),"max_actors":max_actors,"max_markers":max_markers,"max_jobs":max_jobs,"active_budget":budget,"cached_packs":_presenter.packs.size() if _presenter!=null else 0,"cached_materials":_presenter.materials.size() if _presenter!=null else 0,"pending_pack":_presenter.pending if _presenter!=null else ""}

func release_tree()->void:
	# Scene owns child nodes and presenter drain. Drop references and
	# observation state without making any new pack/native request.
	markers.clear();actors.clear();jobs.clear();_records.clear();_desired.clear();_failed.clear();_failed_order.clear();_observed_cells.clear();_observed_moves.clear()
	_observation_pending=false;_world_key="";_observed_day=-1;_rendered_day=-1;_replay_id=""
	_parent=null;_resolver=null;_presenter=null
