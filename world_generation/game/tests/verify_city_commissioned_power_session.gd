extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Normal V2 live session, real paid trade, equipment, exact named work and
## full cross-owner restore. Controlled weather / flat terrain and finite
## non-equipment construction/ration stocks explicitly labeled QA. The
## inherited FixtureSession enables only existing fixture credit provenance
## during cross-owner restore; hardware and OriginCoin are never fixtures.
const Power=preload("res://game/scripts/city_commissioned_power.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const ResourceSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")

class PowerWorld extends WaterAccessWorld:
	# Stable historical weather: same date/location always yields same input,
	# including during candidate replay. Only these test terrain samples are
	# controlled; production/ledger/calendar still use real game owners.
	func sample(lat:float,lon:float,at:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,at)
		var storm:bool=posmod(at-180,5) in [1,2]
		row.climate["humidity"]=.4
		row.climate["storm"]=storm
		row.climate["precipitation_mm_day"]=20.0 if storm else 0.0
		row.climate["snow_cover_m"]=0.0
		return row

func _power_cmd(q:Dictionary)->Dictionary:
	return {"api":1,"action":"commission_power","source":q.source,"hub":q.hub,"load":q.load,"day":q.day,"token":q.token}

func _dispatch(raw:Dictionary)->Dictionary:return s.command(raw,day)

