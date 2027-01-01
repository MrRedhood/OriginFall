extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Actual independent city and elapsed era milestones. Uses the existing
## explicit finite QA stock/terrain fixture and a migrated earned RP balance,
## never injected current research tokens or fabricated completed buildings.
const Policy=preload("res://game/scripts/city_construction_upgrades.gd")
const HOUSE:="BLD-000004"
const LADDER=["material_efficiency","material_efficiency_advanced","material_precision_prefab","material_modular_fabrication"]

# The inherited day-240 fixture takes one ledger step. Our day-380
# scenario needs two bounded calls; never fabricate a region day.
func checkpoint()->Dictionary:
	var data:Dictionary=super.checkpoint()
	var pt:Array=s.camp.point
	var meters:Array=w.global_meters(pt[0],pt[1])
	var region:=Coords.region(meters[0],meters[1])
	var ledger:=Regions.new();ledger.configure(w.world_seed)
	if not ledger.register_region(region,s.survival.living_count()) or not ledger.claim_active(region):return {}
	while ledger.day<day:
		if not ledger.advance_to(mini(day,ledger.day+Regions.MAX_DAYS_PER_CALL)):return {}
	data.view.virtual_region_state=ledger.snapshot()
	return normalized(data)

func buy_exact(id:String)->Dictionary:
	return s.command({"api":1,"action":"research_unlock","research_id":id},day)

func costs(percent:int)->Dictionary:
	var raw:Dictionary=s.construction.definition(HOUSE)
	var total:Dictionary={}
	for stage in raw.stages:
		for r in Policy.materials(stage.materials,percent):
			total[r]=int(total.get(r,0))+int(Policy.materials(stage.materials,percent)[r])
	return total

func paid_at(id:String,pct:int)->bool:
	var record:Dictionary=s.construction.get_instance(id)
	if record.is_empty() or record.definition_id!=HOUSE:return false
	var d:Dictionary=s.construction.definition(HOUSE)
	if pct>0 and int(record.get("construction_upgrade",{}).get("material_pct",-1))!=pct:return false
	if pct==0 and record.has("construction_upgrade"):return false
	for i in d.stages.size():
		var receipt:Dictionary=s.production.reservation("build:"+id+":stage:"+str(i))
		var expected:=Policy.materials(d.stages[i].materials,pct)
		if receipt.get("status")!="consumed" or receipt.requirements!=expected:return false
	return true

