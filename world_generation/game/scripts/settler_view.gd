extends Node3D
## Independent workshop presentation. Only commits from the construction
## owner put crews at a job. Actor positions grant no stock or labor.
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const StatusIcons=preload("res://game/scripts/citizen_status_icons.gd")
const WorkerProp=preload("res://game/scripts/construction_worker_prop.gd")
const WORK_PROP_LIMIT:=8
const MAX_WORK_SOURCE_LEGS:=24
const WORK_CARRY_LIMIT:=24
const LIMIT_M:=160.0
const V1_CLOSE_ZOOM:=55.0
const V1_CLOSE_LIMIT:=4
const V1_CLOSE_M:=30.0
const V1_CROWD_ZOOM:=550.0
const V1_CROWD_DISTANCE:=480.0
const V1_CROWD_CACHE_LIMIT:=16
const V1_SECTOR_M:=128.0
const V1_INSTANCE_CAP:=64
const V1_PERFORMANCE_ANIMATED_LIMIT:=12
const V1_RETRY_DELAY_MSEC:=750
# Only actual nearby individual models receive status labels. Far crowd
# buckets never spawn markers; the pool cannot grow with population.
const THERMAL_MARKER_LIMIT:=8
const THERMAL_MARKER_ZOOM:=130.0
const THERMAL_MARKER_DISTANCE:=110.0
const THERMAL_MARKER_PIXEL_SIZE:=.00154
const THERMAL_MARKER_SCREEN_GAP:=29.0
const THERMAL_MARKER_SCREEN_SIZE:=22.0
var resolver:=Resolver.new()
var presenter:=Presenter.new()
var actors:Dictionary={}
var fire:Node3D
# Legacy node/API names remain valid for the founding-site preview.
# A settlement standard contains no actual flame, emission or warmth service.
var flames:Node3D
var firelight:OmniLight3D
var _founding_flag:MeshInstance3D
var _camp_id:=0
var _living_ids:Array=[]
var _unrendered_residents:=0
var _working_ids:Array=[]
var _targets:Array=[]
var _recipes:Array=[]
var _queue:Array[int]=[]
var _failed:Dictionary={}
var _retry_at:Dictionary={}
var _load_failures:Dictionary={}
var _static_retryable:=false
var _anchor:Array=[]
var _last_sites:Array=[]
var _paused:=false
var _simulation_speed:=1.0

func set_simulation_speed(value:float)->void:
	var next:=clampf(value,0.0,5.0) if is_finite(value) else 0.0
	if _simulation_speed==next:return
	_simulation_speed=next
	for actor in actors.values():
		if not is_instance_valid(actor):continue
		var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
		if player!=null:player.speed_scale=0.0 if _paused else _simulation_speed
var _arriving:Dictionary={}
var _entering:Dictionary={}
var _arrival_world
var _arrival_started_camp_id:=0
var _arrival_point:Array=[]
var _v1_enabled:=false
var _v1_people:Array=[]
var _v1_seed:=""
var _v1_tiers:Dictionary={}
var _v1_crowd:Dictionary={}
var _v1_meshes:Dictionary={}
var _v1_mesh_order:Array[String]=[]
var _v1_buckets:Dictionary={}
var _v1_bucket_signatures:Dictionary={}
var _v1_crowd_count:=0
var _v1_crowd_triangles:=0
var _v1_far_label:Label3D
var _v1_fallback:MultiMeshInstance3D
var _v1_fallback_mesh:ArrayMesh
var _tearing_down:=false
var _v1_fallback_indices:Array=[]
var _v1_fallback_transforms:Array=[]
var _v1_desired_individuals:=0
var _v1_desired_crowd:=0
var _thermal_markers:Dictionary={}
var _thermal_pool:Array[Sprite3D]=[]
var _status_icons:=StatusIcons.new()

## Only the V1 virtual world entry calls this. Legacy scenes retain their
## original 138-model registry and original independent R1 presentation.
func enable_v1()->bool:
	if _camp_id!=0:return false
	if _v1_enabled:return resolver.valid and resolver.v1_mode
	if not resolver.load_v1_catalog():return false
	_v1_enabled=true
	return true

func v1_metrics()->Dictionary:
	var budget:Dictionary=presenter.active_budget(true)
	var allocated:Dictionary=presenter.active_budget()
	return {"work_prop_count":_work_props.size(),"work_prop_triangles":_work_props.size()*24,"v1_enabled":_v1_enabled,"individual_actors":budget.actors,"individual_close":budget.close,"individual_triangles":budget.triangles,"individual_allocated_actors":allocated.actors,"individual_allocated_close":allocated.close,"individual_allocated_triangles":allocated.triangles,"crowd_instances":_v1_crowd_count,"crowd_triangles":_v1_crowd_triangles,"crowd_buckets":_v1_buckets.size(),"crowd_meshes":_v1_meshes.size(),"fallback_instances":_v1_fallback_indices.size(),"fallback_triangles":_v1_fallback_indices.size()*72,"desired_individuals":_v1_desired_individuals,"desired_crowd":_v1_desired_crowd,"visible_total":int(budget.actors)+_v1_crowd_count+_v1_fallback_indices.size()}

## Inspect only currently rendered individuals or actual visible crowd
## instances. This is presentation metadata; no new resident or action.
func inspection_candidates()->Array:
	var result:Array=[]
	for index in actors:
		var actor:Node3D=actors[index]
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion() or index>=_recipes.size():continue
		var recipe:Dictionary=_recipes[index]
		var mesh:=actor.find_child(str(recipe.lod.visible_mesh),true,false) as MeshInstance3D
		if mesh==null or mesh.mesh==null or not mesh.is_visible_in_tree():continue
		result.append(_inspection_row(recipe,mesh.mesh.get_aabb(),mesh.global_transform))
	for key in _v1_buckets:
		var bucket:MultiMeshInstance3D=_v1_buckets[key]
		if not is_instance_valid(bucket) or not bucket.is_visible_in_tree() or bucket.multimesh==null:continue
		var indices:Array=bucket.get_meta("resident_indices",[])
		# Exact CPU-side transforms already published to this bucket. Avoid
		# a renderer read-back and never inspect unused capacity slots.
		var transforms:Array=_v1_bucket_signatures.get(key,[])
		var visible:int=bucket.multimesh.visible_instance_count
		if visible<0:visible=bucket.multimesh.instance_count
		for i in mini(visible,mini(indices.size(),transforms.size())):
			var recipe:Dictionary=_v1_crowd.get(indices[i],{})
			if recipe.is_empty():continue
			var row:=_inspection_row(recipe,bucket.multimesh.mesh.get_aabb(),bucket.global_transform*transforms[i])
			row.observed["Representation"]="Exact batched rest pose"
			result.append(row)
	# Temporary low-poly silhouettes are explicitly identified as such;
	# they retain only the already admitted, live resident identity.
	if is_instance_valid(_v1_fallback) and _v1_fallback.visible and _v1_fallback.multimesh!=null:
		for i in mini(_v1_fallback_indices.size(),_v1_fallback_transforms.size()):
			var index:int=_v1_fallback_indices[i]
			if index>=_recipes.size() or not _recipes[index].get("ok",false):continue
			var row:=_inspection_row(_recipes[index],_v1_fallback.multimesh.mesh.get_aabb(),_v1_fallback.global_transform*_v1_fallback_transforms[i])
			row.observed["Render tier"]="Temporary silhouette"
			row.observed["Presentation"]="Existing resident; exact appearance loading or temporarily unavailable."
			result.append(row)
	return result

