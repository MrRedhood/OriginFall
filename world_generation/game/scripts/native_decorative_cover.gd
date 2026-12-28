extends Node3D
## Bounded cosmetic cover derived only from observed native terrain classes.
## No species/deposit promise, ecology, stock, harvesting, collision or
## passability. No Session reference and no native queries. Original art
## representatives retain nominal scale; placement is purely illustrative.
const BINDINGS="res://data/natural_asset_bindings.json"
const PACK_DIR="res://natural_assets/"
const Woodland=preload("res://game/scripts/native_mapped_woodland_layout.gd")
const ART={
	"pine":{"id":"PLT-000155","pack":"Fiber_Woodland_Flora_015.glb","triangles":196},
	"birch":{"id":"PLT-000147","pack":"Fiber_Woodland_Flora_015.glb","triangles":152},
	"grass":{"id":"PLT-000250","pack":"Field_Forage_Vegetable_Flora_023.glb","triangles":168},
	"stone":{"id":"PRS-000129","pack":"Legacy_Rocks_010.glb","triangles":144},
	"reed":{"id":"PLT-000171","pack":"Wetland_Marine_Flora_017.glb","triangles":264}
}
const QUALITY={
	"low":{"radius":1,"count":12,"instances":108,"triangles":24000},
	"balanced":{"radius":2,"count":20,"instances":500,"triangles":100000},
	"high":{"radius":2,"count":32,"instances":800,"triangles":160000}
}
const PALETTES={
	1:["grass","grass","grass","stone"], # plains
	2:["pine","birch","pine","birch","grass"], # forest
	3:["grass","stone","grass"], # hills
	4:["stone"], # mountains (no invented height)
	7:["reed","reed","grass"], # wetland
	8:["stone"], # desert
	9:["grass","stone"] # coastal land class (no shoreline data)
}
const LIMIT=20000000
const CHUNK_SIDE=32
const CELL_M=100.0
var _manifest_ok:=false
var _approved:Dictionary={}
var _cache:Dictionary={}
var _failed:Dictionary={}
var _active:=""
var _wanted:Dictionary={}
var _groups:Dictionary={}
var _pending:Array[String]=[]
var _signature:=""
var _quick_signature:=""
var _origin:=Vector2i.ZERO
var _world_key:=""
var _profile:="balanced"
var _focus:=Vector2i.ZERO
var _rebuilds:=0
# Close camera only: conservative culling of actual static, non-shadow
# MultiMesh instances whose aggregate batch bounds otherwise span the view.
const CULL_SCAN_PER_FRAME:=128
const CULL_MARGIN_M:=0.25
var _cull_key:Array=[]
var _cull_jobs:Array[Dictionary]=[]
var _cull_planes:Array[Plane]=[]
var _cull_signs:PackedInt32Array=PackedInt32Array()
var _hidden_by_cull:Dictionary={}
var _last_cull_frame:=-1
var _cull_evaluations:=0
var _cull_examined:=0
var _cull_peak:=0

var _relief:RefCounted
var _mapped_art_ok:=false
var _mapped_stats:Dictionary={}
var _mapped_job:Dictionary={}
var _rendered_chunks:Dictionary={}
var _mapped_work_peak:=0

static func view_context(focus:Vector2i,size:float,aspect:float)->Array:
	return Woodland.view_context(focus,size,aspect)

func _art(kind:String)->Dictionary:
	return ART[kind] if ART.has(kind) else Woodland.ART[kind]

func set_relief(relief:RefCounted)->void:
	_relief=relief
	_mapped_stats={}
	if relief==null or _mapped_art_ok:return
	# Optional exact R1/R2 geometry from the same already approved pack.
	# Ordinary planar scenes never request/extract these extra mesh variants.
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(BINDINGS))
	if not raw is Array:return
	var extra:Dictionary={}
	for d in Woodland.ART.values():
		var found:=false
		for r in raw:
			if r is Dictionary and r.get("id")==d.id and str(r.get("path","")).get_file()==d.pack:
				found=true;break
		if not found:return
		extra[d.id+"_"+d.tier]=d.triangles
	if not _approved.has(Woodland.PACK):return
	_approved[Woodland.PACK].merge(extra)
	# Normally the mapped scene first binds before any prop request. If
	# a cache was retained by a prior view, revalidate only this one pack.
	if _cache.has(Woodland.PACK):
		for mesh_name in extra:
			if not _cache[Woodland.PACK].has(mesh_name):
				_cache.erase(Woodland.PACK);break
	_mapped_art_ok=true

