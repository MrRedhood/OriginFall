extends SceneTree
## Synthetic 256-live/1024-lifetime projection benchmark, real survival,
## family, resolver and MultiMesh code. No save, asset-import or FPS claim.
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const View=preload("res://game/scripts/settler_view.gd")
const ROUNDS:=100
class Ground extends RefCounted:
	var world_seed:=42
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=0.0
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/892062058.076,lon+east/892062058.076]
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:return {"height":0.0,"water":"none"}
	func local_xy(lat:float,lon:float)->Array:return [lon*892062058.076,-lat*892062058.076]
class Owner extends RefCounted:
	var requested:=-1
	func resident_sites(limit:int=-1)->Array:
		requested=limit
		return []
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("CITIZEN_RENDER_PROJECTION "+msg)
func _initialize()->void:call_deferred("_run")
func fixture(w:Ground,camp)->RefCounted:
	var city:=Survival.new(w,null,null,camp)
	var template:Dictionary=city.families.people.values()[0]
	for i in range(30,1024):
		var id:="fixture-%04d"%i
		var p:=template.duplicate(true)
		p.entity_id=id;p.display_name="Fixture %04d"%i
		p.sex="female" if i%2==0 else "male"
		p.age_base=(20+i%25)*365 if i%5!=0 else (i%17)*365
		city.families.people[id]=p
		var st:=Survival._initial_state()
		st.withholding=i%9==0
		if i>=256:st.death_day=0;st.cause="old age";st.withholding=false
		city.states[id]=st
	# Exercise the expensive real relationship lookup path in baseline.
	var males:Array=[];var females:Array=[]
	for p in city.families.people.values():
		if int(city.states[p.entity_id].death_day)<0 and city.families.adult(p.entity_id,0):
			if p.sex=="female":females.append(p.entity_id)
			else:males.append(p.entity_id)
	for i in mini(males.size(),females.size()):
		city.families.pairs[females[i]]={"father_id":males[i],"status":"married","married_day":0}
	return city

func baseline(city)->Dictionary:
	# Exact old hot path: both complete family projections, then the same
	# SettlerView sorted adult/minor cap. Keep originals here so memory
	# sampling measures temporary retained arrays of the real legacy call.
	var living:Array=city.living_residents()
	var workforce:Array=city.workforce_residents()
	var people:Array=living
	if living.size()>View.V1_INSTANCE_CAP:
		var adults:Array=[];var minors:Array=[]
		for p in living:
			if str(p.visual_stage) in ["adult","elder"]:adults.append(p)
			else:minors.append(p)
		var reserve:=mini(16,minors.size())
		people=adults.slice(0,View.V1_INSTANCE_CAP-reserve)+minors.slice(0,mini(minors.size(),View.V1_INSTANCE_CAP-mini(adults.size(),View.V1_INSTANCE_CAP-reserve)))
	var worker_ids:Array=workforce.map(func(p):return p.entity_id)
	return {"people":people,"working_ids":worker_ids,"living_count":living.size(),"full_living":living,"full_workers":workforce}

func witness(projection:Dictionary)->Dictionary:
	var people:Array=[];var workers:Array=[]
	for p in projection.people:
		people.append({"entity_id":p.entity_id,"sex":p.sex,"species_id":p.species_id,"display_name":p.display_name,"visual_stage":p.visual_stage})
		if p.entity_id in projection.working_ids:workers.append(p.entity_id)
	return {"people":people,"working_ids":workers,"living_count":projection.living_count}
func state_digest(city)->String:return JSON.stringify(city.snapshot()).sha256_text()

func check_projection(city,label:String)->void:
	var before:=state_digest(city)
	var old:=baseline(city)
	var new:Dictionary=city.render_roster()
	ck(witness(old)==witness(new),label+" exact legacy identity, order and selected workforce")
	ck(new.people.size()<=64 and new.working_ids.size()<=64,label+" bounded view")
	ck(new.living_count==city.living_count() and old.full_workers.size()==city.workforce_capacity(),label+" full authority unchanged")
	ck(state_digest(city)==before,label+" pure projection")

