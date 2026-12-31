extends "res://game/tests/verify_city_thermal_session.gd"
const Market=preload("res://game/scripts/city_starter_market.gd")
const Distribution=preload("res://game/scripts/city_starter_distribution.gd")
const BasketPanel=preload("res://game/scripts/local_basket_panel.gd")
const MARKET_SAVE="user://qa_market_currency_session.json"

func _market_ready()->bool:
	return session.production.available("cobble")>=12 and session.production.available("oak_log")>=16 and session.production.available("alluvial_clay")>=6 and session.production.available("common_reed_fiber")>=8 and session.production.available("common_reed_culm")>=30 and session.survival.ration_food_available()>=260 and _water()>=260

func _market_materials()->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(world.side_length_m)/5.0+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var point:Array=world.from_global_meters(bank+dx,z)
				var ix:=Loose.source_indices(world,point[0],point[1]);var d:=Loose.geographic_source(world,ix[0],ix[1])
				if d.is_empty() or seen.has(d.id):continue
				seen[d.id]=true
				if d.resource_id=="alluvial_clay" and session.production.available("alluvial_clay")<6 or d.resource_id=="cobble" and session.production.available("cobble")<12 or d.resource_id in ["river_freshwater","lake_freshwater"] and _water()<260:
					for j in ceili(float(d.capacity)/10):
						if not session.gather_loose(d.id,d.lat,d.lon,_day()).ok:break
						gather_checks+=1
			var dry:Array=world.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id):continue
						var res:=""
						if item.asset=="PLT-000171" and session.production.available("common_reed_fiber")<8:res="common_reed_fiber"
						elif item.asset=="PLT-000171" and session.production.available("common_reed_culm")<30:res="common_reed_culm"
						if not res.is_empty():
							if session.gather_selected_loose(ecology,item,res,item.lat,item.lon).ok:seen[item.id]=true;gather_checks+=1
						elif session.gathering.bindings.has(item.asset):
							var lanes:Dictionary=session.gathering.bindings[item.asset].lanes
							var kind:=""
							if lanes.get("wood")=="oak_log" and session.production.available("oak_log")<16:kind="wood"
							elif lanes.get("edible","") in session.survival._food_ids and session.survival.ration_food_available()<260:kind="edible"
							if not kind.is_empty() and session.gather_plant(ecology,item,kind,item.lat,item.lon).ok:seen[item.id]=true;gather_checks+=1
			if session.production.available("cobble")<12:
				for dx in [-5000,-1000,1000,5000,20000]:
					var p:Array=world.from_global_meters(bank+dx,z);var ix:=Loose.source_indices(world,p[0],p[1]);var d:=Loose.geographic_source(world,ix[0],ix[1])
					if d.get("resource_id")=="cobble" and not seen.has(d.id):
						seen[d.id]=true
						for j in 4:
							if not session.gather_loose(d.id,d.lat,d.lon,_day()).ok:break
							gather_checks+=1
			if _market_ready():return true
		if z%100000==0:print("MARKET_STOCK ",session.production.inventory_snapshot())
	return _market_ready()