func _ready()->void:
	var raw=JSON.parse_string(FileAccess.get_file_as_string(BINDINGS))
	if not raw is Array:return
	for d in ART.values():
		var found:=false
		for r in raw:
			if r is Dictionary and r.get("id")==d.id and str(r.get("path","")).get_file()==d.pack:
				found=true;break
		if not found:return
		if not _approved.has(d.pack):_approved[d.pack]={}
		_approved[d.pack][d.id+"_R1"]=d.triangles
	_manifest_ok=true

func _drop(kind:String)->void:
	if not _groups.has(kind):return
	var node:Node=_groups[kind]
	remove_child(node);node.queue_free();_groups.erase(kind)

func clear_view()->void:
	_cancel_culling()
	for kind in _groups.keys():_drop(kind)
	_pending.clear();_wanted.clear();_signature="";_quick_signature="";_world_key="";_mapped_stats={};_mapped_job={};_rendered_chunks.clear()

func rebase(origin:Vector2i)->void:
	_origin=origin
	for kind in _groups:
		var node:MultiMeshInstance3D=_groups[kind]
		var anchor:Vector2i=node.get_meta("anchor")
		var delta:=anchor-origin
		node.position=Vector3(float(delta.x)*CELL_M,0,float(delta.y)*CELL_M)

static func chunk_of(cell:Vector2i)->Vector2i:
	return Vector2i(floori(float(cell.x)/CHUNK_SIDE),floori(float(cell.y)/CHUNK_SIDE))

static func _random(cell:Vector2i,terrain:int,slot:int,salt:int)->int:
	# Explicit stable integer math, bounded signed range. Runtime world keys
	# change after load and must never alter a cosmetic location.
	var v:=posmod(cell.x*73856093+cell.y*19349663+terrain*83492791+slot*49979687+salt*104729,2147483647)
	return posmod(v*48271+12345,2147483647)

static func _fraction(cell:Vector2i,terrain:int,slot:int,salt:int)->float:
	return float(_random(cell,terrain,slot,salt))/2147483647.0

static func _cell_rows(cell:Vector2i,terrain:int,count:int)->Array:
	var out:Array=[]
	if not PALETTES.has(terrain):return out # river/lake: absolutely no cover
	if terrain==8:count=ceili(float(count)*0.25)
	if terrain==4:count=ceili(float(count)*0.45)
	var palette:Array=PALETTES[terrain]
	var shift:=_random(cell,terrain,0,1)%64
	for i in range(count):
		# A permutation of non-overlapping 12.5m slots, bounded 1.5m jitter.
		var slot:=(i*17+shift)%64
		var offset:=Vector2(6.25+float(slot%8)*12.5,6.25+float(slot/8)*12.5)
		offset+=Vector2((_fraction(cell,terrain,slot,2)-0.5)*3.0,(_fraction(cell,terrain,slot,3)-0.5)*3.0)
		# No cover in the central 14m native cell representation: keep
		# citizen/site diagram inspectable, not a geometric passability rule.
		if offset.distance_squared_to(Vector2(50,50))<196.0:continue
		var kind:String=palette[_random(cell,terrain,slot,4)%palette.size()]
		var scale:=0.8+_fraction(cell,terrain,slot,5)*0.4
		if kind=="stone":scale*=2.3 # ordinary metre-sized surface stone art
		elif kind=="grass":scale*=1.35
		var yaw:=_fraction(cell,terrain,slot,6)*TAU
		out.append({"cell":cell,"terrain":terrain,"offset":offset,"kind":kind,"scale":scale,"yaw":yaw})
	return out