func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual virtual city authorities"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",30,"material-research-homes") and seed_bill(HOUSE,3,"material-research-dome") and s.production.credit_external("hazelnut",60000,"fixture:material-research:food") and s.production.credit_external("spring_water",60000,"fixture:material-research:water"),"Finite labelled QA rations, materials and original citizens"):quit(1);return
	var homes:Array=[]
	for i in 30:
		var id:=request("BLD-000001",750030+(i%10)*9,750030+floori(float(i)/10.)*9)
		if not need(not id.is_empty(),"Actual ordinary shelter "+str(i)):quit(1);return
		homes.append(id)
	if not need(step_with_ecology(30) and homes.all(func(id):return paid(id)) and s.construction.finished_structures()==30,"All thirty real paid starting structures for actual era milestones"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":30,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit migrated QA earned RP balance only"):quit(1);return
	var initial:=checkpoint()
	check(not buy_exact(LADDER[2]).ok and not buy_exact(LADDER[3]).ok and checkpoint()==initial,"Advanced methods cannot skip era or preceding family")
	if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0,"Actual elapsed 210-day Modern milestone"):quit(1);return
	var point:Array=w.from_global_meters(750145,750030)
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":HOUSE,"lat":point[0],"lon":point[1],"accept_conditional":true,"techs":[Policy.PRECISION_PREFAB,Policy.MODULAR_FABRICATION],"era":"Space Age"},day)
	if not need(placed.ok and not placed.instance.has("construction_upgrade") and Policy.PRECISION_PREFAB not in placed.instance.accepted_techs and Policy.MODULAR_FABRICATION not in placed.instance.accepted_techs,"Forged client tokens do not discount ordinary existing plan"):quit(1);return
	var baseline:String=str(placed.instance.id)
	if not need(s.command({"api":1,"action":"set_crew","instance_id":baseline,"workers":4},day).ok,"Real baseline named labor"):quit(1);return
	check(not buy_exact(LADDER[2]).ok and not buy_exact(LADDER[3]).ok,"Mature era cannot bypass ordered research")
	for i in 3:
		if not need(buy_exact(LADDER[i]).ok,"Actual paid ordered research "+LADDER[i]):quit(1);return
	check(s.research.spent==12 and s.research.points()==18 and not buy_exact(LADDER[2]).ok,"12 RP exact payment and no duplicate")
	check(not buy_exact(LADDER[3]).ok,"Space-only method still unavailable in Modern")
	var precise:String=request(HOUSE,750145,750060,4)
	if not need(not precise.is_empty() and int(s.construction.get_instance(precise).construction_upgrade.material_pct)==15,"Actual 15% discounted paid plan"):quit(1);return
	if not need(step_with_ecology(225) and paid_at(baseline,0) and paid_at(precise,15),"Both actual realized labor/material bills preserved at accepted rates"):quit(1);return
	var row:Dictionary=s.construction.get_instance(precise)
	var rect:Dictionary=row.tiles
	var a:Array=w.from_global_meters(float(rect.x)+.1,float(rect.z)+.1)
	var b:Array=w.from_global_meters(float(rect.x+rect.width)-.1,float(rect.z+rect.depth)-.1)
	var copied:Dictionary=s.blueprint_copy(a,b,day)
	if not need(copied.ok and copied.count==1,"Exact completed precinct copied as one construction blueprint"):quit(1);return
	if not need(step_with_ecology(365) and s.current_era()=="Space Age" and s.living_population()>0,"Actual elapsed Space milestone; no injected era"):quit(1);return
	var payload:Dictionary={"layout":copied.layout,"anchor":w.from_global_meters(750145,750090),"rotation":0}
	var stale:Dictionary=s.blueprint_quote(payload,day)
	if not need(stale.ok and stale.materials==costs(15),"Actual pre-research district cost uses accepted current 15% method"):quit(1);return
	if not need(buy_exact(LADDER[3]).ok and s.research.spent==17 and s.research.points()==13,"Actual fourth ordered purchase costs five RP"):quit(1);return
	var fresh:Dictionary=s.blueprint_quote(payload,day)
	check(fresh.ok and fresh.materials==costs(20) and fresh.materials.willow_branch==21 and stale.materials.willow_branch==23 and fresh.token!=stale.token,"New live blueprint cost uses 20% with exact integer rounding")
	var count:int=s.construction.instance_count()
	check(not paste(s,payload,stale).ok and s.construction.instance_count()==count,"Held pre-research blueprint quote invalidated, no site created")
	var pasted:=paste(s,payload,fresh)
	if not need(pasted.ok and pasted.planned_ids.size()==1 and pasted.origincoin_paid==0,"Actual updated blueprint placement requires no coin"):quit(1);return
	var modular:String=str(pasted.planned_ids[0])
	if not need(s.command({"api":1,"action":"set_crew","instance_id":modular,"workers":4},day).ok and step_with_ecology(380) and paid_at(modular,20),"Named labor completes the 20% plan with exact staged material debits"):quit(1);return
	check(paid_at(baseline,0) and paid_at(precise,15) and s.production.audit().valid,"Later knowledge never rewrites older receipts")
	var saved:=checkpoint()
	var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Full cross-owner save/reload with exact real research and construction costs"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved and paid_at(baseline,0) and paid_at(precise,15) and paid_at(modular,20),"Normalized exact saved history and all three construction rates")
	var invalid:=saved.duplicate(true)
	invalid.research.purchased.erase(LADDER[3]);invalid.research.spent-=5
	check(s.load_snapshot(invalid).is_empty() and checkpoint()==saved,"Removing actual purchased method from same save rejects paid plan atomically")
	invalid=saved.duplicate(true);invalid.research.purchased[LADDER[3]]=366
	check(s.load_snapshot(invalid).is_empty() and checkpoint()==saved,"Postdated technology relative to placement rejected")
	print("MATERIAL_RESEARCH_LIVE_QA checks=",checks," failures=",failures," day=",day," residents=",s.living_population()," research_families=",s.research.nodes.size()," rates=0/15/20 actual_stage_receipts=12")
	s.close_site_clearance();await process_frame;quit(int(failures>0))
