extends Node3D
## Bounded cosmetic cover derived only from observed native terrain classes.
## No species/deposit promise, ecology, stock, harvesting, collision or
## passability. No Session reference and no native queries. Original art
## representatives retain nominal scale; placement is purely illustrative.
const BINDINGS="res://data/natural_asset_bindings.json"
const PACK_DIR="res://natural_assets/"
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
	for kind in _groups.keys():_drop(kind)
	_pending.clear();_wanted.clear();_signature="";_quick_signature="";_world_key=""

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

func schedule(tile_nodes:Dictionary,world_key:String,focus:Vector2i,origin:Vector2i,profile:String)->bool:
	if world_key.is_empty() or not QUALITY.has(profile) or tile_nodes.size()>9 or focus.x< -LIMIT or focus.x>=LIMIT or focus.y< -LIMIT or focus.y>=LIMIT:return false
	if world_key!=_world_key:clear_view();_world_key=world_key
	if origin!=_origin:rebase(origin)
	# Cheap unchanged-frame gate, max nine actual chunk metadata records.
	var chunks:Dictionary={}
	var keys:Array=tile_nodes.keys();keys.sort()
	var quick:Array=[profile,str(focus)]
	for chunk in keys:
		var tile:MeshInstance3D=tile_nodes[chunk]
		if not is_instance_valid(tile) or tile.get_meta("native_world_key","")!=world_key or tile.get_meta("native_chunk")!=chunk:continue
		var terrain:int=int(tile.get_meta("native_terrain",0))
		if terrain<1 or terrain>9:continue
		chunks[chunk]=terrain;quick.append("%s:%d"%[str(chunk),terrain])
	var stamp:=str(quick)
	if stamp==_quick_signature:return true
	_quick_signature=stamp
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
	if _pending.is_empty():return
	var kind:String=_pending[0];var d:Dictionary=ART[kind]
	if _failed.has(d.pack):_pending.pop_front();return
	if not _cache.has(d.pack):
		var path:=PACK_DIR+str(d.pack)
		if not ResourceLoader.exists(path) or ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:_failed[d.pack]=true
		else:_active=d.pack
		return
	var rows:Array=_wanted[kind]
	var batch:=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.mesh=_cache[d.pack][d.id+"_R1"]
	batch.instance_count=rows.size()
	var upload:=PackedFloat32Array();upload.resize(rows.size()*12)
	for i in rows.size():
		var r:Dictionary=rows[i];var cell:Vector2i=r.cell-_origin
		var offset:Vector2=r.offset
		var pos:=Vector3(float(cell.x)*CELL_M+offset.x,0,float(cell.y)*CELL_M+offset.y)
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
	# Diagnostic copy is bounded by 800*12 floats (38.4 KiB).
	node.set_meta("upload_transforms",upload)
	add_child(node);_groups[kind]=node;_pending.pop_front()

func view_snapshot()->Dictionary:
	var count:=0;var triangles:=0;var rows:Array=[]
	for kind in _groups:
		var n:MultiMeshInstance3D=_groups[kind]
		var list:Array=_wanted[kind]
		var upload:PackedFloat32Array=n.get_meta("upload_transforms")
		count+=n.multimesh.instance_count;triangles+=n.multimesh.instance_count*int(ART[kind].triangles)
		for i in list.size():
			var r:Dictionary=list[i].duplicate()
			var j:=i*12
			r.position=Vector3(upload[j+3],upload[j+7],upload[j+11])+n.position
			if DisplayServer.get_name()!="headless":r.gpu_readback=n.multimesh.get_instance_transform(i).origin+n.position
			rows.append(r)
	return {"profile":_profile,"focus":_focus,"rows":rows,"instances":count,"triangles":triangles,"batches":_groups.size(),"cached_packs":_cache.size(),"pending":_pending.size()+int(not _active.is_empty()),"rebuilds":_rebuilds,"failed":_failed.duplicate()}

func _exit_tree()->void:
	if not _active.is_empty():
		var path:=PACK_DIR+_active
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
	_active="";_cache.clear()
