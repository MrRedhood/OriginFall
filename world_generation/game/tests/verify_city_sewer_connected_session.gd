extends "res://game/tests/verify_finite_metal_import_modern.gd"
## Controlled non-import stock and flat terrain; real normal research, daily
## session dispatch, receipt and save authority. Only the existing developer
## fixture credit exception is enabled during cross-owner validation, never
## in shipped gameplay. No bypass for research, construction, sewer, or
## history. A separate unconnected test covers ordinary old-save migration.
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Network=preload("res://game/scripts/city_sewer_network.gd")
const SewerBuildPanel=preload("res://game/scripts/construction_panel.gd")
const Salvage=preload("res://game/scripts/city_construction_upgrades.gd")
const HygieneOwner=preload("res://game/scripts/city_hygiene_care.gd")
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
class FixtureSession extends Session:
	func _cross_owner_valid(data:Dictionary,water:Dictionary,cultivated,farmed=null,survived=null,secured=null,demolition_ids:Array=[],care=null,hauling=null,tanks=null,lights=null,comfort=null,market=null,husbandry=null,market_distribution_ids:Array=[],trading=null,sewage=null,power=null)->bool:
		# Only the existing narrowly scoped fixture: external stock exception.
		var prior:=_development_fixture;_development_fixture=true
		var ok:=super._cross_owner_valid(data,water,cultivated,farmed,survived,secured,demolition_ids,care,hauling,tanks,lights,comfort,market,husbandry,market_distribution_ids,trading,sewage,power)
		_development_fixture=prior;return ok
var e
func checkpoint()->Dictionary:
	var data:Dictionary=s.snapshot(e);var pt:Array=s.camp.point;var meters:Array=w.global_meters(pt[0],pt[1]);var region:=Coords.region(meters[0],meters[1]);var ledger:=Regions.new();ledger.configure(w.world_seed);ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(day)
	data.view={"lat":pt[0],"lon":pt[1],"zoom":100,"render_window_km":12,"virtual_position":Coords.from_meters(meters[0],meters[1],w.side_length_m),"virtual_region_state":ledger.snapshot()};return normalized(data)
func step_with_ecology(target:int)->bool:
	while day<target:
		day+=1
		for i in 2000:
			if int(e.tick)/e.DAY_TICKS>=day:break
			e.advance_days(day,128)
		if int(e.tick)/e.DAY_TICKS!=day or not _advance(s,day):return false
	return true
func _paid_salvage(id:String,rate:int)->Dictionary:
	var record:Dictionary=s.construction.get_instance(id)
	var d:Dictionary=s.construction.definition(record.definition_id)
	var bill:Dictionary={}
	for i in d.stages.size():
		var receipt:Dictionary=s.production.reservation("build:"+id+":stage:"+str(i))
		if receipt.get("status")!="consumed":return {}
		for resource in receipt.requirements:bill[resource]=int(bill.get(resource,0))+int(receipt.requirements[resource])
	var result:Dictionary={}
	for resource in bill:
		var amount:=floori(float(int(bill[resource])*rate)/100.0)
		if amount>0:result[resource]=amount
	return result