func _deposit_market(site:Dictionary,resource:String,n:int)->Dictionary:
	var v:Dictionary=session.construction.local_cache_view(site.id,site.lat,site.lon,_day())
	return session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":site.id,"resource_id":resource,"units":n,"serial":v.next_serial},site.lat,site.lon,_day())

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(MARKET_SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(MARKET_SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Actual old researched city fixture"):quit(1);return
	world=create_world(read.data);session=Session.new();session.configure(world)
	var restored:Dictionary=session.restore_file(source)
	if not _require(not restored.is_empty(),"Ordinary old save"):quit(1);return
	ecology=restored.ecology;view=restored.view;session.set_site_async_generation(false)
	if not _require(_market_materials(),"Real gathering for market "+str(session.production.inventory_snapshot())):quit(1);return
	var site:=_near_site(Market.ID,[25,40,60,80,100,120,140],Distribution.REACH_M)
	if not _require(not site.is_empty(),"Exact valid fixed local market site"):quit(1);return
	var inst:=_build(Market.ID,site)
	if inst.is_empty():quit(1);return
	var hearth:="BUILD-00000004"
	for i in 2:
		if not _run_job(hearth,"reed_thatch_handbundle",2):quit(1);return
	for i in 8:
		if session.construction.is_operational(inst):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(inst) and not session.money.active(),"Actual paid market before OriginCoin"):quit(1);return
	site=session.construction.get_instance(inst)
	var food_id:="";var water_id:=""
	for id in Market.FOOD:
		if session.production.available(id)>=10:food_id=id;break
	for id in Market.WATER:
		if session.production.available(id)>=10:water_id=id;break
	if not _require(not food_id.is_empty() and not water_id.is_empty(),"Actual owned provisions"):quit(1);return
	var food:=_deposit_market(site,food_id,10);var water:=_deposit_market(site,water_id,10)
	if not _require(food.ok and water.ok,"Real existing owned lots reserved"):quit(1);return
	check(session.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},_day()).ok and session.money.active(),"Spend actual saved point for currency");check(not session.command({"api":1,"action":"set_origincoin_tax","percent":25},_day()).ok,"Retired tax command rejected")
	var tax_day:=_day()
	# Actual material work, no private wallet or income injected.
	var job:Dictionary=session.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_thatch_handbundle","workers":2},_day())
	check(job.ok,"Real material job under trade-only economy")
	var total_food:=0;var total_water:=0;var worker:="";var proof_day:=0
	for i in 12:
		var before:Dictionary=session.snapshot(ecology);before["view"]=view.duplicate(true)
		var deficit:Dictionary=session.survival.ration_reserve_view()
		var prior_money:Dictionary=session.money.audit()
		if not _next():quit(1);return
		var local:Dictionary=session.construction.local_cache_view(inst,site.lat,site.lon,_day())
		var d:Dictionary=local.distribution
		check(d.food<=maxi(0,int(deficit.population)-int(deficit.food)) and d.water<=maxi(0,int(deficit.population)-int(deficit.water)),"Never releases more than authoritative next ration deficit")
		check(session.money.audit().valid and session.production.audit().valid and session.money.audit().total==prior_money.total and session.money.audit().market_spent==prior_money.market_spent,"Actual conserved coins and goods; no extra ration payment")
		if d.food+d.water==0:continue
		worker=d.worker;proof_day=_day();total_food+=int(d.food);total_water+=int(d.water)
		var paid:Dictionary=session.money.profile(worker)
		check(not worker.is_empty() and session.survival.families.adult(worker,_day()) and worker not in session.careers.view().actual_shifts and worker not in session.careers.occupied_work_ids(_day()),"Actual named voluntary communal worker; not a salaried shift")
		var account:Dictionary=before.citizen_money.accounts[worker]
		var cost_delta:=int(paid.living_cost_paid)+int(paid.living_cost_unpaid)-int(account.cost_paid)-int(account.cost_unpaid)
		check(int(paid.get("last_income",-1))==0 and cost_delta==0 and int(paid.market_spent)==0,"No special wage, sale or passive living charge")
		var ration:Dictionary=session.production.reservation("survival:%s:%d"%[str(world.world_seed),_day()])
		check(ration.status=="consumed" and int(ration.requirements.get(food_id,0))>=d.food and int(ration.requirements.get(water_id,0))>=d.water,"One ordinary daily ration debit")
		check(d.held_food==10-total_food and d.held_water==10-total_water and d.reserve_known and d.operational,"Actual local held and remaining reserve projection")
		var panel:=BasketPanel.new();root.add_child(panel);panel.configure(Callable());panel.update_view(local)
		check("Communal ration distribution" in panel.caption.text and "no added ration fee or merchant wage" in panel.caption.text and "Next ration shortage" in panel.caption.text,"Real local panel distinguishes essential communal service from retail")
		panel.queue_free()
		var peer:=Session.new();peer.configure(world)
		var re:Dictionary=peer.load_snapshot(before)
		if not _require(not re.is_empty() and advance(peer,re.ecology,_day(),1),"Actual previous snapshot replays currency distribution at budget 1"):quit(1);return
		check(equal_value(session.snapshot(ecology),peer.snapshot(re.ecology)),"Exact wallet, stock, career and distribution replay")
		if total_food==10 and total_water==10:break
	if not _require(total_food==10 and total_water==10 and proof_day>tax_day,"Exact finite food and water actually supplied in active currency era"):quit(1);return
	var end:Dictionary=session.snapshot(ecology)
	check(session.money.audit().tax_collected==0 and session.money.audit().market_sales==0 and session.money.audit().public_balance==0 and session.money.audit().private_total==0,"No tax, salary, passive cost or synthetic market sale")
	check(session.starter_distribution.expected_receipts().size()==2 and session.production.reservation(food.receipt).status=="released" and session.production.reservation(water.receipt).status=="released","Two exact owned lots released")
	check(session.save(ecology,MARKET_SAVE,view),"Actual checksummed currency save")
	var peer:=Session.new();peer.configure(world);var loaded:Dictionary=peer.restore_file(MARKET_SAVE)
	check(not loaded.is_empty() and equal_value(peer.snapshot(loaded.ecology),end) and peer.starter_distribution.snapshot().schema==1,"Full normal reader restores currency-era ration history without schema change")
	var bad:=end.duplicate(true);bad["view"]=view.duplicate(true);bad.erase("starter_market_distribution")
	check(peer.load_snapshot(bad).is_empty(),"Omitting actual distribution history with real receipt rejected")
	print("CITY_MARKET_CURRENCY_SESSION_EVIDENCE ",JSON.stringify({"day":proof_day,"worker":worker,"food":total_food,"water":total_water,"gathered":gather_checks,"money":session.money.audit(),"state_sha":JSON.stringify(end,"",true,true).sha256_text()}))
	print("CITY_MARKET_CURRENCY_SESSION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