func run()->void:
	w=PowerWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 session, deterministic controlled weather and site"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"power-homes") and s.production.credit_external("hazelnut",30000,"fixture:power:food") and s.production.credit_external("spring_water",30000,"fixture:power:drink"),"Actual 30 founders, explicitly finite non-equipment input fixtures"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var id:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not id.is_empty(),"Actual early shelter "+str(i)):quit(1);return
		homes.append(id)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual 24 paid named-work shelter stages and calendar milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicitly accelerated inherited QA research points; no wallet credit"):quit(1);return
	if not need(buy_gate(Trade.GATE) and buy_gate("currency_metal") and seed_bill(Trade.ID,1,"power-yard"),"Actual ordered researched merchant site and finite shell bills"):quit(1);return
	var yard_id:=request(Trade.ID,750095,750075,8)
	if not need(not yard_id.is_empty() and step_with_ecology(30) and paid(yard_id) and s.construction.is_operational(yard_id),"Real completed researched yard"):quit(1);return
	var yard:Dictionary=s.construction.get_instance(yard_id)
	check(s.money.public_balance==0 and s.production.available("solar_cell")==0 and not s.material_trade_quote(yard_id,"buy","solar_cell",1,yard.lat,yard.lon,day).ok,"No free components or money, pre-Modern purchase refused")
	if not need(s.production.credit_external("oak_log",160,"fixture:power:export-physical-logs"),"Explicit owned finite non-equipment stock for actual exports"):quit(1);return
	var log_before:int=s.production.available("oak_log")
	for i in 5:
		var q:Dictionary=s.material_trade_quote(yard_id,"sale","oak_log",24,yard.lat,yard.lon,day)
		if not need(q.ok and s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and s.production.reservation(Trade.receipt("sale",i+1,yard_id)).requirements=={"oak_log":24},"Actual paid export of 24 owned logs "+str(i)):quit(1);return
	if not need(s.money.public_balance==360 and s.production.available("oak_log")==log_before-120 and s.player_trade.snapshot().schema==1,"Finite 360 earned OriginCoin from five actual stock debits"):quit(1);return
	if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0 and buy_gate("currency_digital"),"Actual elapsed Modern calendar and ordered currency progression"):quit(1);return
	check(not s.material_trade_quote(yard_id,"buy","solar_cell",1,yard.lat,yard.lon,day).ok,"Digital currency alone cannot bypass exact Modern commissioning research")
	if not need(buy_gate("family_8_industry") and buy_gate(str(s.research.gates[Power.LOAD])),"Actual ordered exact solar, transformer and sawmill research"):quit(1);return
	var view:Dictionary=s.material_trade_view(yard_id,yard.lat,yard.lon,day)
	if not need(view.ok and view.rows.filter(func(r):return Trade.ELECTRICAL_IMPORTS.has(r.id)).size()==4,"Exactly four new finite researched equipment offers"):quit(1);return
	var paid_total:=0;var serial:=6
	for id in Trade.ELECTRICAL_IMPORTS:
		var spec:Dictionary=Trade.ELECTRICAL_IMPORTS[id]
		check(s.production.available(id)==0,"No free player equipment "+id)
		var left:=int(spec.units)
		while left>0:
			var quantity:=mini(left,24)
			var q:Dictionary=s.material_trade_quote(yard_id,"buy",id,quantity,yard.lat,yard.lon,day)
			if not need(q.ok and s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and s.production.snapshot().external[Trade.receipt("buy",serial,yard_id)].quantity==quantity,"Actual explicit paid exact equipment quantity "+id):quit(1);return
			left-=quantity;paid_total+=int(q.amount);serial+=1
		if not need(not s.material_trade_quote(yard_id,"buy",id,1,yard.lat,yard.lon,day).ok,"Finite external lot exhausted "+id):quit(1);return
	if not need(paid_total==300 and s.money.public_balance==60 and s.player_trade.snapshot().schema==5,"75 exact equipment units purchased for 300 OC, schema5, no free components"):quit(1);return
	var trade_save:=checkpoint();var restored:Dictionary=s.load_snapshot(trade_save)
	if not need(not restored.is_empty(),"Actual full pre-commission equipment trade save restore"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==trade_save,"Exact schema5 ordinary full fixture checkpoint; legacy and equipment owner balances preserved"):quit(1);return
	var bad:=trade_save.duplicate(true);bad.player_material_trade.schema=4
	check(s.load_snapshot(bad).is_empty() and checkpoint()==trade_save,"Schema4 cannot claim equipment purchases")
	var coords:=[[750200.,750140.],[750270.,750140.],[750335.,750140.]]
	var sites:Array=[]
	for i in Power.TYPES.size():
		var type:String=Power.TYPES[i]
		if not need(seed_bill(type,1,"power-shell:"+type),"Clearly labeled other shell material bill "+type):quit(1);return
		var id:=request(type,coords[i][0],coords[i][1],8)
		if not need(not id.is_empty(),"Actual exact paid utility shell "+type):quit(1);return
		sites.append(id)
	if not need(step_with_ecology(245) and sites.all(func(id):return s.construction.is_operational(id) and paid(id)),"Actual complete named-work solar, transformer and sawmill shells"):quit(1);return
	if not need(s.production.available("solar_cell")==8 and s.production.available("transformer_core")==2 and s.production.available("insulated_cable")==64 and s.production.available("electric_motor")==1 and s.commissioned_power.snapshot().is_empty(),"Generic paid shells never grant or consume electronic equipment before commissioning"):quit(1);return
	var source:String=sites[0];var hub:String=sites[1];var load_id:String=sites[2]
	if not need(not s.construction.recipe_quote(load_id,"plank_oak_log",s.current_techs(),s.current_era(),2).ready,"Completed uncommissioned electric sawmill remains blocked"):quit(1);return
	var q:Dictionary=s.construction.power_quote(hub,day,s.current_techs(),s.current_era())
	if not need(q.ok and q.source==source and q.load==load_id and q.requirements.solar_cell==8 and q.requirements.transformer_core==2 and q.requirements.electric_motor==1 and q.requirements.insulated_cable>0,"Read-only exact length-priced component quote, actual selected feeder"):quit(1);return
	var pre:=checkpoint()
	var namespace_probe:="power-commission:"+hub+":"+"a".repeat(64)
	check(not s.production.reserve_inputs({"solar_cell":1},namespace_probe) and not s.production.credit_external("solar_cell",1,namespace_probe) and checkpoint()==pre,"Generic stock APIs cannot mint or forge a typed power commission receipt")
	check(not s.production.commit_power_hardware({"solar_cell":7,"transformer_core":2,"electric_motor":1,"insulated_cable":15},namespace_probe) and checkpoint()==pre,"Typed stock debit rejects an incorrect hardware bill atomically")
	var forged:=_power_cmd(q);forged.token="0".repeat(64)
	check(not s.command(forged,day).ok and checkpoint()==pre,"Stale/manipulated review changes no material or ownership")
	var panel:=BuildPanel.new();root.add_child(panel);panel.size=Vector2(640,360)
	if not need(panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),_dispatch),"Actual mobile project panel binds real command owner"):panel.queue_free();quit(1);return
	panel._switch_tab(1);panel.show()
	if not need(panel.select_building_instance(hub) and panel._power_box.visible and panel._power_review.custom_minimum_size.y>=48,"Actual selected transformer control with mobile touch target"):panel.queue_free();quit(1);return
	panel._power_review.pressed.emit()
	if not need(not panel._power_confirm.disabled and panel._power_info.text.contains("Required") and checkpoint()==pre,"Mobile review shows exact costs without spending"):panel.queue_free();quit(1);return
	panel._power_confirm.pressed.emit()
	panel.queue_free()
	if not need(s.commissioned_power.active() and s.production.available("solar_cell")==0 and s.production.available("transformer_core")==0 and s.production.available("electric_motor")==0 and s.production.available("insulated_cable")==64-int(q.requirements.insulated_cable) and s.money.public_balance==60,"Actual mobile confirmation consumes exact paid hardware once, no money charge"):quit(1);return
	check(not s.construction.recipe_quote(load_id,"plank_english_oak_log",s.current_techs(),s.current_era(),1).ready,"Unwitnessed botanical log recipes remain blocked even while commissioned")
	var install_day:=day
	var receipt:Dictionary=s.production.reservation(Power.receipt(s.commissioned_power.route))
	check(receipt.status=="consumed" and normalized(receipt.requirements)==normalized(q.requirements),"Exact authoritative commissioning material receipt")
	check(not s.command(_power_cmd(q),day).ok and not s.command({"api":1,"action":"repair","instance_id":hub},day).ok and not s.command({"api":1,"action":"demolish","instance_id":source},day).ok,"Duplicate commission and active endpoint modification rejected")
	# Ensure the next game day is a stable storm, independently repeated by
	# the candidate historical weather evaluator; reserve alone cannot meet 9.
	while posmod(day+1,5) not in [1,2]:
		if not step_with_ecology(day+1):quit(1);return
	var logs:int=s.production.available("oak_log")
	if not need(logs>=20 and s.production.available("oak_plank")==0,"Actual owned raw logs, no plank stock"):quit(1);return
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":load_id,"recipe_id":"plank_oak_log","workers":2},day)
	if not need(job.ok and s.production.available("oak_log")==logs-10 and s.production.reservation("production:"+job.job_id).status=="reserved","Ordinary exact existing sawmill job escrows actual inputs; no instant output"):quit(1);return
	check(not s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok,"Active job prevents route retirement")
	if not need(step_with_ecology(day+1),"Actual live storm dispatch and named shift"):quit(1);return
	var last:Dictionary=s.commissioned_power.history.back()
	if not need(last.delivered==0 and last.generation<=2 and last.job==job.job_id and last.workers>0 and s.production.job(job.job_id).labor_done==0 and s.production.available("oak_plank")==0,"Storm shortage gives zero actual sawmill progress despite willing paid work"):quit(1);return
	for i in 6:
		if s.production.job(job.job_id).status=="completed":break
		if not step_with_ecology(day+1):quit(1);return
	last=s.commissioned_power.history.back()
	if not need(last.delivered==8 and s.production.job(job.job_id).status=="completed" and s.production.available("oak_plank")==7 and s.production.reservation("production:"+job.job_id).status=="consumed","Actual clear-day full dispatch enables exact named paid job once"):quit(1);return
	var utility_before:=checkpoint()
	var utility=preload("res://game/scripts/city_utility_inspection.gd")
	var utility_report:Dictionary=utility.read(s,camp,day)
	check(utility_report.commissioned_power.record.delivered==8 and utility.caption(utility_report).contains("delivered 8") and checkpoint()==utility_before,"Read-only Plan distinguishes actual local electricity receipt from general capacity survey")
	for row in s.commissioned_power.history:
		check(int(row.opening)+int(row.generation)==int(row.closing)+int(row.delivered)+int(row.feeder_loss)+int(row.wire_loss)+int(row.curtailed),"Conserved daily generated/consumed/curtailed game energy")
	var connected:=checkpoint();restored=s.load_snapshot(connected)
	print("POWER_CONNECTED_SAVE ",not restored.is_empty()," day=",day," installed=",install_day," history=",s.commissioned_power.history.size())
	if not need(not restored.is_empty(),"Actual full connected live power session restore under labeled fixture-credit exception"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==connected,"Exact normalized paid equipment/worker/history save roundtrip"):quit(1);return
	bad=connected.duplicate(true);bad.commissioned_power.history.back().delivered-=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Altered daily energy delivery rejects restore atomically")
	bad=connected.duplicate(true);bad.commissioned_power.history.back().generation+=1;bad.commissioned_power.history.back().curtailed+=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Mathematically conserved forged weather still rejected")
	bad=connected.duplicate(true);bad.erase("commissioned_power")
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Cannot delete exact paid power owner with actual job")
	bad=connected.duplicate(true);bad.commissioned_power.history.back().workers=0
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Forged labor-delivery proof rejected")
	bad=connected.duplicate(true);bad.commissioned_power.route.requirements.solar_cell=7
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Altered exact installed hardware bill rejected")
	bad=connected.duplicate(true);bad.commissioned_power.route.conditions[hub]-=5
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Altered independent paid commissioning condition identity rejected")
	# A one-work budget interrupts actual ordinary calendar dispatch. Do not
	# serialize the half-prepared electricity/production day; resume exactly
	# once with normal bounded workday authorization.
	var next:=day+1
	for i in 2000:
		if int(e.tick)/e.DAY_TICKS>=next:break
		e.advance_days(next,128)
	var partial:Dictionary=s.advance(next,1)
	if not need(partial.ok and partial.pending and s.commissioned_power.pending() and s.snapshot(e).is_empty(),"Half-prepared powered day cannot escape as a save"):quit(1);return
	day=next
	if not need(_advance(s,day) and not s.commissioned_power.pending() and s.commissioned_power.settled(day) and s.commissioned_power.history.size()==connected.commissioned_power.history.size()+1 and s.production.available("oak_plank")==7,"Budget-interrupted day resumes one exact generation record, no repeat work"):quit(1);return
	if not need(s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok and not s.commissioned_power.active() and not s.construction.recipe_quote(load_id,"plank_oak_log",s.current_techs(),s.current_era(),1).ready,"Explicit permanent retirement stops new powered work, no returned hardware"):quit(1);return
	if not need(s.command({"api":1,"action":"repair","instance_id":hub},day).ok and s.command({"api":1,"action":"set_crew","instance_id":hub,"workers":2},day).ok,"Actual endpoint repair enabled after permanent retirement"):quit(1);return
	if not need(step_with_ecology(day+2) and s.construction.is_operational(hub) and s.construction.get_instance(hub).repair_log.size()==1 and s.production.available("oak_plank")==7 and s.production.audit().valid and s.money.audit().valid,"Ordinary simulation continues after retirement, no extra output"):quit(1);return
	var retired:=checkpoint();restored=s.load_snapshot(retired)
	if not need(not restored.is_empty(),"Real retired full-session history restores"):quit(1);return
	e=restored.ecology
	check(checkpoint()==retired and s.commissioned_power.retired_day>=0 and s.production.available("solar_cell")==0,"Exact retired state and no stock refund")
	var supply:=ResourceSupply.new(s.catalog)
	for id in Trade.ELECTRICAL_IMPORTS:
		var routes:=supply.source_routes(id,9,true)
		check(routes.size()==1 and routes[0].kind=="finite_external_trade" and supply.source_routes(id,9,false).is_empty(),"Exact external-only source guide "+id)
	s.close_site_clearance()
	print("CITY_COMMISSIONED_POWER_SESSION_QA checks=",checks," failures=",failures," day=",day," installed=",install_day," paid_equipment=",paid_total," consumed_cable=",q.requirements.insulated_cable," planks=7")
	quit(1 if failures else 0)