func schedule(tile_nodes:Dictionary,world_key:String,focus:Vector2i,origin:Vector2i,profile:String,view_band:int=0,aspect_bucket:int=1)->bool:
	if world_key.is_empty() or not QUALITY.has(profile) or tile_nodes.size()>9 or focus.x< -LIMIT or focus.x>=LIMIT or focus.y< -LIMIT or focus.y>=LIMIT:return false
	if world_key!=_world_key:clear_view();_world_key=world_key
	if origin!=_origin:rebase(origin)
	# Cheap unchanged-frame gate, max nine actual chunk metadata records.
	var chunks:Dictionary={}
	var keys:Array=tile_nodes.keys();keys.sort()
	var quick:Array=[profile,str(focus)]
	var mapped:=_relief!=null and _mapped_art_ok
	if mapped:quick.append_array([view_band,aspect_bucket,_relief.digest()])
	for chunk in keys:
		var tile:MeshInstance3D=tile_nodes[chunk]
		if not is_instance_valid(tile) or tile.get_meta("native_world_key","")!=world_key or tile.get_meta("native_chunk")!=chunk:continue
		var terrain:int=int(tile.get_meta("native_terrain",0))
		if terrain<1 or terrain>9:continue
		chunks[chunk]=terrain;quick.append("%s:%d"%[str(chunk),terrain])
	var stamp:=str(quick)
	if stamp==_quick_signature:return true
	_quick_signature=stamp
	if mapped:
		var job:=Woodland.begin(chunks,focus,profile,view_band,aspect_bucket,_relief)
		if job.is_empty():return false
		# Bounded resumable layout. Retain old geometry only if its whole
		# observed class receipt is still resident and quality unchanged.
		# New world/source, missing tiles or lower budget discard it now.
		var retain:=_profile==profile and not _groups.is_empty()
		for c in _rendered_chunks:
			if chunks.get(c,-1)!=_rendered_chunks[c]:retain=false;break
		_pending.clear()
		if not retain:
			_cancel_culling()
			for kind in _groups.keys():_drop(kind)
			_mapped_stats={};_rendered_chunks.clear()
		_mapped_job=job
		return true
	var q:Dictionary=QUALITY[profile]
	var cells:Array[Vector2i]=[]
	for y in range(-q.radius,q.radius+1):
		for x in range(-q.radius,q.radius+1):
			var c:=focus+Vector2i(x,y)
			if c.x>=-LIMIT and c.x<LIMIT and c.y>=-LIMIT and c.y<LIMIT:cells.append(c)
	cells.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(focus);var db:=b.distance_squared_to(focus)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	# Cache only a compact actual class receipt, never copied stock or
	# speculative terrain; no rebuild while the same observed view is stable.
	var observed:Dictionary={}
	var identity:=[profile,str(focus)]
	for c in cells:
		var chunk:=chunk_of(c)
		if not chunks.has(chunk):continue
		var terrain:int=chunks[chunk]
		observed[c]=terrain
		identity.append("%d:%d:%d"%[c.x,c.y,terrain])
	var signature:=str(identity)
	if signature==_signature:return true
	_signature=signature;_profile=profile;_focus=focus
	var wanted:Dictionary={}
	var count:=0;var tris:=0
	for c in cells:
		if not observed.has(c):continue
		for row in _cell_rows(c,observed[c],q.count):
			var kind:String=row.kind
			var cost:int=ART[kind].triangles
			if count>=q.instances or tris+cost>q.triangles:continue
			if not wanted.has(kind):wanted[kind]=[]
			wanted[kind].append(row);count+=1;tris+=cost
	# Never retain stale geometry on view or quality change. Maximum five
	# old batches cleared, one new MultiMesh (one art kind) installed/frame.
	for kind in _groups.keys():_drop(kind)
	_wanted=wanted;_pending.clear()
	for kind in ART:
		if wanted.has(kind):_pending.append(kind)
	_rebuilds+=1
	return true

