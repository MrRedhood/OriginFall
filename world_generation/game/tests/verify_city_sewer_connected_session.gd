extends "res://game/tests/verify_finite_metal_import_modern.gd"
## Controlled non-import stock and flat terrain; real normal research, daily
## session dispatch, receipt and save authority. Only the existing developer
## fixture credit exception is enabled during cross-owner validation, never
## in shipped gameplay. No bypass for research, construction, sewer, or
## history. A separate unconnected test covers ordinary old-save migration.
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Network=preload("res://game/scripts/city_sewer_network.gd")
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
	var command={"api":1,"action":"install_sewer","source":ids[0],"lift":ids[1],"yard":ids[2]}
	if not need(not s.command(command,day).ok and s.sewer.snapshot().is_empty(),"Missing pipe stock fails without mutation"):quit(1);return
	if not need(s.production.credit_external(Network.PIPE,int(q.pipe_units)+1,"fixture:sewer-connected:pipe") and s.command(command,day).ok and s.production.available(Network.PIPE)==1,"Actual command buys no invented goods, consumes exact pipe bill"):quit(1);return
	if not need(not s.command(command,day).ok and not s.command({"api":1,"action":"demolish","instance_id":ids[1]},day).ok,"Duplicate and connected demolition blocked"):quit(1);return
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
	if not need(s.command({"api":1,"action":"disconnect_sewer"},day).ok,"Actual reviewed disconnect command"):quit(1);return
	if not need(step_with_ecology(92) and s.sewer.retired() and s.sewer.buffers==[0,0,0],"Normal session calendar continues until complete retained-mass drain"):quit(1);return
	var retired:=checkpoint();restored=s.load_snapshot(retired)
	if not need(not restored.is_empty() and s.sewer.retired(),"Retired full session save stays retired"):quit(1);return
	e=restored.ecology
	check(checkpoint()==retired and s.production.audit().valid,"Retired restore exact and inventory conserved")
	s.close_site_clearance()
	print("CITY_SEWER_CONNECTED_SESSION_QA checks=",checks," failures=",failures," day=",day," captured=",total," predrain_outflow=",outflow," pipe_units=",q.pipe_units)
	quit(1 if failures else 0)
