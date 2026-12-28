extends SceneTree
## Exercise existing deterministic citizen appearance, without inventing job data.
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
var checks:=0
var failed:=0
func ck(c:bool,msg:String):
	checks+=1
	if not c:failed+=1;push_error(msg)
func _initialize():call_deferred("run")
func get_materials(actor:Node,visible_only:bool)->Dictionary:
	var out:Dictionary={};var stack:Array[Node]=[actor]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is MeshInstance3D and n.mesh!=null and (n.visible or not visible_only):
			for i in n.mesh.get_surface_count():
				var mat:Material=n.get_active_material(i)
				if mat!=null:out[str(mat.resource_name)]=mat
		for ch in n.get_children():stack.append(ch)
	return out
func run():
	var r:=Resolver.new();ck(r.load_catalog(),"Real checked registry")
	if not r.valid:quit(1);return
	const ids=["CIT-SPC-000001-adult-male-02","CIT-SPC-000001-elder-male-01","CIT-SPC-000001-elder-female-01"]
	var p:=Presenter.new()
	for id in ids:
		ck(r.rows.has(id) and not id in r.founders.values(),"Existing nonfounder identity only "+id)
		var row:Dictionary=r.rows[id];var selected:Dictionary={}
		for i in 150:
			var person={"entity_id":"garment-qa-%d"%i,"species_id":row.species_id,"visual_stage":row.stage,"sex":row.sex,"display_name":"Supplied native name","appearance_seed":"practical-garment-seed-%d"%i}
			var near:=r.resolve(person,"qa-world","R0")
			ck(near.ok,"Valid existing seed resolution")
			if near.asset_id==id:
				selected=near
				var far:=r.resolve(person,"qa-world","R1")
				ck(far.ok and far.asset_id==id and far.appearance_hash==near.appearance_hash and far.visual_signature==near.visual_signature and far.entity_id==near.entity_id and far.display_name==near.display_name,"Distance changes selected mesh only, not identity")
				var renamed=person.duplicate();renamed.display_name="Externally renamed"
				ck(r.resolve(renamed,"qa-world","R0").appearance_hash==near.appearance_hash,"Name does not regenerate appearance")
				break
		ck(not selected.is_empty(),"Actual deterministic seeded appearance selects "+id)
		if selected.is_empty():continue
		var request:=p.request(selected);ck(request.ok,"Actual visual pack")
		if not request.ok:continue
		while p.pending!="":
			await process_frame
			if not p.poll().ok:break
		var built:=p.instantiate_ready(selected);ck(built.ok,"Actual fitted layer subtree instantiation")
		if not built.ok:continue
		var actor:Node3D=built.actor;root.add_child(actor)
		ck(actor.get_meta("display_name")=="Supplied native name" and actor.get_meta("citizen_entity_id")==selected.entity_id,"Native authority fields unchanged")
		var source:Node=p.packs[selected.lod.path].instantiate()
		var src_mats:=get_materials(source,false)
		var mats:=get_materials(actor,true)
		for suffix in ["_practical_base_close","_practical_outer_close","_practical_bound_edge_close"]:
			var nm:String=id+suffix
			ck(mats.has(nm) and src_mats.has(nm) and nm in selected.cloth_materials,"Actual fitted weave material and explicit cloth semantics "+nm)
			if mats.has(nm) and src_mats.has(nm):
				ck(mats[nm]!=src_mats[nm] and mats[nm].albedo_color.is_equal_approx(src_mats[nm].albedo_color*selected.cloth_tint),"Visual seed tint duplicates only the fitted textile material")
				ck(mats[nm].normal_texture==src_mats[nm].normal_texture and mats[nm].albedo_texture==src_mats[nm].albedo_texture,"Shared compact weave maps, no per-person texture copies")
		for suffix in ["_skin","_hair"]:
			var nm:String=id+suffix
			ck(mats.has(nm) and mats[nm]==src_mats[nm],"No mutation of skin or hair art "+nm)
		ck(not actor.has_meta("profession") and not actor.has_meta("occupation"),"No invented job identity")
		actor.free();source.free()
		var distant:=selected.duplicate(true);distant.tier="R1";distant.lod=row.lods.R1
		var far:=p.instantiate_ready(distant);ck(far.ok,"Actual original R1 remains usable")
		if far.ok:
			var lower:=get_materials(far.actor,true)
			for nm in lower:ck(not str(nm).contains("_practical_"),"Distant tier retains original lower materials")
			far.actor.free()
	p.clear_cache()
	print("PRACTICAL_GARMENT_PRESENTER_QA checks=",checks," failures=",failed)
	quit(1 if failed else 0)
