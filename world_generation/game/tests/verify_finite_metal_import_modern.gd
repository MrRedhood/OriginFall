extends "res://game/tests/verify_city_blueprint_planning.gd"
## Explicit flat-site and finite non-import input QA fixture. Real session
## authorities, real elapsed milestone, currency purchase, sales, stock and
## named construction; no injected aluminum, coin or completed building.
## The normal independent session full-save proof is the separate Bronze
## scenario. Here the four paid owners are independently roundtripped.
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const ImportSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const LAB_IDS=["BLD-000928","BLD-000929"]
var s
var w
var day:=0

func need(ok:bool,why:String)->bool:
	check(ok,why)
	return ok

func step_until(target:int)->bool:
	while day<target:
		day+=1
		if not _advance(s,day):return false
	return true

func buy_gate(id:String)->bool:
	if id.is_empty() or s.research.purchased.has(id):return true
	var r:Dictionary=s.research.nodes.get(id,{})
	if r.is_empty() or not buy_gate(str(r.prior)):return false
	var result:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":id},day)
	if not result.ok:printerr("GATE ",id," ",result)
	return bool(result.ok)

func seed_bill(id:String,count:int,tag:String)->bool:
	var d:Dictionary=s.construction.definition(id)
	var bills:Dictionary={}
	for stage in d.stages:
		for resource in stage.materials:
			if Trade.IMPORTS.has(resource):continue
			bills[resource]=int(bills.get(resource,0))+int(stage.materials[resource])*count
	for resource in d.maintenance:
		if Trade.IMPORTS.has(resource):continue
		bills[resource]=int(bills.get(resource,0))+int(d.maintenance[resource])*count
	for id2 in bills:
		if not s.production.credit_external(id2,int(bills[id2]),"fixture:modern-import:"+tag+":"+id2):return false
	return true

func request(id:String,x:float,z:float,crew:int=1)->String:
	var p:=place(s,id,x,z)
	if not p.ok:printerr("PLAN ",id," ",p);return ""
	var q:Dictionary=s.command({"api":1,"action":"set_crew","instance_id":p.instance.id,"workers":crew},day)
	if not q.ok:printerr("CREW ",p.instance.id," ",q);return ""
	return str(p.instance.id)

func trade_cmd(q:Dictionary)->Dictionary:
	return {"api":1,"action":"confirm_material_trade","instance_id":q.instance_id,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"serial":q.serial,"day":q.day}

func paid(id:String)->bool:
	var record:Dictionary=s.construction.get_instance(id)
	var d:Dictionary=s.construction.definition(record.definition_id)
	for i in d.stages.size():
		var row:Dictionary=s.production.reservation("build:"+id+":stage:"+str(i))
		if row.get("status")!="consumed" or not d.stages[i].materials.keys().all(func(k):return int(row.requirements.get(k,0))==int(d.stages[i].materials[k])) or row.requirements.size()!=d.stages[i].materials.size():
			printerr("BILL ",id," ",i," ",row," expected=",d.stages[i].materials);return false
	return true

func normalized(value:Variant)->Variant:return JSON.parse_string(JSON.stringify(value,"",true,true))

