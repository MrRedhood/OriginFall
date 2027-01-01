extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const FaunaLOD=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const Flora=preload("res://game/scripts/vegetation_lod_policy.gd")
const Preview=preload("res://planet_preview.gd")
const MeshIndex=preload("res://game/scripts/natural_pack_mesh_index.gd")
var checks:=0
var failures:=0

func ck(v:bool,msg:String)->void:
	checks+=1
	if not v:failures+=1;printerr("FAIL: ",msg)

func tris(mesh:Mesh)->int:
	var n:=0
	for i in range(mesh.get_surface_count()):
		var a=mesh.surface_get_arrays(i)
		if a[Mesh.ARRAY_INDEX]!=null and not a[Mesh.ARRAY_INDEX].is_empty():n+=int(a[Mesh.ARRAY_INDEX].size()/3)
		else:n+=int(a[Mesh.ARRAY_VERTEX].size()/3)
	return n

# Exact imported canopy sibling, actual planet decoration queue/mesh index/
# motion path, and in-place quality swap. No synthetic geometry or stock.
func live_canopy(id:String,file:String,old_count:int,far_count:int,near_count:int)->void:
	var packed:=load("res://natural_assets/"+file) as PackedScene
	ck(packed!=null,"actual canopy pack loaded "+id)
	if packed==null:return
	var actual:=packed.instantiate()
	var original:=actual.find_child(id+"_R2",true,false) as MeshInstance3D
	var generated:=actual.find_child(id+"_R2_mobile_v1",true,false) as MeshInstance3D
	ck(original!=null and generated!=null and tris(original.mesh)==old_count and tris(generated.mesh)==far_count,"original rejected tier retained; exact generated R2 "+id)
	if original==null or generated==null:actual.free();return
	var scene:=Preview.new()
	var policy=scene.flora_lod
	ck(policy.mobile_far.size()==10 and policy.mesh_name(id,"R2")==id+"_R2_mobile_v1","exact compact overlay admission")
	var index:=MeshIndex.extract(packed,scene._is_pack_mesh_name)
	ck(index.ok and index.meshes.has(id+"_R2_mobile_v1") and not index.meshes.has(id+"_R2"),"actual pack importer index chooses versioned mesh only")
	if not index.ok or not index.meshes.has(id+"_R2_mobile_v1"):actual.free();scene.free();return
	scene.binds[id]=file
	scene.vegetation_bindings=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
	scene.pack_cache[file]=index.meshes
	# A wrong actual asset under the new name must fail closed, not silently
	# regress to the rejected card.
	var exact:Mesh=index.meshes[id+"_R2_mobile_v1"]
	index.meshes[id+"_R2_mobile_v1"]=original.mesh
	ck(scene._cached_mesh(id,file,id+"_R2")==null,"wrong actual triangle count rejected")
	index.meshes[id+"_R2_mobile_v1"]=exact
	var holder:=Node3D.new();root.add_child(holder)
	var c:=Vector2i(3,0)
	scene.chunks[c]=holder
	scene._flora_lod_focus=Vector2i.ZERO
	scene._flora_lod_profile="low"
	scene.graphics_preferences.profile="low"
	scene.chunk_natural[c]=[{"id":"PLANT:qa-exact-"+id,"asset":id,"position":Vector3(1,0,1),"rotation":0.4,"scale":1.0}]
	scene._queue_life_decorations(c,holder)
	for i in 6:
		scene._process_decorations()
		await process_frame
	ck(holder.get_child_count()==1 and scene.decoration_queue.is_empty(),"actual bounded decoration queue attaches one mature canopy "+id)
	if holder.get_child_count()!=1:
		holder.free();actual.free();scene.free();return
	var model:=holder.get_child(0) as MultiMeshInstance3D
	var mm:=model.multimesh
	ck(mm.instance_count==1 and model.get_meta("flora_lod_tier")== "R2" and tris(mm.mesh)==far_count,"actual live versioned compact geometry "+id)
	var saved:Dictionary=model.get_meta("inspect_items")[0].duplicate(true)
	var buffer:=mm.buffer
	for surface in mm.mesh.get_surface_count():
		ck(mm.mesh.surface_get_material(surface) is ShaderMaterial,"actual versioned far uses existing wind shader")
	scene.graphics_preferences.profile="balanced"
	scene._refresh_vegetation_lod(Vector2i.ZERO)
	for i in 6:
		scene._process_decorations()
		await process_frame
	ck(holder.get_child_count()==1 and holder.get_child(0)==model and model.multimesh==mm and model.get_meta("flora_lod_tier")=="R1" and tris(mm.mesh)==near_count,"balanced restores exact R1 in same MultiMesh "+id)
	ck(model.get_meta("inspect_items")[0]==saved and mm.buffer==buffer,"same source identity and instance data")
	if DisplayServer.get_name()!="headless":
		var picks:Array=scene._inspect_candidates()
		ck(picks.size()==1 and picks[0].id==saved.id and picks[0].transform.origin.is_equal_approx(saved.position),"real uploaded transform remains selectable")
	ck(scene._flora_lod_swaps.is_empty(),"no pending stationary swap")
	# The actual legacy tier remains original, with no optional sibling
	# selection even if a generated pack is present in a test environment.
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	var legacy:=Flora.new()
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	ck(legacy.mobile_far.is_empty() and legacy.select(id,"low",c,Vector2i.ZERO,true)=="R1","legacy original policy unchanged")
	holder.free();actual.free();scene.free()

