extends SceneTree
const Index=preload("res://game/scripts/natural_pack_mesh_index.gd")
const Policy=preload("res://game/scripts/vegetation_lod_policy.gd")
const Preview=preload("res://planet_preview.gd")
var policy:=Policy.new()
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func accepts(name:String)->bool:
	var optional:bool=(name.ends_with("_R0") and policy.allowed(name.trim_suffix("_R0"),"R0")) or (name.ends_with("_R2") and policy.allowed(name.trim_suffix("_R2"),"R2"))
	return optional or name.ends_with("R1") or name.ends_with("_seedling") or name.ends_with("_harvested") or name.ends_with("_dead") or name.ends_with("_vegetative") or name.ends_with("_flowering") or name.ends_with("_stressed")
func legacy(n:Node,meshes:Dictionary)->void:
	if n is MeshInstance3D and accepts(str(n.name)):meshes[str(n.name)]=n.mesh
	for child in n.get_children():legacy(child,meshes)
func pack_fixture(nested:bool=false)->PackedScene:
	var n:=Node3D.new()
	if not nested:
		var leaf:=MeshInstance3D.new();leaf.name="QA-000001_R1";leaf.mesh=BoxMesh.new();n.add_child(leaf);leaf.owner=n
	else:
		var path:="user://natural_mesh_index_nested_fixture.tscn"
		var child_pack:=pack_fixture(false)
		ResourceSaver.save(child_pack,path)
		var loaded:=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		var child:=loaded.instantiate();n.add_child(child);child.owner=n
	var pack:=PackedScene.new();pack.pack(n);n.free();return pack
func run()->void:
	var files:=DirAccess.get_files_at("res://natural_assets")
	var pack_count:=0;var mesh_count:=0
	var direct_times:Array[int]=[];var legacy_times:Array[int]=[]
	for file in files:
		if not file.ends_with(".glb"):continue
		var pack:=ResourceLoader.load("res://natural_assets/"+file,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
		ck(pack!=null,"Actual imported natural pack "+file)
		if pack==null:continue
		pack_count+=1
		var t:=Time.get_ticks_usec()
		var indexed:=Index.extract(pack,accepts)
		direct_times.append(Time.get_ticks_usec()-t)
		var old:Dictionary={}
		t=Time.get_ticks_usec();var tree:=pack.instantiate();legacy(tree,old);tree.free();legacy_times.append(Time.get_ticks_usec()-t)
		ck(indexed.ok,"Flat checked pack supports direct index "+file)
		if not indexed.ok:continue
		var direct:Dictionary=indexed.meshes
		ck(direct.keys()==old.keys(),"Same deterministic mesh names/order "+file)
		for key in old:
			ck(direct.get(key)==old[key],"Same actual Mesh resource "+str(key))
			mesh_count+=1
	ck(pack_count>=30 and mesh_count>500,"Actual staged imported pack coverage")
	# A nested PackedScene can override properties, so use legacy fallback.
	var nested:=pack_fixture(true)
	ck(not Index.extract(nested,accepts).ok,"Nested instance rejected for legacy fallback")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://natural_mesh_index_nested_fixture.tscn"))
	var flat:=pack_fixture(false)
	ck(Index.extract(flat,accepts).ok,"Ordinary flat fixture works")
	# Cold wind mesh duplication and group allocation are deliberately split.
	var p:=Preview.new();var holder:=Node3D.new();p.add_child(holder);p.chunks[Vector2i.ZERO]=holder
	var mesh:=BoxMesh.new();mesh.material=StandardMaterial3D.new()
	var asset:="QA-000001";var name:=asset+"_R1"
	p.binds[asset]="fixture.glb";p.pack_cache["fixture.glb"]={name:mesh}
	p.vegetation_bindings[asset]={"kind":"tree","form":"oak"}
	for i in 2:
		p.decoration_queue.append({"revision":p.stream_revision,"cell":Vector2i.ZERO,"holder":holder,"id":asset,"mesh_name":name,"items":[{"id":"QA:%d"%i,"asset":asset,"scale":1.0,"growth_scale":1.0,"rotation":0.0,"position":Vector3(i,0,0)}]})
	p._process_decorations()
	ck(p._decoration_cold_work and p.wind_cache.has(name) and p.decoration_queue.size()==2 and holder.get_child_count()==0,"Cold shared mesh prep yields without losing group tickets")
	p._process_decorations()
	ck(p.decoration_queue.size()<=1 and holder.get_child_count()>=1,"Next frame publishes at least one warm exact group within time budget")
	if not p.decoration_queue.is_empty():p._process_decorations()
	ck(p.decoration_queue.is_empty() and holder.get_child_count()==2,"All warm groups publish without loss")
	for child in holder.get_children():
		ck(child.multimesh.mesh==p.wind_cache[name] and child.multimesh.instance_count==1,"Groups share same prepared mesh")
	ck(mesh.material is StandardMaterial3D,"Imported source material unchanged")
	p.free()
	print("NATURAL_PACK_MESH_INDEX checks=",checks," failures=",failures," packs=",pack_count," matched_meshes=",mesh_count," direct_max_us=",direct_times.max()," legacy_max_us=",legacy_times.max()," direct_total_us=",direct_times.reduce(func(a,b):return a+b,0)," legacy_total_us=",legacy_times.reduce(func(a,b):return a+b,0))
	quit(1 if failures else 0)
