extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const FaunaLOD=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const Flora=preload("res://game/scripts/vegetation_lod_policy.gd")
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
			var selected:=model.find_child(id+"_"+tier,true,false) as MeshInstance3D
			ck(selected!=null and selected.mesh!=null,"actual selected compact geometry "+id)
			if selected!=null and selected.mesh!=null:
				var actual:=tris(selected.mesh);compact_total+=actual
				ck(actual<=baseline,"compact triangle count does not grow "+id)
				if tier=="R2":
					cheap+=1
					ck(actual<=baseline*.75,"audited R2 reduction "+id)
		model.free()
		await process_frame
	ck(n==313 and cheap==100 and compact_total<r1_total,"actual 313 low-poly natural supports, 100 lower compatible variants")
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