func _install_mapped_layout(plan:Dictionary,chunks:Dictionary,focus:Vector2i,profile:String)->void:
	var q:Dictionary=Woodland.QUALITY[profile]
	var wanted:Dictionary=plan.wanted
	var count:int=plan.instances;var tris:int=plan.triangles
	var ground:=0
	# Local low-cost grass/stone remain class-based cosmetic accents. Do
	# not add the ordinary pine/birch rows on top of source tree slots.
	for y in range(-1,2):
		for x in range(-1,2):
			var c:=focus+Vector2i(x,y)
			if not chunks.has(chunk_of(c)):continue
			var terrain:int=chunks[chunk_of(c)]
			for row in _cell_rows(c,terrain,QUALITY[profile].count):
				var kind:String=row.kind
				if kind in ["pine","birch"] or ground>=q.ground or count>=q.instances or tris+int(ART[kind].triangles)>q.triangles:continue
				if not wanted.has(kind):wanted[kind]=[]
				wanted[kind].append(row);ground+=1;count+=1;tris+=int(ART[kind].triangles)
		# At most nine cells; bounded previous same-cover batch semantics.
	_cancel_culling()
	for kind in _groups.keys():_drop(kind)
	_wanted=wanted;_pending.clear()
	# Near trees and ground first; distant six-triangle groups one/frame.
	for kind in ["birch","maple","pine","spruce","grass","stone","reed","birch_far","maple_far","pine_far","spruce_far"]:
		if wanted.has(kind):_pending.append(kind)
	_profile=profile;_focus=focus;_signature=_quick_signature;_rebuilds+=1
	_rendered_chunks=chunks.duplicate()
	_mapped_stats={"band":plan.band,"aspect_bucket":plan.aspect_bucket,"near":plan.near,"far":plan.far,"ground":ground,"checked_cells":plan.checked_cells,"eligible_cells":plan.eligible_cells,"attempts":plan.attempts,"radius":plan.radius,"work_peak":plan.work_peak,"pumps":plan.pumps}

func _collect(n:Node,found:Dictionary,approved:Dictionary)->void:
	if n is MeshInstance3D and n.mesh is ArrayMesh:
		for name in approved:
			if str(n.name).replace("-","_")==name.replace("-","_") and not found.has(name):
				var count:=0;var valid:=true
				for i in n.mesh.get_surface_count():
					if n.mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:valid=false;break
					var elements:int=n.mesh.surface_get_array_index_len(i)
					if elements==0:elements=n.mesh.surface_get_array_len(i)
					if elements%3!=0:valid=false;break
					count+=elements/3
				if valid and count==int(approved[name]):found[name]=n.mesh
	for child in n.get_children():_collect(child,found,approved)

func service()->void:
	if not _manifest_ok:return
	if not _active.is_empty():
		var path:=PACK_DIR+_active
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		var pack:=_active;_active=""
		var res:PackedScene=null
		if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:res=ResourceLoader.load_threaded_get(path) as PackedScene
		if status!=ResourceLoader.THREAD_LOAD_LOADED or res==null:_failed[pack]=true;return
		var scene:=res.instantiate();var found:Dictionary={}
		_collect(scene,found,_approved[pack]);scene.free()
		if found.size()!=_approved[pack].size():_failed[pack]=true;return
		_cache[pack]=found
		return # pack extraction itself is this frame's work
	if not _mapped_job.is_empty():
		var plan:=Woodland.pump(_mapped_job,int(_mapped_job.q.work))
		_mapped_work_peak=maxi(_mapped_work_peak,int(_mapped_job.work_peak))
		if not plan.is_empty():
			var chunks:Dictionary=_mapped_job.chunks
			var focus:Vector2i=_mapped_job.focus
			var profile:String=_mapped_job.profile
			_mapped_job={}
			_install_mapped_layout(plan,chunks,focus,profile)
		return # one bounded planning slice; no pack/instance upload this frame
	if _pending.is_empty():return
	var kind:String=_pending[0];var d:Dictionary=_art(kind)
	if _failed.has(d.pack):_pending.pop_front();return
	if not _cache.has(d.pack):
		var path:=PACK_DIR+str(d.pack)
		if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:_failed[d.pack]=true
		else:_active=d.pack
		return
	var rows:Array=_wanted[kind]
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=_cache[d.pack][d.id+"_"+str(d.get("tier","R1"))]
	batch.instance_count=rows.size()
	var upload:=PackedFloat32Array();upload.resize(rows.size()*12)
	for i in rows.size():
		var r:Dictionary=rows[i];var cell:Vector2i=r.cell-_origin
		var offset:Vector2=r.offset
		var h:float=_relief.height_at(float(r.cell.x)*CELL_M+offset.x,float(r.cell.y)*CELL_M+offset.y) if _relief!=null else 0.0
		var pos:=Vector3(float(cell.x)*CELL_M+offset.x,h,float(cell.y)*CELL_M+offset.y)
		var basis:=Basis(Vector3.UP,r.yaw).scaled(Vector3.ONE*float(r.scale))
		# Godot MultiMesh buffer is 3 row-major affine rows, each with
		# translation in its fourth component. This is the exact uploaded
		# transform data; headless RenderingServer does not read it back.
		var j:=i*12
		upload[j]=basis.x.x;upload[j+1]=basis.y.x;upload[j+2]=basis.z.x;upload[j+3]=pos.x
		upload[j+4]=basis.x.y;upload[j+5]=basis.y.y;upload[j+6]=basis.z.y;upload[j+7]=pos.y
		upload[j+8]=basis.x.z;upload[j+9]=basis.y.z;upload[j+10]=basis.z.z;upload[j+11]=pos.z
	batch.buffer=upload
	var node:=MultiMeshInstance3D.new()
	node.multimesh=batch
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_meta("decorative_cover_only",true)
	node.set_meta("anchor",_origin)
	node.set_meta("kind",kind)
	if _relief!=null:node.set_meta("mapped_woodland_visual_only",true)
	# Diagnostic copy bounded by quality: 800 planar / 3,200 mapped transforms.
	node.set_meta("upload_transforms",upload)
	add_child(node);_groups[kind]=node;_pending.pop_front()