func _initialize()->void:call_deferred("_run")
func _run()->void:
	ck(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1","actual V1 Android core stage")
	var core:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_core_manifest.json"))
	var policy:=Flora.new()
	var r1_total:=0;var compact_total:=0;var cheap:=0;var n:=0
	var groups:Dictionary={}
	for row in core.natural_support:
		var path:String=row.runtime_path
		if not groups.has(path):groups[path]=[]
		groups[path].append(row.id)
	for path in groups:
		var pack:=ResourceLoader.load(path) as PackedScene
		ck(pack!=null,"actual natural pack "+path)
		if pack==null:continue
		var model:=pack.instantiate()
		for id in groups[path]:
			var base:=model.find_child(id+"_R1",true,false) as MeshInstance3D
			ck(base!=null and base.mesh!=null,"actual mature R1 "+id)
			if base==null or base.mesh==null:continue
			n+=1
			var baseline:=tris(base.mesh);r1_total+=baseline
			var tier:=policy.select(id,"low",Vector2i.ZERO,Vector2i.ZERO,true,true)
			ck(tier in ["R1","R2"] and policy.select(id,"high",Vector2i.ZERO,Vector2i.ZERO,true,true)=="R1","no V2 R0 foliage even high settings")
			ck(policy.select(id,"low",Vector2i.ZERO,Vector2i.ZERO,false,true)=="R1","lifecycle protected")
			var selected:=model.find_child(policy.mesh_name(id,tier),true,false) as MeshInstance3D
			ck(selected!=null and selected.mesh!=null,"actual selected compact geometry "+id)
			if selected!=null and selected.mesh!=null:
				var actual:=tris(selected.mesh);compact_total+=actual
				ck(actual<=baseline,"compact triangle count does not grow "+id)
				if tier=="R2":
					cheap+=1
					ck(actual<=baseline*.75,"audited R2 reduction "+id)
		model.free()
		await process_frame
	ck(n==313 and policy.mobile_far.size()==10 and cheap==110 and compact_total<r1_total,"actual 313 low-poly natural supports, 110 lower compatible variants")
	await live_canopy("PLT-000055","Botanical_Herbs_Flora_006.glb",6,199,280)
	await live_canopy("PLT-000195","Forest_Coastal_Ornamental_Flora_019.glb",184,181,244)
	await live_canopy("PLT-000196","Forest_Coastal_Ornamental_Flora_019.glb",200,167,224)
	await live_canopy("PLT-000199","Forest_Coastal_Ornamental_Flora_019.glb",184,176,236)
	await live_canopy("PLT-000147","Fiber_Woodland_Flora_015.glb",6,113,152)
	await live_canopy("PLT-000149","Fiber_Woodland_Flora_015.glb",6,146,196)
	await live_canopy("PLT-000001","Wild_Fruits_Flora_001.glb",6,149,200)
	await live_canopy("PLT-000026","Wild_Fruits_Flora_003.glb",6,137,184)
	await live_canopy("PLT-000028","Wild_Fruits_Flora_003.glb",6,131,176)
	await live_canopy("PLT-000029","Wild_Fruits_Flora_003.glb",6,137,184)
	var presenter:=Presenter.new();root.add_child(presenter)
	presenter.set_detail_limit(6)
	var animal_count:=0;var animated_count:=0;var static_count:=0;var fauna_before:=0;var fauna_after:=0
	var overlays:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_geometry_overlay.json"))
	for pack in overlays.packs:
		for row in pack.models:
			if int(row.get("roster_revision",0))!=0:continue # extension has its own mandatory render suite
			var id:=str(row.get("id",""))
			if not (id.begins_with("FAU-") or id.begins_with("PAN-") or id.begins_with("JUV-")):continue
			animal_count+=1
			var snap:Dictionary={"id":"mobile-"+str(animal_count),"species_id":id,"visual_detail":"near"}
			if id.begins_with("JUV-"):
				snap["taxon_model_id"]=id.trim_prefix("JUV-");snap["life_stage"]="juvenile"
			ck(presenter.show_entity(snap,Vector3.ZERO,0.0,"idle"),"legacy near baseline "+id+" "+presenter.get_last_error())
			var eid:String=snap.id
			var pre:Dictionary=presenter.get_entity_visual_state(eid);fauna_before+=int(pre.get("mesh_triangles",0))
			presenter.remove_entity(eid)
			snap["low_poly"]=true
			ck(presenter.show_entity(snap,Vector3.ZERO,0.0,"idle"),"low poly actual animal "+id+" "+presenter.get_last_error())
			var state:Dictionary=presenter.get_entity_visual_state(eid)
			ck(state.get("mesh_name")==id+"_R1","actual R1 role, never expensive R0 "+id)
			if FaunaLOD.static_only(id):
				static_count+=1
				ck(not state.get("near",true) and state.get("source")=="static_distance_lod","unskinned low role remains static "+id)
				var metrics:Dictionary=presenter.get_visual_counts()
				fauna_after+=int(metrics.get("static_batch",{}).get("triangles",0))
			else:
				animated_count+=1
				ck(state.get("near",false) and state.get("low_poly",false) and state.get("mesh_triangles",1000)<=500 and state.get("source")!="static_distance_lod","actual skinned R1 animation active "+id)
				fauna_after+=int(state.get("mesh_triangles",0))
			presenter.remove_entity(eid)
			await process_frame
	ck(animal_count==34 and animated_count==30 and static_count==4 and fauna_before>fauna_after,"all 34 selected live/juvenile models lower triangle roles")
	print("V2_MOBILE_LOD_QA checks=",checks," failures=",failures," flora_models=",n," compatible_R2=",cheap," flora_before=",r1_total," flora_after=",compact_total," fauna_models=",animal_count," animated_R1=",animated_count," static_R1=",static_count," fauna_before=",fauna_before," fauna_after=",fauna_after)
	presenter.queue_free();await process_frame;quit(1 if failures else 0)
