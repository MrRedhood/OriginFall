extends "res://game/tests/verify_warehouse_material_trade.gd"
## Ordinary seeded city: actual source, completed yard, currency research,
## explicit paid imports and exact light construction. Only research points
## accelerate in this QA scenario, never stock, development era or coins.
const TradeFixture=preload("res://game/tests/verify_player_material_trade.gd")
const Desk=preload("res://game/ui/material_trade_panel.gd")
const ImportSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")

func gather_pine(w,s,e,day:int)->bool:
	var vw=w.render_snapshot()
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+day):
						if s.gathering.bindings.has(item.asset) and s.gathering.bindings[item.asset].lanes.get("wood")=="pine_log":
							if s.gather_plant(e,item,"wood",item.lat,item.lon).ok and s.production.available("pine_log")>=1:return true
	return false

func buy_gate(s,id:String,day:int)->bool:
	if s.research.purchased.has(id):return true
	var n:Dictionary=s.research.nodes.get(id,{})
	if n.is_empty():return false
	if not str(n.prior).is_empty() and not buy_gate(s,str(n.prior),day):return false
	return bool(s.command({"api":1,"action":"research_unlock","research_id":id},day).ok)

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Normal actual V2 city and stock owners"):quit(1);return
	s.set_site_async_generation(false)
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_extended(w,s,e,0),"Actual ordinary camp and finite natural stock"):quit(1);return
	probe_geology(w);gather_geology(w,s,0)
	if not ck(s.production.available("cobble")>=30 and s.production.available("river_gravel")>=30 and s.production.available("limestone")>=1 and s.production.available("river_pebble")>=48,"Actual finite construction inputs for trade yard and shelter"):quit(1);return
	var hearth:=paid_plan(w,s,"BLD-000031",camp,0,4)
	var homes:Array=[]
	for n in 8:
		var home:=paid_plan(w,s,"BLD-000002",camp,0,2)
		if not ck(not home.is_empty(),"Actual early shelter placement "+str(n)):quit(1);return
		homes.append(home)
	if not ck(not hearth.is_empty() and day_to(e,s,3) and s.current_era()=="Neolithic","At least one truly built structure, elapsed Neolithic"):quit(1);return
	if not ck(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":3,"purchased":{},"legacy":[]},3,s.camp.rank,s.research.starter),"Explicit inherited QA research points only; no stock or coin grants"):quit(1);return
	if not ck(buy_gate(s,Trade.GATE,3) and buy_gate(s,"currency_cloth",3),"Actual paid research of trading and currency"):quit(1);return
	var yard:=paid_plan(w,s,Trade.ID,camp,3,4)
	if not ck(not yard.is_empty() and day_to(e,s,10) and s.construction.is_operational(yard.id) and construction_bills(s,yard) and s.money.public_balance==0 and s.money.treasury==12000,"Completed researched trade yard and zero resident construction income"):quit(1);return
	var day:=10
	if not ck(s.current_era()=="Copper Age" and buy_gate(s,"currency_metal",day),"Actual elapsed Copper Age and ordered currency metal research"):quit(1);return
	var view:Dictionary=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	if not ck(view.ok and TradeFixture.exact_early_trade_rows(s,view.rows) and view.rows.all(func(row):return not Trade.IMPORTS.has(row.id)) and not s.material_trade_quote(yard.id,"buy","cast_bronze",1,yard.lat,yard.lon,day).ok,"Imports remain hidden before actual later era"):quit(1);return
	var sale:Dictionary=s.material_trade_quote(yard.id,"sale","oak_log",24,yard.lat,yard.lon,day)
	var logs:int=s.production.available("oak_log")
	if not ck(sale.ok and s.command_material_trade(trade_cmd(sale),yard.lat,yard.lon,day).ok and s.money.public_balance==72 and s.production.available("oak_log")==logs-24 and s.production.reservation(Trade.receipt("sale",1,yard.id)).requirements=={"oak_log":24},"Actual naturally collected logs sold earn exactly 72 OC"):quit(1);return
	var legacy:=checkpoint(w,s,e,camp)
	if not ck(legacy.player_material_trade.schema==1 and not s.load_snapshot(legacy).is_empty() and checkpoint(w,s,s.gathering.ecology,camp)==legacy,"Old schema1 genuine save remains byte-exact, bronze not prematurely admitted"):quit(1);return
	e=s.gathering.ecology
	if not ck(day_to(e,s,20) and s.current_era()=="Bronze Age" and buy_gate(s,"outdoor_oil_lighting",20),"Actual paid structures and day20 independently progress to Bronze lighting research"):quit(1);return
	day=20
	if not ck(s.production.available("cast_bronze")==0 and s.production.available("aluminum_ingot")==0 and gather_pine(w,s,e,day),"No free imported goods; actual pine source for all three lighting fixtures"):quit(1);return
	view=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	var rows:Array=view.rows.filter(func(row):return Trade.IMPORTS.has(row.id))
	if not ck(rows.size()==1 and rows[0].id=="cast_bronze" and rows[0].merchant==12 and rows[0].owned==0 and not s.material_trade_quote(yard.id,"buy","aluminum_ingot",1,yard.lat,yard.lon,day).ok,"Only one finite Bronze opening merchant lot; aluminum still locked"):quit(1);return
	var before:=checkpoint(w,s,e,camp)
	if not ck(not s.material_trade_quote(yard.id,"buy","cast_bronze",13,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==before,"Beyond finite lot rejected without mutation"):quit(1);return
	var q:Dictionary=s.material_trade_quote(yard.id,"buy","cast_bronze",12,yard.lat,yard.lon,day)
	var desk:=Desk.new();root.add_child(desk)
	desk.configure(func(site):return s.material_trade_view(site,yard.lat,yard.lon,day),func(site,kind,resource,units):return s.material_trade_quote(site,kind,resource,units,yard.lat,yard.lon,day),func(cmd):return s.command_material_trade(cmd,yard.lat,yard.lon,day))
	desk.refresh(yard.id)
	desk._direction.select(1);desk._direction.item_selected.emit(1)
	for i in desk._resource.item_count:
		if desk._resource.get_item_metadata(i)=="cast_bronze":desk._resource.select(i);desk._resource.item_selected.emit(i);break
	desk._units.value=12;desk.quote_button.pressed.emit()
	if not ck(q.ok and q.amount==48 and not desk.confirm_button.disabled and desk._history.text.contains("12 opening units"),"Actual user mobile quote shows finite import and price"):desk.queue_free();quit(1);return
	desk.confirm_button.pressed.emit();desk.queue_free()
	if not ck(s.money.public_balance==24 and s.money.treasury==11976 and s.production.available("cast_bronze")==12 and s.player_trade.snapshot().schema==4 and s.production.snapshot().external[Trade.receipt("buy",2,yard.id)].quantity==12,"Actual finite merchant purchase commits exact stock and balance receipts"):quit(1);return
	var purchased:=checkpoint(w,s,e,camp)
	if not ck(not s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and not s.material_trade_quote(yard.id,"buy","cast_bronze",1,yard.lat,yard.lon,day).ok and checkpoint(w,s,e,camp)==purchased,"Exhausted lot and replay rejected atomically"):quit(1);return
	for old_schema in [1,2,3]:
		var forged:=purchased.duplicate(true);forged.player_material_trade.schema=old_schema
		if not ck(s.load_snapshot(forged).is_empty() and checkpoint(w,s,e,camp)==purchased,"New import cannot masquerade as old schema "+str(old_schema)):quit(1);return
	var peer:=Session.new()
	if not ck(peer.configure(w) and not peer.load_snapshot(purchased).is_empty() and checkpoint(w,peer,peer.gathering.ecology,camp)==purchased,"Ordinary full schema4 exact save/load and retained empty merchant lot"):quit(1);return
	peer.close_site_clearance()
	var forged:=purchased.duplicate(true);forged.player_material_trade.rows[1].resource="aluminum_ingot"
	if not ck(s.load_snapshot(forged).is_empty() and checkpoint(w,s,e,camp)==purchased,"Tampered exact resource identity fails full restore"):quit(1);return
	var lamps:Array=[]
	for id in ["LGT-000011","LGT-000019","LGT-000022"]:
		var item:=paid_plan(w,s,id,camp,day,2)
		if not ck(not item.is_empty(),"Real exact imported building plans placed "+id):quit(1);return
		lamps.append(item)
	for at in range(day+1,day+14):
		day=at
		if not ck(day_to(e,s,day),"Actual named imported construction day"):quit(1);return
		if lamps.all(func(item):return s.construction.is_operational(item.id)):break
	if not ck(lamps.all(func(item):return s.construction.is_operational(item.id) and construction_bills(s,item)) and s.production.available("cast_bronze")==7 and s.money.public_balance==24 and s.production.audit().valid and s.money.audit().valid,"All three researched exact lights consume five imports, not money; ledgers conserve"):quit(1);return
	var final:=checkpoint(w,s,e,camp)
	if not ck(not s.load_snapshot(final).is_empty() and checkpoint(w,s,s.gathering.ecology,camp)==final and not s.material_trade_quote(yard.id,"buy","cast_bronze",1,yard.lat,yard.lon,day).ok,"Ordinary post-construction save exact; no daily import replenishment"):quit(1);return
	var supply:=ImportSupply.new(s.catalog)
	ck(supply.source_routes("cast_bronze",9,true).size()==1 and supply.source_routes("cast_bronze",9,true)[0].kind=="finite_external_trade" and supply.source_routes("cast_bronze",9,false).is_empty(),"Only finite external purchase is advertised, not domestic or old-world geology")
	s.close_site_clearance()
	print("FINITE_METAL_IMPORT_SESSION_QA checks=",checks," failures=",failures," day=",day," lights=",lamps.size()," imported_bronze=12 consumed=5 legacy_schema=1 current_schema=4 earned=72 spent=48")
	quit(1 if failures else 0)