func _restore_culled()->void:
	for ref in _hidden_by_cull.values():
		var node:Node3D=ref.get_ref()
		if is_instance_valid(node) and not node.is_queued_for_deletion():node.show()
	_hidden_by_cull.clear()

func _cancel_culling()->void:
	_restore_culled();_cull_key.clear();_cull_jobs.clear();_cull_planes.clear();_cull_signs.clear()

static func bounds_outside(box:AABB,planes:Array[Plane],signs:PackedInt32Array,margin:float=CULL_MARGIN_M)->bool:
	if planes.size()!=6 or signs.size()!=6 or not box.position.is_finite() or not box.size.is_finite():return false
	var center:=box.get_center();var half:=box.size*.5
	for i in planes.size():
		var plane:=planes[i]
		var reach:=plane.normal.abs().dot(half)
		# A separating plane must exclude the entire world-space AABB with
		# a conservative margin. Intersections/uncertainty always render.
		if plane.distance_to(center)*float(signs[i])+reach< -margin:return true
	return false

static func _static_cullable(node:MultiMeshInstance3D)->bool:
	if not is_instance_valid(node) or node.multimesh==null or node.multimesh.mesh==null or node.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF or node.material_override!=null or node.material_overlay!=null:return false
	var mesh:Mesh=node.multimesh.mesh
	for i in mesh.get_surface_count():
		var mat:Material=mesh.surface_get_material(i)
		if mat==null:continue
		# Custom vertex shaders, billboards and displacement could extend
		# beyond these geometric bounds. Keep those assets visible.
		if not mat is BaseMaterial3D or mat.billboard_mode!=BaseMaterial3D.BILLBOARD_DISABLED or mat.grow or mat.fixed_size:return false
	return true

func _begin_culling(camera:Camera3D,key:Array)->void:
	# On any changed camera/geometry receipt restore old visibility first;
	# incomplete cull work may cost rendering time, never hide visible art.
	_cancel_culling()
	_cull_key=key
	var planes:=camera.get_frustum()
	var inside:=camera.global_position-camera.global_transform.basis.z*((camera.near+camera.far)*.5)
	if planes.size()!=6 or not camera.is_position_in_frustum(inside):return
	for p in planes:
		if not p.normal.is_finite() or not is_finite(p.d) or absf(p.distance_to(inside))<.00001:return
	_cull_planes=planes
	for p in _cull_planes:_cull_signs.append(1 if p.distance_to(inside)>0 else -1)
	for node in _groups.values():
		if not _static_cullable(node):continue
		var data:Variant=node.get_meta("upload_transforms",null)
		if not data is PackedFloat32Array or data.size()!=node.multimesh.instance_count*12:continue
		_cull_jobs.append({"node":weakref(node),"cursor":0,"upload":data,"bounds":node.multimesh.mesh.get_aabb()})
	_cull_evaluations+=1

