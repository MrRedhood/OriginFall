extends "res://game/tests/verify_starter_market.gd"
const Distribution=preload("res://game/scripts/city_starter_distribution.gd")
func _small_stock_ready(s)->bool:
	return s.production.available("alluvial_clay")>=3 and s.production.available("river_gravel")>=8 and s.production.available("oak_log")>=50 and s.production.available("common_reed_culm")>=30 and s.production.available("common_reed_fiber")>=6 and s.survival.ration_food_available()>=160 and _water(s)>=160

func gather_small_stock(w,s,e)->bool:
	# Bounded deterministic river-bank and plant-source probes, adapted
	# from the normal regional freight QA. Every credit goes through the
	# same ordinary gathering APIs that validate source identities.
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot();var seen:Dictionary={}
	var receipts:=0
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=w.from_global_meters(bank+dx,z);var ij:=Loose.source_indices(w,p[0],p[1]);var d:=Loose.geographic_source(w,ij[0],ij[1])
				if d.is_empty() or seen.has(d.id):continue
				seen[d.id]=true
				if (d.resource_id=="river_gravel" and s.production.available("river_gravel")<8) or (d.resource_id=="alluvial_clay" and s.production.available("alluvial_clay")<3) or (d.resource_id in ["river_freshwater","lake_freshwater"] and _water(s)<160):
					for j in ceili(float(d.capacity)/10.0):
						var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not r.ok:break
						receipts+=1
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id):continue
						var res:=""
						if item.asset=="PLT-000171" and s.production.available("common_reed_fiber")<6:res="common_reed_fiber"
						elif item.asset=="PLT-000171" and s.production.available("common_reed_culm")<30:res="common_reed_culm"
						if not res.is_empty():
							var r:Dictionary=s.gather_selected_loose(e,item,res,item.lat,item.lon)
							if r.ok:receipts+=1;seen[item.id]=true
						elif s.gathering.bindings.has(item.asset):
							var mapping:Dictionary=s.gathering.bindings[item.asset].lanes
							var kind:=""
							if mapping.get("wood")=="oak_log" and s.production.available("oak_log")<50:kind="wood"
							elif mapping.get("edible","") in s.survival._food_ids and s.survival.ration_food_available()<160:kind="edible"
							if not kind.is_empty():
								var r:Dictionary=s.gather_plant(e,item,kind,item.lat,item.lon)
								if r.ok:receipts+=1;seen[item.id]=true
			if _small_stock_ready(s):
				print("MARKET_ACTUAL_INPUTS receipts=",receipts," food=",s.survival.ration_food_available()," water=",_water(s)," logs=",s.production.available("oak_log")," reed_culm=",s.production.available("common_reed_culm"))
				for id in s.production.snapshot().external:ck(str(id).begins_with("camp:") or str(id).begins_with("loose:") or str(id).begins_with("gather:"),"Proven actual initial or gathered source")
				return true
	print("MARKET_STOCK_SHORT ",s.production.inventory_snapshot())
	return _small_stock_ready(s)

func market_deposit(s,site:Dictionary,resource:String,units:int,day:int)->Dictionary:
	var view:Dictionary=s.construction.local_cache_view(site.id,site.lat,site.lon,day)
	return s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":site.id,"resource_id":resource,"units":units,"serial":view.next_serial},site.lat,site.lon,day)

func queue_actual_clearance(w,s,e,camp:Array,day:int)->bool:
	var view=w.render_snapshot();view.set_anchor(camp[0],camp[1])
	for z in range(-2,2):
		for x in range(-2,2):
			for tree in view.natural_instances(Vector2i(x,z),180+day):
				if tree.get("asset","") not in s.gathering.bindings or not s.gathering.bindings[tree.asset].lanes.has("wood") or w.distance_m(camp[0],camp[1],tree.lat,tree.lon)>140.0:continue
				var q:Dictionary=s.construction.assess("BLD-000031",tree.lat,tree.lon,day,s.current_techs(),s.current_era())
				if q.get("reason")!="vegetation_clearance_required" or q.vegetation.obstruction_count!=1:continue
				for row in q.vegetation.obstructions:
					if not row.can_attempt_fell or not E.AnimalSites.accessible(w,row.latitude,row.longitude,day):continue
					if s.queue_site_clearance(e,"BLD-000031",q.lat,q.lon,day).ok:return true
	return false

