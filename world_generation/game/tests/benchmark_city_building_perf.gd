extends SceneTree
## Same host workload runs on the baseline and optimized implementation.
## Real construction/stock transactions using a fixed suitable-terrain test
## provider and an explicitly synthetic 256-adult benchmark population.
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const REPETITIONS:=120
const RECORD_COUNT:=1024
const FINISHED:=960
const CITIZENS:=256
const VIEW_LIMIT:=48
class FlatVirtual extends Virtual:
	func assess_site(_lat:float,_lon:float,_footprint_m:float,_day:int=0)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int=0)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":.4,"biome":4,"climate":{}}
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+message)
func _initialize()->void:call_deferred("run")
func _time_samples(action:Callable,count:int)->Dictionary:
	var samples:Array[int]=[]
	for i in count:
		var start:=Time.get_ticks_usec()
		action.call()
		samples.append(Time.get_ticks_usec()-start)
	var total:=0
	for v in samples:total+=v
	samples.sort()
	return {"calls":count,"total_us":total,"p50_us":samples[ceili(count*.5)-1],"p95_us":samples[ceili(count*.95)-1],"p99_us":samples[ceili(count*.99)-1]}
func _worksites(owner,limit:int)->Array:
	# Baseline exact prefix, candidate bounded read. Both return the same
	# visible workers and never change simulation workforce authority.
	return owner.resident_sites(limit) if owner.has_method("housing_capacity_in_radius") else owner.resident_sites().slice(0,limit)
func _legacy_housing(w,owner,point:Array,radius:float=2000.0,limit:int=CITIZENS)->int:
	var total:=0
	for row in owner.list_instances():
		if not owner.is_operational(row.id):continue
		var d:Dictionary=owner.definition(row.definition_id)
		if d.role!="shelter" or int(d.capacity)<=0:continue
		if w.distance_m(point[0],point[1],row.lat,row.lon)<=radius:total+=int(d.capacity)
	return mini(total,limit)
func _state_hash(owner,stock,survival)->String:
	return JSON.stringify([owner.snapshot(),stock.snapshot(),survival.snapshot()],"",true,true).sha256_text()