func crowd_test(view:Node3D)->void:
	# A single triangle fixture tests actual Godot MultiMesh resource and
	# visibility semantics, not asset-import quality or real device FPS.
	var mesh:=ArrayMesh.new()
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3.ZERO,Vector3.RIGHT,Vector3.UP])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var lod:={"path":"fixture","visible_mesh":"Triangle"}
	view._v1_meshes["fixture|Triangle"]={"mesh":mesh,"transform":Transform3D.IDENTITY,"triangles":1}
	for i in 5:
		view._targets.append({"pos":Vector3(i,0,0),"angle":0.0})
		var recipe:={"entity_id":"R%d"%i,"asset_id":"fixture","visual_stage":"adult","sex":"male","display_name":"R%d"%i,"tier":"R2","scale":Vector3.ONE,"lod":lod}
		view._recipes.append(recipe)
		if i<3:view._v1_crowd[i]=recipe
	view._v1_sync_crowd()
	var bucket:MultiMeshInstance3D=view._v1_buckets.values()[0]
	var mm:MultiMesh=bucket.multimesh
	var obj:=mm.get_instance_id()
	ck(mm.instance_count==4 and mm.visible_instance_count==3,"actual visible count excludes capacity slack")
	ck(view.inspection_candidates().size()==3 and view.v1_metrics().crowd_triangles==3,"no phantom picks or triangles")
	view._targets[1].pos=Vector3(1.5,0,0)
	view._v1_sync_crowd()
	var picked:Array=view.inspection_candidates().filter(func(p):return p.id=="R1")
	ck(bucket.multimesh.get_instance_id()==obj and picked.size()==1 and picked[0].transform.origin==Vector3(1.5,0,0),"position update reuses existing MultiMesh and exact CPU pick transform")
	# The headless dummy renderer does not implement transform read-back.
	# A real renderer additionally checks the published GPU-facing value.
	if DisplayServer.get_name()!="headless":
		ck(bucket.multimesh.get_instance_transform(1).origin.is_equal_approx(Vector3(1.5,0,0)),"actual renderer transform read-back")
	view._v1_crowd.erase(2);view._v1_sync_crowd()
	ck(bucket.multimesh.get_instance_id()==obj and mm.visible_instance_count==2 and view.inspection_candidates().size()==2,"within-capacity shrink reuses buffer and exact IDs")
	view._v1_crowd[2]=view._recipes[2];view._v1_crowd[3]=view._recipes[3];view._v1_sync_crowd()
	ck(bucket.multimesh.get_instance_id()==obj and mm.visible_instance_count==4,"same capacity grow reuses buffer")
	view._v1_crowd[4]=view._recipes[4];view._v1_sync_crowd()
	var bigger:MultiMesh=bucket.multimesh
	ck(bigger.get_instance_id()!=obj and bigger.instance_count==8 and bigger.visible_instance_count==5,"bounded geometric growth")
	for i in range(1,5):view._v1_crowd.erase(i)
	view._v1_sync_crowd()
	ck(bucket.multimesh.instance_count==1 and bucket.multimesh.visible_instance_count==1 and view.inspection_candidates().size()==1,"large shrink releases excess capacity")
	ck(view.follow_sample("R0").name=="R0","stable identity independent of buffer allocation")
	# Exercise the exact picked identity changing representation to an
	# individual actor, independent of real asset import (covered by the
	# existing V1 virtual game entry on the actual checked mobile stage).
	view._v1_crowd.clear();view._v1_sync_crowd()
	view._recipes[0].tier="R0"
	var promoted:=Node3D.new();view.add_child(promoted)
	promoted.position=Vector3(2,1,0);view.actors[0]=promoted
	ck(view.follow_sample("R0").name=="R0" and view.follow_sample("R0").position==promoted.position,"exact identity follows promoted individual instead of retired R2 bucket")

# A retired actor is hidden synchronously but lives until Godot drains the
# deferred free queue; keep admission accounting intact and telemetry honest.
func retirement_test(view:Node3D)->void:
	for i in 5:
		var actor:=Node3D.new();view.add_child(actor);view.actors[i]=actor
		view.presenter._active[actor.get_instance_id()]={"ref":weakref(actor),"tier":"R0","triangles":2100}
	view._retire(0)
	var m:Dictionary=view.v1_metrics()
	ck(m.individual_actors==4 and m.individual_close==4 and m.individual_triangles==8400,"hidden pending-retire actor does not inflate visible metric")
	ck(m.individual_allocated_actors==5 and m.individual_allocated_close==5 and m.individual_allocated_triangles==10500,"admission retains allocation cost until deferred free")
	await process_frame
	m=view.v1_metrics()
	ck(m.individual_allocated_close==4 and m.individual_close==4,"deferred deletion releases allocation without visible budget change")