## Bounded read-only lookup for a camera following an existing resident ID.
## Retiring an R0/R1 actor or switching to a crowd bucket must not change identity.
func follow_sample(entity_id:String)->Dictionary:
	if entity_id.is_empty():return {}
	for i in mini(_recipes.size(),_targets.size()):
		var recipe:Dictionary=_recipes[i]
		if str(recipe.get("entity_id",""))!=entity_id:continue
		var pos:Vector3=_targets[i].pos
		if actors.has(i) and is_instance_valid(actors[i]) and not actors[i].is_queued_for_deletion():pos=actors[i].position
		var activity:="At settlement · no active search route"
		if _arriving.has(i):activity="Arriving at settlement"
		elif _travel.has(i):
			var route:Dictionary=_travel[i]
			if route.get("kind","")=="construction":activity="Delivering construction supplies" if not _current_work_payload(i).is_empty() else "Collecting construction supplies"
			elif int(route.leg)>=route.stops.size()-1:activity="Returning from wilderness search"
			elif float(route.wait)>0:activity="At search stop"
			else:activity="Travelling on wilderness search"
		elif _construction_rows.has(i):
			var kind:=str(_construction_rows[i].action)
			activity="Construction work" if kind=="build" else "Repairing building" if kind=="repair" else "Construction supply shift"
		return {"position":pos,"name":str(recipe.get("display_name",entity_id)),"activity":activity}
	return {}

func _inspection_row(recipe:Dictionary,bounds:AABB,transform:Transform3D)->Dictionary:
	var observed:Dictionary={"Resident ID":str(recipe.entity_id),"Life stage":str(recipe.visual_stage),"Sex":str(recipe.sex),"Render tier":str(recipe.tier),"Presentation":"Physical appearance of an existing resident; visual activity is not an autonomous task report."}
	if not str(recipe.display_name).is_empty():observed["Name"]=str(recipe.display_name)
	return {"id":str(recipe.entity_id),"asset":str(recipe.asset_id),"kind":"citizen","bounds":bounds,"transform":transform,"observed":observed}

func _v1_mesh_key(recipe:Dictionary)->String:
	return str(recipe.lod.path)+"|"+str(recipe.lod.visible_mesh)

func _v1_forget_bucket(key:String)->void:
	if _v1_buckets.has(key):
		var node:MultiMeshInstance3D=_v1_buckets[key]
		node.hide()
		# Remove retired GPU buckets from the active scene immediately; queue_free
		# alone leaves a stale visible-count node until the next frame.
		if not _tearing_down and node.get_parent()==self:remove_child(node)
		node.queue_free();_v1_buckets.erase(key)
	_v1_bucket_signatures.erase(key)

func _v1_clear_buckets()->void:
	for key in _v1_buckets.keys():_v1_forget_bucket(str(key))
	_v1_crowd_count=0;_v1_crowd_triangles=0

## Extract a single verified rest-pose mesh from the exact imported R2 actor.
## Bone/weight channels are omitted in the static ArrayMesh only. The original
## rig and authored poses remain unchanged in the GLB and close actor path.
func _v1_prepare_static(recipe:Dictionary)->bool:
	_static_retryable=false
	var key:=_v1_mesh_key(recipe)
	if _v1_meshes.has(key):return true
	if _v1_meshes.size()>=V1_CROWD_CACHE_LIMIT:
		var needed:Dictionary={}
		for candidate in _v1_crowd.values():needed[_v1_mesh_key(candidate)]=true
		var evict:=""
		for old in _v1_mesh_order:
			if not needed.has(old):evict=old;break
		if evict.is_empty():_static_retryable=true;return false
		_v1_meshes.erase(evict);_v1_mesh_order.erase(evict)
	var rest_recipe:=recipe.duplicate(true)
	rest_recipe.scale=Vector3.ONE
	rest_recipe.cloth_materials=[]
	rest_recipe.lod.animations=[] # static rest pose never copies rig animation clips
	var loaded:=presenter.instantiate_ready(rest_recipe)
	if not loaded.ok:
		_static_retryable=loaded.get("reason","") in ["Active citizen render budget reached","Pack is not ready"]
		return false
	var actor:Node3D=loaded.actor
	var source:MeshInstance3D=null
	var stack:Array[Node]=[actor]
	while not stack.is_empty():
		var node:Node=stack.pop_back()
		if node is MeshInstance3D and node.visible and node.mesh!=null:
			if source!=null:actor.free();return false
			source=node
		for child in node.get_children():stack.append(child)
	if source==null or not source.mesh is ArrayMesh:actor.free();return false
	var local:=Transform3D.IDENTITY
	var current:Node=source
	# Actor-local transform, including imported skeleton root basis. No world
	# position or current animation is sampled to build the reusable static mesh.
	while current!=actor:
		if current is Node3D:local=current.transform*local
		current=current.get_parent()
	local=actor.transform*local
	var mesh:=ArrayMesh.new()
	var triangles:=0
	for surface in source.mesh.get_surface_count():
		var arrays:Array=source.mesh.surface_get_arrays(surface)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var count:=indices.size() if not indices.is_empty() else vertices.size()
		if count<=0 or count%3!=0:actor.free();return false
		triangles+=count/3
		arrays[Mesh.ARRAY_BONES]=null
		arrays[Mesh.ARRAY_WEIGHTS]=null
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(mesh.get_surface_count()-1,source.mesh.surface_get_material(surface))
	actor.free()
	var static_limit:=Resolver.V1_R2_TRIANGLES if _v1_enabled else Resolver.R1_TRIANGLES
	if triangles!=int(recipe.lod.triangles) or triangles>static_limit:return false
	_v1_meshes[key]={"mesh":mesh,"transform":local,"triangles":triangles}
	_v1_mesh_order.append(key)
	return true

## Each bucket contains one exact asset mesh and material set, within 128 m
## sectors. Only desired, already-loaded static crowd rows are rendered.
func _v1_sync_crowd()->void:
	var groups:Dictionary={}
	var keys:Array=_v1_crowd.keys();keys.sort()
	for index in keys:
		if index>=_targets.size():continue
		var recipe:Dictionary=_v1_crowd[index]
		var mesh_key:=_v1_mesh_key(recipe)
		if not _v1_meshes.has(mesh_key):continue
		var target:Dictionary=_targets[index]
		var pos:Vector3=target.pos
		var sector:=Vector2i(floori(pos.x/V1_SECTOR_M),floori(pos.z/V1_SECTOR_M))
		var key:=mesh_key+"|%d:%d"%[sector.x,sector.y]
		if not groups.has(key):groups[key]={"mesh_key":mesh_key,"rows":[]}
		var basis:=Basis(Vector3.UP,float(target.angle)).scaled(recipe.scale)
		var local:Transform3D=_v1_meshes[mesh_key].transform
		groups[key].rows.append({"index":index,"transform":Transform3D(basis,pos)*local})
	for key in _v1_buckets.keys():
		if not groups.has(key):_v1_forget_bucket(str(key))
	_v1_crowd_count=0;_v1_crowd_triangles=0
	for key in groups:
		var group:Dictionary=groups[key]
		var data:Dictionary=_v1_meshes[group.mesh_key]
		var mesh:ArrayMesh=data.mesh
		var transforms:Array=[]
		for row in group.rows:transforms.append(row.transform)
		_v1_crowd_count+=transforms.size();_v1_crowd_triangles+=transforms.size()*int(data.triangles)
		var indices:Array=group.rows.map(func(row):return row.index)
		if _v1_bucket_signatures.get(key,[])==transforms and _v1_buckets.has(key):
			_v1_buckets[key].set_meta("resident_indices",indices)
			continue
		var node:MultiMeshInstance3D
		if _v1_buckets.has(key):node=_v1_buckets[key]
		else:
			node=MultiMeshInstance3D.new();node.name="CitizenCrowdBucket";node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(node);_v1_buckets[key]=node
		# Keep the existing GPU transform buffer for changing crowd positions.
		# A power-of-two capacity with shrink hysteresis admits no more than
		# four slots per current visible instance (64 citizens globally).
		var mm:MultiMesh=node.multimesh
		var needed:=transforms.size()
		if mm==null or mm.mesh!=mesh or mm.instance_count<needed or mm.instance_count>=needed*4:
			var capacity:=1
			while capacity<needed:capacity*=2
			mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh
			mm.instance_count=capacity
			node.multimesh=mm
		mm.visible_instance_count=needed
		var bounds:=AABB()
		for i in transforms.size():
			var xform:Transform3D=transforms[i]
			mm.set_instance_transform(i,xform)
			var aabb:=xform*mesh.get_aabb()
			bounds=aabb if i==0 else bounds.merge(aabb)
		mm.custom_aabb=bounds.grow(.1)
		node.set_meta("resident_indices",indices)
		_v1_bucket_signatures[key]=transforms
		node.show()

