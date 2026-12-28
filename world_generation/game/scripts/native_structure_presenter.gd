extends Node3D
## Read-only native site-cell art. These are symbolic exterior representatives,
## never OriginFall building IDs, subcell placement, capacity or a stock owner.
const MANIFEST="res://game/data/building_asset_manifest.json"
const PACK_DIR="res://game/building_assets/"
const ART={
	"shelter":{"pack":"Primitive_Shelters_001.glb","id":"BLD-000001"},
	"storage":{"pack":"Storage_Preservation_003.glb","id":"BLD-000021"}
}
const ROLES=["R1","R2","frame"]
const MAX_CELLS=8
const MAX_MODELS=24
const MAX_MESH_TRIANGLES=900
const MAX_TRIANGLES=21600
const CELL_M=100.0
var _allowed:Dictionary={}
var _cache:Dictionary={}
var _failed:Dictionary={}
var _active:=""
var _wanted:Dictionary={}
var _nodes:Dictionary={}
var _origin:=Vector2i.ZERO
var _day:=-1
var _world_key:=""
var _manifest_ok:=false

func _ready()->void:
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not manifest is Dictionary or manifest.get("schema")!=1 or not manifest.get("packs") is Array:return
	for def in ART.values():
		var approved:Dictionary={}
		for pack in manifest.packs:
			if pack.get("file")!=def.pack:continue
			for role in ROLES:
				var name:String=def.id+"_"+role
				if name in pack.mesh_names:approved[name]=true
		if approved.size()!=ROLES.size():return
		_allowed[def.pack]=approved
	_manifest_ok=true

func _drop(key:String)->void:
	if _nodes.has(key):
		var n:Node=_nodes[key]
		remove_child(n);n.queue_free();_nodes.erase(key)

func clear_view()->void:
	for key in _nodes.keys():_drop(key)
	_wanted.clear();_world_key="";_day=-1

func rebase(origin:Vector2i)->void:
	_origin=origin
	for key in _nodes:
		_nodes[key].position=_position(_wanted[key])

var _relief:RefCounted
func set_relief(relief:RefCounted)->void:_relief=relief

func _position(r:Dictionary)->Vector3:
	var c:Vector2i=r.cell-_origin
	# Fixed diagram slots inside one native cell. This is not surveyed layout:
	# show co-located shelter/storage/project separately without mesh overlap.
	var h:float=_relief.height_at((float(r.cell.x)+0.5)*CELL_M+float(r.slot)*6.0,(float(r.cell.y)+0.5)*CELL_M) if _relief!=null else 0.0
	return Vector3((float(c.x)+0.5)*CELL_M+float(r.slot)*6.0,h,(float(c.y)+0.5)*CELL_M)

func reconcile(rows:Dictionary,world_key:String,day:int,focus:Vector2i,origin:Vector2i,view_m:float)->bool:
	# No Session reference. Only validated completed-day native settlement rows.
	# No state changes, including any independent building owner or collision.
	if world_key.is_empty() or day<0 or rows.size()>50 or not is_finite(view_m):return false
	if world_key!=_world_key:clear_view()
	elif day<_day:return false
	_world_key=world_key;_day=day;_origin=origin
	var grouped:Dictionary={}
	var distance_cells:=clampf(view_m/100.0+1.0,2.0,24.0)
	for id in rows:
		var r:Dictionary=rows[id]
		if not r.get("native_cell") is Vector2i or not r.get("shelter") is bool or not r.get("storage") is bool:return false
		var cell:Vector2i=r.native_cell
		if cell.distance_squared_to(focus)>distance_cells*distance_cells:continue
		if not grouped.has(cell):grouped[cell]=[]
		grouped[cell].append(r)
	var cells:Array=grouped.keys()
	cells.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
		var da:=a.distance_squared_to(focus);var db:=b.distance_squared_to(focus)
		return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
	var desired:Dictionary={}
	for cell in cells.slice(0,MAX_CELLS):
		var sites:Array=grouped[cell]
		sites.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return str(a.id)<str(b.id))
		# One bounded representative of each status per cell. Retain all
		# associated native site IDs on a symbol; never imply building count.
		var groups:Dictionary={"shelter":[],"storage":[],"project":[]}
		for r in sites:
			if r.shelter:groups.shelter.append(str(r.id))
			if r.storage:groups.storage.append(str(r.id))
			if int(r.project)>0 and int(r.work)>0 and int(r.work)<int(r.required):groups.project.append(str(r.id))
		var lod:="R1" if cell.distance_squared_to(focus)<=16 and view_m<=500.0 else "R2"
		var visible_kinds:Array=[]
		for kind in groups:
			if not groups[kind].is_empty():visible_kinds.append(kind)
		for i in visible_kinds.size():
			var kind:String=visible_kinds[i]
			var art_kind:String=kind
			var role:=lod
			if kind=="project":
				# Multiple co-located projects: deterministic first actual
				# project supplies the representative kind; labels retain IDs.
				for r in sites:
					if str(r.id)==groups.project[0]:
						art_kind="shelter" if int(r.project)==1 else "storage";break
				role="frame"
			var d:Dictionary=ART[art_kind]
			var key:="%d:%d:%s"%[cell.x,cell.y,kind]
			desired[key]={"cell":cell,"slot":float(i)-float(visible_kinds.size()-1)*0.5,"kind":kind,"art_kind":art_kind,"mesh":d.id+"_"+role,"pack":d.pack,"sites":groups[kind]}
	# Remove a stale frame or completed mesh immediately, never show a
	# previous state's building while an async replacement is loading.
	for key in _nodes.keys():
		if not desired.has(key) or desired[key].mesh!=_wanted[key].mesh:_drop(key)
	_wanted=desired
	for key in _nodes:_update_node(key)
	return true

