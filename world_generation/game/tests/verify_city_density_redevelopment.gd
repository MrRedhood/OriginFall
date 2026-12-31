extends "res://game/tests/verify_city_blueprint_planning.gd"
## A declared flat terrain/finite stock QA scenario. All construction stages,
## named work, research purchases and salvage are handled by
## ordinary live owners. No injected completed building or OriginCoin balance.
## Construction never charges currency; one pair runs without researching it,
## remaining pairs with researched OriginCoin and no sales or public funds.
const DensityPanel=preload("res://game/scripts/construction_panel.gd")
const Money=preload("res://game/scripts/city_citizen_money.gd")
const Upgrades=preload("res://game/scripts/city_construction_upgrades.gd")
var OLD:="BLD-000952"
var NEW:="BLD-000015"
var expected_capacity:=Vector2i(4,8)
var expected_tiles:=Vector2i(12,10)
const PAID_PAIRS:=[
	["BLD-000952","BLD-000015",Vector2i(4,8),Vector2i(12,10)],
	["BLD-000957","BLD-001307",Vector2i(4,8),Vector2i(12,10)],
	["BLD-000951","BLD-000015",Vector2i(4,8),Vector2i(12,10)],
	["BLD-001563","BLD-001357",Vector2i(4,5),Vector2i(7,9)],
	["BLD-001568","BLD-001371",Vector2i(4,5),Vector2i(7,9)],
	["BLD-001562","BLD-001379",Vector2i(4,5),Vector2i(7,9)]
]
# Real procedural terrain witnesses (terrain-only survey, not vegetation
# clearance or a climatic protection promise). Full paid tests separately
# exercise the actual construction owner and live site-clearance contract.
const TERRAIN_WITNESSES:={
	"BLD-000951":[895751,1110293,2], # dry Temperate Woodland, seed below
	"BLD-001563":[162648,197752,9], # Alpine Ridges
	"BLD-001568":[581564,719204,3], # Boreal Taiga
	"BLD-001562":[57919,67389,7], # Patterned Tundra
}
class DensityWorld extends FlatWorld:
	var soil_moisture_override:=.4
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,day)
		row.soil_moisture=soil_moisture_override
		return row
var s
var w
var day:=0
var old_id:=""
var extra_id:=""
var new_id:=""
func _need(ok:bool,label:String)->bool:
	check(ok,label)
	if not ok:printerr("BLOCKER: "+label)
	return ok
func _one_day()->bool:
	day+=1
	return _advance(s,day)
func _to_day(target:int)->bool:
	while day<target:
		if not _one_day():return false
	return true
func _buy(id:String)->bool:
	if id.is_empty() or s.research.purchased.has(id):return true
	if not s.research.nodes.has(id):return false
	if not _buy(str(s.research.nodes[id].prior)):return false
	var result:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":id},day)
	if not result.ok:printerr("RESEARCH FAILED ",id," ",result)
	return bool(result.ok)
func _supply(definition:Dictionary,count:int,label:String)->bool:
	var bill:Dictionary={}
	for stage in definition.stages:
		for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])*count
	for res in bill:
		if not s.production.credit_external(res,int(bill[res]),"fixture:density:"+label+":"+str(res)):return false
	return true
func _full_state()->String:
	return JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.money.snapshot()],"",true,true).sha256_text()
func _submit(q:Dictionary)->Dictionary:
	return s.command({"api":1,"action":"redevelop_housing_density","instance_id":old_id,"token":q.get("token","0".repeat(64))},day)
func _wait_complete(id:String,days:int=30)->bool:
	for i in days:
		if s.construction.is_operational(id):return true
		if not _one_day():return false
	return s.construction.is_operational(id)
func _housing()->int:
	return s.construction.housing_capacity_in_radius(s.camp.point[0],s.camp.point[1],2000.,1024)
func _assign_available(id:String,maximum:int)->bool:
	var row:Dictionary=s.construction.get_instance(id);var work:Dictionary=s.construction.workforce_snapshot()
	var requested:=mini(maximum,int(row.crew)+int(work.available))
	if requested<1:printerr("NO REQUESTED SLOT ",id," ",work);return false
	var result:Dictionary=s.command({"api":1,"action":"set_crew","instance_id":id,"workers":requested},day)
	if not result.ok:printerr("CREW ",id," ",result," ",work)
	return bool(result.ok)