func run()->void:
	var w:=FlatVirtual.new()
	ck(w.configure_virtual(20261230),"Actual virtual 1500 km coordinate and tile contract")
	var session:=Session.new()
	ck(session.configure(w),"Actual verified full V2 catalog")
	if not session.ready:quit(1);return
	var catalog=session.catalog
	var stock:=Production.new(catalog)
	var owner:=Construction.new()
	ck(owner.configure(w,stock,session.definitions,0,16),"Actual construction authority with 2,360 plans")
	# Keep the scenario intentionally isolated from production saves and
	# the original thirty-survivor arrival/canonical mode.
	var home:Array=w.from_global_meters(750000,750000)
	var camp:=Camp.new();camp.populate(home[0],home[1])
	for i in range(camp.residents.size(),CITIZENS):
		camp.residents.append({"entity_id":"benchmark-%03d"%i,"species_id":"SPC-000001","visual_stage":"adult","sex":"female" if i%2 else "male","display_name":"Benchmark adult %d"%i})
	var survival:=Survival.new(w,stock,owner,camp)
	ck(survival.living_count()==CITIZENS,"Actual 256-person survival registry")
	owner.assign_camp(home)
	ck(owner.reconcile_city_workforce(CITIZENS),"256-person workforce capacity")
	var ids:Array[String]=[]
	var supplies:Dictionary={}
	for i in RECORD_COUNT:
		var id:="BLD-000031" if i%16==0 else "BLD-000001"
		var d:Dictionary=owner.definition(id)
		var point:Array=w.from_global_meters(750025+(i%32)*10,750025+int(i/32)*10)
		var placed:Dictionary=owner.place(id,point[0],point[1],0,d.techs,true,"Stone Age")
		if not placed.ok:ck(false,"Actual nonoverlapping tile placement "+str(i)+" "+str(placed));quit(1);return
		ids.append(placed.instance.id)
		if i<FINISHED:
			for stage in d.stages:
				for material in stage.materials:supplies[material]=int(supplies.get(material,0))+int(stage.materials[material])
	for id in supplies:ck(stock.credit_external(id,int(supplies[id]),"fixture:building-performance:"+str(id)),"Explicit finite benchmark-owned material "+str(id))
	for batch in range(0,FINISHED,CITIZENS):
		# First 256 were assigned on placement; later crews replace completed
		# ones in the same actual construction owner.
		if batch>0:
			for i in range(batch,mini(batch+CITIZENS,FINISHED)):
				if not owner.set_crew(ids[i],1).ok:ck(false,"Assign genuine new crew "+ids[i]);quit(1);return
		var target:=owner.current_day()+3
		while owner.current_day()<target or owner.pending_work():
			var result:Dictionary=owner.advance_budget(target,100000)
			if not result.ok:ck(false,"Actual staged construction calendar "+str(result));quit(1);return
	ck(owner.instance_count()==RECORD_COUNT and owner.finished_structures()==FINISHED,"960 completed, 64 outstanding genuine tile records")
	for i in range(FINISHED,RECORD_COUNT):ck(owner.set_crew(ids[i],1).ok,"Existing active worksite crew "+ids[i])
	ck(owner.resident_sites().size()==64 and _worksites(owner,VIEW_LIMIT)==owner.resident_sites().slice(0,VIEW_LIMIT),"Exact bounded worker-location prefix; all 64 real workers preserved")
	ck(owner.workforce_snapshot().used==64,"No render query changes actual workforce")
	ck(survival._housing_capacity()==_legacy_housing(w,owner,home) and survival._housing_capacity()==256,"Exact housing capacity parity")

	ck(stock.audit().valid,"Conserved actual construction material ledger")
	var source:=Source.new();ck(source.configure(w,owner),"Read-only building view source")
	var camera:Array=w.from_global_meters(750075,750075)
	w.set_anchor(camera[0],camera[1])
	var actual:=source.render_snapshot(camera[0],camera[1],420,VIEW_LIMIT)
	ck(actual.ok and actual.rows.size()==VIEW_LIMIT and actual.rows.all(func(r):return r.status=="complete"),"48 actual completed local building projections")
	var renderer:=Presenter.new();root.add_child(renderer)
	ck(renderer.bind(w,owner),"Actual approved pack renderer and full catalog")
	var deadline:=Time.get_ticks_msec()+15000
	var ready:=false
	while Time.get_ticks_msec()<deadline:
		var viewed:Dictionary=renderer.refresh(camera[0],camera[1],420)
		if viewed.ok and viewed.unresolved==0 and viewed.batched==48:ready=true;break
		await process_frame
	ck(ready and renderer.batch_metrics().instances==48,"48 authored buildings simultaneously batched")
	if not ready:renderer.free();quit(1);return
	var expected:Dictionary=renderer.view_snapshot()
	var picks:Array=renderer.inspection_candidates()
	var desk:=Desk.new();root.add_child(desk)
	desk._current_instance=ids[FINISHED]
	var context:=func():return {"camp":true,"research_enabled":true,"era":"Stone Age","techs":Session.TECHS,"research_gates":session.research.gates,"lat":camera[0],"lon":camera[1],"day":owner.current_day(),"origincoin":{"active":false}}
	ck(desk.bind(owner,stock,context) and desk._instances.size()==RECORD_COUNT and desk._current_instance==ids[FINISHED],"Actual populated workshop selector keeps every authoritative identity")
	var before_choices:Array=desk._instances.map(func(r):return r.id)
	var before_definitions:Array=desk._defs.map(func(d):return d.id)
	var before_hash:=_state_hash(owner,stock,survival)
	var memory_before:=OS.get_static_memory_usage()
	var metrics:Dictionary={}
	metrics["housing_and_worksite"]=_time_samples(func():
		survival._housing_capacity()
		_worksites(owner,VIEW_LIMIT)
		owner.workstations()
		owner.homes_in_radius(home[0],home[1],2000),REPETITIONS)
	metrics["local_view_projection"]=_time_samples(func():source.render_snapshot(camera[0],camera[1],420,VIEW_LIMIT),REPETITIONS)
	metrics["unchanged_building_refresh"]=_time_samples(func():renderer.refresh(camera[0],camera[1],420),REPETITIONS)
	metrics["unchanged_batch_sync"]=_time_samples(func():renderer._sync_batches(),REPETITIONS)
	metrics["visual_catalog_projection"]=_time_samples(func():source.visual_catalog(),12)
	metrics["workshop_refresh"]=_time_samples(func():desk.refresh(),12)
	ck(desk._instances.map(func(r):return r.id)==before_choices and desk._defs.map(func(d):return d.id)==before_definitions and desk._current_instance==ids[FINISHED],"Repeated workshop refresh preserves all choices and selected building")
	ck(renderer.view_snapshot()==expected and renderer.inspection_candidates()==picks,"Repeated presentation reads preserve every mesh/position/pick")
	ck(renderer.batch_metrics().updated_buckets==0 and renderer.batch_metrics().instances==48,"Unchanged rendering leaves buffers unchanged")
	ck(_state_hash(owner,stock,survival)==before_hash and stock.audit().valid,"All benchmark reads preserve exact authoritative state and finite stock")
	var receipt:Dictionary={"schema":1,"buildings":owner.instance_count(),"completed":owner.finished_structures(),"citizens":survival.living_count(),"batched":renderer.batch_metrics().instances,"buckets":renderer.batch_metrics().buckets,"metrics":metrics,"static_memory_before_bytes":memory_before,"static_memory_after_bytes":OS.get_static_memory_usage(),"static_memory_peak_bytes":OS.get_static_memory_peak_usage(),"state_hash":before_hash,"view_hash":JSON.stringify(expected,"",true,true).sha256_text(),"engine":str(Engine.get_version_info().get("string","")),"os":OS.get_name(),"optimized":owner.has_method("housing_capacity_in_radius"),"benchmark_script_sha256":FileAccess.get_sha256("res://game/tests/benchmark_city_building_perf.gd")}
	if owner.has_method("housing_capacity_in_radius"):
		for radius in [1.0,40.0,200.0,420.0,2000.0]:
			for cap in [1,48,256,10000]:
				ck(owner.housing_capacity_in_radius(home[0],home[1],radius,cap)==_legacy_housing(w,owner,home,radius,cap),"Scalar radius/cap parity %s/%s"%[radius,cap])
		ck(owner.call("resident_sites",0).is_empty() and owner.call("resident_sites",1000)==owner.resident_sites(),"Optional bound does not alter full public worksite query")
	if renderer.has_method("batch_refresh_diagnostics"):
		receipt["batch_work"]=renderer.batch_refresh_diagnostics()
		ck(receipt.batch_work.unchanged_skips>=2*REPETITIONS,"Actual unchanged refreshes are skipped, not only GPU uploads")
	print("CITY_BUILDING_PERFORMANCE_QA checks=%d failures=%d report=%s"%[checks,failures,JSON.stringify(receipt)])
	desk.queue_free();renderer.queue_free();await process_frame
	quit(1 if failures else 0)