func _retired_demolition_test(ids:Array)->bool:
	var retirement_day:int=s.sewer.last_day
	var sewer_snapshot:Dictionary=s.sewer.snapshot()
	var pipe_receipt:String=s.sewer._receipt(s.sewer.route)
	var paid_pipe:Dictionary=s.production.reservation(pipe_receipt)
	var pipe_stock:int=s.production.available(Network.PIPE)
	# Even an exact complete endpoint cannot be removed without the bound
	# live owner. Restore the real binding before any actual player action.
	check(s.construction.set_wastewater_service(null) and not s.construction.demolition_quote(ids[1],s.current_techs()).ok and not s.construction.demolish(ids[1],s.current_techs()).ok,"Missing lower wastewater authority blocks retired endpoint")
	if not need(s.construction.set_wastewater_service(s.sewer),"Rebind actual retired pipe owner"):return false
	check(not s.command({"api":1,"action":"demolish","instance_id":ids[1]},day-1).ok,"Stale complete-day demolition command rejected")
	# Explicit lower negative fixture for structural failure without any
	# changes to the original paid construction or retirement evidence.
	var condition:int=s.construction._records[ids[1]].condition
	s.construction._records[ids[1]].condition=Owner.MIN_OPERATIONAL_CONDITION-1
	check(not s.construction.demolition_quote(ids[1],s.current_techs()).ok and not s.construction.demolish(ids[1],s.current_techs()).ok,"Complete but structurally damaged endpoint also requires repair")
	s.construction._records[ids[1]].condition=condition
	# Temporarily remove one real consumed-stage status for negative proof;
	# no actual demolition or stock credit is allowed before it is restored.
	var stage_id:String="build:"+ids[1]+":stage:0"
	var held:Dictionary=s.production._reservations[stage_id].duplicate(true)
	s.production._reservations[stage_id].status="released"
	check(not s.construction.demolition_quote(ids[1],s.current_techs()).ok and not s.construction.demolish(ids[1],s.current_techs()).ok,"Unpaid actual stage gate remains mandatory for lower demolition")
	s.production._reservations[stage_id]=held
	if not need(s.production.audit().valid,"Temporary negative fixture leaves actual ledger intact"):return false
	# First remove a paid lift before salvage research; client-supplied
	# technology cannot inject a refund through the authoritative session.
	var q0:Dictionary=s.construction.demolition_quote(ids[1],s.current_techs())
	var inventory0:Dictionary=s.production.inventory_snapshot()
	if not need(q0.ok and q0.refund_pct==0 and q0.resources.is_empty(),"Idle retired lift may be removed with no unresearched salvage"):return false
	var zero:Dictionary=s.command({"api":1,"action":"demolish","instance_id":ids[1],"techs":[Salvage.RECYCLING]},day)
	if not need(zero.ok and zero.demolition.refund_pct==0 and zero.demolition.resources.is_empty() and s.production.inventory_snapshot()==inventory0 and paid(ids[1]),"Actual zero-salvage removal consumes no new stock and preserves paid stages despite forged client tech"):return false
	check(not s.command({"api":1,"action":"demolish","instance_id":ids[1]},day).ok and not s.construction.demolish(ids[1],s.current_techs()).ok,"No duplicate removal")
	# A second, unrelated completed exact endpoint is not part of the
	# retired installed route and remains outside this narrow integration.
	if not need(seed_bill(Network.LIFT,1,"unconnected-sewer-lift"),"Finite actual unrelated endpoint bill"):return false
	var unrelated:String=request(Network.LIFT,750155,750090,4)
	if not need(not unrelated.is_empty(),"Real unrelated lift plan"):return false
	if not need(s.command({"api":1,"action":"repair","instance_id":ids[2]},day).ok,"Actual retired yard enters repair"):return false
	check(not s.construction.demolition_quote(ids[2],s.current_techs()).ok and not s.command({"api":1,"action":"demolish","instance_id":ids[2]},day).ok,"Damaged/repairing endpoint cannot be demolished before structural readiness")
	if not need(s.command({"api":1,"action":"set_crew","instance_id":ids[2],"workers":6},day).ok,"Assign ordinary repair crew"):return false
	for i in 12:
		if s.construction.structurally_ready(ids[2]) and s.construction.structurally_ready(unrelated):break
		if not step_with_ecology(day+1):return false
	if not need(s.construction.structurally_ready(ids[2]) and s.construction.structurally_ready(unrelated) and paid(unrelated),"Actual repaired yard and unrelated paid lift complete"):return false
	check(not s.construction.demolition_quote(unrelated,s.current_techs()).ok and not s.command({"api":1,"action":"demolish","instance_id":unrelated},day).ok,"Unrelated completed exact type not authorized by this retired route")
	if not need(buy_gate("demolition_salvage") and Salvage.SALVAGE in s.current_techs(),"Actual research unlocks existing 20% paid-stage salvage"):return false
	# Ensure the bathhouse has an actual current completed wash before
	# removal, proving same-day earlier visits remain historically valid.
	for i in 8:
		if s.hygiene.view().visits.any(func(v):return v.station==ids[0]):break
		if not step_with_ecology(day+1):return false
	if not need(s.hygiene.view().visits.any(func(v):return v.station==ids[0]),"Real named bathhouse wash before same-day demolition"):return false
	var wash_snapshot:Dictionary=s.hygiene.snapshot()
	var total_refund:Dictionary={}
	for id in [ids[0],ids[2]]:
		var expected:=_paid_salvage(id,20)
		var quoted:Dictionary=s.construction.demolition_quote(id,s.current_techs())
		if not need(quoted.ok and quoted.refund_pct==20 and quoted.resources==expected and not expected.has(Network.PIPE),"Independent exact paid-stage salvage arithmetic: "+str(id)):return false
		var before:Dictionary=s.production.inventory_snapshot()
		var removed:Dictionary=s.command({"api":1,"action":"demolish","instance_id":id},day)
		if not need(removed.ok and removed.demolition.resources==expected and s.construction.get_instance(id).status=="cancelled" and paid(id),"Actual researched endpoint removal preserves historical construction receipt"):return false
		var after:Dictionary=s.production.inventory_snapshot()
		for resource in expected:
			check(int(after.get(resource,0))-int(before.get(resource,0))==int(expected[resource]),"Salvage exact inventory addition "+str(resource))
			total_refund[resource]=int(total_refund.get(resource,0))+int(expected[resource])
		check(s.production.available(Network.PIPE)==pipe_stock and s.production.reservation(pipe_receipt)==paid_pipe,"No installed pipe refund or changed paid pipe receipt")
	check(s.hygiene.snapshot()==wash_snapshot and s.sewer.snapshot()==sewer_snapshot and s.production.audit().valid,"All three removals preserve paid same-day hygiene and immutable retired-route evidence")
	# Explicit chronology corruption only: the genuine latest wash/receipt
	# are unchanged, but pretending the source was destroyed a day earlier
	# must invalidate named same-day service, not the valid archive.
	var actual_demolition:int=s.construction._records[ids[0]].demolition.day
	s.construction._records[ids[0]].demolition.day=day-1
	var historical:=HygieneOwner.new(w,s.production,s.construction,s.camp)
	check(not historical.restore(wash_snapshot,day,s.survival,s.production.snapshot()),"Named wash cannot occur on a day after its source was demolished")
	var first_witness:=-1
	for key in wash_snapshot.history:
		if int(wash_snapshot.history[key].get("wash_sites",{}).get(ids[0],0))>0:
			first_witness=int(key) if first_witness<0 else mini(first_witness,int(key))
	s.construction._records[ids[0]].demolition.day=first_witness-1
	check(first_witness>0 and not historical.restore(wash_snapshot,day,s.survival,s.production.snapshot()),"Historical paid per-site wash cannot follow source demolition")
	s.construction._records[ids[0]].demolition.day=actual_demolition
	var demolished:=checkpoint()
	var restored:Dictionary=s.load_snapshot(demolished)
	if not need(not restored.is_empty(),"Full session reload of all demolished retired endpoints and same-day actual wash records"):return false
	e=restored.ecology
	if not need(checkpoint()==demolished and s.sewer.retired() and s.production.audit().valid,"Exact normalized retired-demolished archive and stock roundtrip"):return false
	# An orphan demolition with no candidate owner must fail at the lower
	# construction owner regardless of the session's reservation audit.
	var stock_copy:=Stock.new(s.catalog);check(stock_copy.restore(demolished.production),"Exact stock clone for lower restore guard")
	var lower:=Owner.new();check(lower.configure(w,stock_copy,s.definitions,0,2),"Exact catalog clone for lower restore guard")
	lower.assign_camp(s.camp.point)
	check(not lower.restore(demolished.construction),"No bound candidate sewer means no historical endpoint demolition")
	var candidate:=Network.new(w,lower,stock_copy,null)
	check(candidate.prepare_restore(demolished.wastewater) and lower.set_wastewater_service(candidate) and lower.restore(demolished.construction),"Exact retired endpoint preflight admits only the provisional first-pass construction records")
	check(not candidate.prepare_restore(demolished.wastewater),"Provisional first-pass authority cannot be recreated on a populated construction owner")
	var malformed:=demolished.duplicate(true)
	malformed.erase("wastewater")
	check(s.load_snapshot(malformed).is_empty() and checkpoint()==demolished,"Missing retired wastewater owner rejects entire save atomically")
	malformed=demolished.duplicate(true)
	for record in malformed.construction.buildings:
		if record.id==ids[1]:
			record.demolition.day=retirement_day-1;record.demolition.hour=(retirement_day-1)*24;record.last_day=retirement_day-1
	check(s.load_snapshot(malformed).is_empty() and checkpoint()==demolished,"Even zero-refund endpoint demolition before final drain rejected by lower chronology")
	var demolition_day:=day
	if not need(step_with_ecology(day+2) and s.hygiene.view().visits.all(func(v):return v.station!=ids[0]),"Subsequent actual days never wash at a demolished source"):return false
	var later:=checkpoint();restored=s.load_snapshot(later)
	if not need(not restored.is_empty(),"Later demolished retire and hygiene history reload"):return false
	e=restored.ecology
	check(checkpoint()==later and s.sewer.snapshot()==sewer_snapshot and s.hygiene._history.get(str(demolition_day),{})==wash_snapshot.history.get(str(demolition_day),{}),"Historical paid wash remains exact after later normal calendar and reload")
	print("SEWER_DEMOLITION_EVIDENCE retirement_day=",retirement_day," last_demolition_day=",demolition_day," later_day=",day," actual_refund=",total_refund," pipe_stock=",pipe_stock)
	return true

