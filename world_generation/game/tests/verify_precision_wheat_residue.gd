extends "res://game/tests/verify_precision_seed_research_session.gd"
## Specific regression: reduced propagation units must not shrink true field
## area in the atomic wheat + straw production transaction.
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,11),"Current independent V2 wheat world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Real city, field and ecological owners with explicit weather fixture"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"precision-wheat-housing") and s.production.credit_external("hazelnut",60000,"fixture:precision-wheat:food") and s.production.credit_external("spring_water",60000,"fixture:precision-wheat:water"),"Thirty original citizens and finite QA materials/rations"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual completed-age milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_gate(SeedPolicy.BASIC),"Explicit previously earned QA balance and ordered real agriculture research"):quit(1);return
	var fields:Array=[field(750130,750125,10),field(750160,750125,10)]
	if not need(not fields.has("") and step_with_ecology(60) and s.current_era()=="Classical" and fields.all(func(id):return s.construction.is_operational(id)) and buy(SeedPolicy.SELECTION),"Actual named construction, elapsed age and paid 10% seed research"):quit(1);return
	if not need(step_with_ecology(240) and CAL.season_slot(day) in CropOwner.CROPS.bread_wheat.sow and s.catalog.era_allows(s.current_era(),"Industrial"),"Actual legal spring sowing day after Industrial milestone"):quit(1);return
	if not need(s.production.credit_external("bread_wheat",170,"fixture:precision-wheat:propagation"),"Exact 170 finite propagation units for two real 100-tile fields"):quit(1);return
	var a:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":fields[0],"crop_id":"bread_wheat"},day)
	if not need(a.ok and a.seed_units==90 and s.production.reservation(s.farms._seed_receipt(a.id)).get("requirements")=={"bread_wheat":90},"Actual 100-tile wheat commits exactly 90 units under 10% research"):quit(1);return
	if not need(buy(SeedPolicy.PRECISION),"Actual sequential paid advanced 20% research"):quit(1);return
	var b:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":fields[1],"crop_id":"bread_wheat"},day)
	if not need(b.ok and b.seed_units==80 and s.production.available("bread_wheat")==0 and s.production.reservation(s.farms._seed_receipt(b.id)).get("requirements")=={"bread_wheat":80},"Actual second 100-tile field pays 80 units with 20% research"):quit(1);return
	var planting:=checkpoint()
	var reloaded:Dictionary=s.load_snapshot(planting)
	if not need(not reloaded.is_empty(),"Actual prior-verified seed chronology and active wheat save"):quit(1);return
	e=reloaded.ecology
	if not need(step_with_ecology(day+1),"Actual later planting day, not instant yield"):quit(1);return
	var before:Dictionary=s.production.snapshot()
	# Negative lower-owner inputs never credit either stock. This fixture
	# calls the private transfer directly only to prove rejected claims.
	check(not s.production.commit_wheat_harvest(s.farms._harvest_receipt(b.id),300,100,0,0,-1,100,20) and s.production.snapshot()==before,"Correct seed proof alone cannot accelerate actual growth")
	check(not s.production.commit_wheat_harvest(s.farms._harvest_receipt(b.id),300,100,0,0,-1,100,10) and s.production.snapshot()==before,"Wrong paid seed percentage cannot authorize paired credit")
	check(not s.production.commit_wheat_harvest(s.farms._harvest_receipt(b.id),300,100,0,0,-1,200,20) and s.production.snapshot()==before,"Forged planted area does not authorize inflated output")
	for i in 140:
		if not step_with_ecology(day+1):quit(1);return
		for id in [a.id,b.id]:
			var row:Dictionary=s.farms.rows[id]
			if row.mature_day>=0 and row.harvest_order_day<0 and CAL.season_slot(day) in CropOwner.CROPS.bread_wheat.harvest:check(s.command({"api":1,"action":"farm_harvest","instance_id":row.field},day).ok,"Actual mature wheat harvest ordered")
		if s.farms.rows[a.id].harvest_day>=0 and s.farms.rows[b.id].harvest_day>=0:break
	for id in [a.id,b.id]:
		var external:Dictionary=s.production.snapshot().external
		check(s.farms.rows[id].harvest_day>=0 and int(external.get(s.farms._harvest_receipt(id),{}).get("quantity",0))==300 and int(external.get(s.farms._straw_receipt(id),{}).get("quantity",0))==100,"Actual full field grain and straw retain 300+100 independent of discounted seed")
		check(not s.production.commit_wheat_harvest(s.farms._harvest_receipt(id),300,100,0,0,-1,100,int(s.farms.rows[id].seed_efficiency_pct)),"Duplicate harvest cannot credit stock")
	check(s.production.available("bread_wheat")==600 and s.production.available("bread_wheat_straw")==200 and s.production.audit().valid,"Exact combined paired stock; two fields spent170 units and yielded600 grain+200 straw")
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	check(not restored.is_empty() and checkpoint()==saved,"Actual complete cross-owner discounted wheat save/load")
	var forged:=saved.duplicate(true);forged.production.external[s.farms._straw_receipt(b.id)].quantity+=1
	check(s.load_snapshot(forged).is_empty() and checkpoint()==saved,"Forged paired yield rejected without mutating live stock")
	s.close_site_clearance()
	print("PRECISION_WHEAT_QA checks=%d failures=%d grain=%d straw=%d seed_spent=170 tier=%s"%[checks,failures,s.production.available("bread_wheat"),s.production.available("bread_wheat_straw"),str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))])
	quit(1 if failures else 0)
