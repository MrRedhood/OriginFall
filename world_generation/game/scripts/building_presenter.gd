class_name OriginFallBuildingPresenter
extends Node3D
## Render-only view of immutable construction snapshots. No inventory or clock writes.
## Load existing allowlisted packs lazily; instantiate only a chosen mesh, never a whole scene.
const MAX_VISIBLE:=48
const MAX_CACHED_PACKS:=3
const PACK_DIR:="res://game/building_assets/"
var _world
var _authority
var _allowed:Dictionary={}
var _cache:Dictionary={}
var _lru:Array[String]=[]
var _visible_nodes:Dictionary={}
var _last:Dictionary={}
var _last_state:Dictionary={}
var _proxy_ghost:StandardMaterial3D
var _proxy_damage:StandardMaterial3D
var _failed:Dictionary={}
var _load_queue:Array[String]=[]
var _active_pack:=""
var _discard_active:=false
var max_visible:int=MAX_VISIBLE
var near_distance_m:float=100.0
var medium_distance_m:float=350.0

func bind(world,authority)->bool:
	clear_view()
	_world=world;_authority=authority
	_allowed={}
	if world==null or authority==null or not world.has_method("local_xy"):return false
	for d in authority.definitions():
		var pack:=str(d.pack_file)
		if pack.get_file()!=pack or not pack.ends_with(".glb"):return false
		if not _allowed.has(pack):_allowed[pack]={}
		for role in d.mesh_roles.values():_allowed[pack][str(d.id)+"_"+str(role)]=true
	return not _allowed.is_empty()

func clear_view()->void:
	# Godot does not expose request cancellation. Keep ownership of the one
	# active user ticket until it can be consumed, even when the view vanishes.
	if not _active_pack.is_empty():_discard_active=true
	for n in _visible_nodes.values():
		if is_instance_valid(n):n.queue_free()
	_visible_nodes.clear();_last.clear();_last_state.clear();_cache.clear();_lru.clear();_load_queue.clear();_failed.clear()