func update_camera_culling(camera:Camera3D,enabled:bool)->void:
	if not enabled or not is_instance_valid(camera):
		if not _cull_key.is_empty() or not _hidden_by_cull.is_empty():_cancel_culling()
		return
	var key:Array=[camera.global_transform,camera.size,camera.projection,camera.near,camera.far,camera.fov,camera.keep_aspect,camera.h_offset,camera.v_offset,camera.frustum_offset,camera.get_viewport().get_visible_rect().size,_world_key,_origin,_rebuilds,_groups.size()]
	if key!=_cull_key:_begin_culling(camera,key)
	if _cull_jobs.is_empty() or _last_cull_frame==Engine.get_process_frames():return
	_last_cull_frame=Engine.get_process_frames()
	var budget:=CULL_SCAN_PER_FRAME
	while budget>0 and not _cull_jobs.is_empty():
		var job:Dictionary=_cull_jobs[0]
		var node:MultiMeshInstance3D=job.node.get_ref()
		if not is_instance_valid(node) or node.get_parent()!=self or node.is_queued_for_deletion():
			_cull_jobs.pop_front();continue
		var data:PackedFloat32Array=job.upload
		var local:AABB=job.bounds
		var i:int=job.cursor
		if i>=node.multimesh.instance_count:
			# Every actual uploaded transform was separated; do not hide
			# a batch already hidden by another owner.
			if node.visible:node.hide();_hidden_by_cull[node.get_instance_id()]=weakref(node)
			_cull_jobs.pop_front();continue
		var j:=i*12
		var basis:=Basis(Vector3(data[j],data[j+4],data[j+8]),Vector3(data[j+1],data[j+5],data[j+9]),Vector3(data[j+2],data[j+6],data[j+10]))
		var transform:=node.global_transform*Transform3D(basis,Vector3(data[j+3],data[j+7],data[j+11]))
		budget-=1;_cull_examined+=1
		if not transform.is_finite() or not bounds_outside(transform*local,_cull_planes,_cull_signs,CULL_MARGIN_M+maxf(0,node.extra_cull_margin)):
			# One possibly visible instance is sufficient to retain the
			# whole batch. No transform, instance count or quality changes.
			_cull_jobs.pop_front();continue
		job.cursor=i+1
	_cull_peak=maxi(_cull_peak,CULL_SCAN_PER_FRAME-budget)

func culling_snapshot()->Dictionary:
	return {"evaluations":_cull_evaluations,"examined":_cull_examined,"max_examined_per_frame":_cull_peak,"culled_batches":_hidden_by_cull.size(),"pending":_cull_jobs.size()}

func view_snapshot()->Dictionary:
	var count:=0;var triangles:=0;var rows:Array=[]
	for kind in _groups:
		var n:MultiMeshInstance3D=_groups[kind]
		var list:Array=_wanted[kind]
		var upload:PackedFloat32Array=n.get_meta("upload_transforms")
		count+=n.multimesh.instance_count;triangles+=n.multimesh.instance_count*int(_art(kind).triangles)
		for i in list.size():
			var r:Dictionary=list[i].duplicate()
			var j:=i*12
			r.position=Vector3(upload[j+3],upload[j+7],upload[j+11])+n.position
			if DisplayServer.get_name()!="headless":r.gpu_readback=n.multimesh.get_instance_transform(i).origin+n.position
			rows.append(r)
	return {"profile":_profile,"focus":_focus,"rows":rows,"instances":count,"triangles":triangles,"batches":_groups.size(),"cached_packs":_cache.size(),"pending":_pending.size()+int(not _active.is_empty())+int(not _mapped_job.is_empty()),"rebuilds":_rebuilds,"failed":_failed.duplicate(),"mapped_woodland":_mapped_stats.duplicate(),"mapped_work_peak":_mapped_work_peak,"mapped_plan_progress":{} if _mapped_job.is_empty() else {"scan":_mapped_job.scan,"attempts":_mapped_job.attempts,"pumps":_mapped_job.pumps}}

func _exit_tree()->void:
	if not _active.is_empty():
		var path:=PACK_DIR+_active
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
	_active="";_cache.clear()
