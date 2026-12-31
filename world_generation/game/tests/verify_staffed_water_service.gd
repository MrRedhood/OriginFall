extends "res://game/tests/verify_construction.gd"
const Water=preload("res://game/scripts/local_water_service.gd")
class RainWorld extends FixtureWorld:
	var rainfall:=8.0
	var freezing:=false
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"river" if submerged else "none","soil_moisture":wetness,"biome":4,"travel_cost":1.0,"hazards":[],"climate":{"precipitation_mm_day":rainfall,"freeze":freezing,"temperature_c":20.0,"humidity":.7}}
func _day(owner,service,day:int)->bool:
	return advance(owner,day,1000,true) and service.advance_budget(day,1000).complete
# Explicit isolated late-settlement workload: actual accepted stock credits,
# cancelled job escrows and released reservations, not direct record writes.
# Weather and terrain remain the declared RainWorld development fixture.
func _restore_ledger_benchmark(p,owner,w,service)->void:
	var stock=Production.new(catalog)
	check(stock.restore(JSON.parse_string(JSON.stringify(p.snapshot()))),"Copy actual paid stock history")
	var clone=Construction.new()
	check(clone.configure(w,stock,def_data,0,2) and clone.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))),"Copy actual completed basin")
	var snapshot:Dictionary=service.snapshot()
	check(stock.credit_external("oak_log",100,"fixture:ledger-workbench"),"Finite synthetic log fixture")
	var accepted_jobs:=0
	for i in 10000:
		var job_id:="BUILDJOB-bench:%05d"%i
		if not stock.start("split_oak_log",job_id,"BLD-000133",["wood.basic"],1,"Stone Age","fixture:bench-station") or not stock.cancel(job_id):break
		accepted_jobs+=1
	check(accepted_jobs==10000,"Actual cancelled job history created")
	var accepted_reservations:=0
	for i in 20000:
		var receipt:="fixture:ledger-reservation:%05d"%i
		if not stock.reserve_inputs({"oak_log":1},receipt) or not stock.release_reservation(receipt):break
		accepted_reservations+=1
	check(accepted_reservations==20000,"Actual released reservation history created")
	var credit_count:=stock.receipt_capacity_remaining()-10000
	var accepted_credits:=0
	for i in credit_count:
		if not stock.credit_external("oak_branch",1,"fixture:ledger-credit:%05d"%i):break
		accepted_credits+=1
	check(accepted_credits==credit_count and stock.receipt_capacity_remaining()==10000 and stock.audit().valid,"90k valid typed receipts conserve stock")
	var peer:=Water.new(w,stock,clone)
	check(peer.restore(snapshot) and peer.snapshot()==snapshot,"Actual basin and named collection owners restore against large mixed ledger")
	var durations:Array[int]=[]
	var initial_static:=OS.get_static_memory_usage()
	for i in 7:
		peer=Water.new(w,stock,clone)
		var start:=Time.get_ticks_usec()
		var ok:=peer.restore(snapshot)
		durations.append(Time.get_ticks_usec()-start)
		check(ok and peer.snapshot()==snapshot,"Identical real utility restore "+str(i))
	durations.sort()
	var projection_hash:=JSON.stringify(peer.snapshot(),"",true,true).sha256_text()
	print("WATER_LEDGER_RESTORE_BENCHMARK receipts=",stock.ledger_capacity_counts().receipts," jobs=",stock.ledger_capacity_counts().jobs," utility_collections=",snapshot.collections.size()," restore_7_usec=",durations," median_us=",durations[3]," static_before_bytes=",initial_static," global_static_peak_bytes=",OS.get_static_memory_peak_usage()," owner_sha256=",projection_hash)
	var bad:Dictionary=snapshot.duplicate(true)
	bad.collections["manual:1"].units+=1
	check(not peer.restore(bad) and peer.snapshot()==snapshot,"Wrong exact credit amount rejected with no owner mutation")
	check(stock.credit_external("rainwater",1,"utility:rain:forged:orphan"),"Explicit unowned source tamper fixture")
	check(not peer.restore(snapshot) and peer.snapshot()==snapshot,"Orphan utility credit of another seed rejected, with no owner mutation")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual catalog")
	var w:=RainWorld.new();var p=Production.new(catalog);var owner=make(w,p)
	var service:=Water.new(w,p,owner)
	check(service.valid,"Actual water authority")
	check(not service.collect_for_workers(1,["PERSON-0001"],0.0,0.0,10).ok,"Reject stale day")
	add_materials(p,owner.definition(Water.BASIN_TYPE),"staff-basin")
	var placement:Dictionary=owner.place(Water.BASIN_TYPE,0.0,0.0,0,["stone_tools"],false,"Stone Age")
	check(placement.ok,"Finite rain catchment constructed")
	if not placement.ok:quit(1);return
	var id:String=placement.instance.id
	var day:=0
	while day<10 and not service.basins.has(id):
		day+=1;check(_day(owner,service,day),"Advance actual construction/calendar")
	check(service.basins.has(id) and service.basins[id].remaining==0,"No retrospective rain")
	var no_water:=service.collect_for_workers(day,["PERSON-0001"],0.0,0.0,20)
	check(no_water.ok and no_water.collected==0 and no_water.assignments.is_empty(),"No worker used or stock invented on commission day")
	day+=1;check(_day(owner,service,day),"Actual rainfall advance")
	var opening:int=service.basins[id].remaining
	check(opening>10 and opening<=16,"Rain collected from actual daily weather fixture")
	var pre_access:Dictionary=service.snapshot();var pre_inventory:Dictionary=p.snapshot();var pre_error:String=service.last_error
	var ready:Dictionary=service.manual_collection_quote(id,0,0,day)
	check(ready.ok and ready.collect_units==10 and service.view(id,0,0,day).reach_m==Water.REACH_M,"Actual next manual collection quote capped at ten units and real reach")
	check(not service.manual_collection_quote(id,0,161.0/w.radius,day).ok and not service.manual_collection_quote(id,0,0,day-1).ok,"Outside actual manual reach and stale day denied")
	check(service.snapshot()==pre_access and p.snapshot()==pre_inventory and service.last_error==pre_error,"Manual quote is read-only, including prior owner error")
	check(not service.collect_for_workers(day,["PERSON-0001","PERSON-0001"],0.0,0.0,20).ok,"Duplicate worker denied")
	var before:int=p.available("rainwater")
	var result:=service.collect_for_workers(day,["PERSON-0001","PERSON-0002"],0.0,0.0,12)
	check(result.ok and result.collected==12 and result.assignments.size()==2,"Two named workers contribute 10 + 2 finite water")
	check(result.assignments[0].units==10 and result.assignments[1].units==2 and p.available("rainwater")==before+12 and service.basins[id].remaining==opening-12,"Exact ledger transfer bounded by target and worker labor")
	check(p.available("potable_water")==0 and p.audit().valid and service.summary().conserved,"Raw water only, both owners conserved")
	check(service.collect_for_workers(day,["PERSON-0001","PERSON-0002"],0.0,0.0,100).replayed and p.available("rainwater")==12,"Daily replay cannot double collect")
	check(not service.collect_for_workers(day,["PERSON-0001"],0.0,0.0,20).ok,"Conflicting admitted workers rejected")
	var snap:=service.snapshot()
	var peer:=Water.new(w,p,owner)
	check(peer.restore(snap) and peer.snapshot()==snap and peer.staffed_assignments(day)==result.assignments,"Exact restored named receipts and associations")
	check(peer.staffed_receipt(result.assignments[0].receipt_id)==result.assignments[0].merged({"day":day}) and peer.staffed_receipt("fake").is_empty(),"Historical exact named receipt is constant-time and rejects unknown IDs")
	check(peer.collect_for_workers(day,["PERSON-0001","PERSON-0002"],0.0,0.0,100).replayed and p.available("rainwater")==12,"Restore never repeats labor or resources")
	var bad:=snap.duplicate(true)
	bad.collections["manual:2"].worker_id="PERSON-0001"
	check(not peer.restore(bad),"Duplicate named work save rejected")
	bad=snap.duplicate(true);bad.staffed_day=-1
	check(not peer.restore(bad),"Missing staffed day witness rejected")
	bad=snap.duplicate(true);bad.collections["manual:1"].units+=1
	check(not peer.restore(bad),"Mismatched underlying receipt rejected")
	_restore_ledger_benchmark(p,owner,w,service)
	day+=1;check(_day(owner,service,day),"Advance next rain day")
	var far:Array=w.geodesic(0,0,1000,0)
	result=service.collect_for_workers(day,["PERSON-0001"],far[0],far[1],100)
	check(result.ok and result.collected==0,"Remote resident cannot collect local basin")
	day+=1;check(_day(owner,service,day),"Advance after remote rejection")
	w.submerged=true
	result=service.collect_for_workers(day,["PERSON-0001"],0.0,0.0,100)
	check(result.ok and result.collected==0,"Blocked land route cannot create or teleport water")
	check(service.manual_collection_quote(id,0,0,day).ok,"Manual local collection reach is not a staffed dry-route guarantee")
	w.submerged=false;w.freezing=true
	day+=1;check(_day(owner,service,day),"Advance freezing weather")
	result=service.collect_for_workers(day,["PERSON-0001"],0.0,0.0,100)
	check(result.ok and result.collected==0,"Frozen water cannot be collected")
	var frozen_access:Dictionary=service.view(id,0,0,day)
	check(frozen_access.remaining>0 and not frozen_access.ready and frozen_access.collect_units==0 and str(frozen_access.reason).contains("frozen"),"Frozen physical stock is unavailable for manual collection")
	w.freezing=false;w.rainfall=0.0
	day+=1;check(_day(owner,service,day),"Advance dry existing stock")
	result=service.collect_for_workers(day,["PERSON-0001"],0.0,0.0,10)
	check(result.ok and result.collected==0,"Existing adequate water prevents needless shifts")
	check(p.audit().valid and service.summary().conserved,"Final conservation")
	print("STAFFED_WATER_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