func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners and specified controlled terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"sewer-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",2250,"fixture:sewer-connected:water") and s.production.credit_external("rainwater",10000,"fixture:sewer-connected:rain"),"Actual 30 founders and explicitly finite fixture inputs"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(60) and s.current_era()=="Classical" and s.construction.finished_structures()>=12,"Real Classical era milestone and living calendar"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Labeled inherited QA point acceleration"):quit(1);return
	var ids:Array=[]
	for i in Network.TYPES.size():
		var type:String=Network.TYPES[i];var d:Dictionary=s.construction.definition(type)
		print("SEWER_GATE ",type," ",d.era," ",s.research.gates.get(type)," ",d.techs)
		if not need(buy_gate(str(s.research.gates.get(type,""))) and seed_bill(type,1,"sewer:"+type),"Real ordered gate and finite fixture bill "+type):quit(1);return
		ids.append(request(type,750085+i*24,750090,6))
		if not need(not ids[-1].is_empty(),"Exact operational endpoint "+type):quit(1);return
	if not need(step_with_ecology(75) and ids.all(func(id):return s.construction.structurally_ready(id) and paid(id)),"Actual named-work paid site completion"):quit(1);return
	var q:=Network.quote(w,s.construction,ids[0],ids[1],ids[2],day)
	print("SEWER_QUOTE ",q)
	if not need(q.ok and s.sewer.eligible(s.research,day),"Real paid route quote and research eligibility"):quit(1);return
	if not need(s.command({"api":1,"action":"set_preventive_wash_priority","enabled":true},day).ok,"Real preventive wash priority enabled before unprotected water rations"):quit(1);return
	var legacy_command={"api":1,"action":"install_sewer","source":ids[0],"lift":ids[1],"yard":ids[2]}
	var panel:=SewerBuildPanel.new();root.add_child(panel);panel.size=Vector2(640,320)
	if not need(panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),func(raw):return s.command(raw,day)),"Actual direct facility inspector binds live session"):panel.queue_free();quit(1);return
	panel._switch_tab(1);panel.show()
	if not need(panel.select_building_instance(ids[1]) and panel._sewer_box.visible and panel._sewer_review.visible and panel._sewer_review.custom_minimum_size.y>=48,"Selected live lift has normal mobile review controls"):panel.queue_free();quit(1);return
	panel._sewer_review.pressed.emit()
	if not need(panel._sewer_confirm.visible and panel._sewer_confirm.disabled and panel._sewer_info.text.contains("missing") and not s.command(legacy_command,day).ok and s.sewer.snapshot().is_empty(),"Missing pipe stock shown, no command or mutation"):panel.queue_free();quit(1);return
	if not need(s.production.credit_external(Network.PIPE,int(q.pipe_units)+1,"fixture:sewer-connected:pipe"),"Finite fixture pipes"):panel.queue_free();quit(1);return
	panel._sewer_review.pressed.emit()
	var review:Dictionary=panel._sewer_ticket.duplicate(true)
	if not need(review.ok and review.source==ids[0] and review.lift==ids[1] and review.yard==ids[2] and int(review.pipe_units)==int(q.pipe_units) and not panel._sewer_confirm.disabled,"Exact nearest reachable named route and funded canonical bill"):panel.queue_free();quit(1);return
	var command={"api":1,"action":"install_sewer_reviewed","source":review.source,"lift":review.lift,"yard":review.yard,"day":review.day,"token":review.token}
	var before:=checkpoint()
	var forged:=command.duplicate();forged.token="0".repeat(64)
	check(not s.command(forged,day).ok and checkpoint()==before,"Forged review token rejected atomically")
	forged=command.duplicate();forged.day=day-1
	check(not s.command(forged,day).ok and checkpoint()==before,"Stale review day rejected atomically")
	forged=command.duplicate();forged.yard=ids[0]
	check(not s.command(forged,day).ok and checkpoint()==before,"Wrong selected endpoint rejected atomically")
	if not need(s.production.credit_external(Network.PIPE,1,"fixture:sewer-connected:stale-review") and not s.command(command,day).ok,"Same-day inventory revision rejects stale quote"):panel.queue_free();quit(1);return
	panel._sewer_review.pressed.emit()
	check(panel._sewer_info.text.contains("Ceramic pipes") and not panel._sewer_info.text.contains("BUILD-") and not panel._sewer_confirm.disabled,"Readable exact funded bill, no internal instance IDs")
	panel._sewer_confirm.pressed.emit()
	if not need(s.sewer.view().installed and s.production.available(Network.PIPE)==2 and panel._sewer_info.text.contains("Connected") and panel._sewer_close_review.visible,"Actual direct UI install consumes exact paid bill once"):panel.queue_free();quit(1);return
	panel.queue_free()
	if not need(not s.command(command,day).ok and not s.command(legacy_command,day).ok and not s.command({"api":1,"action":"demolish","instance_id":ids[1]},day).ok,"Duplicate and connected demolition blocked"):quit(1);return
	check(not s.construction.demolition_quote(ids[1],s.current_techs()).ok and not s.construction.demolish(ids[1],s.current_techs()).ok,"Lower construction authority also refuses active connected endpoint")
	if not need(step_with_ecology(80) and s.sewer.history.size()==5 and s.sewer.last_day==day,"Real session dispatcher advances actual connected route for five days"):quit(1);return
	var total:=0;var outflow:=0
	for row in s.sewer.history:
		total+=int(row.captured);outflow+=int(row.outflow)
	if not need(total>0 and total==outflow+s.sewer.buffers[0]+s.sewer.buffers[1]+s.sewer.buffers[2],"Actual paid washes captured, all wastewater mass accounted"):quit(1);return
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	print("SEWER_CONNECTED_SAVE ",not restored.is_empty()," stock_valid=",s.production.audit().valid)
	if not need(not restored.is_empty(),"Complete connected save restores with actual authorities under labeled fixture-credit exception"):quit(1);return
	e=restored.ecology
	if not need(checkpoint()==saved,"Full normalized connected checkpoint roundtrip exact"):quit(1);return
	var bad:=saved.duplicate(true);bad.wastewater.history[0].outflow+=1
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Tampered connected history rejected without mutation"):quit(1);return
	# Even a mathematically conserved forged inflow must fail the exact paid
	# per-site wash witness, not merely the buffer arithmetic.
	bad=saved.duplicate(true);var current:=[0,0,0];var altered:=false
	for i in bad.wastewater.history.size():
		var old:Dictionary=bad.wastewater.history[i];var inflow:=int(old.inflow)
		if not altered and inflow>=2:inflow-=2;altered=true
		var row:=Network._step(current,inflow,old.ready);row.day=old.day;bad.wastewater.history[i]=row;current=row.closing
	bad.wastewater.buffers=current
	if not need(altered and s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Conserved but forged historical inflow rejected by exact paid source witness"):quit(1);return
	bad=saved.duplicate(true)
	var witness_day:=""
	for key in bad.hygiene_care.history:
		if bad.hygiene_care.history[key].has("wash_sites"):witness_day=key;break
	if not need(not witness_day.is_empty() and int(bad.hygiene_care.schema)==4,"New connected hygiene history explicitly includes site witness schema"):quit(1);return
	bad.hygiene_care.history[witness_day].wash_sites={"BUILD-99999999":bad.hygiene_care.history[witness_day].wash}
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Forged historical bathhouse ID cannot match paid receipt"):quit(1);return
	bad=saved.duplicate(true);bad.erase("wastewater")
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Missing owner with actual pipe receipt rejected"):quit(1);return
	var close_panel:=SewerBuildPanel.new();root.add_child(close_panel);close_panel.size=Vector2(640,320)
	if not need(close_panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),func(raw):return s.command(raw,day)),"Restored actual direct service panel binds fresh authorities"):close_panel.queue_free();quit(1);return
	close_panel._switch_tab(1);close_panel.show()
	if not need(close_panel.select_building_instance(ids[0]) and close_panel._sewer_box.visible and close_panel._sewer_info.text.contains("Captured") and not close_panel._sewer_close_review.visible,"Bathhouse shows actual captured/treated status, cannot close another endpoint"):close_panel.queue_free();quit(1);return
	check(not s.command({"api":1,"action":"close_sewer_intake","lift":ids[0],"day":day},day).ok and checkpoint()==saved,"Wrong selected closure endpoint rejected")
	if not need(close_panel.select_building_instance(ids[1]) and close_panel._sewer_close_review.visible and not close_panel._sewer_close_confirm.visible,"Only actual linked lift can review closure"):close_panel.queue_free();quit(1);return
	close_panel._sewer_close_review.pressed.emit()
	check(close_panel._sewer_close_confirm.visible and s.sewer.drain_day<0,"Closure review itself changes nothing")
	check(close_panel.select_building_instance(ids[2]) and not close_panel._sewer_close_confirm.visible and close_panel._sewer_info.text.contains("Treated"),"Changing selected endpoint clears confirmation")
	check(close_panel.select_building_instance(ids[1]) and not close_panel._sewer_close_confirm.visible,"Returning to lift needs fresh closure review")
	close_panel._sewer_close_review.pressed.emit();close_panel._sewer_close_confirm.pressed.emit()
	if not need(s.sewer.drain_day==day and close_panel._sewer_info.text.contains("Draining") and not close_panel._sewer_close_confirm.visible,"Actual reviewed permanent closure, retained mass visible"):close_panel.queue_free();quit(1);return
	close_panel.queue_free()
	check(s.sewer.buffers!=[0,0,0] and not s.construction.demolition_quote(ids[0],s.current_techs()).ok and not s.command({"api":1,"action":"demolish","instance_id":ids[0]},day).ok,"No demolition during actual retained-mass drain")
	if not need(step_with_ecology(92) and s.sewer.retired() and s.sewer.buffers==[0,0,0],"Normal session calendar continues until complete retained-mass drain"):quit(1);return
	var retired:=checkpoint();restored=s.load_snapshot(retired)
	if not need(not restored.is_empty() and s.sewer.retired(),"Retired full session save stays retired"):quit(1);return
	e=restored.ecology
	check(checkpoint()==retired and s.production.audit().valid,"Retired restore exact and inventory conserved")
	var retired_panel:=SewerBuildPanel.new();root.add_child(retired_panel);retired_panel.size=Vector2(640,320)
	if not need(retired_panel.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),func(raw):return s.command(raw,day)),"Retired service binds actual inspector"):retired_panel.queue_free();quit(1);return
	retired_panel._switch_tab(1);retired_panel.show()
	check(retired_panel.select_building_instance(ids[1]) and retired_panel._sewer_info.text.contains("Retired") and not retired_panel._sewer_review.visible and not retired_panel._sewer_close_confirm.visible,"Retired service cannot be reinstalled or reclosed")
	retired_panel.queue_free()

	if not _retired_demolition_test(ids):quit(1);return
	s.close_site_clearance()
	print("CITY_SEWER_CONNECTED_SESSION_QA checks=",checks," failures=",failures," day=",day," captured=",total," predrain_outflow=",outflow," pipe_units=",q.pipe_units)
	quit(1 if failures else 0)
