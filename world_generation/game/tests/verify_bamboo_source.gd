extends "res://game/tests/verify_stone_age_bootstrap.gd"
## Actual procedural rainforest bamboo. Ordinary source and workshop owners,
## no externally credited stock, fabricated source or extra player knowledge.
const BAMBOO="PLT-000163"
func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual reference atlas")
	var p=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,p),"Actual ordinary ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual manual workshop")
	ck(s.production.inventory_snapshot().is_empty(),"No initial stock")
	var first:Dictionary={};var source_id:="";var first_capacity:=0
	for pair in [[68827759,115575382],[68827759,115575383],[68827760,115575380],[68827761,115575386],[68827763,115575388]]:
		var item:=plant_at(w,pair[0],pair[1],BAMBOO)
		ck(not item.is_empty(),"Actual mature rainforest bamboo "+str(pair))
		if item.is_empty():continue
		# Player action validates true candidate even if not auto-materialized.
		ck(not e.plant_locations.has(item.id),"Candidate was not auto-materialized")
		var fake:=item.duplicate(true);fake.id="PLANT:20261227:0:0"
		ck(not s.gather_selected_loose(e,fake,"bamboo_culm",item.lat,item.lon).ok and not e.plant_locations.has(fake.id),"Forged candidate cannot create source")
		var r:Dictionary=s.gather_selected_loose(e,item,"bamboo_culm",item.lat,item.lon)
		var d:Dictionary=s.loose._branch_definition(item.id,"bamboo_culm",e.plant_locations)
		if d.is_empty():ck(false,"Actual explicit source materialized");quit(1);return
		ck(d.kind=="plant_cutting" and d.capacity>=4 and d.capacity<=8 and d.interval==60 and d.rate==1,"Finite clump exact by identity")
		if first.is_empty():
			first=item;source_id=d.id;first_capacity=int(d.capacity)
			ck(not s.loose.discover(item.lat,item.lon,Session.ERA,true).any(func(row):return row.id==d.id),"Exhausted selected source absent from nearby discovery")
			var remote:Array=w.geodesic(item.lat,item.lon,500,0)
			ck(not s.loose.quote(d.id,remote[0],remote[1],Session.ERA,true).ready,"Cannot gather from out of reach")
			ck(not s.loose.quote(d.id,item.lat,item.lon,Session.ERA,false).ready,"No unauthorized access")
			ck(s.loose._branch_definition(item.id,"oak_log",e.plant_locations).is_empty(),"No invented species substitution")
		ck(r.ok and r.units==d.capacity and r.resource_id=="bamboo_culm","Exact finite owner transfer")
		ck(not s.gather_selected_loose(e,item,"bamboo_culm",item.lat,item.lon).ok,"No immediate repeat stock")
		ck(e.plants.view(item.id).stage=="mature" and e.plants.view(item.id).wood==0,"Partial clump harvest does not fell tree or invent wood lane")
	ck(s.production.available("bamboo_culm")>=20 and not first.is_empty(),"Enough real culms for two batches")
	if failures>0:quit(1);return
	harvest_rivers(w,s)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty() and e.register_plant(oak,true),"Actual oak for yard")
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.production.available("oak_branch")>=4,"Actual branch stock")
	ck(s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual log stock")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686}
	var yard:=vacant(w,s,anchor,"BLD-000133",0);ck(not yard.is_empty(),"Actual suitable yard site")
	if yard.is_empty():quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":yard.lat,"lon":yard.lon,"accept_conditional":true},0)
	ck(placed.ok,"Actual yard placement")
	if not placed.ok:quit(1);return
	var y:String=placed.instance.id;ck(s.command({"api":1,"action":"set_crew","instance_id":y,"workers":2},0).ok,"Finite manual crew")
	day_to(e,s,6)
	ck(s.construction.is_operational(y),"Actual completed construction after stages")
	var initial:int=s.production.available("bamboo_culm")
	for day in [6,7]:
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":y,"recipe_id":"split_bamboo_culm","workers":2},day)
		ck(job.ok and s.production.available("bamboo_culm")==initial-10*(day-5),"Actual existing recipe finite escrow")
		if not job.ok:quit(1);return
		ck(s.production.available("green_firewood")==8*(day-6),"No instantaneous output")
		var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
		var resumed:Dictionary=s.load_snapshot(saved)
		ck(not resumed.is_empty(),"Actual pending recipe and source receipt save roundtrip")
		if resumed.is_empty():quit(1);return
		e=resumed.ecology;day_to(e,s,day+1)
		ck(s.production.job(job.job_id).status=="completed","Elapsed work completes once")
	ck(s.production.available("green_firewood")==16 and s.production.available("bamboo_culm")==initial-20 and s.production.audit().valid and s.production.audit().recipe_stock_loss_units==4,"Two actual source-to-fuel outputs conserved")
	var forged:Dictionary=s.snapshot(e);forged.loose.schema=2
	ck(s.load_snapshot(forged).is_empty(),"Previous schema2 may not forge current cutting source")
	forged=s.snapshot(e);forged.loose.sites[source_id].initial+=1
	ck(s.load_snapshot(forged).is_empty(),"Changed finite clump capacity rejected atomically")
	day_to(e,s,59)
	ck(s.loose.sites[source_id].regenerated==0 and s.loose.sites[source_id].remaining==0,"No premature clump renewal before 60 simulated days")
	day_to(e,s,60)
	var state:Dictionary=e.plants.view(first.id)
	var expected:=1 if state.stage=="mature" and int(state.stress)==0 and bool(state.habitat.growth_active) else 0
	ck(s.loose.sites[source_id].regenerated==expected and s.loose.sites[source_id].remaining==expected,"Renewal follows actual living healthy growth at day60")
	var day60_state:String=state.stage
	day_to(e,s,365)
	var final_state:Dictionary=e.plants.view(first.id)
	ck(final_state.stage!="mature" and not s.gather_selected_loose(e,first,"bamboo_culm",first.lat,first.lon).ok,"After real lifespan, clump no longer yields culms")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var peer=Session.new();ck(peer.configure(w),"Fresh owner")
	var restored:Dictionary=peer.load_snapshot(saved)
	ck(not restored.is_empty() and peer.loose.snapshot()==s.loose.snapshot() and peer.production.snapshot()==s.production.snapshot(),"Exact completed source and stock restore")
	for receipt in s.production.snapshot().external:
		ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:"),"All upstream stock from actual world owner")
	print("BAMBOO_QA checks=",checks," failures=",failures," first=",first.id," capacity=",first_capacity," initial=",initial," stock=",s.production.inventory_snapshot()," day60_stage=",day60_state," day60_regenerated=",expected," day365_stage=",final_state.stage)
	peer.close_site_clearance();s.close_site_clearance();quit(1 if failures else 0)