func _v1_marker(count:int,zoom:float,focus:Vector3)->void:
	if _v1_far_label==null:
		_v1_far_label=Label3D.new();_v1_far_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		_v1_far_label.font_size=32;_v1_far_label.outline_size=5
		_v1_far_label.no_depth_test=false
		add_child(_v1_far_label)
	_v1_far_label.visible=count>0 and fire!=null and fire.position.distance_to(focus)<=8000.0
	if _v1_far_label.visible:
		_v1_far_label.position=fire.position+Vector3(0,maxf(3.0,zoom*.015),0)
		_v1_far_label.pixel_size=maxf(.015,zoom*.0009)
		_v1_far_label.text="%d residents"%count

# One bounded shared mesh only while the genuine tier has not loaded.
# No live resident is silently dropped or substituted with someone else's art.
func _v1_make_fallback(needed:int)->void:
	if not is_instance_valid(_v1_fallback):
		_v1_fallback=MultiMeshInstance3D.new();_v1_fallback.name="CitizenLoadingSilhouettes";_v1_fallback.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_v1_fallback)
	if _v1_fallback_mesh==null:_v1_build_fallback_mesh()
	var mm:MultiMesh=_v1_fallback.multimesh
	if mm==null or mm.instance_count<needed or mm.instance_count>=needed*4:
		var capacity:=1
		while capacity<needed:capacity*=2
		mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=_v1_fallback_mesh
		mm.instance_count=capacity;mm.visible_instance_count=0
		_v1_fallback.multimesh=mm

func _v1_release_fallback()->void:
	if not is_instance_valid(_v1_fallback):return
	_v1_fallback.hide()
	if not _tearing_down and _v1_fallback.get_parent()==self:remove_child(_v1_fallback)
	_v1_fallback.queue_free();_v1_fallback=null

func _v1_build_fallback_mesh()->void:
	# A simple neutral standing silhouette made of six low-poly boxes.
	# Geometry is original placeholder art, not a claimed exact GLB.
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for box in [[Vector3(0,1.1,0),Vector3(.38,.56,.24),Color("#648c88")],[Vector3(0,1.58,0),Vector3(.25,.28,.25),Color("#d4b79a")],[Vector3(-.105,.39,0),Vector3(.17,.76,.23),Color("#4e5760")],[Vector3(.105,.39,0),Vector3(.17,.76,.23),Color("#4e5760")],[Vector3(-.28,1.04,0),Vector3(.15,.57,.19),Color("#648c88")],[Vector3(.28,1.04,0),Vector3(.15,.57,.19),Color("#648c88")]]:
		var center:Vector3=box[0];var half:Vector3=box[1]*.5
		var corners:Array[Vector3]=[]
		for z in [-1,1]:
			for y in [-1,1]:
				for x in [-1,1]:corners.append(center+Vector3(x*half.x,y*half.y,z*half.z))
		for face in [[0,1,3,0,3,2],[4,6,7,4,7,5],[0,2,6,0,6,4],[1,5,7,1,7,3],[0,4,5,0,5,1],[2,3,7,2,7,6]]:
			for corner in face:surface.set_color(box[2]);surface.add_vertex(corners[corner])
	surface.generate_normals()
	_v1_fallback_mesh=surface.commit()
	var material:=StandardMaterial3D.new();material.vertex_color_use_as_albedo=true;material.roughness=.95;material.cull_mode=BaseMaterial3D.CULL_DISABLED
	_v1_fallback_mesh.surface_set_material(0,material)

func _v1_sync_fallback()->void:
	var indices:Array=[]
	var transforms:Array=[]
	for index in _v1_tiers:
		if index>=_targets.size() or index>=_recipes.size() or not _recipes[index].get("ok",false):continue
		if actors.has(index) and is_instance_valid(actors[index]) and not actors[index].is_queued_for_deletion():continue
		var recipe:Dictionary=_recipes[index]
		if _v1_crowd.has(index) and _v1_meshes.has(_v1_mesh_key(recipe)):continue
		var target:Dictionary=_targets[index]
		var height:=.66 if recipe.visual_stage in ["infant","young-child","child"] else .84 if recipe.visual_stage=="adolescent" else 1.0
		indices.append(index)
		transforms.append(Transform3D(Basis(Vector3.UP,float(target.angle)).scaled(Vector3.ONE*height),target.pos))
	if indices==_v1_fallback_indices and transforms==_v1_fallback_transforms:return
	_v1_fallback_indices=indices;_v1_fallback_transforms=transforms
	if indices.is_empty():
		_v1_release_fallback()
		return
	_v1_make_fallback(indices.size())
	var mm:MultiMesh=_v1_fallback.multimesh
	var bounds:=AABB()
	for i in transforms.size():
		mm.set_instance_transform(i,transforms[i])
		var extent:AABB=transforms[i]*mm.mesh.get_aabb()
		bounds=extent if i==0 else bounds.merge(extent)
	mm.custom_aabb=bounds.grow(.1);mm.visible_instance_count=indices.size()
	_v1_fallback.show()

func _retry_ready(index:int)->bool:
	return not _failed.has(index) and int(_retry_at.get(index,0))<=Time.get_ticks_msec()

func _defer_retry(index:int,load_error:bool=false)->void:
	if load_error:
		_load_failures[index]=int(_load_failures.get(index,0))+1
		if int(_load_failures[index])>=3:_failed[index]=true;return
	_retry_at[index]=Time.get_ticks_msec()+V1_RETRY_DELAY_MSEC

func _ranked_actor_candidates(focus:Vector3,zoom:float,selected_id:String,quality:String)->Array:
	var near:Array=[]
	for i in mini(_targets.size(),V1_INSTANCE_CAP):
		var d:float=_targets[i].pos.distance_to(focus)
		if zoom>215.0 or d>LIMIT_M:continue
		# Keep real nearby named work visible in Performance mode. Without
		# this guard the 12 nearest idle residents can hide a single actual
		# delivery even when the material carrier is moving in the same view.
		# An unproved or already completed shift is never promoted.
		var work:=false
		if quality=="low" and zoom<=130.0 and d<=80.0 and _construction_rows.has(i):
			var action:String=_construction_rows[i].action
			work=action in ["build","repair"] or (action=="collect" and _travel.has(i) and _travel[i].get("kind","")=="construction")
		near.append({"index":i,"distance":d,"selected":str(_recipes[i].get("entity_id",""))==selected_id,"work":work})
	# The player's selected citizen always wins; work promotion does not
	# expand the fixed animated/close budgets or alter any actual owner.
	near.sort_custom(func(a,b):return a.selected if a.selected!=b.selected else a.work if a.work!=b.work else a.distance<b.distance if a.distance!=b.distance else a.index<b.index)
	return near

