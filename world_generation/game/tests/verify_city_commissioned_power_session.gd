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

# Fork the paid trade checkpoint: both alternatives consume the single
# imported motor only in their own mutually exclusive histories.
func _verified_panel_press(trade_save:Dictionary,camp:Array)->bool:
	var original=s;var original_ecology=e;var original_day:=day
	var peer:=FixtureSession.new()
	if not need(peer.configure(w),"Alternate exact press settlement candidate"):return false
	var loaded:Dictionary=peer.load_snapshot(trade_save)
	if not need(not loaded.is_empty(),"Actual paid equipment checkpoint branch"):return false
	s=peer;e=loaded.ecology
	s.construction.require_site_clearance(_clear)
	var types:Array=[Power.SOLAR,Power.HUB,Power.PANEL_PRESS,Power.LOAD,"BLD-000134"]
	var coords:Array=[[750200.,750140.],[750270.,750140.],[750335.,750140.],[750330.,750205.],[750195.,750205.]]
	var endpoints:Array=[]
	for i in types.size():
		var type:String=types[i]
		if not need(buy_gate(str(s.research.gates[type])) and seed_bill(type,1,"panel-power-shell:"+type),"Actual research and finite non-equipment stage bill "+type):return false
		var id:=request(type,coords[i][0],coords[i][1],5)
		if not need(not id.is_empty(),"Real alternative facility plan "+type):return false
		endpoints.append(id)
	if not need(step_with_ecology(270) and endpoints.all(func(id):return s.construction.is_operational(id) and paid(id)),"Actual paid construction of selected and unselected facilities"):return false
	var hub:String=endpoints[1];var press:String=endpoints[2];var saw:String=endpoints[3];var manual:String=endpoints[4]
	if not need(not s.construction.recipe_quote(press,Power.PRESS_RECIPE,s.current_techs(),s.current_era(),1).ready and not s.command({"api":1,"action":"start_recipe","instance_id":press,"recipe_id":Power.PRESS_RECIPE,"workers":1},day).ok,"Press cannot work before commissioning"):return false
	if not need(s.production.available("electric_motor")==1 and s.production.available("oak_plank")==0 and s.production.available("pine_plank")==0 and s.production.available("plywood")==0,"One real paid motor, no preloaded planks/plywood"):return false
	if s.production.available("oak_log")<10:
		if not need(s.production.credit_external("oak_log",10,"fixture:power-panel:oak-log"),"Finite labeled raw oak input"):return false
	if not need(s.production.credit_external("pine_log",10,"fixture:power-panel:pine-log"),"Finite labeled raw pine input"):return false
	for recipe_id in ["city_134_manual_oak_log","city_134_manual_pine_log"]:
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":manual,"recipe_id":recipe_id,"workers":2},day)
		if not need(job.ok,"Actual existing manual plank recipe "+recipe_id):return false
		for i in 8:
			if s.production.job(job.job_id).status=="completed":break
			if not step_with_ecology(day+1):return false
		if not need(s.production.job(job.job_id).status=="completed" and int(s.production.job(job.job_id).labor_done)>0 and s.production.reservation("production:"+str(job.job_id)).status=="consumed","Actual named input conversion, paid raw bill"):return false
	if not need(s.production.available("oak_plank")==6 and s.production.available("pine_plank")==6,"Exactly six of each manually produced plank, no feeder yet"):return false
	var q:Dictionary=s.construction.power_quote(hub,day,s.current_techs(),s.current_era(),Power.PANEL_PRESS)
	var saw_quote:Dictionary=s.construction.power_quote(hub,day,s.current_techs(),s.current_era(),Power.LOAD)
	if not need(q.ok and saw_quote.ok and q.load==press and saw_quote.load==saw and int(q.requirements.electric_motor)==1,"Explicit exact alternative review; one finite motor"):return false
	var before:=checkpoint()
	var forged:=_power_cmd(q);forged.load=saw
	check(not s.command(forged,day).ok and checkpoint()==before,"Changing load cannot reuse actual press token")
	forged=_power_cmd(q);forged.token="0".repeat(64)
	check(not s.command(forged,day).ok and checkpoint()==before,"Forged press token rejected atomically")
	var panel:=BuildPanel.new();root.add_child(panel);panel.size=Vector2(640,320)
	if not need(panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),_dispatch),"Actual mobile transformer inspector"):panel.queue_free();return false
	panel._switch_tab(1);panel.show()
	if not need(panel.select_building_instance(hub) and panel._power_review_press.visible and panel._power_review_press.custom_minimum_size.y>=48,"Separate plywood review touch target"):panel.queue_free();return false
	panel._power_review_press.pressed.emit()
	if not need(panel._power_ticket.load==press and not panel._power_confirm.disabled and panel._power_info.text.contains("Plywood") and not panel._power_info.text.contains("BUILD-") and checkpoint()==before,"Readable actual selected load, no internal IDs or debit"):panel.queue_free();return false
	panel._power_confirm.pressed.emit();panel.queue_free()
	if not need(s.commissioned_power.active() and s.commissioned_power.snapshot().schema==3 and s.commissioned_power.route.load_type==Power.PANEL_PRESS and s.commissioned_power.route.load==press and s.production.available("electric_motor")==0,"Actual press consumes one imported motor, typed route"):return false
	var receipt_id:=Power.receipt(s.commissioned_power.route)
	var receipt:Dictionary=s.production.reservation(receipt_id)
	if not need(receipt.status=="consumed" and normalized(receipt.requirements)==normalized(q.requirements) and s.money.public_balance==60,"Exact paid hardware receipt, no extra money charge"):return false
	check(not s.command(_power_cmd(saw_quote),day).ok and not s.construction.recipe_quote(saw,"plank_oak_log",s.current_techs(),s.current_era(),1).ready,"Second load cannot commission or receive power")
	while posmod(day+1,5) not in [1,2]:
		if not step_with_ecology(day+1):return false
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":press,"recipe_id":Power.PRESS_RECIPE,"workers":2},day)
	if not need(job.ok and s.production.available("oak_plank")==0 and s.production.available("pine_plank")==0 and s.production.reservation("production:"+str(job.job_id)).requirements=={"oak_plank":6,"pine_plank":6},"Exact press bill escrowed once"):return false
	if not need(step_with_ecology(day+1),"Actual deterministic storm workday"):return false
	var row:Dictionary=s.commissioned_power.history.back()
	if not need(row.job==job.job_id and row.workers>0 and row.delivered==0 and s.production.job(job.job_id).labor_done==0 and s.production.available("plywood")==0,"Named workers cannot produce during actual power shortage"):return false
	for i in 6:
		if s.production.job(job.job_id).status=="completed":break
		if not step_with_ecology(day+1):return false
	row=s.commissioned_power.history.back()
	if not need(s.production.job(job.job_id).status=="completed" and s.production.job(job.job_id).labor_done==8 and row.delivered==10 and row.workers>0 and s.production.available("plywood")==10 and s.production.reservation("production:"+str(job.job_id)).status=="consumed","Ten energy units and eight named crew-hours commit ten actual plywood once"):return false
	for r in s.commissioned_power.history:
		check(int(r.opening)+int(r.generation)==int(r.closing)+int(r.delivered)+int(r.wire_loss)+int(r.feeder_loss)+int(r.curtailed),"Actual alternate day energy conservation")
	var press_save:=checkpoint();loaded=s.load_snapshot(press_save)
	if not need(not loaded.is_empty(),"Schema3 normal full replay exact"):return false
	e=loaded.ecology
	if not need(checkpoint()==press_save,"Fresh actual ecology owner and exact normalized roundtrip"):return false
	var bad:=press_save.duplicate(true);bad.commissioned_power.route.erase("load_type");bad.commissioned_power.schema=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==press_save,"Old sawmill shape cannot represent paid press route")
	bad=press_save.duplicate(true);bad.commissioned_power.route.load_type=Power.LOAD
	check(s.load_snapshot(bad).is_empty() and checkpoint()==press_save,"Forged exact load type rejected")
	bad=press_save.duplicate(true);bad.commissioned_power.history.back().delivered=8
	check(s.load_snapshot(bad).is_empty() and checkpoint()==press_save,"Sawmill energy duty cannot satisfy press replay")
	bad=press_save.duplicate(true);bad.production.jobs[job.job_id].station_instance=saw
	check(s.load_snapshot(bad).is_empty() and checkpoint()==press_save,"Forged job moved to uncommissioned station rejected")
	if not need(s.command({"api":1,"action":"repair","instance_id":hub},day).ok and s.command({"api":1,"action":"set_crew","instance_id":hub,"workers":2},day).ok,"Actual paid alternate route maintenance"):return false
	for i in 12:
		if s.construction.is_operational(hub):break
		if not step_with_ecology(day+1):return false
	if not need(s.construction.is_operational(hub) and s.commissioned_power.snapshot().schema==4 and s.production.reservation(receipt_id)==receipt,"Actual maintained schema4 press retains hardware"):return false
	var maintained:=checkpoint();loaded=s.load_snapshot(maintained)
	if not need(not loaded.is_empty(),"Exact new schema4 replay, paid repair"):return false
	e=loaded.ecology
	if not need(checkpoint()==maintained,"Fresh actual ecology owner and exact normalized roundtrip"):return false
	bad=maintained.duplicate(true);bad.commissioned_power.schema=3
	check(s.load_snapshot(bad).is_empty() and checkpoint()==maintained,"Schema3 cannot conceal actual maintenance")
	if not need(s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok and not s.construction.recipe_quote(press,Power.PRESS_RECIPE,s.current_techs(),s.current_era(),1).ready and s.production.available("plywood")==10 and s.production.available("electric_motor")==0,"Permanent retirement blocks work, no equipment refund"):return false
	var retired:=checkpoint();loaded=s.load_snapshot(retired)
	if not need(not loaded.is_empty(),"Retired press full replay"):return false
	e=loaded.ecology
	if not need(checkpoint()==retired and s.production.audit().valid,"Retired actual valid resource ledger and exact roundtrip"):return false
	print("PANEL_PRESS_POWER_EVIDENCE day=",day," material_bill=6+6 plywood=10 energy=10 crew_hours=8 hardware=1 schema=4")
	s.close_site_clearance()
	s=original;e=original_ecology;day=original_day
	return true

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
	if not _verified_panel_press(trade_save,camp):quit(1);return
	# Separate real peer branch proves schema9 hardware purchases without
	# mutating historical schema5 commissioning balances/receipts.
	var hardware_peer:=FixtureSession.new()
	if not need(hardware_peer.configure(w),"Actual second owner for solar hardware purchases"):quit(1);return
	var hw_loaded:Dictionary=hardware_peer.load_snapshot(trade_save)
	if not need(not hw_loaded.is_empty(),"Actual paid yard and researched Modern stock restore"):quit(1);return
	var hw_view:Dictionary=hardware_peer.material_trade_view(yard_id,yard.lat,yard.lon,day)
	for id in Trade.SOLAR_DEVICE_IMPORTS:
		var offers:Array=hw_view.rows.filter(func(row):return row.id==id)
		if not need(offers.size()==1 and offers[0].merchant==16 and offers[0].owned==0 and offers[0].buy_only and offers[0].buy_price==4,"Exact finite hardware lot "+id):quit(1);return
		var q:Dictionary=hardware_peer.material_trade_quote(yard_id,"buy",id,2,yard.lat,yard.lon,day)
		if not need(q.ok and hardware_peer.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and hardware_peer.production.available(id)==2 and not hardware_peer.material_trade_quote(yard_id,"sale",id,1,yard.lat,yard.lon,day).ok,"Actual owned hardware purchase, resale blocked "+id):quit(1);return
	var hw_snapshot:Dictionary=hardware_peer.snapshot(hw_loaded.ecology)
	hw_snapshot["view"]=trade_save.view.duplicate(true)
	hw_snapshot=normalized(hw_snapshot)
	if not need(not hw_snapshot.is_empty() and hardware_peer.money.public_balance==44 and hw_snapshot.player_material_trade.schema==9,"Actual sixteen coins consumed; schema9 only after new lots"):quit(1);return
	var hw_resume:Dictionary=hardware_peer.load_snapshot(hw_snapshot)
	if not need(not hw_resume.is_empty() and hardware_peer.production.available("led_emitter")==2 and hardware_peer.production.available("lithium_ion_battery_cell")==2,"Exact hardware history restores"):quit(1);return
	var lower_schema:=hw_snapshot.duplicate(true);lower_schema.player_material_trade.schema=8
	check(hardware_peer.load_snapshot(lower_schema).is_empty(),"Earlier history cannot claim new hardware purchases")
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
	check(not s.command(_power_cmd(q),day).ok and not s.command({"api":1,"action":"demolish","instance_id":source},day).ok,"Duplicate commission and active endpoint demolition rejected")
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
	bad=connected.duplicate(true);bad.commissioned_power.schema=2
	check(s.load_snapshot(bad).is_empty() and checkpoint()==connected,"Power maintenance schema cannot claim nonexistent typed receipts")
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
	# Legacy route schema1 and exact seven-plank result already replayed.
	# Begin a second actual job and maintain its transformer in service.
	var maintenance_quote:Dictionary=s.construction.maintenance_repair_quote(hub)
	if not need(maintenance_quote.get("feeder_maintenance")==true and not maintenance_quote.materials.is_empty(),"Live attached endpoint exposes real ordinary maintenance bill"):quit(1);return
	if not maintenance_quote.missing.is_empty():
		var before_missing:=checkpoint()
		check(not s.command({"api":1,"action":"repair","instance_id":hub},day).ok and checkpoint()==before_missing,"Missing actual feeder repair materials cannot suspend the route or create a receipt")
	# Only explicitly labeled finite non-equipment maintenance fixture stock.
	# Commissioning electronics came solely from the actual merchant.
	for id in maintenance_quote.materials:
		if not need(not Trade.ELECTRICAL_IMPORTS.has(id),"Original maintenance bill uses no replacement electronics "+id):quit(1);return
		if not need(s.production.credit_external(id,int(maintenance_quote.materials[id])*3,"fixture:power:maintenance:"+id),"Explicit ordinary maintenance supplies "+id):quit(1);return
	var second:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":load_id,"recipe_id":"plank_oak_log","workers":2},day)
	if not need(second.ok and s.production.available("oak_plank")==7,"Actual second paid sawmill job, no instant output"):quit(1);return
	var blocked_load:Dictionary=s.command({"api":1,"action":"repair","instance_id":load_id},day)
	check(not blocked_load.ok,"Busy sawmill cannot be repaired until its job settles")
	var repair_day:=day
	var repair_id:String=s.construction._repair_receipt(hub,1)
	var repair_quote:Dictionary=s.construction.maintenance_repair_quote(hub)
	var repair_before:=checkpoint()
	var repair_panel:=BuildPanel.new();root.add_child(repair_panel);repair_panel.size=Vector2(640,360)
	if not need(repair_panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),_dispatch),"Actual attached-feeder maintenance UI binding"):repair_panel.queue_free();quit(1);return
	repair_panel._switch_tab(1);repair_panel.show()
	if not need(repair_panel.select_building_instance(hub) and not repair_panel._repair.disabled,"Actual live endpoint repair review control"):repair_panel.queue_free();quit(1);return
	repair_panel._repair.pressed.emit()
	if not need(repair_panel._repair.text=="Confirm repair" and repair_panel._repair_info.text.contains("reserves the exact owned maintenance") and checkpoint()==repair_before,"Review shows immediate paid escrow and outage without premature spend"):repair_panel.queue_free();quit(1);return
	repair_panel._repair.pressed.emit();repair_panel.queue_free()
	var repair_receipt:Dictionary=s.production.reservation(repair_id)
	if not need(s.commissioned_power.active() and s.commissioned_power.snapshot().schema==2 and repair_receipt.status=="reserved" and int(repair_receipt.hour)==repair_day*24 and repair_receipt.power_repair.completed_hour==-1 and repair_receipt.power_repair.commission==Power.receipt(s.commissioned_power.route) and normalized(repair_receipt.requirements)==normalized(repair_quote.materials) and not s.construction.is_operational(hub),"Confirm preserves installed hardware and escrows exact ordinary repair bill with typed start proof"):quit(1);return
	for id in repair_quote.materials:
		check(s.production.available(id)==int(repair_before.production.inventory.get(id,0))-int(repair_quote.materials[id]),"Exact single repair debit "+id)
	check(not s.production.consume_reservation(repair_id) and not s.production.release_reservation(repair_id),"Generic stock caller cannot finish or release typed paid feeder repair")
	check(not s.production.consume_power_repair(repair_id,Power.receipt(s.commissioned_power.route)) and not s.production.reserve_power_repair(repair_quote.materials,repair_id,Power.receipt(s.commissioned_power.route)),"Typed repair cannot complete on its start boundary or reserve the bill twice")
	var requested:=checkpoint();bad=requested.duplicate(true)
	for r in bad.construction.buildings:
		if r.id==hub:r.repair_labor=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==requested,"Requested paid repair cannot claim any labor before its first eligible day")
	check(not s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok and not s.command({"api":1,"action":"repair","instance_id":hub},day).ok,"Retirement or duplicate same endpoint repair rejected while work pending")
	if not need(s.command({"api":1,"action":"set_crew","instance_id":hub,"workers":0},day).ok and step_with_ecology(day+1),"Actual voluntary crew-zero wait produces saved outage without fabricating repair labor"):quit(1);return
	last=s.commissioned_power.history.back()
	if not need(not last.hub_ready and last.delivered==0 and last.job==second.job_id and last.workers>0 and s.production.job(second.job_id).labor_done==0 and s.production.available("oak_plank")==7 and s.construction.get_instance(hub).repair_active,"Actual assigned production stays zero throughout unstaffed transformer maintenance"):quit(1);return
	var pending_repair:=checkpoint()
	restored=s.load_snapshot(pending_repair)
	if not need(not restored.is_empty(),"Real full game save during paid pending feeder repair"):quit(1);return
	e=restored.ecology
	check(checkpoint()==pending_repair,"Exact pending repair normalized save replay")
	bad=pending_repair.duplicate(true);bad.commissioned_power.schema=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==pending_repair,"Legacy power schema cannot hide real paid maintenance")
	bad=pending_repair.duplicate(true);bad.production.reservations[repair_id].erase("power_repair")
	check(s.load_snapshot(bad).is_empty() and checkpoint()==pending_repair,"Missing independent maintenance evidence rejects pending save")
	bad=pending_repair.duplicate(true);bad.production.reservations[repair_id].hour+=24
	check(s.load_snapshot(bad).is_empty() and checkpoint()==pending_repair,"Moving the paid start day cannot rewrite actual historical outage")
	bad=pending_repair.duplicate(true);bad.production.reservations[repair_id].power_repair.completed_hour=day*24
	check(s.load_snapshot(bad).is_empty() and checkpoint()==pending_repair,"Pending repair cannot claim paid completion")
	if not need(s.command({"api":1,"action":"set_crew","instance_id":hub,"workers":2},day).ok,"Assign ordinary willing repair crew"):quit(1);return
	for i in 10:
		if s.construction.is_operational(hub):break
		if not step_with_ecology(day+1):quit(1);return
	var repaired:Dictionary=s.construction.get_instance(hub)
	repair_receipt=s.production.reservation(repair_id)
	if not need(s.construction.is_operational(hub) and repaired.repair_log.size()==1 and repaired.repair_log[0].day==day and repaired.condition==10000 and repair_receipt.status=="consumed" and int(repair_receipt.power_repair.completed_hour)==day*24 and s.commissioned_power.active(),"Actual ordinary named paid repair resets condition and restores original feeder without replacement hardware"):quit(1);return
	var completion_day:=day
	for i in 6:
		if s.production.job(second.job_id).status=="completed":break
		if not step_with_ecology(day+1):quit(1);return
	if not need(s.production.job(second.job_id).status=="completed" and s.production.available("oak_plank")==14 and s.commissioned_power.history.back().delivered==8 and s.commissioned_power.active(),"Actual next clear powered shift completes original second paid plank job exactly once after repair"):quit(1);return
	for r in s.commissioned_power.history:
		if int(r.day)>repair_day and int(r.day)<=completion_day:
			check(not r.hub_ready and int(r.delivered)==0,"Historical feeder outage preserved across actual repair interval")
	var maintained:=checkpoint();restored=s.load_snapshot(maintained)
	if not need(not restored.is_empty(),"Actual full session restore after paid in-service repair and resumed production"):quit(1);return
	e=restored.ecology
	check(checkpoint()==maintained and s.production.reservation(Power.receipt(s.commissioned_power.route))==receipt and s.production.available("solar_cell")==0,"Exact paid route/hardware/repair history; no replacement hardware or refund")
	bad=maintained.duplicate(true);bad.production.reservations[repair_id].power_repair.completed_hour+=24
	check(s.load_snapshot(bad).is_empty() and checkpoint()==maintained,"Independent typed completion hour cannot diverge from actual construction repair log")
	bad=maintained.duplicate(true)
	for r in bad.construction.buildings:
		if r.id==hub:r.repair_log[0].day-=1
	check(s.load_snapshot(bad).is_empty() and checkpoint()==maintained,"Changed construction repair log cannot rewrite independently recorded paid completion")
	# Repeat transformer maintenance and overlap source/load maintenance.
	# Existing ownership remains one fixed feeder; original hardware is
	# never bought/credited again. Save and replay multiple independent
	# exact serials before resuming the third real powered batch.
	var repair_ids:Array=[]
	for site_id in [source,hub,load_id]:
		var bill:Dictionary=s.construction.maintenance_repair_quote(site_id).materials
		if site_id!=hub:
			for id in bill:
				if not need(not Trade.ELECTRICAL_IMPORTS.has(id) and s.production.credit_external(id,int(bill[id]),"fixture:power:maintenance:"+site_id+":"+id),"Explicit existing non-equipment site repair supply "+site_id+" "+id):quit(1);return
		var serial_no:=int(s.construction.get_instance(site_id).repair_serial)+1
		repair_ids.append(s.construction._repair_receipt(site_id,serial_no))
		if not need(s.command({"api":1,"action":"repair","instance_id":site_id},day).ok and s.command({"api":1,"action":"set_crew","instance_id":site_id,"workers":2},day).ok,"Actual repeated/overlapping paid repair at "+site_id):quit(1);return
	if not need(s.commissioned_power.view(hub).repair_pending and s.commissioned_power.active() and not s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok,"Attached maintenance is visible and retirement stays locked until all paid work completes"):quit(1);return
	if not need(step_with_ecology(day+1),"Actual overlapping endpoint outage day"):quit(1);return
	last=s.commissioned_power.history.back()
	check(not last.source_ready and not last.hub_ready and not last.load_ready and int(last.generation)==0 and int(last.delivered)==0,"All three ordinary repairs temporarily stop exact feeder service")
	for i in 12:
		if sites.all(func(id):return s.construction.is_operational(id)):break
		if not step_with_ecology(day+1):quit(1);return
	if not need(sites.all(func(id):return s.construction.is_operational(id)) and s.commissioned_power.active() and not s.commissioned_power.view(hub).repair_pending,"All three original endpoints become operational again, same paid feeder"):quit(1);return
	for id in repair_ids:
		var paid_repair:Dictionary=s.production.reservation(id)
		check(paid_repair.status=="consumed" and int(paid_repair.power_repair.completed_hour)>int(paid_repair.hour),"Each repeated endpoint repair has its own exact consumed ordinary bill "+id)
	var repeated:=checkpoint();restored=s.load_snapshot(repeated)
	if not need(not restored.is_empty(),"Actual multiple completed endpoint repair histories survive full connected restore"):quit(1);return
	e=restored.ecology
	check(checkpoint()==repeated and s.construction.get_instance(hub).repair_log.size()==2 and s.production.reservation(Power.receipt(s.commissioned_power.route))==receipt,"Exact repeated serials preserved without changing original commissioning receipt")
	if s.production.available("oak_log")<10:
		if not need(s.production.credit_external("oak_log",10,"fixture:power:third-batch-log"),"Explicit finite third ordinary recipe input fixture"):quit(1);return
	var third:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":load_id,"recipe_id":"plank_oak_log","workers":2},day)
	if not need(third.ok,"Actual third paid recipe starts after all endpoint repairs"):quit(1);return
	for i in 6:
		if s.production.job(third.job_id).status=="completed":break
		if not step_with_ecology(day+1):quit(1);return
	if not need(s.production.job(third.job_id).status=="completed" and s.production.available("oak_plank")==21 and s.commissioned_power.history.back().delivered==8,"Actual third ordinary powered batch completes exactly once after repeated overlapping maintenance"):quit(1);return
	if not need(s.command({"api":1,"action":"retire_power","hub":hub,"day":day},day).ok and not s.commissioned_power.active() and not s.construction.recipe_quote(load_id,"plank_oak_log",s.current_techs(),s.current_era(),1).ready,"Explicit permanent retirement stops new powered work, no returned hardware"):quit(1);return
	if not need(s.command({"api":1,"action":"repair","instance_id":hub},day).ok and s.command({"api":1,"action":"set_crew","instance_id":hub,"workers":2},day).ok,"Actual endpoint repair enabled after permanent retirement"):quit(1);return
	if not need(step_with_ecology(day+2) and s.construction.is_operational(hub) and s.construction.get_instance(hub).repair_log.size()==3 and s.production.available("oak_plank")==21 and s.production.audit().valid and s.money.audit().valid,"Ordinary simulation continues after retirement, no extra output"):quit(1);return
	var retired:=checkpoint();restored=s.load_snapshot(retired)
	if not need(not restored.is_empty(),"Real retired full-session history restores"):quit(1);return
	e=restored.ecology
	check(checkpoint()==retired and s.commissioned_power.retired_day>=0 and s.production.available("solar_cell")==0,"Exact retired state and no stock refund")
	bad=retired.duplicate(true)
	var ordinary_id:String=s.construction._repair_receipt(hub,3)
	var ordinary_day:int=s.construction.get_instance(hub).repair_log.back().day
	bad.production.reservations[ordinary_id]["power_repair"]={"commission":Power.receipt(s.commissioned_power.route),"completed_hour":ordinary_day*24}
	check(s.load_snapshot(bad).is_empty() and checkpoint()==retired,"A legitimate ordinary post-retirement receipt cannot be misrepresented as an in-service feeder repair")
	var supply:=ResourceSupply.new(s.catalog)
	for id in Trade.ELECTRICAL_IMPORTS:
		var routes:=supply.source_routes(id,9,true)
		check(routes.size()==1 and routes[0].kind=="finite_external_trade" and supply.source_routes(id,9,false).is_empty(),"Exact external-only source guide "+id)
	s.close_site_clearance()
	print("CITY_COMMISSIONED_POWER_SESSION_QA checks=",checks," failures=",failures," day=",day," installed=",install_day," paid_equipment=",paid_total," consumed_cable=",q.requirements.insulated_cable," planks=21 maintenance_day=",completion_day)
	quit(1 if failures else 0)