func _run()->void:
	var world:=Ground.new();var camp:=Camp.new();camp.populate(0,0)
	var city:=fixture(world,camp)
	ck(city.living_count()==256 and city.states.size()==1024 and city.families.pairs.size()>50,"explicit synthetic large population and relationship workload")
	check_projection(city,"256 live")
	for i in 5:baseline(city);city.render_roster()
	var baseline_usec:=0;var candidate_usec:=0
	# Alternate ordering to reduce warm-up bias; workload identical.
	for round in ROUNDS:
		if round%2==0:
			var t:=Time.get_ticks_usec();baseline(city);baseline_usec+=Time.get_ticks_usec()-t
			t=Time.get_ticks_usec();city.render_roster();candidate_usec+=Time.get_ticks_usec()-t
		else:
			var t:=Time.get_ticks_usec();city.render_roster();candidate_usec+=Time.get_ticks_usec()-t
			t=Time.get_ticks_usec();baseline(city);baseline_usec+=Time.get_ticks_usec()-t
	var held_before:int=OS.get_static_memory_usage()
	var old:=baseline(city)
	var baseline_bytes:int=OS.get_static_memory_usage()-held_before
	var baseline_json_bytes:=JSON.stringify(old).to_utf8_buffer().size()
	old.clear()
	held_before=OS.get_static_memory_usage()
	var new:Dictionary=city.render_roster()
	var candidate_bytes:int=OS.get_static_memory_usage()-held_before
	var candidate_json_bytes:=JSON.stringify(new).to_utf8_buffer().size()
	print("CITIZEN_PROJECTION_BENCH ",JSON.stringify({"rounds":ROUNDS,"living":city.living_count(),"lifetime":city.states.size(),"relationships":city.families.pairs.size(),"baseline_usec":baseline_usec,"candidate_usec":candidate_usec,"baseline_temporary_static_bytes":baseline_bytes,"candidate_temporary_static_bytes":candidate_bytes,"baseline_json_bytes":baseline_json_bytes,"candidate_json_bytes":candidate_json_bytes,"view_sha256":JSON.stringify(witness(new)).sha256_text(),"scope":"host real projection, not sustained Android FPS"}))
	# Same-day changes must not be hidden by an unsafe day-only cache.
	var chosen:String=new.people[0].entity_id
	city.states[chosen].withholding=not city.states[chosen].withholding
	check_projection(city,"same-day withholding")
	var view:=View.new();root.add_child(view)
	var owner:=Owner.new()
	view.refresh(world,camp,owner,Vector3.ZERO,800.0,true,null,null,{},city.render_roster())
	var before_follow:Dictionary=view.follow_sample(chosen)
	ck(not before_follow.is_empty() and owner.requested==city.render_roster().working_ids.size(),"actual bounded work target request and follow sample")
	# Remove another admitted citizen so a previously hidden identity
	# fills the cap. The followed resident still resolves by exact ID.
	var other:String=city.render_roster().people[1].entity_id
	city.states[other].death_day=0;city.states[other].cause="old age"
	var replacement:Dictionary=city.render_roster()
	view.refresh(world,camp,owner,Vector3.ZERO,800.0,true,null,null,{},replacement)
	ck(replacement.people.size()==64 and view.follow_sample(other).is_empty() and view.follow_sample(chosen).name==before_follow.name,"follow survives a cap roster replacement")
	city.families.people[chosen].age_base=65*365
	view.refresh(world,camp,owner,Vector3.ZERO,800.0,true,null,null,{},city.render_roster())
	ck(view.follow_sample(chosen).name==before_follow.name and city.render_roster().people[0].visual_stage=="elder","follow preserves exact ID across its own visual age transition")
	city.states[chosen].death_day=0;city.states[chosen].cause="old age"
	check_projection(city,"same-day death")
	view.refresh(world,camp,owner,Vector3.ZERO,800.0,true,null,null,{},city.render_roster())
	ck(view.follow_sample(chosen).is_empty(),"dead follow target is not fabricated")
	view.free()
	# Few adults: fill available slots with minors, exactly like old refresh.
	for id in city.states:
		if int(city.states[id].death_day)<0:city.families.people[id].age_base=7*365
	check_projection(city,"large minor-heavy roster")
	for id in city.states:
		city.states[id].death_day=0;city.states[id].cause="old age"
	check_projection(city,"extinction")
	var crowd:=View.new();root.add_child(crowd);crowd_test(crowd);crowd.free()
	var retirement:=View.new();root.add_child(retirement)
	await retirement_test(retirement);retirement.free()
	print("CITIZEN_RENDER_PROJECTION_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