func _v1_refresh(focus:Vector3,zoom:float,paused:bool,selected_id:String="",quality:String="balanced")->void:
	var near:=_ranked_actor_candidates(focus,zoom,selected_id,quality)
	var individual:Dictionary={}
	var close:Dictionary={}
	var max_animated:=V1_PERFORMANCE_ANIMATED_LIMIT if quality=="low" else V1_INSTANCE_CAP
	for j in mini(near.size(),max_animated):
		var row:Dictionary=near[j];individual[row.index]=true
		if _v1_enabled and zoom<=V1_CLOSE_ZOOM and row.distance<=V1_CLOSE_M and close.size()<V1_CLOSE_LIMIT:close[row.index]=true
	_v1_desired_individuals=0;_v1_desired_crowd=0
	_v1_crowd.clear()
	var far_count:=0
	for i in mini(_targets.size(),V1_INSTANCE_CAP):
		var target:Dictionary=_targets[i]
		var d:float=target.pos.distance_to(focus)
		var tier:=""
		if close.has(i):tier="R0"
		elif individual.has(i):tier="R1"
		elif _v1_enabled and zoom<=V1_CROWD_ZOOM and d<=V1_CROWD_DISTANCE:tier="R2"
		elif not _v1_enabled and quality=="low" and zoom<=215.0 and d<=LIMIT_M:tier="R1S"
		if tier.is_empty():
			far_count+=1;_entering.erase(i);_v1_tiers.erase(i)
			_retry_at.erase(i);_load_failures.erase(i)
			if actors.has(i):_retire(i)
			continue
		if _v1_tiers.get(i,"")!=tier:
			if actors.has(i):_retire(i)
			if i<_v1_people.size():_recipes[i]=resolver.resolve(_v1_people[i],_v1_seed,"R1" if tier=="R1S" else tier)
			_v1_tiers[i]=tier;_failed.erase(i);_retry_at.erase(i);_load_failures.erase(i)
		var recipe:Dictionary=_recipes[i]
		if not recipe.get("ok",false):far_count+=1;continue
		if tier in ["R2","R1S"]:
			_v1_desired_crowd+=1
			_entering.erase(i);_v1_crowd[i]=recipe
			if actors.has(i):_retire(i)
			if _v1_meshes.has(_v1_mesh_key(recipe)):_failed.erase(i);_retry_at.erase(i)
			elif _retry_ready(i):_queue.append(i)
		else:
			_v1_desired_individuals+=1
			if actors.has(i):
				var actor:Node3D=actors[i]
				if not _arriving.has(i):actor.position=target.pos
				actor.rotation.y=target.angle
				var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
				if player!=null:player.speed_scale=0.0 if paused else _simulation_speed
			elif _retry_ready(i):_queue.append(i)
	# Selected individual before other queued appearance loads.
	if not selected_id.is_empty():
		for i in _queue:
			if str(_recipes[i].get("entity_id",""))==selected_id:
				_queue.erase(i);_queue.push_front(i);break
	_v1_sync_crowd()
	_v1_sync_fallback()
	if _v1_enabled:_v1_marker(far_count+_unrendered_residents+maxi(0,_targets.size()-V1_INSTANCE_CAP),zoom,focus)