func _collect(n:Node,found:Dictionary,allowed:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		var name_str:=str(n.name)
		if not allowed.has(name_str):
			var repaired:=name_str.replace("_","-")
			for k in allowed:
				if repaired==str(k).replace("_","-"):name_str=str(k);break
		if allowed.has(name_str):found[name_str]=n.mesh
	for child in n.get_children():_collect(child,found,allowed)

func _queue(pack:String)->void:
	if _allowed.has(pack) and not _cache.has(pack) and not _failed.has(pack) and pack not in _load_queue:_load_queue.append(pack)

func _touch(pack:String)->void:
	_lru.erase(pack);_lru.append(pack)

func _pending_count()->int:
	return _load_queue.size()+(1 if not _active_pack.is_empty() and _discard_active else 0)

func _process(_dt:float)->void:
	# One owned request at a time. Clears/rebinds discard results without
	# blocking the main thread or letting an abandoned load retain resources.
	if _active_pack.is_empty():
		if _load_queue.is_empty():return
		var f:=_load_queue[0]
		var path:=PACK_DIR+f
		if not ResourceLoader.exists(path):
			_failed[f]="asset_missing";_load_queue.pop_front();return
		if ResourceLoader.load_threaded_request(path,"PackedScene",false,ResourceLoader.CACHE_MODE_IGNORE)!=OK:
			_failed[f]="load_request_failed";_load_queue.pop_front();return
		_active_pack=f;_discard_active=false
		return
	var f:=_active_pack
	var path:=PACK_DIR+f
	var status:=ResourceLoader.load_threaded_get_status(path)
	if status==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return
	var discarded:=_discard_active
	_active_pack="";_discard_active=false
	if not discarded and not _load_queue.is_empty() and _load_queue[0]==f:
		_load_queue.pop_front()
	# Every accepted request has exactly one get, including a failed request,
	# which releases its user token. INVALID_RESOURCE means no token remains.
	var pack:PackedScene=null
	if status!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		pack=ResourceLoader.load_threaded_get(path) as PackedScene
	if discarded:return
	if status!=ResourceLoader.THREAD_LOAD_LOADED:_failed[f]="load_failed";return
	if pack==null:_failed[f]="invalid_scene";return
	var node:=pack.instantiate();var found:Dictionary={}
	_collect(node,found,_allowed[f]);node.free()
	if found.size()!=_allowed[f].size():
		_failed[f]="missing_verified_mesh_roles"
		return
	while _lru.size()>=MAX_CACHED_PACKS:
		_cache.erase(_lru.pop_front())
	_cache[f]=found;_touch(f)

func _exit_tree()->void:
	# The node can no longer poll. Drain exactly the currently owned ticket
	# once; this is the only teardown path that may wait for disk IO.
	if not _active_pack.is_empty():
		var path:=PACK_DIR+_active_pack
		if ResourceLoader.load_threaded_get_status(path)!=ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_get(path)
	_active_pack="";_discard_active=false;_load_queue.clear()

func _role(row:Dictionary,d:Dictionary,distance:float)->String:
	var stage:=str(row.status)
	if stage in ["planned","building"]:return str(d.mesh_roles.construction)
	if float(row.condition)<3000:return str(d.mesh_roles.damaged)
	if distance<near_distance_m:return str(d.mesh_roles.near)
	if distance<medium_distance_m:return str(d.mesh_roles.complete)
	return str(d.mesh_roles.far)

func _view_state(row:Dictionary,d:Dictionary)->String:
	if row.status=="planned":return "blueprint_proxy"
	if bool(d.get("state_mesh_proxy",false)):
		if row.status=="building":return "construction_proxy"
		if int(row.condition)<3000:return "damage_proxy"
	return "authored"

func _apply_state(node:MeshInstance3D,state:String)->void:
	if state in ["blueprint_proxy","construction_proxy"]:
		if _proxy_ghost==null:
			_proxy_ghost=StandardMaterial3D.new()
			_proxy_ghost.albedo_color=Color(0.40,0.75,0.95,0.48)
			_proxy_ghost.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
			_proxy_ghost.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		node.material_override=_proxy_ghost
	elif state=="damage_proxy":
		if _proxy_damage==null:
			_proxy_damage=StandardMaterial3D.new()
			_proxy_damage.albedo_color=Color("#9c603f")
			_proxy_damage.roughness=1.0
		node.material_override=_proxy_damage
	else:node.material_override=null

func refresh(lat:float,lon:float,max_distance_m:float=420.0)->Dictionary:
	if _world==null or _authority==null:return {"ok":false}
	max_distance_m=clampf(max_distance_m,1,2000)
	var candidates:Array=[]
	for row in _authority.list_instances():
		var dist:=float(_world.distance_m(lat,lon,float(row.lat),float(row.lon)))
		if dist<=max_distance_m:candidates.append({"row":row,"distance":dist})
	candidates.sort_custom(func(a,b):return a.distance<b.distance if a.distance!=b.distance else str(a.row.id)<str(b.row.id))
	var wanted:Dictionary={}
	var unresolved:=0
	for i in mini(candidates.size(),clampi(max_visible,0,MAX_VISIBLE)):
		var row:Dictionary=candidates[i].row
		var d:Dictionary=_authority.definition(str(row.definition_id))
		var asset_id:=str(d.id)+"_"+_role(row,d,float(candidates[i].distance))
		var pack:=str(d.pack_file)
		var key:=str(row.id)
		var state:=_view_state(row,d)
		wanted[key]=true
		var xy:Array=_world.local_xy(float(row.lat),float(row.lon))
		var pos:=Vector3(float(xy[0]),float(row.height_m)-float(_world.anchor_height),float(xy[1]))
		# Existing current-signature mesh survives pack eviction; don't reload it.
		if _visible_nodes.has(key) and str(_last.get(key,""))==asset_id:
			_visible_nodes[key].position=pos
			if str(_last_state.get(key,""))!=state:_apply_state(_visible_nodes[key],state);_last_state[key]=state
			continue
		if not _cache.has(pack):
			_queue(pack);unresolved+=1
			if _visible_nodes.has(key):_visible_nodes[key].position=pos
			continue
		_touch(pack)
		var mesh:Mesh=_cache[pack].get(asset_id,null)
		if mesh==null:unresolved+=1;continue
		var instance:MeshInstance3D
		if _visible_nodes.has(key):instance=_visible_nodes[key]
		else:
			instance=MeshInstance3D.new();instance.name=key;add_child(instance);_visible_nodes[key]=instance
		instance.mesh=mesh;instance.position=pos;_last[key]=asset_id;_apply_state(instance,state);_last_state[key]=state
		# Models are authored exterior shells at nominal size, no need to scale
		# or duplicate their whole collection/import transforms.
	for key in _visible_nodes.keys():
		if not wanted.has(key):
			_visible_nodes[key].queue_free();_visible_nodes.erase(key);_last.erase(key);_last_state.erase(key)
	return {"ok":true,"visible":_visible_nodes.size(),"unresolved":unresolved,"cached_packs":_cache.size(),"pending_packs":_pending_count(),"failed_packs":_failed.duplicate(true)}

func view_snapshot()->Dictionary:
	var meshes:Dictionary={}
	for key in _visible_nodes:
		var n:MeshInstance3D=_visible_nodes[key]
		meshes[key]={"mesh":str(_last[key]),"visual_state":str(_last_state[key]),"position":[n.position.x,n.position.y,n.position.z],"surface_count":n.mesh.get_surface_count()}
	return {"meshes":meshes,"cached_packs":_cache.size(),"pending_packs":_pending_count(),"failed_packs":_failed.duplicate(true)}