func _terrain_witness()->bool:
	if not TERRAIN_WITNESSES.has(OLD):return true
	var witness:Array=TERRAIN_WITNESSES[OLD]
	var real:=World.new()
	if not real.configure_virtual(20261231):return false
	var stock:=Stock.new(s.catalog);var owner:=Owner.new()
	if not owner.configure(real,stock,s.definitions):return false
	var point:Array=real.from_global_meters(witness[0],witness[1])
	# Actual unlocked technologies from the paid scenario, exact owner
	# terrain checks; do not assert vegetation clearance on this witness.
	var source:Dictionary=owner.assess(OLD,point[0],point[1],20,s.current_techs(),s.current_era(),90)
	var target:Dictionary=owner.assess(NEW,point[0],point[1],20,s.current_techs(),s.current_era(),90)
	if not source.get("ok",false) or not target.get("ok",false) or source.get("result")!="suitable" or target.get("result")!="suitable" or source.get("tiles",{})!=target.get("tiles",{}):
		printerr("TERRAIN WITNESS BAD ",source," ",target);return false
	var actual:Dictionary=real.sample(source.lat,source.lon,20)
	var appropriate:bool=int(actual.biome)==int(witness[2]) and str(actual.water)=="none" and ((float(actual.temp)>5.0 and float(actual.soil_moisture)<=.5) if OLD=="BLD-000951" else float(actual.temp)<0.0)
	if appropriate:print("CITY_DENSITY_TERRAIN_WITNESS ",JSON.stringify({"seed":20261231,"terrain_day":20,"source":OLD,"target":NEW,"x":witness[0],"z":witness[1],"biome":actual.biome,"landform":actual.landform,"temperature_c":actual.temp,"height_m":actual.height,"moisture":actual.soil_moisture,"slope_deg":source.slope_degrees,"tiles":source.tiles,"scope":"actual terrain only; no vegetation or weather immunity claim"}))
	return appropriate

func _repair()->bool:
	if int(s.construction.get_instance(old_id).condition)==Owner.MAX_CONDITION:return true
	var result:Dictionary=s.command({"api":1,"action":"repair","instance_id":old_id},day)
	if not result.ok:printerr("REPAIR ",result);return false
	if not _assign_available(old_id,16):return false
	var done:=_wait_complete(old_id,30) and int(s.construction.get_instance(old_id).condition)==Owner.MAX_CONDITION
	if not done:printerr("REPAIR INCOMPLETE day=",day," instance=",s.construction.get_instance(old_id)," progress=",s.construction.progress(old_id)," workforce=",s.construction.workforce_snapshot()," stock_audit=",s.production.audit())
	return done
func _recover_owners()->bool:
	var p=Stock.new(s.catalog);var c=Owner.new();var m:Dictionary=JSON.parse_string(JSON.stringify(s.money.snapshot()))
	var ps:Dictionary=JSON.parse_string(JSON.stringify(s.production.snapshot()));var cs:Dictionary=JSON.parse_string(JSON.stringify(s.construction.snapshot()))
	if not p.restore(ps) or not c.configure(w,p,s.definitions):return false
	c.assign_camp(s.camp.point)
	if not c.restore(cs):printerr("CONSTRUCTION ROUNDTRIP FAILED");return false
	var coins=Money.new(w,c)
	if not coins.restore(m,day,s.survival,s.careers,s.safety,s.snack_market,s.haul):printerr("MONEY ROUNDTRIP FAILED");return false
	return p.audit().valid and coins.audit().valid and c.get_instance(old_id).status=="cancelled" and c.get_instance(old_id).has("demolition") and c.get_instance(new_id).status==s.construction.get_instance(new_id).status and c.get_instance(new_id).tiles==s.construction.get_instance(new_id).tiles and JSON.stringify(c.snapshot(),"",true,true)==JSON.stringify(s.construction.snapshot(),"",true,true) and JSON.stringify(p.snapshot(),"",true,true)==JSON.stringify(s.production.snapshot(),"",true,true) and JSON.stringify(coins.snapshot(),"",true,true)==JSON.stringify(s.money.snapshot(),"",true,true)