static func _flag_triangle(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	var normal:Vector3=(c-a).cross(b-a).normalized()
	for point in [a,b,c]:
		mesh.set_normal(normal)
		mesh.set_color(tint)
		mesh.add_vertex(point)

static func _flag_quad(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,tint:Color)->void:
	_flag_triangle(mesh,a,b,c,tint)
	_flag_triangle(mesh,a,c,d,tint)

func _make_fire()->void:
	fire=Node3D.new()
	fire.name="Campfire" # Historical node path; founding marker only.
	add_child(fire)
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Slim six-sided timber pole placed exactly at the chosen terrain point.
	# The lower end is flush with the terrain and no fire pit is created.
	var pole_color:=Color("#786044")
	for i in 6:
		var a:=TAU*float(i)/6.0
		var b:=TAU*float(i+1)/6.0
		var foot_a:=Vector3(cos(a)*.08,0,sin(a)*.08)
		var foot_b:=Vector3(cos(b)*.08,0,sin(b)*.08)
		var top_a:=Vector3(cos(a)*.054,3.05,sin(a)*.054)
		var top_b:=Vector3(cos(b)*.054,3.05,sin(b)*.054)
		_flag_quad(mesh,foot_a,top_a,top_b,foot_b,pole_color.lightened(float(i%3)*.055))
		_flag_triangle(mesh,Vector3.ZERO,foot_a,foot_b,pole_color)
		_flag_triangle(mesh,Vector3(0,3.05,0),top_b,top_a,pole_color)
	# Original gently rippled standard, distinctive cream hoist and ochre
	# tail. One double-sided surface with per-vertex colors; no transparency,
	# textures, extra materials, nodes, lights or animation allocations.
	var cloth:Array[Vector3]=[Vector3(.04,2.90,0),Vector3(.20,2.90,.035),Vector3(.86,2.85,.15),Vector3(1.48,2.81,-.07),Vector3(1.97,2.76,.07)]
	var base:Array[Vector3]=[Vector3(.04,1.70,0),Vector3(.20,1.70,.035),Vector3(.86,1.73,.15),Vector3(1.48,1.77,-.07),Vector3(1.97,1.82,.07)]
	var colors:Array[Color]=[Color("#e9d1a2"),Color("#28796d"),Color("#246a62"),Color("#cfac65")]
	for i in 4:
		_flag_quad(mesh,base[i],cloth[i],cloth[i+1],base[i+1],colors[i])
	# Contrasting diamond emblem, duplicated on both faces of a single flat
	# cloth strip. The cloth is planar inside that strip; small depth offset
	# keeps the emblem entirely independent of the fixed lighting angle.
	for side:float in [-1.0,1.0]:
		var axis:=Vector3(.62,-.04,-.22)
		var emblem_center:Vector3=(cloth[2]+base[3])*.5+Vector3(0,0,.012*side)
		var offset:=axis.normalized()*.22
		var upper:=emblem_center+Vector3(0,.33,0)
		var lower:=emblem_center-Vector3(0,.33,0)
		_flag_quad(mesh,upper,emblem_center+offset,lower,emblem_center-offset,Color("#efdbb0"))
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.roughness=.92
	mesh.set_material(material)
	_founding_flag=MeshInstance3D.new()
	_founding_flag.name="SettlementFlag"
	_founding_flag.mesh=mesh.commit()
	_founding_flag.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.add_child(_founding_flag)

# Bounded read-only runtime evidence for both Godot and Android smoke tests.
# Count real geometry and child nodes, not a constant courtesy flag.
func founding_flag_report()->Dictionary:
	if not is_instance_valid(fire) or not is_instance_valid(_founding_flag) or _founding_flag.mesh==null:return {}
	var lights:=fire.find_children("*","Light3D",true,false).size()
	return {"fire":fire.is_visible_in_tree(),"flag_meshes":fire.find_children("*","MeshInstance3D",true,false).size(),
		"flag_triangles":int(_founding_flag.mesh.get_faces().size()/3),"firelight":lights>0}

func preview_fire(at:Vector3,valid:bool,_zoom:float)->void:
	if fire==null:_make_fire()
	fire.position=at
	fire.visible=valid
	_paused=true

# An opening walk is presentation only. Never replay it after loading a
# checkpoint, returning from far zoom, or switching to a different anchor.
func begin_arrival(w,camp,owner,focus:Vector3,zoom:float,quality:String="balanced")->void:
	if camp==null or camp.get_instance_id()==_arrival_started_camp_id:return
	refresh(w,camp,owner,focus,zoom,false,null,null,{},{},"",quality)
	# Exactly once for a real camp object. Resetting render actors because
	# ages, deaths, zoom or origin changed cannot replay the introduction.
	if _camp_id!=camp.get_instance_id():return
	_arrival_started_camp_id=_camp_id
	_arrival_world=w
	_arrival_point=camp.point
	for i in _queue:_entering[i]=true

func _start_walk(index:int,actor:Node3D,clips:Dictionary)->void:
	if not _entering.erase(index) or _paused or not clips.has("walk"):return
	# Build one short approach per spawned actor, inside the surveyed area.
	# Skip the walk if either sample crosses the shoreline or a steep ledge.
	var angle:=float(index)*2.39996323
	var path:Array[Vector3]=[actor.position]
	for fraction in [.5,1.0]:
		var distance:=lerpf(2.6+.16*index,8.8,fraction)
		var point:Array=_arrival_world.geodesic(_arrival_point[0],_arrival_point[1],cos(angle)*distance,sin(angle)*distance)
		if _arrival_world.sample(point[0],point[1],0).water!="none":return
		var pos:=_ground(_arrival_world,point)
		if absf(pos.y-path.back().y)>pos.distance_to(path.back())*.3:return
		path.append(pos)
	var player:AnimationPlayer=actor.get_node("CitizenMotion")
	player.play(clips.walk)
	player.seek(player.current_animation_length*fmod(index*.381966,1.0),true)
	actor.position=path[2]
	_arriving[index]={"path":path,"progress":0.0,"idle":clips.idle,"duration":maxf(.5,path[2].distance_to(path[0])/1.35)}

func _advance_walks(delta:float)->void:
	if _paused or _arriving.is_empty():return
	for index in _arriving.keys():
		var walk:Dictionary=_arriving[index]
		var actor:Node3D=actors[index]
		walk.progress=minf(1.0,walk.progress+delta/walk.duration)
		var t:float=walk.progress*2.0
		var segment:=mini(1,int(t))
		actor.position=walk.path[2-segment].lerp(walk.path[1-segment],t-segment)
		if walk.progress>=1.0:
			actor.get_node("CitizenMotion").play(walk.idle,.18)
			_arriving.erase(index)

func _end_arrival()->void:
	for index in _arriving:
		var actor:Node3D=actors.get(index)
		if not is_instance_valid(actor):continue
		# The approach walk is only presentation; settle the actual committed
		# target, not a frozen halfway transform, when this introduction ends.
		if index>=0 and index<_targets.size():
			actor.position=_targets[index].pos
			actor.rotation.y=_targets[index].angle
		var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
		if player!=null:
			player.play(str(_arriving[index].idle))
			player.speed_scale=0.0 if _paused else _simulation_speed
	_arriving.clear()
	_entering.clear()
	_arrival_world=null
	_arrival_point=[]

# A shift owns its outcome. These paths only move the existing resident
# models. Terrain sampling is bounded even when every display slot is busy.
var _travel:Dictionary={}
var _motion:Dictionary={}
var _seen_shift:Dictionary={}
var _construction_rows:Dictionary={}
var _work_seen:Dictionary={}
var _work_props:Dictionary={}
var _travel_world
var _sample_cursor:=0
const SEARCH_SAMPLES_PER_FRAME:=8

func _travel_clip(i:int,moving:bool)->void:
	if not actors.has(i) or not _motion.has(i):return
	var player:AnimationPlayer=actors[i].get_node_or_null("CitizenMotion")
	if player==null:return
	var clips:Dictionary=_motion[i]
	var key:="walk" if moving else "idle"
	var clip:=str(clips.get(key,clips.get("idle_rest_breathing","")))
	if not clip.is_empty() and player.current_animation!=clip:player.play(clip,.16)
	player.speed_scale=0.0 if _paused else _simulation_speed

func _clear_search_walks()->void:
	for i in _travel:
		if i<_targets.size():_targets[i]=_travel[i].home
		_travel_clip(i,false)
	_travel.clear()
	_travel_world=null

func sync_search_walks(w,people:Array,orders:Dictionary)->void:
	if orders.is_empty():return
	_travel_world=w
	for i in mini(people.size(),_targets.size()):
		var id:String=people[i].entity_id
		if not orders.has(id):continue
		var row:Dictionary=orders[id]
		if int(_seen_shift.get(id,-1))>=int(row.day):continue
		_seen_shift[id]=row.day
		_entering.erase(i);_arriving.erase(i)
		var home:Dictionary=_travel[i].home if _travel.has(i) else _targets[i].duplicate()
		var point:Array=row.point
		var angle:=i*2.39996323
		var offset:=1.2+0.65*sqrt(float(i))
		var dest:Array=w.geodesic(point[0],point[1],cos(angle)*offset,sin(angle)*offset)
		var stops:Array[Vector3]=[]
		for geo in [dest,row.get("via",[])]:
			if geo.is_empty():continue
			var xy:Array=w.local_xy(geo[0],geo[1])
			stops.append(Vector3(xy[0],0,xy[1]))
		stops.append(home.pos)
		_travel[i]={"home":home,"stops":stops,"leg":0,"wait":float(i%8)*.09,"moving":false,"next":_targets[i].pos}

func _advance_search_walks(delta:float)->void:
	if _paused or _travel.is_empty() or _travel_world==null:return
	var keys:=_travel.keys()
	var budget:=SEARCH_SAMPLES_PER_FRAME
	for k in keys.size():
		var i:int=keys[(k+_sample_cursor)%keys.size()]
		var route:Dictionary=_travel[i]
		if route.wait>0:
			route.wait-=delta
			_travel_clip(i,false)
			continue
		var t:Dictionary=_targets[i]
		var pos:Vector3=t.pos
		if pos.distance_to(route.next)<.01:
			var goal:Vector3=route.stops[route.leg]
			var direction:=Vector3(goal.x-pos.x,0,goal.z-pos.z)
			if direction.length()<.05:
				route.leg+=1
				route.wait=float(route.get("stop_wait",1.3))
				route.moving=false
				_travel_clip(i,false)
				if route.leg>=route.stops.size():
					_targets[i]=route.home
					_travel.erase(i)
					if actors.has(i):
						actors[i].position=route.home.pos
						actors[i].rotation.y=route.home.angle
				continue
			if budget<=0:continue
			budget-=1
			var step:=direction.limit_length(2.0)
			var dest:=pos+step
			var surface:Dictionary=_travel_world.local_sample(dest.x,dest.z,0)
			dest.y=float(surface.height)-_travel_world.anchor_height
			if surface.water!="none" or absf(dest.y-pos.y)>maxf(.45,step.length()*.55):
				# Never draw an animal handler walking across open water.
				route.leg=route.stops.size()-1
				if goal.is_equal_approx(route.home.pos):
					_targets[i]=route.home;_travel.erase(i);_travel_clip(i,false)
				continue
			route.next=dest
			route.moving=true
			t.angle=atan2(step.x,step.z)
		t.pos=pos.move_toward(route.next,delta*float(route.get("speed",1.45)))
		if actors.has(i):
			actors[i].position=t.pos;actors[i].rotation.y=t.angle
			_travel_clip(i,true)
	_sample_cursor=(_sample_cursor+SEARCH_SAMPLES_PER_FRAME)%keys.size()

# Actual named construction shift projection. Previous anonymous count-only
# worker markers are retained only for the legacy fixture adapter. A live city
# uses this map, including an empty map if no one performed construction.
func _valid_work_point(w,point:Variant)->bool:
	return point is Array and point.size()==2 and (point[0] is float or point[0] is int) and (point[1] is float or point[1] is int) and is_finite(float(point[0])) and is_finite(float(point[1])) and absf(float(point[0]))<=PI/2 and absf(float(point[1]))<=PI and (not w.has_method("valid_location") or w.valid_location(float(point[0]),float(point[1])))

# A material shift may receive several actual custody-source resource
# rows. Group rows from the same exact coordinate/site so mixed cargo does
# not invent extra trips, retaining every resource/count in the projection.
# The owner caps one shift to twenty-four stock units.
func _work_pickup_groups(w,raw:Variant)->Variant:
	if not raw is Array or raw.is_empty() or raw.size()>MAX_WORK_SOURCE_LEGS:return null
	var groups:Array=[]
	var total:=0
	for row in raw:
		if not row is Dictionary or not _valid_work_point(w,row.get("source")) or not row.get("site_id") is String or str(row.site_id).is_empty() or str(row.site_id).length()>96:return null
		if not row.get("resource") is String or str(row.resource).is_empty() or str(row.resource).length()>96:return null
		if not (row.get("units") is int or row.get("units") is float) or not is_finite(float(row.units)) or float(row.units)!=floorf(float(row.units)) or int(row.units)<=0:return null
		total+=int(row.units)
		if total>WORK_CARRY_LIMIT:return null
		var index:=-1
		for j in groups.size():
			if groups[j].site_id==row.site_id and groups[j].source==row.source:index=j;break
		if index<0:index=groups.size();groups.append({"site_id":str(row.site_id),"source":row.source.duplicate(),"resources":{},"units":0})
		var group:Dictionary=groups[index]
		group.units=int(group.units)+int(row.units)
		group.resources[row.resource]=int(group.resources.get(row.resource,0))+int(row.units)
	return groups

func _work_rows(w,people:Array,assignments:Dictionary,search_orders:Dictionary)->Dictionary:
	var result:Dictionary={}
	for i in mini(people.size(),V1_INSTANCE_CAP):
		var id:=str(people[i].entity_id)
		if not assignments.has(id):continue
		var row:Variant=assignments[id]
		if not row is Dictionary or row.get("action") not in ["collect","build","repair"] or not bool(row.get("site_open",true)) or not _valid_work_point(w,row.get("site")):continue
		if not (row.get("day") is int or row.get("day") is float) or not is_finite(float(row.day)) or int(row.day)<0:continue
		if search_orders.has(id) and int(search_orders[id].get("day",-1))>=int(row.day):continue
		var site:Array=row.site.duplicate()
		var source:Array=row.source.duplicate() if _valid_work_point(w,row.get("source")) else []
		var groups:Array=[]
		if row.action=="collect" and row.has("routes"):
			var picks:Variant=_work_pickup_groups(w,row.routes)
			# Fail closed for a malformed exact-source projection, rather
			# than inventing or using an unrelated source fallback.
			if picks==null:source=[]
			else:groups=picks;source=groups[0].source.duplicate()
		var radius:float=clampf(float(row.get("radius",2.2)),1.0,75.0)
		result[i]={"entity_id":id,"day":int(row.day),"site":site,"source":source,"pickup_groups":groups,"action":row.action,"radius":radius}
	return result

func _clear_work_prop(index:int,resume:bool=true)->void:
	if not _work_props.has(index):return
	var prop=_work_props[index]
	_work_props.erase(index)
	if is_instance_valid(prop):
		var old_action:String=prop.action
		prop.detach_pose()
		if resume and old_action in ["build","repair"] and actors.has(index):
			var player:=actors[index].get_node_or_null("CitizenMotion") as AnimationPlayer
			var clips:Dictionary=_motion.get(index,{})
			var clip:=str(clips.get("idle",clips.get("idle_rest_breathing","")))
			if player!=null and not clip.is_empty():player.play(clip,.12)

func _current_work_payload(index:int)->Dictionary:
	if not _travel.has(index):return {}
	var route:Dictionary=_travel[index]
	if route.get("kind","")!="construction":return {}
	var payloads:Array=route.get("payloads",[])
	var leg:int=int(route.get("leg",-1))
	return payloads[leg] if leg>=0 and leg<payloads.size() else {}

func _advance_construction_props(delta:float)->void:
	var kept:Dictionary={}
	var keys:Array=_construction_rows.keys();keys.sort()
	for i in keys:
		if kept.size()>=WORK_PROP_LIMIT:break
		if not actors.has(i):continue
		var actor:Node3D=actors[i]
		if not is_instance_valid(actor) or not actor.is_visible_in_tree() or actor.is_queued_for_deletion():continue
		var row:Dictionary=_construction_rows[i]
		var action:String=row.action
		var payload:Dictionary=_current_work_payload(i) if action=="collect" else {}
		if action=="collect" and payload.is_empty():continue
		# No fictitious hammer from an interrupted or merely offered worker.
		if action!="collect" and _travel.has(i):continue
		if _work_props.has(i) and (_work_props[i].action!=action or _work_props[i].payload!=payload):_clear_work_prop(i)
		if not _work_props.has(i):
			var prop:=WorkerProp.new()
			if not prop.attach(actor,action,payload):prop.free();continue
			_work_props[i]=prop
		_work_props[i].pose(0.0 if _paused else delta)
		kept[i]=true
	for i in _work_props.keys():
		if not kept.has(i):_clear_work_prop(i)

func _sync_construction_routes(w,named:Dictionary)->void:
	# A delivery is a bounded visual rendering of completed named material
	# transfers, not a second stock move. Every carrying segment originates
	# at its real paid source; between sources the worker carries nothing.
	# The existing terrain-aware walking code handles shoreline and slope.
	_construction_rows=named
	var kept:Dictionary={}
	for i in named:
		var row:Dictionary=named[i]
		var id:String=row.entity_id
		var groups:Array=row.get("pickup_groups",[])
		var signature:Array=[row.day,row.action,row.site,row.source,groups]
		var prior:Array=_work_seen.get(id,[])
		if prior==signature:kept[id]=signature;continue
		if _travel.has(i):
			if _travel[i].get("kind","")=="construction":
				# Faster days may publish a new real shift before a long
				# cosmetic route finishes. Drop only that old presentation,
				# clear its prop, and start the new proved source exactly once.
				if i<_targets.size():_targets[i]=_travel[i].home
				_travel.erase(i);_clear_work_prop(i);_travel_clip(i,false)
			else:
				# Never override a real search presentation. Also do not
				# mark the new construction shift seen until it can start.
				if not prior.is_empty():kept[id]=prior
				continue
		# Mark a deliberate no-route visual decision once; unknown/unreachable
		# source does not keep generating attempted paths each refresh.
		kept[id]=signature
		if row.action!="collect" or row.source.is_empty() or i>=_targets.size():continue
		# Legacy/old starter owners prove a source and shift, but do not
		# identify individual resource quantities. Represent a neutral bundle.
		if groups.is_empty():groups=[{"source":row.source,"site_id":"","resources":{},"units":0}]
		var home:Dictionary=_targets[i].duplicate()
		var route_goal:Vector3=home.pos
		var first:=Vector3.ZERO
		var stops:Array[Vector3]=[]
		var payloads:Array[Dictionary]=[]
		var length:=0.0
		for group in groups:
			var source:Array=group.source
			var dist:float=w.distance_m(float(source[0]),float(source[1]),float(row.site[0]),float(row.site[1]))
			if dist<=.5 or dist>160.0 or w.sample(float(source[0]),float(source[1]),0).get("water","none")!="none":continue
			var ground:=_ground(w,source)
			if stops.is_empty():first=ground
			else:
				stops.append(ground);payloads.append({})
				length+=route_goal.distance_to(ground)
			stops.append(route_goal);payloads.append(group.duplicate(true))
			length+=ground.distance_to(route_goal)
		if stops.is_empty():continue
		_travel_world=w
		_targets[i]={"pos":first,"angle":home.angle}
		if actors.has(i):actors[i].position=first
		# A day is compressed time in the city sim; show nearby committed
		# material legs inside a reasonable base-time window when practical.
		# Stretch/longer routes remain capped and terrain samples budgeted.
		_travel[i]={"kind":"construction","home":home,"stops":stops,"payloads":payloads,"leg":0,"wait":float(i%8)*.07,"stop_wait":minf(.6,1.0/maxf(1.0,float(stops.size()))),"speed":clampf(length/4.0,1.45,12.0),"moving":false,"next":first}
	_work_seen=kept


# Pooled texture pictograms follow the actual mesh bounds. The bounded
# refresh projects candidates into screen space; no per-frame text layout.
func _release_thermal_marker(index:int)->void:
	var marker:Sprite3D=_thermal_markers.get(index)
	_thermal_markers.erase(index)
	if is_instance_valid(marker):
		marker.hide()
		if marker.get_parent()!=self:marker.reparent(self,false)
		marker.remove_meta("resident_id")
		marker.remove_meta("status")

func _thermal_icon_from_pool()->Sprite3D:
	for marker in _thermal_pool:
		if is_instance_valid(marker) and marker.get_parent()==self and not marker.visible:return marker
	if _thermal_pool.size()>=THERMAL_MARKER_LIMIT:return null
	var marker:=Sprite3D.new()
	marker.name="CitizenNeedIcon"
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.fixed_size=true
	marker.pixel_size=THERMAL_MARKER_PIXEL_SIZE
	marker.no_depth_test=false
	marker.double_sided=true
	marker.shaded=false
	marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marker.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	marker.hide()
	add_child(marker);_thermal_pool.append(marker)
	return marker

func thermal_indicator_count()->int:return _thermal_markers.size()

func _status_head(actor:Node3D,index:int)->Variant:
	# Cache actor-local mesh head once until this actor is retired. This
	# accounts for children and authored mesh bounds rather than adult guesses.
	if actor.has_meta("need_icon_head"):return actor.get_meta("need_icon_head")
	var mesh:=actor.find_child(str(_recipes[index].lod.visible_mesh),true,false) as MeshInstance3D
	if mesh==null or mesh.mesh==null or not mesh.is_visible_in_tree():return null
	var bounds:AABB=(actor.global_transform.affine_inverse()*mesh.global_transform)*mesh.mesh.get_aabb()
	var head:=Vector3(bounds.get_center().x,maxf(.2,bounds.end.y)+.22,bounds.get_center().z)
	actor.set_meta("need_icon_head",head)
	return head

func _sync_thermal_indicators(people:Array,focus:Vector3,zoom:float,selected_id:String="")->void:
	var candidates:Array=[]
	var viewport:=get_viewport()
	var camera:Camera3D=viewport.get_camera_3d() if viewport!=null else null
	var screen:Rect2=viewport.get_visible_rect() if viewport!=null else Rect2()
	if zoom<=THERMAL_MARKER_ZOOM:
		for index in actors:
			if index>=people.size() or index>=_recipes.size():continue
			var row:Dictionary=people[index]
			var feels:=str(row.get("thermal_feels","comfortable"))
			var need:=str(row.get("need_alert",""))
			var priority:int={"thirst":4,"hunger":3,"illness":2,"injury":2}.get(need,0)
			var status:=need if priority>0 else feels
			if priority==0 and feels not in ["cold","hot","mixed"]:continue
			var actor:Node3D=actors[index]
			if not is_instance_valid(actor) or actor.is_queued_for_deletion() or not actor.is_visible_in_tree():continue
			if str(_recipes[index].get("tier","")) not in ["R0","R1"]:continue
			var dist:=actor.position.distance_squared_to(focus)
			if dist>THERMAL_MARKER_DISTANCE*THERMAL_MARKER_DISTANCE:continue
			var head:Variant=_status_head(actor,index)
			if not head is Vector3:continue
			var pixel:=Vector2.ZERO
			if camera!=null:
				var global_head:Vector3=actor.to_global(head)
				if camera.is_position_behind(global_head):continue
				pixel=camera.unproject_position(global_head)
				if not screen.grow(-THERMAL_MARKER_SCREEN_SIZE*.5).has_point(pixel):continue
			candidates.append({"index":index,"distance":dist,"status":status,"priority":priority,"id":str(row.entity_id),"selected":str(row.entity_id)==selected_id,"head":head,"screen":pixel})
	candidates.sort_custom(func(a,b):return a.priority>b.priority if a.priority!=b.priority else a.selected if a.selected!=b.selected else a.distance<b.distance if a.distance!=b.distance else a.id<b.id)
	var selected:Array=[]
	for row in candidates:
		if selected.size()>=THERMAL_MARKER_LIMIT:break
		if camera!=null and selected.any(func(other):return other.screen.distance_squared_to(row.screen)<THERMAL_MARKER_SCREEN_GAP*THERMAL_MARKER_SCREEN_GAP):continue
		selected.append(row)
	var desired:Dictionary={}
	for row in selected:desired[row.index]=row
	for index in _thermal_markers.keys():
		if not desired.has(index):_release_thermal_marker(index)
	# Constant physical-size aim for perspective camera. Actual depth test
	# remains enabled; occluded icons never draw through walls/terrain.
	var size_factor:=THERMAL_MARKER_PIXEL_SIZE
	if camera!=null and camera.projection==Camera3D.PROJECTION_PERSPECTIVE:
		var span:=screen.size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else screen.size.x
		if span>0:
			size_factor=THERMAL_MARKER_SCREEN_SIZE*2.0*tan(deg_to_rad(camera.fov)*.5)/(span*float(StatusIcons.ICON_SIZE))
	for row in selected:
		var index:int=row.index
		var marker:Sprite3D=_thermal_markers.get(index)
		var actor:Node3D=actors[index]
		if not is_instance_valid(marker) or marker.get_parent()!=actor:
			if is_instance_valid(marker):_release_thermal_marker(index)
			marker=_thermal_icon_from_pool()
			if marker==null:continue
			marker.reparent(actor,false)
			marker.position=row.head
			marker.set_meta("resident_id",row.id)
			_thermal_markers[index]=marker
		if marker.get_meta("status","")!=row.status:
			marker.texture=_status_icons.texture(row.status)
			marker.set_meta("status",row.status)
		var actor_scale:=maxf(.05,actor.global_basis.get_scale().length()/sqrt(3.0))
		marker.pixel_size=size_factor/actor_scale
		marker.visible=marker.texture!=null

func _retire(index:int)->void:
	_clear_work_prop(index,false)
	_release_thermal_marker(index)
	_motion.erase(index)
	_arriving.erase(index)
	var actor:Node3D=actors[index]
	Presenter.retire_overrides(actor)
	actor.hide()
	actor.queue_free()
	actors.erase(index)

func reset()->void:
	for index in _work_props.keys():_clear_work_prop(index,false)
	_construction_rows.clear();_work_seen.clear()
	_clear_search_walks()
	_seen_shift.clear()
	_end_arrival()
	for index in actors.keys():_retire(index)
	for index in _thermal_markers.keys():_release_thermal_marker(index)
	_queue.clear()
	_targets.clear()
	_recipes.clear()
	_anchor.clear()
	_failed.clear();_retry_at.clear();_load_failures.clear()
	_last_sites=[]
	_camp_id=0;_living_ids=[];_working_ids=[]
	_v1_people.clear();_v1_seed="";_v1_tiers.clear();_v1_crowd.clear()
	_v1_clear_buckets()
	_v1_fallback_indices.clear();_v1_fallback_transforms.clear()
	_v1_desired_individuals=0;_v1_desired_crowd=0
	_v1_release_fallback()
	if _v1_far_label!=null:_v1_far_label.hide()
	if fire!=null:fire.hide()

func _exit_tree()->void:
	_tearing_down=true
	reset()
	if not presenter.pending.is_empty():
		ResourceLoader.load_threaded_get(presenter.pending)
		presenter.pending=""
	presenter.clear_cache()
	_v1_meshes.clear();_v1_mesh_order.clear()

func _ground(w,point:Array)->Vector3:
	var xy:Array=w.local_xy(point[0],point[1])
	return Vector3(xy[0],float(w.sample(point[0],point[1],0).height)-w.anchor_height,xy[1])

func _locate(w,camp,sites:Array,people:Array,working_ids:Array,named:Variant=null)->void:
	_anchor=[w.anchor_lat,w.anchor_lon,w.anchor_height]
	_last_sites=sites
	fire.position=_ground(w,camp.point)
	_targets.clear()
	var work_cursor:=0
	for i in people.size():
		var busy:bool=people[i].entity_id in working_ids and work_cursor<sites.size()
		var home:Array=camp.point
		var angle:=float(i)*2.39996323
		var distance:float=2.6+.16*i
		if named is Dictionary:
			if named.has(i):home=named[i].site;distance=float(named[i].radius)
		elif busy:
			home=sites[work_cursor].point;distance=sites[work_cursor].radius
			work_cursor+=1
		var point:Array=w.geodesic(home[0],home[1],cos(angle)*distance,sin(angle)*distance)
		if w.sample(point[0],point[1],0).water!="none":point=camp.point
		_targets.append({"pos":_ground(w,point),"angle":angle-PI*.5})

func refresh(w,camp,owner,focus:Vector3,zoom:float,paused:bool,living_override:Variant=null,working_override:Variant=null,search_orders:Dictionary={},render_roster:Dictionary={},selected_id:String="",quality:String="balanced",construction_assignments:Variant=null)->void:
	if camp==null:
		if _camp_id!=0:reset()
		return
	var all_people:Array=camp.residents if living_override==null else living_override
	var people:Array=all_people if render_roster.is_empty() else render_roster.people
	if render_roster.is_empty() and all_people.size()>V1_INSTANCE_CAP:
		var adults:Array=[];var minors:Array=[]
		for person in all_people:
			if str(person.visual_stage) in ["adult","elder"]:adults.append(person)
			else:minors.append(person)
		var minors_count:=mini(16,minors.size())
		people=adults.slice(0,V1_INSTANCE_CAP-minors_count)+minors.slice(0,mini(minors.size(),V1_INSTANCE_CAP-mini(adults.size(),V1_INSTANCE_CAP-minors_count)))
	var unrendered:=all_people.size()-people.size() if render_roster.is_empty() else int(render_roster.living_count)-people.size()
	var ids:Array=people.map(func(p):return str(p.entity_id)+":"+str(p.visual_stage)+":"+str(p.sex))
	var working_ids:Array
	if not render_roster.is_empty():working_ids=render_roster.working_ids
	else:
		var admitted:Dictionary={}
		for person in people:admitted[person.entity_id]=true
		working_ids=people.map(func(p):return p.entity_id) if working_override==null else working_override.filter(func(p):return admitted.has(p.entity_id)).map(func(p):return p.entity_id)
	if _camp_id!=camp.get_instance_id() or ids!=_living_ids:
		reset();_living_ids=ids.duplicate()
		if not resolver.valid:
			if not (resolver.load_v1_catalog() if _v1_enabled else resolver.load_catalog()):return
		_camp_id=camp.get_instance_id()
		if fire==null:_make_fire()
		_v1_people=people.duplicate(true);_v1_seed=str(w.world_seed)
		for person in people:
			_recipes.append(resolver.resolve(person,str(w.world_seed),"R1"))
	_unrendered_residents=unrendered
	# Only rendered workers can receive a visual target. Construction and
	# production still use the complete authoritative workforce.
	var named:Variant=null
	var sites:Array=[]
	if construction_assignments is Dictionary:
		named=_work_rows(w,people,construction_assignments,search_orders)
		for index in named:sites.append(named[index])
	else:sites=owner.resident_sites(working_ids.size()) if not render_roster.is_empty() else owner.resident_sites()
	if _anchor!=[w.anchor_lat,w.anchor_lon,w.anchor_height] or sites!=_last_sites or working_ids!=_working_ids:
		_clear_search_walks()
		_end_arrival();_working_ids=working_ids.duplicate()
		_locate(w,camp,sites,people,working_ids,named)
	_paused=paused
	if named is Dictionary:_sync_construction_routes(w,named)
	else:_construction_rows.clear()
	sync_search_walks(w,people,search_orders)
	# Explicit pause freezes ordinary animations, but an unfinished cosmetic
	# introduction has no simulation time/stock authority and must not
	# leave the settled population visually stuck outside its actual camp.
	if _paused and (not _arriving.is_empty() or not _entering.is_empty()):_end_arrival()
	fire.visible=fire.position.distance_to(focus)<LIMIT_M*2
	_queue.clear()
	_v1_refresh(focus,zoom,paused,selected_id,quality)
	_sync_thermal_indicators(people,focus,zoom,selected_id)

func _process(delta:float)->void:
	delta*=0.0 if _paused else _simulation_speed
	_advance_walks(delta)
	_advance_search_walks(delta)
	_advance_construction_props(delta)
	var state:=presenter.poll()
	if not state.ok and not _queue.is_empty():
		for i in _queue:
			if _recipes[i].get("lod",{}).get("path")==state.path:_defer_retry(i,true)
	if _queue.is_empty() or not presenter.pending.is_empty():return
	var index:int=_queue.front()
	var recipe:Dictionary=_recipes[index]
	if not _retry_ready(index):_queue.pop_front();return
	if _v1_crowd.has(index) and _v1_meshes.has(_v1_mesh_key(recipe)):
		_queue.pop_front();_v1_sync_crowd();_v1_sync_fallback();return
	var req:=presenter.request(recipe) if not _failed.has(index) else {"ok":false}
	if req.ok and req.status=="loading":return
	_queue.pop_front()
	if not req.ok:
		if req.get("status","") in ["busy","request_failed"]:_defer_retry(index,req.get("status","")=="request_failed")
		else:_failed[index]=true
		return
	if _v1_crowd.has(index):
		if not _v1_prepare_static(recipe):
			if _static_retryable:_defer_retry(index)
			else:_failed[index]=true
		else:_retry_at.erase(index)
		_v1_sync_crowd();_v1_sync_fallback()
		return
	var result:=presenter.instantiate_ready(recipe)
	if not result.ok:
		if result.get("reason","") in ["Active citizen render budget reached","Pack is not ready"]:_defer_retry(index)
		else:_failed[index]=true
		return
	_retry_at.erase(index)
	var actor:Node3D=result.actor
	actors[index]=actor
	_motion[index]=result.animation_map
	add_child(actor)
	actor.position=_targets[index].pos
	actor.rotation.y=_targets[index].angle
	var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
	if player!=null:
		var idle:String=str(result.animation_map.get("idle",result.animation_map.get("idle_rest_breathing","")))
		if not idle.is_empty():
			player.play(idle)
			player.seek(player.current_animation_length*fmod(index*.381966,1.0),true)
			player.speed_scale=0.0 if _paused else _simulation_speed
		if result.animation_map.has("idle"):_start_walk(index,actor,result.animation_map)
	_v1_sync_fallback()