func run()->void:
	var with_clearance:bool="--without-clearance" not in OS.get_cmdline_user_args()
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual ordinary V2 world"):quit(1);return
	s.set_site_async_generation(false)
	var camp:Array=w.from_global_meters(800000,50000) if with_clearance else find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1],"extreme") and s.camp.difficulty=="extreme" and gather_small_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],20),"Actual Extreme finite inputs, deliberately limited food/water; no manufactured deficit"):quit(1);return
	ck(s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and s.definitions.records[2360].id=="BLD-930001" and s.definitions.records[2361].id==Starter.ID and 2360 in s.definitions.compatible_prefix_counts and 2361 in s.definitions.compatible_prefix_counts,"Exact old 2360 prefix, then yard and fixed market")
	var p:=find_site(w,s,Starter.ID,camp,0)
	if not ck(not p.is_empty() and w.distance_m(camp[0],camp[1],p[0],p[1])<=Distribution.REACH_M,"Actual market near camp"):quit(1);return
	var r:Dictionary=s.command({"api":1,"action":"place","definition_id":Starter.ID,"lat":p[0],"lon":p[1],"accept_conditional":true},0)
	if not ck(r.ok and s.command({"api":1,"action":"set_crew","instance_id":r.instance.id,"workers":8},0).ok,"Actual paid starter placement"):quit(1);return
	var market:Dictionary=r.instance
	var hearth:=build_paid(w,s,"BLD-000031",camp,0);var day:=0
	for i in range(1,10):
		day=i
		if not ck(day_to(e,s,day),"Actual elapsed construction"):quit(1);return
		if s.construction.is_operational(hearth.id):break
	if not ck(s.construction.is_operational(hearth.id),"Actual existing hearth"):quit(1);return
	for i in range(2):
		var j:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth.id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not ck(j.ok,"Actual paid starter thatch"):quit(1);return
		day+=1
		if not ck(day_to(e,s,day) and s.production.job(j.job_id).status=="completed","Paid finite thatch production"):quit(1);return
	while not s.construction.is_operational(market.id) and day<18:
		day+=1
		if not ck(day_to(e,s,day),"Elapsed actual market construction"):quit(1);return
	if not ck(s.construction.is_operational(market.id) and not s.money.active() and s.starter_distribution.snapshot().is_empty(),"Actual completed market during barter, no distribution without custody"):quit(1);return
	var food_id:="";var water_id:=""
	for id in Starter.FOOD:
		if s.production.available(id)>=10:food_id=id;break
	for id in Starter.WATER:
		if s.production.available(id)>=10:water_id=id;break
	if not ck(not food_id.is_empty() and not water_id.is_empty(),"Actual named eligible finite food/water present"):quit(1);return
	var deposit_food:=market_deposit(s,market,food_id,10,day)
	var deposit_water:=market_deposit(s,market,water_id,10,day)
	var material:=market_deposit(s,market,"cobble",5,day)
	if not ck(deposit_food.ok and deposit_water.ok and material.ok,"Actual three finite held lots"):quit(1);return
	var before_bad:Dictionary=s.production.snapshot()
	ck(not s.production.release_market_lots({deposit_food.receipt:"market-release:invalid:"+deposit_food.receipt,"cache:fake:333":"market-release:fake:cache:fake:333"}) and s.production.snapshot()==before_bad,"Atomic invalid mixed batch cannot release real stock")
	ck(not s.production.reserve_inputs({food_id:1},"market-release:fake") and s.production.snapshot()==before_bad,"No public evidence receipt fabrication")
	var total_food:=0;var total_water:=0;var first_day:=0;var target:Dictionary={};var clearance_witness:=false;var clearance_queued:=false
	for i in range(day+1,day+13):
		var expected:Dictionary=s.survival.ration_reserve_view()
		if with_clearance and not clearance_queued and maxi(0,int(expected.population)-int(expected.food))>=10 and maxi(0,int(expected.population)-int(expected.water))>=10:
			clearance_queued=queue_actual_clearance(w,s,e,camp,day)
			if not ck(clearance_queued,"Actual simultaneous site clearance queued before ration day"):quit(1);return
		var before:=checkpoint(w,s,e,camp)
		day=i
		if not ck(day_to(e,s,day),"Real authoritative next ration day"):quit(1);return
		var view:Dictionary=s.construction.local_cache_view(market.id,market.lat,market.lon,day).distribution
		var nfood:=int(view.food);var nwater:=int(view.water)
		ck(nfood<=maxi(0,int(expected.population)-int(expected.food)) and nwater<=maxi(0,int(expected.population)-int(expected.water)) and nfood+nwater<=Distribution.DAILY_UNITS,"Never exceeds actual upcoming ration deficit or daily cap")
		if nfood+nwater==0:
			ck(str(view.worker).is_empty(),"No assigned worker or evidence for idle market")
			continue
		total_food+=nfood;total_water+=nwater
		var worker:String=view.worker
		var row:Dictionary=s.starter_distribution.snapshot().history.back()
		ck(worker==row.worker and not worker.is_empty() and s.survival.families.adult(worker,day) and worker not in s.careers.occupied_work_ids(day) and worker not in s.careers.view().actual_shifts,"Real willing idle named worker; no double work")
		ck(worker not in s.leisure.benefits() and worker not in s.hygiene.benefits(),"Named distributor not simultaneously in care or leisure")
		if with_clearance:
			var clear:Dictionary=s._clearance_daily_shift
			if int(clear.get("day",-1))==day:
				ck(not clear.assignments.is_empty() and clear.assignments.all(func(a):return a.worker!=worker),"Real simultaneous clearance workers and market distributor are distinct")
				clearance_witness=true
		var ration:Dictionary=s.production.reservation("survival:%s:%d"%[str(w.world_seed),day])
		ck(ration.status=="consumed" and int(ration.requirements.get(food_id,0))>=nfood and int(ration.requirements.get(water_id,0))>=nwater,"Single ordinary survival owner consumed every redistributed unit")
		for source in row.lots:
			var marker:String=s.starter_distribution._marker(day,worker,source)
			var orig:Dictionary=s.production.reservation(source);var evidence:Dictionary=s.production.reservation(marker)
			ck(orig.status=="released" and evidence.status=="released" and orig.requirements==evidence.requirements and int(evidence.hour)==day*24,"Exact typed evidence, no second inventory credit")
		ck(s.production.reservation(material.receipt).status=="reserved" and s.production.audit().valid,"Non-ration material held unchanged; full stock conservation")
		var headroom:Dictionary=s.ledger_capacity_report().owners
		ck(headroom.starter_market_history.used==s.starter_distribution._history.size() and headroom.starter_market_history.limit==s.starter_distribution.MAX_HISTORY and headroom.lifetime_citizen_slots.used==s.survival.families.people.size()+s.survival.families.gestations.size(),"Exact bounded market and reserved identity headroom, no new state")
		if first_day==0:
			first_day=day;target=checkpoint(w,s,e,camp)
			var replay:=s.load_snapshot(before)
			if not ck(not replay.is_empty() and day_to_budget(replay.ecology,s,day,1) and checkpoint(w,s,replay.ecology,camp)==target,"Actual paid and named transfer deterministic across work budgets 128/1"):quit(1);return
			e=replay.ecology
		if total_food==10 and total_water==10:break
	if not ck(total_food==10 and total_water==10 and first_day>0,"Both exact original finite food and water lots distributed when actually needed"):quit(1);return
	if with_clearance:ck(clearance_witness,"Actual simultaneous clearing and redistribution proved")
	var full:=checkpoint(w,s,e,camp);var actual_receipts:Array=s.starter_distribution.expected_receipts()
	ck(actual_receipts.size()==2 and s.production.reservation(deposit_food.receipt).status=="released" and s.production.reservation(deposit_water.receipt).status=="released","Exactly two source lots and two typed proofs")
	var rejected:=full.duplicate(true);rejected.erase("starter_market_distribution")
	ck(s.load_snapshot(rejected).is_empty(),"Deleting journal with real marker rejected")
	rejected=full.duplicate(true);rejected.production.reservations.erase(actual_receipts[0])
	ck(s.load_snapshot(rejected).is_empty(),"Deleting marker with journal rejected")
	rejected=full.duplicate(true);rejected.starter_market_distribution.history[0].worker="camp-99"
	ck(s.load_snapshot(rejected).is_empty(),"Invented worker rejected")
	rejected=full.duplicate(true);rejected.starter_market_distribution.history[0].lots.append(rejected.starter_market_distribution.history[0].lots[0])
	ck(s.load_snapshot(rejected).is_empty(),"Duplicate source lot rejected")
	var restored:=s.load_snapshot(full)
	ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==full and not s.money.active(),"Exact complete recovery; no currency")
	ck(s.production.snapshot().external.keys().all(func(k):return str(k).begins_with("camp:") or str(k).begins_with("gather:") or str(k).begins_with("loose:")),"No synthetic food, water or money receipts")
	print("STARTER_MARKET_DISTRIBUTION_QA checks=",checks," failures=",failures," first_day=",first_day," day=",day," actual_food=",total_food," actual_water=",total_water," markers=",actual_receipts.size()," simultaneous_clearance=",clearance_witness," state_sha256=",JSON.stringify(full,"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failures else 0)
