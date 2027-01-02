extends "res://game/tests/verify_precision_seed_research_session.gd"
## Real independent commands and named crop shifts under the documented
## stable-weather QA fixture. Only finite test stock and earned RP are seeded.
const Young=preload("res://game/scripts/city_young_crop_harvest.gd")
const ResearchLedger=preload("res://game/scripts/settlement_research.gd")
func cut(field_id:String)->Dictionary:
	return s.command({"api":1,"action":"farm_harvest_early","instance_id":field_id},day)
func run()->void:
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,11),"V2 actual crop world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"young-harvest-housing") and s.production.credit_external("hazelnut",60000,"fixture:young:food") and s.production.credit_external("spring_water",60000,"fixture:young:water"),"Founders and finite fixture stock"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid homes"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Elapsed early era"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA earned-point fixture"):quit(1);return
	check(s.research.nodes[Young.GATE].prior=="agriculture_basic" and s.research.nodes[Young.GATE].playability=="playable","Exact playable ordered research family")
	check(not buy(Young.GATE),"Requires Classical and prior")
	if not need(buy_gate("agriculture_basic"),"Actual paid cultivation prerequisite"):quit(1);return
	var id:=field(750130,750125,10)
	if not need(not id.is_empty() and step_with_ecology(30) and s.construction.is_operational(id),"Actual named workers build 10x10 field"):quit(1);return
	if not need(s.production.credit_external(CROP,100,"fixture:young:carrot-seeds"),"Exact finite seed stock"):quit(1);return
	var ordered:=sow(id)
	if not need(ordered.ok and paid_seed(ordered.id,100),"Actual 100-unit seed debit"):quit(1);return
	if not need(step_with_ecology(60) and s.current_era()=="Classical","Actual Classical milestone"):quit(1);return
	var row:Dictionary=s.farms.rows[ordered.id]
	while int(row.growth_days)<28 and day<70:
		if not step_with_ecology(day+1):quit(1);return
	if not need(int(row.growth_days)>=28 and int(row.growth_days)<42 and row.harvest_order_day<0,"At 40–59% actual suitable growth"):quit(1);return
	var quote:Dictionary=s.farms.view(day,s.current_techs(),s.current_era()).fields.filter(func(f):return f.id==id)[0]
	check(not quote.early_ready and quote.early_reason.contains("60%") and not cut(id).ok,"Normal minimum remains 60%; no free early cut")
	check(not s.command({"api":1,"action":"farm_harvest_early","instance_id":id,"techs":["research."+Young.GATE]},day).ok,"Client token injection rejected")
	# Fresh unpurchased ledger at the same eligible era confirms predecessor.
	var scratch:=ResearchLedger.new();scratch.bind(s.construction,s.catalog,s.research.starter)
	check(scratch.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and not scratch.buy(Young.GATE,s.camp.rank,day).ok and scratch.points()==60,"Missing prerequisite rejected even at Classical with sufficient points")
	var balance:int=s.research.points()
	if not need(buy(Young.GATE) and balance-s.research.points()==3 and not buy(Young.GATE),"Actual three-point one-time purchase"):quit(1);return
	check(Young.minimum("bread_wheat",s.current_techs(),s.current_era(),s.catalog)==60 and Young.minimum("rice",s.current_techs(),s.current_era(),s.catalog)==60 and Young.minimum("radish_seed",s.current_techs(),"Bronze Age",s.catalog)==60,"Grain and earlier era unaffected")
	quote=s.farms.view(day,s.current_techs(),s.current_era()).fields.filter(func(f):return f.id==id)[0]
	if not need(quote.early_ready and quote.early_quote.units==floori(float(300*int(row.growth_days))/70),"Actual visible farm quote unlocks proportional yield; no stock yet"):quit(1);return
	var panel:=CropPanel.new();root.add_child(panel)
	panel.bind(func():return s.farms.view(day,s.current_techs(),s.current_era()),func(cmd):return s.command(cmd,day));choose(panel,id)
	if not need(not panel.early_button.disabled and panel.early_button.text.contains("Young crop harvest"),"Actual farm UI exposes researched action"):quit(1);return
	var expected:int=quote.early_quote.units
	var stock_before:int=s.production.available("carrot")
	panel.early_button.pressed.emit()
	if not need(row.get("young_harvest")==true and row.get("early_harvest")==true and row.harvest_order_day==day and s.production.available("carrot")==stock_before,"UI command orders a real early cut, no premature stock"):quit(1);return
	panel.queue_free()
	var saved:=checkpoint()
	var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Actual whole-session new save schema validates mid-cut"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved and s.farms.snapshot().schema==Young.SCHEMA,"Exact roundtrip at mid-cut")
	var bad:=saved.duplicate(true);bad.research.purchased.erase(Young.GATE);bad.research.spent-=3
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Removing purchase cannot retain under-60% cut")
	bad=saved.duplicate(true);bad.farms=bad.farms.base
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Removing schema wrapper cannot bypass chronology")
	if not need(step_with_ecology(day+3) and s.farms.rows[ordered.id].harvest_day>=0 and s.production.audit().valid,"Actual later named work completes cut"):quit(1);return
	var receipt:String=s.farms._harvest_receipt(ordered.id)
	check(s.production.snapshot().external.get(receipt,{}).get("quantity")==expected and expected<180,"Exact earned proportional output, no free stock or ordinary 60% yield")
	var done:=checkpoint();restored=s.load_snapshot(done)
	if not need(not restored.is_empty(),"Actual completed save accepted"):quit(1);return
	e=restored.ecology
	check(checkpoint()==done,"Actual completed save roundtrip retains exact crop and research receipts")
	bad=done.duplicate(true);bad.research.purchased[Young.GATE]=day
	check(s.load_snapshot(bad).is_empty() and checkpoint()==done,"Later bought research cannot authorize historical 40–59% harvest")
	var legacy_world:=SeedWorld.new();var legacy_session:=FixtureSession.new()
	check(legacy_world.configure_virtual(20261231,1500000,0,9) and legacy_session.configure(legacy_world) and not legacy_session.research.nodes.has(Young.GATE),"Older world without edible crop family has no unavailable research offer")
	legacy_session.close_site_clearance()

	print("YOUNG_HARVEST_RESEARCH_QA checks=",checks," failures=",failures," yield=",expected," actual_family_count=",s.research.nodes.size())
	s.close_site_clearance();quit(1 if failures else 0)