func run()->void:
	w=FlatWorld.new();s=Session.new()
	if not need(w.configure_virtual(20261231) and s.configure(w),"Actual V2 session owners with stated QA terrain fixture"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"housing") and s.production.credit_external("hazelnut",24000,"fixture:modern-import:food") and s.production.credit_external("spring_water",24000,"fixture:modern-import:water"),"Thirty original citizens; finite explicitly labelled non-import rations and materials"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var id:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9)
		if not need(not id.is_empty(),"Exact actual early housing plan "+str(i)):quit(1);return
		homes.append(id)
	var first_days:=step_until(20)
	print("PREP first_days=",first_days," era=",s.current_era()," structures=",s.construction.finished_structures()," living=",s.living_population())
	if not need(first_days and s.current_era()=="Bronze Age" and homes.all(func(id):return s.construction.is_operational(id) and paid(id)),"All 24 genuine named-work paid housing stages complete, actual day20 Bronze"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited QA point acceleration, not stock or cash"):quit(1);return
	if not need(buy_gate(Trade.GATE) and buy_gate("currency_metal") and seed_bill(Trade.ID,1,"yard"),"Ordered real research and labelled actual yard construction inputs"):quit(1);return
	var yard_id:=request(Trade.ID,750090,750070,8)
	if not need(not yard_id.is_empty() and step_until(30) and paid(yard_id) and s.construction.is_operational(yard_id),"Exact paid researched trade yard with real named workers"):quit(1);return
	var yard:Dictionary=s.construction.get_instance(yard_id)
	if not need(s.money.public_balance==0 and s.money.treasury==12000 and s.production.available("aluminum_ingot")==0 and not s.material_trade_quote(yard_id,"buy","aluminum_ingot",1,yard.lat,yard.lon,day).ok,"No free OriginCoin/aluminum, pre-Modern import blocked"):quit(1);return
	if not need(s.production.credit_external("oak_log",96,"fixture:modern-import:owned-log-stock"),"Explicit physical non-import stock for paid export (not coin)"):quit(1);return
	var initial_logs:int=s.production.available("oak_log")
	for i in 3:
		var q:Dictionary=s.material_trade_quote(yard_id,"sale","oak_log",24,yard.lat,yard.lon,day)
		if not need(q.ok and s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and s.production.reservation(Trade.receipt("sale",i+1,yard_id)).requirements=={"oak_log":24},"Actual player-confirmed sale transfers owned fixture logs, earns credits "+str(i)):quit(1);return
	if not need(s.money.public_balance==216 and s.production.available("oak_log")==initial_logs-72 and s.player_trade.snapshot().schema==1,"Finite 216 export credits, exact schema1 ordinary receipt history"):quit(1);return
	if not need(step_until(210) and s.current_era()=="Modern" and s.construction.is_operational(yard_id) and s.living_population()>0,"Actual 210 elapsed days, at least 24 completed structures, settlement really reaches Modern"):quit(1);return
	if not need(not s.material_trade_quote(yard_id,"buy","aluminum_ingot",18,yard.lat,yard.lon,day).ok and not s.research.purchased.has("currency_digital"),"Modern without ordered procurement research still cannot purchase"):quit(1);return
	if not need(buy_gate("currency_digital"),"Actual ordered metal→paper→digital currency purchase; no credit mint on upgrade"):quit(1);return
	var view:Dictionary=s.material_trade_view(yard_id,yard.lat,yard.lon,day)
	var import_rows:Array=view.rows.filter(func(r):return Trade.IMPORTS.has(r.id))
	if not need(view.ok and import_rows.size()==2 and import_rows.filter(func(r):return r.id=="aluminum_ingot")[0].merchant==48 and s.money.public_balance==216 and s.production.available("aluminum_ingot")==0,"Modern gate reveals existing 48 units outside player ledger"):quit(1);return
	for i in 2:
		var q:Dictionary=s.material_trade_quote(yard_id,"buy","aluminum_ingot",24,yard.lat,yard.lon,day)
		if not need(q.ok and s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and s.production.snapshot().external[Trade.receipt("buy",i+4,yard_id)].quantity==24,"Actual purchased finite alloy lot and debit receipt "+str(i)):quit(1);return
	if not need(s.money.public_balance==24 and s.money.treasury==11976 and s.production.available("aluminum_ingot")==48 and s.player_trade.snapshot().schema==4 and not s.material_trade_quote(yard_id,"buy","aluminum_ingot",1,yard.lat,yard.lon,day).ok,"48 units exactly exhaust merchant opening balance, 192 spent, no duplicate import"):quit(1);return
	for id in LAB_IDS:
		if not need(buy_gate(str(s.research.gates.get(id,""))) and seed_bill(id,1,id),"Actual ordered plan research and all other finite fixture bill stock "+id):quit(1);return
	var labs:Array=[]
	for i in LAB_IDS.size():
		var id:=request(LAB_IDS[i],750145+i*50,750125,8)
		if not need(not id.is_empty(),"Actual material-paid lab construction plan "+LAB_IDS[i]):quit(1);return
		labs.append(id)
	if not need(step_until(240) and labs.all(func(id):return s.construction.structurally_ready(id) and paid(id)),"Actual complete exact staged material-funded laboratories; no powered-research instrument functionality inferred"):quit(1);return
	if not need(s.production.available("aluminum_ingot")==12 and s.money.public_balance==24 and s.production.audit().valid and s.money.audit().valid and not s.material_trade_quote(yard_id,"buy","aluminum_ingot",1,yard.lat,yard.lon,day).ok,"Both exact labs used 36 imported units; remaining 12 owned, not replenished after 30 days"):quit(1);return
	var prod:Dictionary=JSON.parse_string(JSON.stringify(s.production.snapshot(),"",true,true))
	var con:Dictionary=JSON.parse_string(JSON.stringify(s.construction.snapshot(),"",true,true))
	var cash:Dictionary=JSON.parse_string(JSON.stringify(s.money.snapshot(),"",true,true))
	var trades:Dictionary=JSON.parse_string(JSON.stringify(s.player_trade.snapshot(),"",true,true))
	var tech:Dictionary=JSON.parse_string(JSON.stringify(s.research.snapshot(),"",true,true))
	var fresh_stock:=Stock.new(s.catalog);var fresh_con:=Owner.new()
	if not need(fresh_stock.restore(prod) and fresh_con.configure(w,fresh_stock,s.definitions,0,2),"Actual exact production snapshot + avatar-free construction owner"):quit(1);return
	fresh_con.assign_camp(s.camp.point);fresh_con.set_research_gates(s.research.gates);fresh_con.require_site_clearance(_clear)
	var construction_restored:bool=fresh_con.restore(con)
	var stock_exact:bool=normalized(fresh_stock.snapshot())==prod
	var con_exact:bool=normalized(fresh_con.snapshot())==con
	print("MODERN RESTORE construction=",construction_restored," stock_exact=",stock_exact," con_exact=",con_exact)
	if not need(construction_restored and stock_exact and con_exact,"Real independent paid construction restoration"):quit(1);return
	var fresh_money:=Money.new(w,fresh_con)
	if not need(fresh_money.restore(cash,day,s.survival,s.careers,s.safety,s.snack_market,s.haul),"Real money owner restored against actual citizen and work history"):quit(1);return
	var fresh_research:=Research.new();fresh_research.bind(fresh_con,s.catalog,Session.TECHS)
	if not need(fresh_research.restore(tech,day,s.camp.rank,s.camp.skills),"Actual ordered research owner restored"):quit(1);return
	var fresh_trade:=Trade.new(w,fresh_stock,fresh_con,fresh_money,s.haul,s.survival)
	if not need(fresh_trade.restore(trades,day,prod) and fresh_trade.validate_research(fresh_research) and normalized(fresh_trade.snapshot())==trades and fresh_trade.view(yard_id,yard.lat,yard.lon,day,fresh_research.techs(),s.current_era()).rows.filter(func(r):return r.id=="aluminum_ingot")[0].merchant==0,"Schema4 paired stock, money, research and construction owner replay preserves exhausted lot"):quit(1);return
	var bad:=trades.duplicate(true);bad.schema=3
	check(not fresh_trade.restore(bad,day,prod),"Schema3 cannot claim new import receipt")
	bad=trades.duplicate(true);bad.rows[3].units=23
	check(not fresh_trade.restore(bad,day,prod),"Altered trade quantity rejected")
	bad=trades.duplicate(true);bad.rows[3].day=209
	check(not fresh_trade.restore(bad,day,prod),"Backdated Modern purchase before milestone denied")
	var late_stages:=prod.duplicate(true)
	# Same real trade/money rows and calendar date, but falsified final
	# milestone evidence; the trade owner independently rejects the attempt.
	for home in homes:
		var last:="build:"+str(home)+":stage:2"
		late_stages.reservations[last].hour=211*24
	check(not fresh_trade.restore(trades,day,late_stages),"Backdated import without enough actually completed historical milestones rejected")
	var forged_research:=Research.new();forged_research.bind(fresh_con,s.catalog,Session.TECHS)
	var altered_tech:=tech.duplicate(true);altered_tech.purchased.currency_digital=211
	check(forged_research.restore(altered_tech,day,s.camp.rank,s.camp.skills) and not fresh_trade.validate_research(forged_research),"Tampered postdated import research fails cross-owner validation")
	check(normalized(fresh_trade.snapshot())==trades and normalized(fresh_money.snapshot())==cash and normalized(fresh_stock.snapshot())==prod,"Rejected owner restores do not alter previously restored state")
	s.close_site_clearance()
	print("FINITE_METAL_IMPORT_MODERN_QA checks=",checks," failures=",failures," day=",day," labs=",labs.size()," imported_aluminum=48 consumed=36 earned=216 spent=192")
	quit(1 if failures else 0)