func _capacity_oracle()->void:
	# Actual production ledger with legitimate bounded stock receipt identities;
	# not a claim that this is a normal long-duration whole-city workload.
	var p=Stock.new(s.catalog)
	for i in range(p.MAX_RECEIPTS-3):
		if not p.credit_external("river_pebble",1,"fixture:density-cap:%d"%i):
			check(false,"Create bounded actual production capacity fixture");return
	var before:int=p.available("river_pebble")
	check(p.receipt_capacity_remaining()==3 and not p.can_redevelopment_salvage("BUILD-00000001",{"river_pebble":1},"BUILD-00000002",4),"Aggregate cap accounts for all replacement stages and refund")
	check(not p.commit_redevelopment_salvage("BUILD-00000001",{"river_pebble":1},"BUILD-00000002",4) and p.available("river_pebble")==before and p.receipt_capacity_remaining()==3,"Cap rejection never partially credits salvage")
	check(p.can_redevelopment_salvage("BUILD-00000001",{},"BUILD-00000002",3) and p.commit_redevelopment_salvage("BUILD-00000001",{},"BUILD-00000002",3),"Exact empty zero-percent salvage at cap boundary")

func run()->void:
	for pair in PAID_PAIRS:
		OLD=str(pair[0]);NEW=str(pair[1]);expected_capacity=pair[2];expected_tiles=pair[3]
		day=0;old_id="";extra_id="";new_id=""
		await _exercise()
		if failures:quit(1);return
	print("CITY_DENSITY_REDEVELOPMENT_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func _exercise()->void:
	var starting_checks:=checks
	root.size=Vector2i(960,600)
	w=DensityWorld.new();s=Session.new()
	if not _need(w.configure_virtual(20261231) and s.configure(w),"Actual independent V2 city owner"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var center:Array=w.from_global_meters(750000,750000)
	if not _need(s.found_camp(center[0],center[1]),"Actual 30 original citizens"):quit(1);return
	var source:Dictionary=s.construction.definition(OLD);var target:Dictionary=s.construction.definition(NEW)
	check(int(source.capacity)==expected_capacity.x and int(target.capacity)==expected_capacity.y and Owner.ERA_ORDER.find(target.era)>Owner.ERA_ORDER.find(source.era) and s.construction.tile_footprint(OLD,0)==expected_tiles and s.construction.tile_footprint(NEW,0)==expected_tiles,"Exact authored capacities, later era, same reserved tile envelope")
	check(s.construction.density_redevelopment_target(OLD)==NEW and s.construction.density_redevelopment_target("BLD-001302").is_empty() and s.construction.density_redevelopment_target(NEW).is_empty(),"Only explicit authored source allowlist; no arbitrary equal-footprint house or reverse upgrade")
	for orientation in [0,90,180,270]:
		var dims:=Vector2i(expected_tiles.y,expected_tiles.x) if orientation in [90,270] else expected_tiles
		check(s.construction.tile_footprint(OLD,orientation)==dims and s.construction.tile_footprint(NEW,orientation)==dims,"Real identical reserved 1m tile footprint at cardinal rotation "+str(orientation))
	if not _need(_supply(s.construction.definition("BLD-000003"),8,"early-homes") and _supply(source,1,"old-home") and s.production.credit_external("hazelnut",12000,"fixture:density:food") and s.production.credit_external("rainwater",12000,"fixture:density:drink"),"Explicit finite QA materials/rations; no production authority bypass for construction"):quit(1);return
	var tents:Array=[]
	var pre_currency:Dictionary=s.money.snapshot()
	for i in 7:
		var plan:=place(s,"BLD-000003",750030+i*12,750030)
		if not _need(plan.ok,"Actual pre-currency shelter plan "+str(i)):quit(1);return
		check(plan.origincoin_paid==0 and s.money.snapshot()==pre_currency,"Pre-currency shelter placement leaves all money accounts and receipts unchanged")
		tents.append(str(plan.instance.id))
		check(s.command({"api":1,"action":"set_crew","instance_id":plan.instance.id,"workers":4},day).ok,"Request real willing crew")
	s.research.earned=100 # declared accelerated QA points only; all purchases ordered
	var currency_expected:bool=OLD!="BLD-000952"
	if currency_expected and not _need(_buy("currency_cloth"),"Real ordered currency research, without trade or public income"):quit(1);return
	check(s.money.active()==currency_expected and s.money.public_balance==0 and s.money.audit().valid,"Natural zero public funds before or after currency research")
	var tax_before:Dictionary=s.money.snapshot()
	check(not s.command({"api":1,"action":"set_origincoin_tax","percent":50},day).ok and s.money.snapshot()==tax_before,"Retired taxation cannot create public money")
	if not _need(_to_day(20),"Actual completed daily simulation to Bronze milestone"):quit(1);return
	print("DENSITY PREP day=",day," era=",s.current_era()," beds=",_housing()," living=",s.living_population()," funds=",s.money.public_balance," source_gate=",s.research.gates.get(OLD)," target_gate=",s.research.gates.get(NEW))
	if not _need(s.current_era()=="Bronze Age" and _housing()==28 and s.living_population()==30 and _buy(str(s.research.gates.get(OLD,""))),"Actual other-housing completion, bronze rank, ordered source entitlement"):quit(1);return
	if not _need(s.money.active()==currency_expected and s.money.public_balance==0 and s.money.snapshot().currency.purchases.is_empty() and s.money.trade_receipts().is_empty(),"Ordinary construction requires no trade or public money"):quit(1);return
	var source_money:Dictionary=s.money.snapshot()
	var placed:=place(s,OLD,750045,750080,90)
	if not _need(placed.ok,"Ordinary material-paid original shelter plan: "+str(placed.get("reason",""))):quit(1);return
	old_id=str(placed.instance.id)
	check(placed.origincoin_paid==0 and s.money.snapshot()==source_money and s.money.audit().valid,"Actual source placement charges no money before or after currency research")
	if not _need(_assign_available(old_id,16) and _wait_complete(old_id,90),"Actual paid old-building stages completed"):quit(1);return
	var before:=_full_state()
	var locked:Dictionary=s.density_redevelopment_quote(old_id,day)
	check(not locked.ok and _full_state()==before,"Unresearched later-era target refuses before changing source or money")
	if not _need(_buy(str(s.research.gates.get(NEW,""))) and _buy("demolition_salvage"),"Actual target and 20% salvage research purchases"):quit(1);return
	if TERRAIN_WITNESSES.has(OLD) and not _need(_terrain_witness(),"Real seed-identified biome terrain remains suitable for both authored reservations; no vegetation or immunity inference"):quit(1);return
	before=_full_state()
	var inadequate:Dictionary=s.density_redevelopment_quote(old_id,day)
	check(not inadequate.ok and str(inadequate.reason).contains("28 of 30") and _full_state()==before,"Insufficient other shelter rejects despite occupied source")
	print("DENSITY OLD COMPLETE day=",day," condition=",s.construction.get_instance(old_id).condition," funds=",s.money.public_balance," beds=",_housing()," missing=",inadequate)
	var spare_money:Dictionary=s.money.snapshot()
	var spare:=place(s,"BLD-000003",750130,750100)
	if not _need(spare.ok,"Ordinary paid spare home plan"):quit(1);return
	check(spare.origincoin_paid==0 and s.money.snapshot()==spare_money,"Spare housing placement never creates a money purchase receipt")
	extra_id=str(spare.instance.id)
	if not _need(_assign_available(extra_id,8) and _wait_complete(extra_id,15),"Complete spare home with actual labor"):quit(1);return
	check(_housing()==32+expected_capacity.x and s.living_population()==30,"Enough other operational beds before work")
	if not _need(s.money.active()==currency_expected and s.money.public_balance==0 and s.money.audit().valid,"Replacement can proceed with actual zero public OriginCoin"):quit(1);return
	before=_full_state();check(not s.density_redevelopment_quote(old_id,day).ok and _full_state()==before,"Worn original cannot be removed; full repair required")
	for res in source.maintenance:
		check(s.production.credit_external(res,source.maintenance[res],"fixture:density:repair:"+str(res)),"Explicit existing repair material supply")
	if not _need(_repair(),"Complete real paid maintenance on old housing"):quit(1);return
	before=_full_state()
	var missing:Dictionary=s.density_redevelopment_quote(old_id,day)
	check(not missing.ok and missing.has("missing") and _full_state()==before,"Missing complete target bill blocks without loss")
	if not _need(_supply(target,1,"new-home"),"Supply full explicit replacement bill"):quit(1);return
	# Zero/20/35/50% owner-only quote checks use actual consumed old stage receipts,
	# while the session itself only accepts its genuinely purchased 20% unlock.
	for pct in [0,20,35,50]:
		var techs:Array=s.current_techs().filter(func(t):return t not in [Upgrades.SALVAGE,Upgrades.RECOVERY,Upgrades.RECYCLING])
		if pct>0:techs.append(Upgrades.SALVAGE)
		if pct>=35:techs.append(Upgrades.RECOVERY)
		if pct>=50:techs.append(Upgrades.RECYCLING)
		var q:Dictionary=s.construction.density_redevelopment_quote(old_id,day,techs,s.current_era(),30)
		check(q.ok and int(q.demolition_quote.refund_pct)==pct,"Exact ordinary salvage percentage "+str(pct))
		if q.ok:
			var original:Dictionary={}
			for i in source.stages.size():
				var paid:Dictionary=s.production.reservation("build:"+old_id+":stage:"+str(i))
				for res in paid.requirements:original[res]=int(original.get(res,0))+int(paid.requirements[res])
			for res in original:
				check(int(q.demolition_quote.resources.get(res,0))==int(int(original[res])*pct/100),"Rounded original consumed material only "+str(res)+" rate "+str(pct))
	var q:Dictionary=s.density_redevelopment_quote(old_id,day)
	if not _need(q.ok,"Fully eligible same-site quote: "+str(q.get("reason",""))):quit(1);return
	check(q.candidate.tiles==s.construction.get_instance(old_id).tiles and q.candidate.orientation_deg==90 and q.candidate.status=="planned" and q.candidate.stage_index==0 and q.origincoin_price==0 and q.origincoin_available==0,"Exact same oriented footprint and real material/labor bill, no construction fee")
	before=_full_state()
	var malicious:Dictionary=q.duplicate(true)
	malicious.candidate.definition_id="BLD-000951"
	check(not s.construction._commit_density_redevelopment(malicious,s.money,int(q.origincoin_price),s.current_techs()).ok and _full_state()==before,"Owner commit independently rejects altered target ID")
	check(not s.construction._commit_density_redevelopment(q,s.money,1,s.current_techs()).ok and _full_state()==before,"Owner rejects forged nonzero construction fee without changing any owner")
	check(not s.command({"api":1,"action":"redevelop_housing_density","instance_id":old_id,"token":q.token,"target_definition_id":"BLD-000951"},day).ok and _full_state()==before,"Public request cannot substitute a different target")
	w.conditional=true
	check(not _submit(q).ok and _full_state()==before,"Changed hazardous soil rejects stale confirmed token without demolition")
	w.conditional=false
	w.soil_moisture_override=.95
	check(not s.density_redevelopment_quote(old_id,day).ok and not _submit(q).ok and _full_state()==before,"Saturated unsuitable ground never bypasses actual drained/dry target rule")
	w.soil_moisture_override=.4
	check(not place(s,NEW,750045,750080,90).ok and _full_state()==before,"Ordinary placement cannot overlap source; no payment")
	# Defensive corruption fixture: an impossible overlapping neighbor is
	# injected only into the local owner index, never a player-valid record.
	# The validator must skip only the exact source, not any other occupant.
	var source_row:Dictionary=s.construction.get_instance(old_id)
	var neighbor:Dictionary=source_row.duplicate(true);neighbor.id="BUILD-00001023"
	var occupied_before:Dictionary=s.construction._occupied_cells.duplicate(true)
	var rank_before:int=s.construction._occupation_rank
	s.construction._records[neighbor.id]=neighbor;s.construction._index_occupation(neighbor.id)
	var blocked_before:=_full_state()
	var blocked:Dictionary=s.density_redevelopment_quote(old_id,day)
	check(not blocked.ok and blocked.get("assessment",{}).get("blockers",[]).any(func(x):return str(x).contains(neighbor.id)) and _full_state()==blocked_before,"Unexpected other overlapping occupant is not excluded")
	s.construction._records.erase(neighbor.id);s.construction._occupied_cells=occupied_before;s.construction._occupation_rank=rank_before;s.construction._clear_nearest_cache()
	check(_full_state()==before,"Restored exact player-valid state after isolated overlap rejection fixture")
	# A balanced production ledger with a reserved future stage identity
	# must not pass; no paid stage/refund can be shadowed by a duplicate ID.
	var ledger:Dictionary=s.production.snapshot()
	var prospective:String=str(q.candidate.id)
	var duplicate:="build:"+prospective+":stage:0"
	check(s.production.reserve_inputs({"river_gravel":1},duplicate),"Adversarial isolated duplicate next-stage receipt fixture")
	var dup_before:=_full_state()
	check(not s.density_redevelopment_quote(old_id,day).ok and not _submit(q).ok and _full_state()==dup_before,"Existing future-stage receipt ID fails before fee or old-home mutation")
	check(s.production.restore(ledger) and _full_state()==before,"Exact production fixture restored after rejected duplicate")
	# Real zero-public-budget quote succeeds; no private test balance mutation.
	var poor_before:=_full_state()
	check(s.money.public_balance==0 and s.money.active()==currency_expected and s.density_redevelopment_quote(old_id,day)==q and _full_state()==poor_before,"Zero public funds never block an otherwise valid material-only replacement")
	# Inspect actual Projects UI two-step behavior and token invalidation.
	var panel=DensityPanel.new();root.add_child(panel)
	check(panel.bind(s.construction,s.production,func():return s.context(center[0],center[1]),func(raw):return s.command(raw,day)),"Actual Projects panel binds current owner")
	panel.bind_density_redevelopment(func(id):return s.density_redevelopment_quote(id,day))
	check(panel.select_building_instance(old_id),"Select actual old shelter")
	panel._switch_tab(1);panel.show();await process_frame
	panel.refresh()
	check(panel._density_box.visible and not panel._density_review.disabled,"Real selected shelter exposes explicit density review")
	before=_full_state()
	panel._density_review.pressed.emit();await process_frame
	check(not panel._density_ticket.is_empty() and panel._density_info.text.contains("Permanent removal") and panel._density_info.text.contains(source.name) and panel._density_info.text.contains(target.name) and panel._density_info.text.contains("crew-hours") and not panel._density_info.text.contains("OriginCoin") and panel._density_info.text.contains("No new beds") and _full_state()==before,"Review displays exact material bill and labor, no currency charge or state mutation")
	# Legitimate fixture stock acquisition changes the quoted bill availability.
	check(s.production.credit_external("river_gravel",1,"fixture:density:stale"),"Explicit finite resource acquisition changes relevant stock")
	before=_full_state()
	panel._density_review.pressed.emit();await process_frame
	check(not panel.shown_state().ok and _full_state()==before and s.construction.is_operational(old_id),"Stale review rejects; original and balances retained")
	panel._density_review.pressed.emit(); await process_frame
	q=panel._density_ticket.duplicate(true)
	if not _need(not q.is_empty() and q.ok,"Fresh explicit review after stock change"):quit(1);return
	var old:Dictionary=s.construction.get_instance(old_id)
	var old_paid:Dictionary={}
	for i in source.stages.size():old_paid["build:"+old_id+":stage:"+str(i)]=s.production.reservation("build:"+old_id+":stage:"+str(i))
	var old_stock:Dictionary=s.production.inventory_snapshot()
	var old_currency:Dictionary=s.money.snapshot()
	var old_count:int=s.construction.instance_count(true);var old_housing:=_housing()
	panel._density_review.pressed.emit();await process_frame
	new_id=str(q.candidate.id)
	if not _need(panel.shown_state().ok and s.construction.get_instance(new_id).status=="planned","Actual UI confirms one ordinary paid new plan"):print("STATE ",panel.shown_state());quit(1);return
	var gone:Dictionary=s.construction.get_instance(old_id);var next:Dictionary=s.construction.get_instance(new_id)
	check(gone.status=="cancelled" and gone.has("demolition") and gone.demolition.resources==q.demolition_quote.resources and gone.definition_id==OLD and gone.stage_index==old.stage_index and gone.tiles==old.tiles and gone.repair_log==old.repair_log,"Preserved original completed historic identity/stages/repair ledger")
	check(next.definition_id==NEW and next.tiles==old.tiles and next.orientation_deg==old.orientation_deg and next.status=="planned" and next.stage_index==0 and next.stage_labor==0,"New ordinary zero-progress identity on exact site")
	check(s.construction.instance_count(true)==old_count+1 and _housing()==old_housing-expected_capacity.x and not s.construction.is_operational(new_id),"No instant beds or duplicate physical buildings")
	for rid in old_paid:check(s.production.reservation(rid)==old_paid[rid],"Exact historical paid receipt unchanged "+rid)
	var expected:=old_stock.duplicate(true)
	for res in q.demolition_quote.resources:expected[res]=int(expected.get(res,0))+int(q.demolition_quote.resources[res])
	check(s.production.inventory_snapshot()==expected and s.production.audit().valid,"Only exact actual eligible salvage credited; new materials not consumed before labor")
	check(s.money.snapshot()==old_currency and s.money.public_balance==0 and s.money.snapshot().currency.purchases.is_empty() and s.money.trade_receipts().is_empty() and s.money.audit().valid,"Replacement leaves public, treasury, private accounts and all purchase/trade receipts unchanged")
	before=_full_state();check(not _submit(q).ok and _full_state()==before,"Old quote cannot replay or duplicate salvage")
	panel.hide();panel.queue_free();await process_frame
	check(_recover_owners(),"Exact JSON production + construction + money owner roundtrip after accepted paid redevelopment")
	var damaged_data:Dictionary=s.construction.snapshot()
	for row in damaged_data.buildings:
		if row.id==old_id:
			var res:String=row.demolition.resources.keys()[0]
			row.demolition.resources[res]+=1
	var corrupt_stock=Stock.new(s.catalog);var corrupt_owner=Owner.new()
	check(corrupt_stock.restore(s.production.snapshot()) and corrupt_owner.configure(w,corrupt_stock,s.definitions),"Isolated corrupt save owner fixture")
	corrupt_owner.assign_camp(s.camp.point)
	check(not corrupt_owner.restore(damaged_data),"Corrupted original paid-stage salvage receipt rejected")
	var wrong_money:Dictionary=s.money.snapshot();wrong_money.currency.purchases[new_id]={"day":day,"amount":1,"voided":false}
	var reject_money=Money.new(w,s.construction)
	check(not reject_money.restore(wrong_money,day,s.survival,s.careers,s.safety,s.snack_market,s.haul),"Forged post-policy construction-fee receipt rejected")
	# Standard construction still needs actual willing workers and elapsed days.
	check(_assign_available(new_id,16),"Actual ordinary construction crew for replacement, respecting available requested positions")
	if not _need(_wait_complete(new_id,90),"Actual multi-stage construction completes new residence"):print(s.construction.get_instance(new_id));quit(1);return
	check(_housing()==old_housing+expected_capacity.y-expected_capacity.x and s.living_population()==30 and s.production.audit().valid and s.money.audit().valid,"Only elapsed complete construction raises capacity by exact authored difference and conserves all owners")
	check(_recover_owners(),"Exact JSON owner restoration after actual new-house completion")
	if OLD=="BLD-000952":_capacity_oracle()
	print("CITY_DENSITY_PAIR_RESULT pair_checks=",checks-starting_checks," failures=",failures," pair=",OLD,"->",NEW," day=",day," beds_before=",old_housing," beds_after=",_housing()," currency_active=",currency_expected," public_balance=",s.money.public_balance," construction_fee=",q.origincoin_price," refund=",JSON.stringify(q.demolition_quote.resources)," hash=",_full_state())