func _update_node(key:String)->void:
	var n:MeshInstance3D=_nodes[key];var r:Dictionary=_wanted[key]
	n.position=_position(r);n.set_meta("native_cell",r.cell);n.set_meta("native_site_ids",r.sites.duplicate())
	n.set_meta("symbolic_cell_representative",true);n.set_meta("representative_kind",r.kind)

func _triangles(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		# Imported ArrayMesh surfaces expose real index/vertex counts.
		if not mesh is ArrayMesh or mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:return MAX_MESH_TRIANGLES+1
		var n:int=mesh.surface_get_array_index_len(i)
		if n<=0:n=mesh.surface_get_array_len(i)
		if n%3!=0:return MAX_MESH_TRIANGLES+1
		count+=n/3
	return count

func _collect(n:Node,found:Dictionary,allow:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		for name in allow:
			if str(n.name).replace("-","_")==name.replace("-","_") and not found.has(name):
				var tris:=_triangles(n.mesh)
				if tris>0 and tris<=MAX_MESH_TRIANGLES:found[name]={"mesh":n.mesh,"tris":tris}
	for child in n.get_children():_collect(child,found,allow)

func service()->void:
	# One async request and at most one new model per rendered frame.
	if not _manifest_ok:return
	if not _active.is_empty():
		var path:=PACK_DIR+_active
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
		var pack:=_active;_active=""
		var resource:PackedScene=null
		if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:resource=ResourceLoader.load_threaded_get(path) as PackedScene
		if status!=ResourceLoader.THREAD_LOAD_LOADED or resource==null:
			_failed[pack]=true;return
		var model:=resource.instantiate();var found:Dictionary={}
		_collect(model,found,_allowed[pack]);model.free()
		if found.size()!=_allowed[pack].size():_failed[pack]=true;return
		_cache[pack]=found
	for key in _wanted:
		if _nodes.has(key):continue
		var r:Dictionary=_wanted[key];var pack:String=r.pack
		if _failed.has(pack):continue
		if not _cache.has(pack):
			if not ResourceLoader.exists(PACK_DIR+pack) or ResourceLoader.load_threaded_request(PACK_DIR+pack,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:_failed[pack]=true
			else:_active=pack
			return
		var entry:Dictionary=_cache[pack][r.mesh]
		if _nodes.size()>=MAX_MODELS or triangle_count()+int(entry.tris)>MAX_TRIANGLES:return
		var n:=MeshInstance3D.new();n.mesh=entry.mesh
		n.set_meta("mesh_name",r.mesh);n.set_meta("triangles",entry.tris)
		add_child(n);_nodes[key]=n;_update_node(key)
		return

func triangle_count()->int:
	var total:=0
	for n in _nodes.values():total+=int(n.get_meta("triangles"))
	return total

func view_snapshot()->Dictionary:
	var out:Dictionary={}
	for key in _nodes:
		var n:MeshInstance3D=_nodes[key]
		out[key]={"cell":n.get_meta("native_cell"),"sites":n.get_meta("native_site_ids").duplicate(),"kind":n.get_meta("representative_kind"),"mesh":n.get_meta("mesh_name"),"position":n.position,"triangles":n.get_meta("triangles")}
	return {"day":_day,"world_key":_world_key,"meshes":out,"wanted":_wanted.size(),"triangles":triangle_count(),"cached_packs":_cache.size(),"pending":not _active.is_empty(),"failed":_failed.duplicate()}

func _exit_tree()->void:
	if not _active.is_empty():
		var path:=PACK_DIR+_active
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:ResourceLoader.load_threaded_get(path)
	_active="";_cache.clear()
