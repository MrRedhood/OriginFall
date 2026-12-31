extends "res://game/tests/verify_construction.gd"
const Dispatch=preload("res://game/scripts/city_transformer_dispatch.gd")
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")

class GridWorld extends FixtureWorld:
	var storm:=false
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":.4,"biome":4,"climate":{"humidity":.4,"precipitation_mm_day":0.0,"storm":storm,"snow_cover_m":0.0}}

func actual_site(owner,stock,w,id:String,x:float,z:float,techs:Array,tag:String)->String:
	add_materials(stock,owner.definition(id),tag)
	var result:Dictionary=owner.place(id,z/w.radius,x/w.radius,0,techs,false,"Modern")
	check(result.ok,"Exact registered paid "+id+": "+str(result.get("reason","")))
	if not result.ok:return ""
	check(owner.set_crew(result.instance.id,2).ok,"Real construction crew")
	return str(result.instance.id)

func run()->void:
	# Canonical ordinary V2 config supplies every exact definition and its
	# actual research gate. Only environmental samples and initial material
	# quantities are controlled to exercise paid building lifecycle quickly.
	var actual_world:=Virtual.new();var session:=Session.new()
	check(actual_world.configure_virtual(20261230,1500000,0,9) and session.configure(actual_world),"Actual complete V2 catalog and research setup")
	if not session.ready:quit(1);return
	catalog=session.catalog
	var gates:Dictionary={};var definitions:Array=[];var techs:Array=[]
	for id in Grid.IDS:
		var d:Dictionary=session.construction.definition(id)
		check(Grid.supported(d),"Exact recognized catalog definition "+id)
		if not Grid.supported(d):printerr(d);quit(1);return
		var gate:String=session.construction.research_family(id)
		check(not gate.is_empty(),"Real existing research gate "+id)
		gates[id]=gate
		for t in d.techs:
			if t not in techs:techs.append(t)
		if "research."+gate not in techs:techs.append("research."+gate)
		definitions.append(d)
	check(not Grid.supported(session.construction.definition("BLD-000717")),"Unsupported generic wind-house is not mislabeled functioning turbine")
	def_data={"schema_version":1,"records":definitions}
	var w:=GridWorld.new();var stock:=Production.new(catalog);var owner=make(w,stock,0,16);owner.set_research_gates(gates)
	var gen_a:=actual_site(owner,stock,w,Grid.SOLAR,-30,0,techs,"solar-a")
	var gen_b:=actual_site(owner,stock,w,Grid.SOLAR,30,0,techs,"solar-b")
	var relay:=actual_site(owner,stock,w,Grid.TRANSFORMER,120,0,techs,"relay")
	var saw_a:=actual_site(owner,stock,w,Grid.SAWMILL,180,0,techs,"saw-a")
	var saw_b:=actual_site(owner,stock,w,Grid.SAWMILL,180,40,techs,"saw-b")
	var lab:=actual_site(owner,stock,w,Grid.LAB,185,-45,techs,"lab-a")
	var far:=actual_site(owner,stock,w,Grid.LAB,600,0,techs,"lab-far")
	var ids:=[gen_a,gen_b,relay,saw_a,saw_b,lab,far]
	if ids.has(""):quit(1);return
	var unfinished:=Grid.read(w,owner,gen_a,0,techs)
	check(unfinished.ok and unfinished.generation_potential==0 and unfinished.allocated==0 and unfinished.requested==0,"Incomplete paid blueprints cannot generate or request")
	for day in range(1,70):
		if ids.all(func(id):return owner.is_operational(id)):break
		if not advance(owner,day,128,true):quit(1);return
	check(ids.all(func(id):return owner.is_operational(id)),"All seven physical buildings completed through actual normal material/labor authority")
	if failed:quit(1);return
	var day:int=owner.current_day()
	var before:Dictionary=owner.snapshot();var inventory:Dictionary=stock.snapshot()
	var full:=Grid.read(w,owner,relay,day,techs)
	check(full.ok and full.generation_potential==24 and full.requested==26 and full.allocated==16 and full.unused==8 and full.shortfall==10,"Two renewable sources cannot exceed single actual transformer throughput")
	var relay_row:Dictionary=full.nodes.filter(func(n):return n.id==relay)[0]
	var far_row:Dictionary=full.nodes.filter(func(n):return n.id==far)[0]
	check(relay_row.allocation==16 and far_row.allocation==0 and far_row.demand==5,"Isolated real load remains completely unserved")
	check(full==Grid.read(w,owner,relay,day,techs) and stock.snapshot()==inventory and owner.snapshot()==before,"Repeat survey has no stock, receipt or construction mutation")
	var dispatch:=Dispatch.new(w,owner,relay,day)
	check(dispatch.settle(day,techs,[saw_a,saw_a]).is_empty() and dispatch.settle(day,techs,["unknown"]).is_empty(),"No double or unknown load")
	var clear_run:=dispatch.settle(day,techs,[far,saw_b,saw_a])
	check(clear_run.consumed==8 and clear_run.closing==4 and clear_run.deliveries[far]==0 and clear_run.deliveries[saw_b]==0,"Paid transformer, sorted full-duty load, no distant service, reserve charged")
	check(dispatch.settle(day,techs,[lab]).is_empty() and dispatch.settle(day+2,techs,[]).is_empty(),"One daily dispatch, no skipped day")
	var replay:=Dispatch.new(w,owner,relay,day)
	var actual:Dictionary=JSON.parse_string(JSON.stringify(clear_run))
	actual.closing+=1
	check(not replay.replay(actual,day,techs,[far,saw_b,saw_a]) and replay.snapshot().is_empty(),"Forged reserve rejected atomically")
	check(replay.replay(JSON.parse_string(JSON.stringify(clear_run)),day,techs,[saw_a,saw_b,far]) and replay.snapshot()==dispatch.snapshot(),"Exact authoritative replay independent of request order")
	var unlicensed:=Dispatch.new(w,owner,relay,day)
	check(unlicensed.settle(day,[],[saw_a]).consumed==0,"Research required for power")
	print("ASTRA_FEEDER ",JSON.stringify(clear_run))
	var empty_tech:=Grid.read(w,owner,relay,day,[])
	check(empty_tech.ok and empty_tech.generation_potential==0 and empty_tech.requested==0 and empty_tech.allocated==0,"Missing real research gate cannot allocate capacity")
	check(Grid.read(w,owner,relay,day+1,techs).is_empty(),"Incomplete future day cannot be surveyed")
	w.storm=true
	var storm:=Grid.read(w,owner,relay,day,techs)
	check(storm.ok and storm.generation_potential==4 and storm.allocated==4 and storm.shortfall==22,"Real location storm reduces modeled renewable potential without fake dispatch")
	w.storm=false
	var restored:=Construction.new()
	check(restored.configure(w,stock,def_data,day,16),"Restore owner for same exact definitions")
	restored.set_research_gates(gates)
	check(restored.restore(JSON.parse_string(JSON.stringify(before))) and full==Grid.read(w,restored,relay,day,techs),"Derived network reproduces after exact construction save round-trip")
	check(owner.request_repair(relay).ok,"Actual worn transformer enters repair")
	var offline:=Dispatch.new(w,owner,relay,day)
	check(offline.settle(day,techs,[saw_a]).consumed==0,"Under-repair transformer cannot deliver")
	var broken:=Grid.read(w,owner,gen_a,day,techs)
	check(broken.ok and broken.generation_potential==24 and broken.allocated==0 and broken.shortfall==26,"Actual unavailable relay disconnects all loads; generation never teleports")
	for later in range(day+1,day+20):
		if not advance(owner,later,128,true):quit(1);return
		w.storm=true
		var outage:=dispatch.settle(later,techs,[lab])
		check(not outage.is_empty() and outage.opening+outage.generation==outage.closing+outage.consumed+outage.feeder_loss+outage.wire_loss+outage.curtailed,"Storm reserve and loss conservation")
		if owner.is_operational(relay):
			check(outage.consumed==5 and outage.closing==0,"Repaired relay supplies lab from storm output and retained charge")
			print("ASTRA_RESTORED ",JSON.stringify(outage))
			break
		check(outage.consumed==0 and outage.closing==4,"Outage isolates battery")
	w.storm=false
	var repaired:=Grid.read(w,owner,relay,owner.current_day(),techs)
	check(repaired.ok and repaired.allocated==16 and owner.is_operational(relay),"Actual paid maintenance restores network readiness")
	check(stock.audit().valid and Grid.caption(full).contains("capacity planning"),"Finite stock audit and truthful selected-building label")
	check(Grid.solar_capacity({})==0 and Grid.solar_capacity({"humidity":INF,"precipitation_mm_day":0,"storm":false})==0,"Unavailable weather never invents output")
	check(Grid.allocate(w,Array()+[{"id":"fake"}]).is_empty(),"Malformed arbitrary node rejected")
	print("CITY_RENEWABLE_GRID_EVIDENCE ",JSON.stringify({"day":day,"clear":full,"storm":storm,"disconnected":broken}))
	print("CITY_RENEWABLE_GRID_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
