extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Owner=preload("res://game/scripts/building_construction.gd")
const Stock=preload("res://production_engine.gd")
const Blueprint=preload("res://game/scripts/city_blueprint_planner.gd")
const PlanningPanel=preload("res://game/scripts/city_blueprint_panel.gd")
const Coin=preload("res://game/scripts/city_citizen_money.gd")
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
class FlatWorld extends World:
	var conditional:=false
	var flooded:=false
	func assess_site(_lat:float,_lon:float,_footprint_m:float,_day:int=0)->Dictionary:
		return {"result":"prohibited" if flooded else "conditional" if conditional else "suitable","slope_degrees":0.0,"submerged":flooded,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":["damp ground"] if conditional else []}
	func sample(_lat:float,_lon:float,_day:int=0)->Dictionary:
		return {"height":10.0,"water_height":10.0,"water":"lake" if flooded else "none","soil_moisture":.4,"biome":4,"climate":{"rain_mm_day":4.0,"precipitation_mm_day":4.0,"freeze":false,"humidity":.5,"temperature_c":18.0},"soil_type":"loam","landform":"plain","freshwater_distance_m":100.0}
class ThermalWorld extends FlatWorld:
	var temperature:=10.0
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,day)
		row.climate.temperature_c=temperature
		return row
# Explicit build-only Neolithic QA fixture: no organic research claim.
class PlotSession extends Session:
	func current_era()->String:return "Neolithic"
# A declared Classical-era QA entitlement fixture, not an organic era unlock.
class ComfortSession extends Session:
	func current_era()->String:return "Classical"
	func current_techs()->Array:
		var out:Array=super.current_techs()
		if not "masonry" in out:out.append("masonry")
		return out

var checks:=0
var failures:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func _clear(_a:float,_b:float,_c:float,_d:float,_day:int)->Dictionary:return {"ok":true,"clear":true,"status":"clear","reason":"Flat fixture has no vegetation","obstruction_count":0,"obstructions":[]}
func place(session,id:String,x:float,z:float,orientation:int=0)->Dictionary:
	var p:Array=session.world.from_global_meters(x,z)
	return session.command({"api":1,"action":"place","definition_id":id,"lat":p[0],"lon":p[1],"orientation_deg":orientation,"accept_conditional":true},session.construction.current_day())
func paste(session,request:Dictionary,q:Dictionary,accept:bool=false)->Dictionary:
	return session.command({"api":1,"action":"paste_blueprint","request":request,"token":q.get("token","invalid"),"accept_conditional":accept},session.construction.current_day())
func _state(session)->String:return JSON.stringify([session.construction.snapshot(),session.production.snapshot()],"",true,true).sha256_text()
func _advance(s,day:int)->bool:
	for i in 500:
		if s.synchronized(day):return true
		var r:Dictionary=s.advance(day,1000)
		if not r.ok:printerr("DAY_FAILURE "+str(r));return false
	return false
func _fixture_buy(research,id:String,rank:int)->bool:
	if research.purchased.has(id):return true
	if not research.nodes.has(id):return false
	var prior:=str(research.nodes[id].prior)
	if not prior.is_empty() and not _fixture_buy(research,prior,rank):return false
	return bool(research.buy(id,rank,0).ok)
func _bounded_capacity_test()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261233),"Bounded dense-city fixture world")
	var s:=Session.new();check(s.configure(w),"Actual full shared owner for bounded district")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	for i in 24:check(place(s,"BLD-000001",750020+(i%6)*8,750020+floori(float(i)/6)*8).ok,"Actual twenty-four-plan source placement")
	check(place(s,"BLD-000001",750080,750020).ok,"Twenty-fifth source record")
	var a:Array=w.from_global_meters(750010.1,750010.1);var b:Array=w.from_global_meters(750064.1,750048.1)
	var copied:Dictionary=s.blueprint_copy(a,b,0);check(copied.ok and copied.count==24,"Hard clipboard capacity accepts exactly 24")
	if not copied.ok:printerr(copied);return
	check(not s.blueprint_copy(a,w.from_global_meters(750086.1,750048.1),0).ok,"Twenty-fifth building rejected rather than silently omitted")
	var request:Dictionary={"layout":copied.layout,"anchor":w.from_global_meters(750150,750150),"rotation":90}
	var before:=_state(s);var samples:Array[int]=[];var q:Dictionary={}
	for i in 5:
		var start:=Time.get_ticks_usec();q=s.blueprint_quote(request,0);samples.append(Time.get_ticks_usec()-start)
		check(q.ok and q.rows.size()==24,"Full bounded 24-site exact quote")
	check(_state(s)==before,"Repeated max-size reviews are read-only")
	check(s.construction.catalog_fingerprint()==JSON.stringify(s.definitions).sha256_text(),"Cached catalog fingerprint remains the exact existing save hash")
	if q.ok:
		var result:=paste(s,request,q);check(result.ok and result.planned_ids.size()==24 and s.construction.instance_count()==49,"Twenty-four actual valid sequential plans accepted")
	for i in 81:check(place(s,"BLD-000001",750220+(i%9)*7,750100+floori(float(i)/9)*7).ok,"Dense actual planned construction record")
	var location:Array=w.from_global_meters(750150,750150);var timings:Array[int]=[];var view:Dictionary={}
	before=_state(s)
	for i in 5:
		var start:=Time.get_ticks_usec();view=s.planning_coverage(location,"bottlenecks",0);timings.append(Time.get_ticks_usec()-start)
		check(view.ok and view.truncated and view.sites.size()==128 and view.site_count==130 and view.cells.size()==81,"Dense 130-site local query explicitly truncates at 128")
	check(_state(s)==before,"Dense planning evidence never mutates state")
	var housing_dense:Dictionary=s.construction.planning_sites(location[0],location[1],400.0,[],false,"shelter")
	check(housing_dense.total==130 and housing_dense.rows.size()==128 and housing_dense.truncated and housing_dense.rows.all(func(row):return row.definition_id=="BLD-000001"),"Bounded local housing-role inspection uses actual records, no global housing ID list")
	check(s.construction.planning_sites(location[0],location[1],400.0,["BLD-000001"],false,"shelter").rows.is_empty() and s.construction.planning_sites(location[0],location[1],400.0,[],false,"unsupported").rows.is_empty(),"Ambiguous or unsupported housing-role selector rejected")
	samples.sort();timings.sort();print("PLANNING_BOUNDED_HOST quote_us_p50=",samples[2]," quote_us_max=",samples[4]," overlay_us_p50=",timings[2]," overlay_us_max=",timings[4]," samples=5 plans=24 local_sites=130")

func _hygiene_coverage_test()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261232),"Synthetic dry Classical feature fixture")
	var s:=ComfortSession.new();check(s.configure(w),"Actual hygiene service owner")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000);check(s.found_camp(home[0],home[1]),"Real starting citizens in explicit advanced QA scenario")
	if s.camp==null:return
	s.research.earned=100
	check(_fixture_buy(s.research,"family_5_civic",5),"Explicit advanced RP entitlement fixture uses real ordered research purchases")
	var id:="BLD-007016";var d:Dictionary=s.construction.placement_definition(id);var totals:Dictionary={"hazelnut":1600,"rainwater":1600}
	for stage in d.stages:
		for res in stage.materials:totals[res]=int(totals.get(res,0))+int(stage.materials[res])
	for res in totals:check(s.production.credit_external(res,int(totals[res]),"fixture:hygiene-overlay:"+str(res)),"Explicit finite advanced supplies")
	var placed:=place(s,id,750035,750035);check(placed.ok,"Real bathhouse scheduled under approved fixture entitlement")
	if not placed.ok:printerr(placed);return
	check(s.command({"api":1,"action":"set_crew","instance_id":placed.instance.id,"workers":16},0).ok,"Actual willing-work construction crew request")
	var day:=0;var data:Dictionary={}
	while day<20:
		day+=1;check(_advance(s,day),"Actual completed wash service day")
		data=s.planning_coverage(home,"hygiene",day)
		if data.ok and data.sites.any(func(row):return row.operational and row.evidence>0):break
	check(data.ok and data.sites.size()==1 and data.sites[0].evidence>0 and data.sites[0].staff_today>0 and data.cells.any(func(cell):return cell.grade==3),"Green hygiene cell only after actual named staffed wash visits")
	check(data.ok and int(data.summary.visits_today)==s.hygiene.view().visits.size() and int(data.summary.supplies_used_today.get("rainwater",0))==int(s.hygiene.view().today.wash)*2 and s.production.audit().valid,"Comfort evidence matches finite authoritative wash consumption exactly")
	print("PLANNING_HYGIENE_EVIDENCE day=",day," summary=",data.get("summary",{}))

func _route_coverage_test()->void:
	# Flat declared Neolithic entitlement fixture; actual route construction,
	# named work, finite explicit stock and calendar are ordinary session owners.
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Route overlay flat V2 world")
	var s:=PlotSession.new();check(s.configure(w),"Route overlay actual session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var center:Array=w.from_global_meters(750120,750120)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Actual 30-person route overlay settlement")
	if s.camp==null:return
	s.research.earned=30
	var gate:String=s.research.gates.get(Routes.ROAD_ID,"")
	if not gate.is_empty():check(_fixture_buy(s.research,gate,1),"Ordered actual Neolithic road research entitlement")
	var source_specs:Array=[[Routes.ROAD_ID,750080.5,750120],[Routes.ID,750081,750174],[Routes.ID,750160,750136],[Routes.ID,750160,750144]]
	var ids:Array=[];var supply:Dictionary={"hazelnut":1200,"rainwater":1200}
	for spec in source_specs:
		var plan:=place(s,spec[0],spec[1],spec[2])
		check(plan.ok,"Actual route plan "+str(spec)+": "+str(plan.get("reason","")))
		if not plan.ok:return
		var id:String=str(plan.instance.id)
		ids.append(id)
		if ids.size()==4:continue # keep one real unbuilt adjacent plan
		check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":8},0).ok,"Assign real willing route work")
		var d:Dictionary=s.construction.placement_definition(spec[0])
		for stage in d.stages:
			for res in stage.materials:supply[res]=int(supply.get(res,0))+int(stage.materials[res])
	for res in supply:check(s.production.credit_external(res,int(supply[res]),"fixture:route-overlay:"+str(res)),"Finite explicit route fixture stock")
	var before:=_state(s)
	var planned:Dictionary=s.planning_coverage(center,"routes",0)
	check(planned.ok and planned.sites.size()==4 and planned.summary.incomplete_or_unusable==4 and planned.summary.maintained_connected==0 and planned.summary.maintained_isolated==0,"Unfinished route plans never claim connectivity")
	# The 100m road crosses three actual 40m cells, not just its center.
	check(planned.cells[3*9+3].grade==1 and planned.cells[4*9+3].grade==1 and planned.cells[5*9+3].grade==1,"100m reserved route explicitly crosses all three cells")
	check(_state(s)==before,"Initial route report read-only")
	var day:=0
	while day<15 and (not s.construction.is_operational(ids[0]) or not s.construction.is_operational(ids[1]) or not s.construction.is_operational(ids[2])):
		day+=1;check(_advance(s,day),"Actual route calendar work")
	check(s.construction.is_operational(ids[0]) and s.construction.is_operational(ids[1]) and s.construction.is_operational(ids[2]) and not s.construction.is_operational(ids[3]),"Three genuinely built routes, one unbuilt planned gap")
	before=_state(s)
	var built:Dictionary=s.planning_coverage(center,"routes",day)
	check(built.ok and built.summary.maintained_connected==2 and built.summary.maintained_isolated==1 and built.summary.incomplete_or_unusable==1,"Actual maintained edge connectivity versus isolated/unbuilt routes")
	check(built.cells[3*9+3].grade==3 and built.cells[4*9+3].grade==3 and built.cells[5*9+3].grade==3,"All three cells show true completed continuous route")
	check(built.cells[4*9+5].grade==2 and built.cells[5*9+5].grade==1,"Isolated completed segment and adjacent unfinished gap distinguished")
	check(built.cells[0].grade==0 and built.cells[0].sites==0,"Uncovered land never falsely marked")
	for row in built.sites:
		var actual:Dictionary=s.construction.path_connectivity(row.id)
		check(row.maintained_neighbors==actual.maintained_neighbors.size() and row.tiles==s.construction.get_instance(row.id).tiles,"Reported geometry and local adjacency match actual owner")
	# A connected neighbor just outside the 400m display radius still
	# contributes to the actual topology instead of becoming falsely isolated.
	var boundary_point:Array=w.from_global_meters(750080.5,749730)
	var boundary:Dictionary=s.planning_coverage(boundary_point,"routes",day)
	check(boundary.ok and boundary.sites.size()==1 and boundary.sites[0].id==ids[0] and boundary.sites[0].maintained_neighbors==1 and boundary.summary.maintained_connected==1,"Maintained neighbor outside bounded display radius remains authoritative")
	check(s.construction.planning_route_adjacency(center[0],center[1],[ids[0],ids[0]]).is_empty(),"Malformed duplicate local query rejected")
	check(_state(s)==before and s.production.audit().valid,"Completed-route report does not mutate paid stages or inventory")
	var canceled:Dictionary=s.command({"api":1,"action":"cancel","instance_id":ids[3]},day)
	check(canceled.ok,"Cancel actual unbuilt route through ordinary owner")
	var final_report:Dictionary=s.planning_coverage(center,"routes",day)
	check(final_report.ok and final_report.sites.size()==3 and final_report.summary.incomplete_or_unusable==0 and final_report.cells[5*9+5].grade==0,"Cancelled route disappears from geometry and summary")
	print("CITY_ROUTE_COVERAGE_EVIDENCE day=",day," summary=",JSON.stringify(final_report.summary)," state=",_state(s))
	# Real repair interrupts operational link rather than pretending access.
	if int(s.construction.get_instance(ids[1]).condition)==Owner.MAX_CONDITION:
		day+=1;check(_advance(s,day),"Allow ordinary route wear before repair")
	check(s.command({"api":1,"action":"repair","instance_id":ids[1]},day).ok,"Ordinary worn connected path enters repair")
	var repair_report:Dictionary=s.planning_coverage(center,"routes",day)
	check(repair_report.ok and repair_report.summary.maintained_connected==0 and repair_report.summary.maintained_isolated==2 and repair_report.summary.incomplete_or_unusable==1,"Repair breaks maintained connection without deleting paid segment")
	check(repair_report.cells[4*9+3].grade==2 and repair_report.cells[5*9+3].grade==1,"Most urgent red repairing segment wins shared cell; adjacent route is isolated")
	# Dense ordinary plans exercise actual 128-row display cap and bounded
	# local adjacency without constructing or traversing a global graph.
	for i in range(130):
		check(place(s,Routes.ID,750600+(i%10)*4,750600+floori(float(i)/10)*10).ok,"Real bounded dense route plan")
	var dense_center:Array=w.from_global_meters(750620,750660)
	before=_state(s);var timings:Array[int]=[];var dense:Dictionary={}
	for i in 5:
		var start:=Time.get_ticks_usec();dense=s.planning_coverage(dense_center,"routes",day);timings.append(Time.get_ticks_usec()-start)
		check(dense.ok and dense.truncated and dense.site_count==130 and dense.sites.size()==128 and dense.cells.size()==81 and dense.summary.incomplete_or_unusable==128,"Dense current route inspection explicitly bounded to nearest 128")
	check(_state(s)==before,"Repeated dense network inspection read-only")
	timings.sort();print("CITY_ROUTE_COVERAGE_BOUNDED_HOST routes=130 displayed=128 cells=81 samples=5 median_us=",timings[2]," max_us=",timings.back())

func _frontage_coverage_test()->void:
	# Exact ordinary V2 tile reservations, construction, crew and finite stock.
	# Terrain/rations are declared QA fixtures, not an organic acquisition claim.
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Frontage fixture V2 world")
	var s:=Session.new();check(s.configure(w),"Actual frontage independent session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	var center:Array=w.from_global_meters(750120,750120)
	check(s.found_camp(home[0],home[1]),"Actual frontage settlement 30 citizens")
	if s.camp==null:return
	# Route x79..81,z116..124; homes have actual 4x3m tile reservations.
	# The first home shares a 3m edge; second touches only a corner; third is
	# 5m from the route; fourth touches an unbuilt route, which must not count.
	var specs:Array=[[Routes.ID,750080,750120],["BLD-000001",750083,750120.5],["BLD-000001",750083,750125.5],["BLD-000001",750072,750120.5],["BLD-000001",750160,750120.5],[Routes.ID,750157,750120],["BLD-000001",750200,750120.5]]
	var ids:Array=[];var supply:Dictionary={"hazelnut":1200,"rainwater":1200}
	for spec in specs:
		var plan:=place(s,spec[0],spec[1],spec[2])
		check(plan.ok,"Actual frontage route/site plan "+str(spec)+": "+str(plan.get("reason","")))
		if not plan.ok:return
		var id:String=str(plan.instance.id);ids.append(id)
		if ids.size()>5:
			check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":0},0).ok,"Leave explicit extra route/site unbuilt")
			continue
		check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":4},0).ok,"Ordinary named building/route work")
		var d:Dictionary=s.construction.placement_definition(spec[0])
		for stage in d.stages:
			for res in stage.materials:supply[res]=int(supply.get(res,0))+int(stage.materials[res])
	for res in supply:check(s.production.credit_external(res,int(supply[res]),"fixture:frontage:"+str(res)),"Finite exact frontage fixture material")
	var before:=_state(s)
	var pending:Dictionary=s.planning_coverage(center,"frontage",0)
	check(pending.ok and pending.sites.is_empty() and pending.cells.all(func(cell):return cell.grade==0),"Unbuilt buildings cannot claim maintained frontage")
	check(_state(s)==before,"Initial frontage query read-only")
	var day:=0
	while day<15 and not ids.slice(0,5).all(func(id):return s.construction.structurally_ready(id)):
		day+=1;check(_advance(s,day),"Actual elapsed construction and named work")
	check(ids.slice(0,5).all(func(id):return s.construction.structurally_ready(id)) and not s.construction.structurally_ready(ids[5]) and not s.construction.structurally_ready(ids[6]),"Actual maintained homes and route; extra plans never built")
	before=_state(s)
	var report:Dictionary=s.planning_coverage(center,"frontage",day)
	var rows:Dictionary={}
	for row in report.get("sites",[]):rows[row.id]=row
	check(report.ok and report.sites.size()==4 and report.summary.shared_route_edge==1 and report.summary.near_route_without_edge==2 and report.summary.no_near_maintained_tile_route==1 and report.summary.proximity_limit_m==8,"Actual maintained frontage summary with one edge, two nearby, one missing")
	if rows.size()!=4:printerr("FRONTAGE FIXTURE ",report," instances=",s.construction.list_instances());return
	check(rows[ids[1]].severity==3 and rows[ids[1]].shared_edge_m==3 and rows[ids[1]].gap_m==0.0 and rows[ids[1]].route_id==ids[0],"Exact 3m positive shared edge green")
	check(rows[ids[2]].severity==2 and rows[ids[2]].shared_edge_m==0 and rows[ids[2]].gap_m==0.0 and rows[ids[2]].route_id==ids[0],"Corner-only contact never qualifies as shared edge")
	check(rows[ids[3]].severity==2 and rows[ids[3]].gap_m==5.0 and rows[ids[3]].shared_edge_m==0,"Exact 5m geometric gap amber")
	check(rows[ids[4]].severity==1 and rows[ids[4]].gap_m==null and rows[ids[4]].route_id.is_empty(),"Adjacent unbuilt route does not count")
	check(report.cells[4*9+3].grade==2 and report.cells[4*9+5].grade==1 and report.cells[0].grade==0,"Actual intersecting building footprint cells use most urgent grade, no fabricated coverage")
	for key in rows:check(rows[key].tiles==s.construction.get_instance(key).tiles,"Displayed reserved building tiles match owner")
	var boundary:Dictionary=s.planning_coverage(w.from_global_meters(750482.5,750120.5),"frontage",day)
	check(boundary.ok and boundary.sites.any(func(row):return row.id==ids[1] and row.severity==3 and row.route_id==ids[0]),"Actual near route outside 400m building-center display radius still counts")
	check(_state(s)==before and s.production.audit().valid,"Frontage report preserves exact owner state and payment evidence")
	print("CITY_FRONTAGE_EVIDENCE day=",day," summary=",JSON.stringify(report.summary)," state=",_state(s))
	if int(s.construction.get_instance(ids[0]).condition)==Owner.MAX_CONDITION:
		day+=1;check(_advance(s,day),"Real route wears before requested repair")
	check(s.command({"api":1,"action":"repair","instance_id":ids[0]},day).ok,"Ordinary route repair")
	var repair:Dictionary=s.planning_coverage(center,"frontage",day)
	check(repair.ok and repair.summary.no_near_maintained_tile_route==4 and repair.summary.shared_route_edge==0 and repair.summary.near_route_without_edge==0,"Route repair immediately removes maintained frontage, no phantom access")
	check(s.production.audit().valid,"Real repair and read-only layer conserve stock")

func _frontage_dense_test()->void:
	# Independent construction-owner stress fixture (not a claim of organic
	# full-city workforce growth). Every home must consume real stage receipts.
	var w:=FlatWorld.new();check(w.configure_virtual(20261233),"Dense frontage fixture V2")
	var s:=Session.new();check(s.configure(w),"Current authored catalog")
	if not s.ready:return
	var stock:=Stock.new(s.catalog);var owner:=Owner.new()
	check(owner.configure(w,stock,s.definitions,0,16),"Actual standalone construction owner with bounded 16-person crew")
	owner.require_site_clearance(_clear)
	var d:Dictionary=owner.definition("BLD-000001");var bill:Dictionary={}
	for stage in d.stages:
		for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])*130
	for res in bill:check(stock.credit_external(res,int(bill[res]),"fixture:dense-frontage:"+str(res)),"Exact finite stock for all 130 complete houses")
	var ids:Array=[]
	for i in range(130):
		var location:Array=w.from_global_meters(750600+(i%10)*6,750600+floori(float(i)/10)*5)
		var placed:Dictionary=owner.place("BLD-000001",location[0],location[1],0,Session.TECHS,true,"Stone Age")
		check(placed.ok,"Actual dense housing plan")
		if not placed.ok:return
		ids.append(str(placed.instance.id))
	var day:=0
	while day<40 and not ids.all(func(id):return owner.structurally_ready(id)):
		var available:int=owner.workforce_snapshot().available
		for id in ids:
			if available<=0:break
			var row:Dictionary=owner.get_instance(id)
			if row.status in ["planned","building"] and int(row.crew)==0:
				if owner.set_crew(id,1).ok:available-=1
		day+=1
		var settled:=false
		for attempt in range(100):
			var tick:Dictionary=owner.advance_budget(day,1000)
			if not tick.ok:break
			if not tick.pending:settled=true;break
		check(settled,"Actual bounded dense construction day")
		if not settled:return
	check(ids.all(func(id):return owner.structurally_ready(id)) and stock.audit().valid,"All 130 maintained houses completed exact paid-stage work")
	if not ids.all(func(id):return owner.structurally_ready(id)):return
	for res in bill:check(stock.available(res)==0,"Exactly all dense house inputs consumed")
	var area:Array=w.from_global_meters(750627,750630)
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()
	var timings:Array[int]=[];var view:Dictionary={}
	for i in 5:
		var start:=Time.get_ticks_usec();view=owner.planning_frontage(area[0],area[1]);timings.append(Time.get_ticks_usec()-start)
		check(view.ok and view.total==130 and view.truncated and view.rows.size()==128 and view.rows.all(func(row):return row.severity==1),"Exact dense 128 nearest maintained sites displayed; no routes invented")
	check(JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()==before,"Repeated dense frontage query read-only")
	timings.sort();print("CITY_FRONTAGE_BOUNDED_HOST sites=130 displayed=128 day=",day," samples=5 median_us=",timings[2]," max_us=",timings.back()," state=",before)

func _positive_coverage_tests()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Service evidence fixture world")
	var s:=Session.new();check(s.configure(w),"Actual V2 service session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Real 30-person service fixture camp")
	if s.camp==null:return
	s.research.earned=3
	check(s.command({"api":1,"action":"research_unlock","research_id":"medicine_novice"},0).ok,"Real novice medicine research transaction with explicit RP fixture grant")
	var ids:Array=[];var supply:Dictionary={"hazelnut":1200,"rainwater":1200,"plantain_leaf":100}
	for id in ["BLD-000032","BLD-910003"]:
		var d:Dictionary=s.construction.placement_definition(id)
		for stage in d.stages:
			for res in stage.materials:supply[res]=int(supply.get(res,0))+int(stage.materials[res])
		var plan:=place(s,id,750040+ids.size()*40,750040)
		check(plan.ok,"Actual source facility "+id)
		if not plan.ok:printerr(plan);return
		ids.append(str(plan.instance.id));check(s.command({"api":1,"action":"set_crew","instance_id":plan.instance.id,"workers":8},0).ok,"Real assigned building workers")
	for res in supply:check(s.production.credit_external(res,int(supply[res]),"fixture:coverage:"+str(res)),"Finite service supplies")
	var pending:Dictionary=s.planning_coverage(home,"water",0)
	check(pending.ok and pending.sites.size()==1 and pending.cells.any(func(cell):return cell.grade==1),"Unbuilt catchment is explicitly nonoperational, not green")
	var day:=0;var water:Dictionary={};var service:Dictionary={}
	while day<15:
		day+=1;check(_advance(s,day),"Actual completed service/calendar day")
		water=s.planning_coverage(home,"water",day);service=s.planning_coverage(home,"services",day)
		if water.ok and service.ok and water.sites.any(func(row):return row.evidence>0 and row.operational) and service.sites.any(func(row):return row.evidence>0 and row.operational):break
	check(water.ok and water.sites.size()==1 and water.sites[0].operational and int(water.sites[0].evidence)>0 and water.cells.any(func(cell):return cell.grade==3),"Green water cell reflects real finite rainwater, no invented pipe service")
	check(service.ok and service.sites.any(func(row):return row.definition_id=="BLD-910003" and row.operational and row.evidence>0) and service.cells.any(func(cell):return cell.grade==3),"Green care site has actual named staffing")
	if water.ok and not water.sites.is_empty():check(int(water.sites[0].evidence)==int(s.water_service.basins[ids[0]].remaining),"Water cell evidence exactly equals catchment owner remaining")
	if service.ok:check(int(service.summary.supportive_visits_today)==int(s.civic.view().visits_today),"Service visit total exactly matches authoritative daily care record")
	check(s.production.audit().valid and s.water_service.summary().conserved,"Coverage cannot fabricate or consume any real stock")
	print("PLANNING_COVERAGE_EVIDENCE day=",day," basin_units=",water.get("sites",[])," service=",service.get("summary",{}))

func _paid_and_plot_tests()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Second deterministic fixture world")
	var s:=Session.new();check(s.configure(w),"Independent real currency session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Actual 30-survivor opening camp")
	if s.camp==null:return
	check(place(s,"BLD-000001",750025,750025).ok and place(s,"BLD-000002",750038,750032).ok,"Pre-currency source homes are ordinary building records")
	var copied:Dictionary=s.blueprint_copy(w.from_global_meters(750020.2,750020.2),w.from_global_meters(750044.2,750037.2),0)
	check(copied.ok,"Actual camp blueprint clipboard")
	if not copied.ok:return
	var request:Dictionary={"layout":copied.layout,"anchor":w.from_global_meters(750115,750115),"rotation":0}
	# Deliberately accelerate only RP earning in this fixture. Purchase,
	# OriginCoin issuance, income tax, construction price and balance use the
	# same real production owner and verified daily/command transactions.
	s.research.earned=3
	check(s.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},0).ok and s.money.purchase_state().active,"Actual paid cloth currency research")
	check(s.command({"api":1,"action":"set_origincoin_tax","percent":100},0).ok,"Actual public tax policy")
	var q:Dictionary=s.blueprint_quote(request,0)
	check(not q.ok and q.origincoin_price==Coin.building_price(s.construction.definition("BLD-000001"))+Coin.building_price(s.construction.definition("BLD-000002")) and q.origincoin_available==0,"Insufficient public budget rejects full district before any construction")
	check(s.production.credit_external("hazelnut",600,"fixture:blueprint:food") and s.production.credit_external("rainwater",600,"fixture:blueprint:drink"),"Explicit finite camp survival supplies")
	var day:=0
	while day<8 and s.money.public_balance<int(q.origincoin_price):
		day+=1;check(_advance(s,day),"Actual completed workday with tax transfers")
	check(s.money.public_balance>=int(q.origincoin_price) and s.money.audit().valid,"Real earnings fund full OriginCoin quote")
	q=s.blueprint_quote(request,day);check(q.ok,"Public balance now permits quote")
	if q.ok:
		var balance:int=s.money.public_balance;var inventory:Dictionary=s.production.snapshot();var posted:=paste(s,request,q)
		check(posted.ok and posted.origincoin_paid==q.origincoin_price and s.money.public_balance==balance-int(q.origincoin_price) and s.money.audit().valid,"Exact aggregate OriginCoin fee taken once by ordinary per-site commands")
		check(s.production.snapshot()==inventory,"Currency fee does not mint construction materials")
		check(not paste(s,request,q).ok and s.money.public_balance==balance-int(q.origincoin_price),"Replay cannot charge twice")
	# Locked crop blueprint forged with exact valid size must still fail the
	# ordinary live entitlement gate; quote never treats geometry as entitlement.
	var locked:=request.duplicate(true);var d:Dictionary=s.construction.placement_definition("PBL-000115",10,12)
	locked.layout={"schema":1,"width":10,"depth":12,"rows":[{"definition_id":"PBL-000115","x":0,"z":0,"width":10,"depth":12,"orientation_deg":0,"plot_width":10,"plot_depth":12,"material_plan":"standard"}]}
	locked.anchor=w.from_global_meters(750450,750450)
	check(not d.is_empty() and not s.blueprint_quote(locked,day).ok,"Research and era still gate exact adjustable plot geometry")
	var plot:=PlotSession.new(true);check(plot.configure(w),"Explicit Neolithic build-only fixture for variable plots")
	if not plot.ready:return
	plot.construction.require_site_clearance(_clear)
	var point:Array=w.from_global_meters(751025,751025)
	var original:Dictionary=plot.command({"api":1,"action":"place","definition_id":Plots.BARN,"lat":point[0],"lon":point[1],"plot_width":12,"plot_depth":17,"accept_conditional":true},0)
	check(original.ok,"Real 12×17 barn plan")
	if not original.ok:printerr(original);return
	copied=plot.blueprint_copy(w.from_global_meters(751010.2,751010.2),w.from_global_meters(751040.2,751040.2),0)
	check(copied.ok and copied.layout.rows[0].plot_width==12 and copied.layout.rows[0].plot_depth==17,"Adjustable plot dimensions copied, never herd or output state")
	if not copied.ok:return
	request={"layout":copied.layout,"anchor":w.from_global_meters(751125,751125),"rotation":90};q=plot.blueprint_quote(request,0)
	check(q.ok and q.rows[0].tiles.width==17 and q.rows[0].tiles.depth==12 and q.rows[0].plot_width==12 and q.rows[0].plot_depth==17,"Rotated exact plot geometry retains canonical requested sides")
	if q.ok:
		var expected:Dictionary={}
		for stage in plot.construction.placement_definition(Plots.BARN,12,17).stages:
			for res in stage.materials:expected[res]=int(expected.get(res,0))+int(stage.materials[res])
		check(q.materials==expected,"Scaled plot quote uses exact actual materials")
		var posted:=paste(plot,request,q);check(posted.ok and not plot.construction.is_operational(posted.planned_ids[0]),"Pasted barn is an empty unbuilt plan, never duplicates livestock")

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261230),"Actual planar virtual map")
	var s:=Session.new();check(s.configure(w),"Actual full V2 session and research catalog");if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var a:=place(s,"BLD-000001",750025,750025)
	var b:=place(s,"BLD-000002",750038,750032,90)
	check(a.ok and b.ok,"Two actual source building plans, one cardinal rotated")
	if not a.ok or not b.ok:printerr(a);printerr(b);quit(1);return
	var before:=_state(s)
	var copied:Dictionary=s.blueprint_copy(w.from_global_meters(750020.2,750020.2),w.from_global_meters(750044.2,750037.2),0)
	check(copied.ok and copied.count==2 and copied.layout.rows.all(func(r):return r.size()==9 and not r.has("id") and not r.has("crew") and not r.has("status")),"Clipboard contains geometry/material choice only")
	if not copied.ok:printerr(copied);quit(1);return
	var layout:Dictionary=copied.layout
	check(_state(s)==before,"Copy leaves owner and finite stock unchanged")
	check(not s.blueprint_copy(w.from_global_meters(750025,750025),w.from_global_meters(750026,750026),0).ok,"Partial building selection refused")
	check(not s.blueprint_copy(w.from_global_meters(750000,750000),w.from_global_meters(750500,750500),0).ok,"Oversized copy refused")
	check(not s.blueprint_copy(w.from_global_meters(752000,752000),w.from_global_meters(752010,752010),0).ok,"Empty selection refused")
	check(not s.blueprint_copy([INF,0],[0,0],0).ok,"Invalid coordinate refused")
	var target:Array=w.from_global_meters(750120,750120)
	var request:Dictionary={"layout":layout,"anchor":target,"rotation":0}
	var q:Dictionary=s.blueprint_quote(request,0)
	check(q.ok and q.count==2 and q.origincoin_price==0 and q.shortage==q.materials,"Full exact quote before raw material supply, barter free of money")
	if not q.ok:printerr(q);quit(1);return
	var expected:Dictionary={};var labor:=0
	for id in ["BLD-000001","BLD-000002"]:
		for stage in s.construction.definition(id).stages:
			labor+=int(stage.labor_hours)
			for k in stage.materials:expected[k]=int(expected.get(k,0))+int(stage.materials[k])
	check(q.materials==expected and q.labor_hours==labor,"Exact material totals and base labor match existing real definitions")
	check(_state(s)==before,"Read-only quote does not reserve, consume or create resources")
	for angle in [0,90,180,270]:
		request.rotation=angle;q=s.blueprint_quote(request,0)
		check(q.ok and q.rows.size()==2,"Usable quote rotation "+str(angle))
		if q.ok:
			for i in q.rows.size():
				var row:Dictionary=q.rows[i];var original:Dictionary=layout.rows[i]
				check(row.orientation_deg==posmod(int(original.orientation_deg)+angle,360),"Orientation retained under district rotation")
				check(row.tiles.width==(original.depth if angle in [90,270] else original.width) and row.tiles.depth==(original.width if angle in [90,270] else original.depth),"Exact rotated tile bounds")
				check(row.width_m==row.tiles.width and row.depth_m==row.tiles.depth and row.lat is float,"Trusted footprint outline geometry")
	var stale:=q.duplicate(true)
	var resource:String=expected.keys()[0];check(s.production.credit_external(resource,1,"fixture:blueprint:stale"),"Finite stock changes after review")
	check(not paste(s,request,stale).ok and s.construction.instance_count()==2,"Changed material inventory invalidates review token")
	q=s.blueprint_quote(request,0);var stock_before:Dictionary=s.production.snapshot()
	var result:=paste(s,request,q)
	check(result.ok and result.planned_ids.size()==2 and s.construction.instance_count()==4,"Paste creates two ordinary planned construction records")
	if not result.ok:printerr(result);quit(1);return
	check(s.production.snapshot()==stock_before and s.production.audit().valid,"Pasted plans neither duplicate nor magically complete stock")
	for i in result.planned_ids.size():
		var row:Dictionary=s.construction.get_instance(result.planned_ids[i]);check(row.status=="planned" and row.tiles==q.rows[i].tiles and row.orientation_deg==q.rows[i].orientation_deg and row.stage_labor==0 and str(row.receipt).is_empty(),"Exact new geometry and no copied work history")
	check(s.construction.get_instance(a.instance.id)==a.instance and s.construction.get_instance(b.instance.id)==b.instance,"Original source records untouched")
	check(not paste(s,request,q).ok and s.construction.instance_count()==4,"Replay cannot duplicate or overwrite sites")
	check(not s.blueprint_quote(request,0).ok,"Occupied destination blocked during review")
	request.anchor=w.from_global_meters(.1,.1);check(not s.blueprint_quote(request,0).ok,"Destination crossing the world edge refused")
	request.anchor=w.from_global_meters(750220,750220)
	var valid:Dictionary=request.duplicate(true);request.layout.rows[0].width+=1
	check(not s.blueprint_quote(request,0).ok,"Tampered footprint width refused")
	request=valid.duplicate(true);request.layout.rows[1].x=request.layout.rows[0].x;request.layout.rows[1].z=request.layout.rows[0].z
	check(not s.blueprint_quote(request,0).ok,"Overlapping template rows refused")
	request=valid.duplicate(true);request.layout.rows[0].plot_width=10
	check(not s.blueprint_quote(request,0).ok,"Fixed building cannot smuggle plot width")
	request=valid.duplicate(true);request.rotation=45
	check(not s.blueprint_quote(request,0).ok,"Non-cardinal rotation refused")
	request=valid.duplicate(true);w.flooded=true
	check(not s.blueprint_quote(request,0).ok,"New wet terrain blocks the actual planned footprint")
	w.flooded=false;w.conditional=true;q=s.blueprint_quote(request,0)
	check(q.ok and q.conditional and not paste(s,request,q).ok,"Conditional sites require explicit confirmation")
	result=paste(s,request,q,true);check(result.ok and result.planned_ids.size()==2,"Explicitly accepted conditional site still pays normal requirements")
	w.conditional=false
	request.anchor=w.from_global_meters(750320,750320);q=s.blueprint_quote(request,0)
	var calls:=[0];s.construction.require_site_clearance(func(_lat,_lon,_width,_depth,_day):
		calls[0]+=1
		if calls[0]>=4:return {"ok":true,"clear":false,"reason":"Late obstruction appeared","obstruction_count":1,"obstructions":[]}
		return _clear(0,0,0,0,0))
	# Quote token must match the same clear assessment; only the second
	# ordinary placement gets a late new obstruction in this fixture.
	var count_before:int=s.construction.instance_count();result=paste(s,request,q)
	check(not result.ok and result.get("partial",false) and result.planned_ids.size()==1 and s.construction.instance_count()==count_before+1,"Late authority failure stops explicitly with accurate partial IDs")
	s.construction.require_site_clearance(_clear)
	check(s.production.audit().valid,"Finite stock remains conserved after partial result")
	# Exact ordinary owner save/restore after a pasted district, no new schema.
	var raw:Dictionary=JSON.parse_string(JSON.stringify(s.construction.snapshot()));var stock_raw:Dictionary=JSON.parse_string(JSON.stringify(s.production.snapshot()))
	var restored_stock:=Stock.new(s.catalog);check(restored_stock.restore(stock_raw),"Normal stock snapshot restored")
	var restored:=Owner.new();check(restored.configure(w,restored_stock,s.definitions,0,2) and restored.restore(raw),"Normal construction snapshot restored with pasted records")
	check(JSON.stringify(restored.snapshot(),"",true,true)==JSON.stringify(s.construction.snapshot(),"",true,true),"All pasted tile IDs and receipts round-trip identically")
	# Four overlay layers from the same owner; no staff/stock may be invented.
	before=_state(s)
	for mode in ["water","hygiene","services","bottlenecks","routes","frontage"]:
		var data:Dictionary=s.planning_coverage(w.from_global_meters(750120,750120),mode,0)
		check(data.ok and data.cells.size()==81 and data.grid_size==9 and data.cell_m==40,"Bounded on-demand planning grid: "+mode)
		if not data.ok:continue
		check(data.cells.all(func(cell):return cell.grade>=0 and cell.grade<=3),"All legend grades in supported range")
		if mode=="bottlenecks":check(data.sites.size()>0 and data.cells.any(func(cell):return cell.grade==3) and data.summary.total_shortage_ids>0,"Actual unowned material shortages shown red")
		else:check(data.cells.all(func(cell):return cell.grade==0),"No fabricated service or water coverage")
	check(_state(s)==before,"Coverage is strictly read-only")
	var edge:Dictionary=s.planning_coverage(w.from_global_meters(.1,.1),"water",0);check(edge.ok and edge.cells.any(func(cell):return cell.outside),"Map-edge cells explicitly marked outside")
	check(not s.planning_coverage([INF,0],"water",0).ok and not s.planning_coverage(target,"unsupported",0).ok,"Malformed overlay query rejected")
	# Actual touch panel uses current owner and camera point, no fabricated UI
	# command or simulated confirmation.
	var camera:Array=[w.from_global_meters(750020.2,750020.2)];var session_ref:Array=[s]
	root.size=Vector2i(640,320);await process_frame
	var canvas:=Control.new();canvas.size=Vector2(640,320);root.add_child(canvas)
	var panel:=PlanningPanel.new();canvas.add_child(panel);panel.configure(func():return session_ref[0],func():return camera[0])
	panel.layout_for_viewport(canvas.size);panel.open_for_world();await process_frame
	print("PANEL_LAYOUT pos=",panel.position," size=",panel.size," minimum=",panel.get_combined_minimum_size())
	check(panel.position.x>=0 and panel.position.y>=0 and panel.position.x+panel.size.x<=640 and panel.position.y+panel.size.y<=320,"Compact mobile panel stays within 640×320")
	check(panel._copy_first.custom_minimum_size.y>=48 and panel._confirm.custom_minimum_size.y>=48,"Touch target height at least 48")
	panel._capture_first();camera[0]=w.from_global_meters(750044.2,750037.2);panel._capture_second()
	check(panel._layout.rows.size()==2 and not panel._review.disabled,"Touch panel copies actual district at camera corners")
	camera[0]=w.from_global_meters(750450,750450);panel._review_destination();check(panel._quote.ok,"Touch panel reviews actual destination")
	panel._change_rotation();check(panel._quote.is_empty() and panel._confirm.disabled,"Rotating invalidates stale review")
	panel._review_destination();check(panel._quote.ok,"Touch panel rotated review actual quote")
	panel._confirm_paste();check(panel._quote.is_empty() and panel._bill.text.begins_with("Accepted:"),"Touch panel dispatches real ordinary placement")
	panel._refresh_overlay();check(panel._overlay_cells.size()==81,"Actual rendered compact coverage grid")
	session_ref[0]=null;panel._sync_owner();check(panel._layout.is_empty() and panel._confirm.disabled,"Changing owner clears foreign clipboard and quote")
	panel.close_panel();check(not panel.visible,"Planning UI closes without building mutation")
	panel.queue_free();await process_frame
	_paid_and_plot_tests()
	_positive_coverage_tests()
	_thermal_coverage_test()
	_shade_coverage_test()
	_housing_inspection_test()
	_route_coverage_test()
	_frontage_coverage_test()
	_frontage_dense_test()
	_hygiene_coverage_test()
	_bounded_capacity_test()
	_maintenance_backlog_test()
	_maintenance_dense_test()
	print("CITY_BLUEPRINT_PLANNING_QA checks=%d failures=%d plans=%d state_hash=%s"%[checks,failures,s.construction.instance_count(),_state(s)])
	quit(1 if failures else 0)


func _maintenance_backlog_test()->void:
	# Actual V2 session repair and named work, on a declared finite stock
	# fixture; no production or population owner bypass.
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Maintenance V2 fixture")
	var s:=Session.new();check(s.configure(w),"Actual maintenance session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var home:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(home[0],home[1]),"Actual thirty-person maintenance camp")
	if s.camp==null:return
	var specs:Array=[[Routes.ID,750080,750120],["BLD-000001",750100,750120],["BLD-000001",750120,750120],["BLD-000001",750140,750120]]
	var ids:Array=[];var bill:Dictionary={"hazelnut":1200,"rainwater":1200}
	for spec in specs:
		var plan:=place(s,spec[0],spec[1],spec[2])
		check(plan.ok,"Ordinary maintenance fixture site planned")
		if not plan.ok:return
		var id:String=str(plan.instance.id);ids.append(id)
		if ids.size()==4:
			check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":0},0).ok,"Leave one actual project unfinished")
			continue
		check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":4},0).ok,"Actual requested construction shifts")
		var d:Dictionary=s.construction.definition(spec[0])
		for stage in d.stages:
			for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])
	for res in bill:check(s.production.credit_external(res,int(bill[res]),"fixture:maintenance:"+str(res)),"Explicit finite material and rations")
	var before:=_state(s)
	check(s.construction.maintenance_backlog().ok and s.construction.maintenance_backlog().rows.is_empty(),"Unfinished projects never appear as worn buildings")
	check(_state(s)==before,"Read-only empty backlog")
	var day:=0
	while day<15 and not ids.slice(0,3).all(func(id):return s.construction.structurally_ready(id)):
		day+=1;check(_advance(s,day),"Actual named construction calendar")
	check(ids.slice(0,3).all(func(id):return s.construction.structurally_ready(id)) and not s.construction.structurally_ready(ids[3]),"Three paid completed sites and one genuinely unfinished project")
	if not ids.slice(0,3).all(func(id):return s.construction.structurally_ready(id)):return
	day+=1;check(_advance(s,day),"Ordinary wear without automatic repair")
	var route_id:String=ids[0];var owner=s.construction
	var report:Dictionary=owner.maintenance_backlog()
	check(report.ok and report.total==3 and report.rows.size()==3 and report.rows[0].condition<=report.rows[1].condition and report.rows[1].condition<=report.rows[2].condition,"Actual worn condition ordered lowest first")
	check(owner.maintenance_backlog(5000).rows.is_empty() and not owner.maintenance_backlog(0).ok,"Real threshold filter rejects invalid or inapplicable conditions")
	var initial:Dictionary=owner.maintenance_repair_quote(route_id)
	check(initial.ok and initial.materials=={"river_gravel":2} and initial.missing=={"river_gravel":2} and initial.labor_hours==8 and initial.initial_requested_workers==1 and not initial.workers_guaranteed and initial.suspends_operation,"Exact maintenance quote flags missing stock and only requested crew, no guarantee")
	var commands:Array=[]
	var panel=preload("res://game/scripts/construction_panel.gd").new();root.add_child(panel)
	panel.size=Vector2(300,300);panel.set_mobile_touch_style(48,14)
	check(panel.bind(owner,s.production,func():return s.context(home[0],home[1]),func(raw):commands.append(raw.duplicate(true));return s.command(raw,day)),"Actual Projects panel maintenance binding")
	panel._switch_tab(1);panel.show();panel.refresh()
	before=_state(s);panel._maintenance_open.pressed.emit()
	check(panel._maintenance_box.visible and panel._maintenance_report.rows==report.rows and panel._maintenance_info.text.contains("lowest condition first"),"On-demand actual bounded maintenance UI report")
	panel._maintenance_filter.select(3);panel._maintenance_filter.item_selected.emit(3)
	check(panel._maintenance_report.rows.is_empty() and panel._maintenance_select.disabled,"Actual maintenance condition filter")
	panel._maintenance_filter.select(0);panel._maintenance_filter.item_selected.emit(0)
	var route_index:int=panel._maintenance_report.rows.map(func(row):return str(row.id)).find(route_id)
	check(route_index>=0,"Actual worn route selectable in backlog")
	if route_index<0:panel.queue_free();return
	panel._maintenance_picker.select(route_index);panel._maintenance_picker.item_selected.emit(route_index);panel._maintenance_select.pressed.emit()
	check(panel._current_instance==route_id and _state(s)==before and commands.is_empty(),"Backlog selection changes no owner state")
	panel._repair.pressed.emit()
	check(panel._repair_ticket==initial and panel._repair.text=="Confirm repair" and panel._repair_info.text.contains("Missing:") and panel._repair_info.text.contains("not guaranteed") and panel._repair_info.text.contains("suspends operation") and _state(s)==before and commands.is_empty(),"Explicit exact repair review before any operation suspension")
	check(s.production.credit_external("river_gravel",2,"fixture:maintenance:repair-stock"),"Finite actual repair stock becomes available")
	before=_state(s);panel._repair.pressed.emit()
	check(panel._repair_ticket.is_empty() and panel._repair_info.text.contains("conditions changed") and owner.is_operational(route_id) and _state(s)==before and commands.is_empty(),"Changed stock rejects stale reviewed repair without dispatch")
	panel._repair.pressed.emit()
	check(not panel._repair_ticket.is_empty() and panel._repair_ticket.missing.is_empty(),"Fresh owner review sees exact available material")
	var stock_before:Dictionary=s.production.inventory_snapshot()
	panel._repair.pressed.emit()
	check(commands.size()==1 and commands[0].action=="repair" and owner.get_instance(route_id).status=="repairing" and not owner.is_operational(route_id) and s.production.inventory_snapshot()==stock_before,"Explicit existing repair request suspends operation, no material consumed by click")
	panel._repair.pressed.emit()
	check(commands.size()==1 and owner.get_instance(route_id).repair_serial==1,"Repeated confirmation cannot duplicate repair")
	var while_repair:Dictionary=owner.maintenance_backlog()
	check(while_repair.rows.all(func(row):return row.id!=route_id) and while_repair.total==2,"Active repair absent from worn completed backlog")
	day+=1;check(_advance(s,day),"Actual willing builder and elapsed maintenance work")
	var worked:Dictionary=s.careers.snapshot().shifts
	check(owner.is_operational(route_id) and owner.get_instance(route_id).repair_log.size()==1 and s.production.reservation("build:"+route_id+":repair:1").status=="consumed" and s.production.available("river_gravel")==0 and worked.values().any(func(row):return row.role=="builder" and row.station==route_id) and s.production.audit().valid,"Ordinary named paid repair completes with exact consumed receipt")
	panel.hide();panel.queue_free()
	print("CITY_MAINTENANCE_REVIEW_EVIDENCE day=",day," repaired=",route_id," stock=",s.production.available("river_gravel")," state=",_state(s))

func _maintenance_dense_test()->void:
	# Standalone construction-owner fixture: all 20 shelters are actual paid
	# stages. No population simulation or invented operational state.
	var w:=FlatWorld.new();check(w.configure_virtual(20261233),"Dense maintenance fixture V2")
	var s:=Session.new();check(s.configure(w),"Actual authored catalog")
	if not s.ready:return
	var stock:=Stock.new(s.catalog);var owner:=Owner.new()
	check(owner.configure(w,stock,s.definitions,0,16),"Bounded independent construction crew capacity")
	owner.require_site_clearance(_clear)
	var d:Dictionary=owner.definition("BLD-000001");var materials:Dictionary={}
	for stage in d.stages:
		for res in stage.materials:materials[res]=int(materials.get(res,0))+int(stage.materials[res])*20
	for res in materials:check(stock.credit_external(res,int(materials[res]),"fixture:dense-maintenance:"+str(res)),"Exact finite dense construction stock")
	var ids:Array=[]
	for i in 20:
		var location:Array=w.from_global_meters(750500+(i%10)*6,750500+floori(float(i)/10)*5)
		var planned:Dictionary=owner.place("BLD-000001",location[0],location[1],0,Session.TECHS,true,"Stone Age")
		check(planned.ok,"Actual dense worn shelter plan")
		if not planned.ok:return
		ids.append(str(planned.instance.id))
	var day:=0
	while day<10 and not ids.all(func(id):return owner.structurally_ready(id)):
		var available:int=owner.workforce_snapshot().available
		for id in ids:
			if available<=0:break
			var row:Dictionary=owner.get_instance(id)
			if row.status in ["planned","building"] and int(row.crew)==0 and owner.set_crew(id,1).ok:available-=1
		day+=1
		var settled:=false
		for attempt in 100:
			var tick:Dictionary=owner.advance_budget(day,1000)
			if not tick.ok:break
			if not tick.pending:settled=true;break
		check(settled,"Actual bounded dense construction day")
		if not settled:return
	check(ids.all(func(id):return owner.structurally_ready(id)),"All 20 paid shelters completed")
	# Real deterministic wear only; this is intentionally not a survival
	# simulation. Even a below-threshold building never auto-repairs.
	var done:=false
	for attempt in 100:
		var tick:Dictionary=owner.advance_budget(500,1000)
		if not tick.ok:break
		if not tick.pending:done=true;break
	check(done and ids.all(func(id):return owner.get_instance(id).status=="complete" and int(owner.get_instance(id).repair_serial)==0),"500 actual wear days never trigger automatic service suspension")
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()
	var report:Dictionary=owner.maintenance_backlog(5000)
	check(report.ok and report.total==20 and report.rows.size()==16 and report.truncated and report.below_operation_condition==20,"Bounded lowest 16 of 20 actually worn and below-threshold structures")
	for i in range(1,report.rows.size()):
		var a:Dictionary=report.rows[i-1];var b:Dictionary=report.rows[i]
		check(int(a.condition)<int(b.condition) or (a.condition==b.condition and str(a.id)<str(b.id)),"Stable exact condition and ID order")
	check(JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true).sha256_text()==before and stock.audit().valid,"Dense maintenance inspection no state change")
	var spare:Array=w.from_global_meters(750650,750650)
	var new_plan:Dictionary=owner.place("BLD-000001",spare[0],spare[1],500,Session.TECHS,true,"Stone Age")
	check(new_plan.ok and owner.set_crew(str(new_plan.instance.id),16).ok,"Ordinary existing project holds all requested crew capacity")
	var quote:Dictionary=owner.maintenance_repair_quote(str(report.rows[0].id))
	check(quote.ok and quote.initial_requested_workers==0 and quote.available_requested_slots==0 and not quote.workers_guaranteed and not quote.missing.is_empty(),"No free crew or materials still reported as a request only, never ready work")
	print("CITY_MAINTENANCE_BOUNDED_EVIDENCE total=",report.total," displayed=",report.rows.size()," below=",report.below_operation_condition," state=",before)


func _thermal_coverage_test()->void:
	# Declared controlled temperature and finite materials only. The actual
	# independent session, paid construction and daily thermal owner decide
	# the service receipts; the overlay never grants or consumes anything.
	var w:=ThermalWorld.new();check(w.configure_virtual(20261231),"Controlled cold V2 map fixture")
	var s:=Session.new();check(s.configure(w),"Actual thermal-overlay city session")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty-person thermal camp")
	if s.camp==null:return
	var spec:Dictionary=Thermal.spec(Thermal.HEAT_ID)
	var d:Dictionary=s.construction.placement_definition(Thermal.HEAT_ID)
	var bill:Dictionary={"hazelnut":1500,"rainwater":1500}
	for stage in d.stages:
		for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])
	for res in bill:check(s.production.credit_external(res,int(bill[res]),"fixture:thermal-overlay:"+str(res)),"Actual finite materials and rations")
	var plan:=place(s,Thermal.HEAT_ID,750008,750000)
	check(plan.ok,"Actual starter hearth near camp")
	if not plan.ok:printerr(plan);return
	var id:String=str(plan.instance.id);var point:Array=[float(plan.instance.lat),float(plan.instance.lon)]
	check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":4},0).ok,"Actual construction worker request")
	var before:=JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()
	var pending:Dictionary=s.planning_coverage(point,"heat",0)
	check(pending.ok and pending.cell_m==8.0 and pending.cells.size()==81 and pending.sites.size()==1 and pending.summary.planned_or_blocked==1 and pending.cells[40].grade==1,"Planned hearth registers red exact local radius")
	if not pending.ok:printerr(pending);return
	check(pending.sites[0].thermal==s.survival.thermal.coverage_site(id,0),"Exact authoritative planned service projection")
	check(pending.cells[40].sites==1 and pending.cells[42].grade==0 and pending.cells[40].grade!=3,"8m grid samples actual 12m radius, not a generic 160m range")
	check(JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()==before,"Thermal inspection consumes no stock or calendar")
	var empty_cooling:Dictionary=s.planning_coverage(point,"cool",0)
	check(empty_cooling.ok and empty_cooling.sites.is_empty() and empty_cooling.cells.all(func(cell):return cell.grade==0),"Heating sites never paint a fictional cooling service")
	var day:=0
	while day<15 and not s.construction.is_operational(id):
		day+=1;check(_advance(s,day),"Actual named construction calendar without fuel")
	var inactive:Dictionary=s.planning_coverage(point,"heat",day)
	check(s.construction.is_operational(id) and inactive.ok and inactive.summary.inactive_today==1 and inactive.cells[40].grade==2 and not inactive.sites[0].thermal.active and not inactive.sites[0].thermal.funded,"Built hearth without fuel is amber, not green")
	if not s.construction.is_operational(id):return
	check(s.production.credit_external(Thermal.FUEL,3,"fixture:thermal-overlay:finite-fuel"),"Explicit three-unit owned fuel stock")
	day+=1;check(_advance(s,day),"Actual completed funded thermal day")
	var active:Dictionary=s.planning_coverage(point,"heat",day)
	check(active.ok and active.summary.active_today==1 and active.cells[40].grade==3 and active.sites[0].thermal.served>0 and active.sites[0].thermal.served<=spec.capacity and active.sites[0].thermal.funded,"Green exact daily funded real-recipient service, capacity remains bounded")
	if not active.ok or active.sites.is_empty():return
	check(active.sites[0].thermal==s.survival.thermal.coverage_site(id,day) and s.production.available(Thermal.FUEL)==2 and s.production.audit().valid,"Actual owner coverage matches spent single fuel and conservation")
	var edge:Array=w.geodesic(point[0],point[1],float(spec.radius_m)+1.0,0)
	check(s.planning_coverage(edge,"heat",day).cells[40].grade==0,"Cell center just outside actual radius is gray even when service active")
	before=JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()
	for i in 5:check(s.planning_coverage(point,"heat",day)==active,"Repeated local thermal inspection is deterministic")
	check(JSON.stringify([s.production.snapshot(),s.construction.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()==before,"Repeated active thermal inspection read-only")
	day+=1;check(_advance(s,day),"Actual next completed operation wear day")
	var current:Dictionary=s.planning_coverage(point,"heat",day)
	check(not s.planning_coverage(point,"heat",day-1).ok,"Stale calendar overlay rejected")
	var repair:Dictionary=s.command({"api":1,"action":"repair","instance_id":id},day)
	check(repair.ok,"Ordinary explicit hearth repair request")
	var blocked:Dictionary=s.planning_coverage(point,"heat",day)
	check(current.ok and current.summary.active_today==1 and blocked.ok and blocked.summary.planned_or_blocked==1 and blocked.cells[40].grade==1 and not blocked.sites[0].thermal.active,"Real same-day operation suspension removes active radius despite earlier receipt")
	print("CITY_THERMAL_OVERLAY_EVIDENCE day=",day," radius_m=",spec.radius_m," served=",active.sites[0].thermal.served," fuel_after_first_service=2 state=",before)


func _shade_coverage_test()->void:
	var w:=ThermalWorld.new();w.temperature=20.0
	check(w.configure_virtual(20261232),"Controlled dry V2 shade fixture")
	# Explicit Neolithic entitlement with actual ordinary researched civic gate.
	var s:=PlotSession.new();check(s.configure(w),"Actual voluntary shade coverage city")
	if not s.ready:return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty-person shade settlement")
	if s.camp==null:return
	s.research.earned=100
	var gate:String=s.construction.research_family(Thermal.SHADE_ID)
	check(not gate.is_empty() and _fixture_buy(s.research,gate,1),"Actual ordered purchase of meeting shelter research in entitlement fixture")
	var d:Dictionary=s.construction.placement_definition(Thermal.SHADE_ID)
	var bill:Dictionary={"hazelnut":2200,"rainwater":2200}
	for stage in d.stages:
		for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])
	for res in bill:check(s.production.credit_external(res,int(bill[res]),"fixture:shade-overlay:"+str(res)),"Actual finite shade construction materials")
	var plan:=place(s,Thermal.SHADE_ID,750024,750000)
	check(plan.ok,"Actual researched meeting shelter plan")
	if not plan.ok:printerr(plan);return
	var id:String=str(plan.instance.id);var point:Array=[float(plan.instance.lat),float(plan.instance.lon)]
	check(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":8},0).ok,"Actual requested shade construction workforce")
	var pending:Dictionary=s.planning_coverage(point,"cool",0)
	check(pending.ok and pending.sites.size()==1 and pending.summary.planned_or_blocked==1 and pending.cells[40].grade==1 and pending.cells[41].grade==0,"Planned passive shade's exact six metre radius is red; neighbouring 8m sample is outside")
	var day:=0
	while day<30 and not s.construction.is_operational(id):
		day+=1;check(_advance(s,day),"Actual paid meeting hall construction day")
	if not s.construction.is_operational(id):check(false,"Actual paid shade hall completes");return
	var comfort:Dictionary=s.planning_coverage(point,"cool",day)
	check(comfort.ok and comfort.summary.inactive_today==1 and comfort.cells[40].grade==2,"Comfortable weather does not mint active shade effect")
	w.temperature=30.0;day+=1
	check(_advance(s,day),"Actual completed hot day and voluntary leisure visits")
	var active:Dictionary=s.planning_coverage(point,"cool",day)
	var visitors:Array=s.leisure.view().visits_today
	check(active.ok and active.summary.active_today==1 and active.cells[40].grade==3 and active.cells[41].grade==0 and not visitors.is_empty() and active.sites[0].thermal.active and not active.sites[0].thermal.funded and active.sites[0].thermal.served==visitors.size(),"Actual named shade visitors produce green only inside real range; passive no fuel")
	if not active.ok or active.sites.is_empty():return
	check(active.sites[0].thermal==s.survival.thermal.coverage_site(id,day) and s.production.available(Thermal.FUEL)==0 and s.production.audit().valid,"Actual cooling projection uses existing owner; no invented electricity or funding")
	check(s.planning_coverage(point,"heat",day).sites.is_empty(),"Shade sites never advertise heating")
	print("CITY_SHADE_OVERLAY_EVIDENCE day=",day," radius_m=",active.sites[0].thermal.radius_m," visitors=",visitors.size())


func _housing_inspection_test()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Controlled V2 housing inspection fixture")
	var s:=Session.new();check(s.configure(w),"Actual housing and survival owners")
	if not s.ready:return
	# All 50 existing authored V1 cards must be real finite shelter plans
	# and all others are counted by actual owner role, not their names.
	var v1:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_core_manifest.json"))
	var cards:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/v1_build_card_index.json"))
	var seen:Dictionary={};var era_counts:Dictionary={}
	check(v1.housing_cards.size()==50,"Exact 50 authored V1 housing cards")
	for id in v1.housing_cards:
		var d:Dictionary=s.construction.definition(str(id))
		check(not seen.has(id) and d.get("role")=="shelter" and int(d.get("capacity",0))>0 and Classifier.building(d,s.catalog,s.construction).status=="playable" and cards.cards.get(id,{}).get("kind")=="authored_render","Unique actual authored playable V1 housing card "+str(id))
		seen[id]=true
		if not d.is_empty():era_counts[str(d.era)]=int(era_counts.get(str(d.era),0))+1
	var house_defs:Array=s.construction.definitions().filter(func(d):return d.role=="shelter")
	check(house_defs.size()>=50 and house_defs.all(func(d):return Classifier.building(d,s.catalog,s.construction).status=="playable" and int(d.capacity)>0),"All actual current shelter owner definitions are playable finite capacity homes")
	print("CITY_HOUSING_CATALOG_EVIDENCE authored_cards=",seen.size()," era_mix=",era_counts," actual_shelter_definitions=",house_defs.size())
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty-person housing inspection camp")
	if s.camp==null:return
	var specs:=[["BLD-000003",750040,750040],["BLD-000002",750120,750040],["BLD-000001",752200,750040],["BLD-000031",750080,750080]]
	var ids:Array=[];var bill:Dictionary={"hazelnut":1600,"rainwater":1600}
	for i in specs.size():
		var spec:Array=specs[i];var planned:Dictionary=place(s,str(spec[0]),float(spec[1]),float(spec[2]))
		check(planned.ok,"Actual ordinary housing/control site planned "+str(spec))
		if not planned.ok:printerr(planned);return
		ids.append(str(planned.instance.id))
		if i==1 or i==3:
			check(s.command({"api":1,"action":"set_crew","instance_id":planned.instance.id,"workers":0},0).ok,"Actual deliberately untouched plan")
			continue
		check(s.command({"api":1,"action":"set_crew","instance_id":planned.instance.id,"workers":4},0).ok,"Actual requested workers for paid local/distant shelters")
		var definition:Dictionary=s.construction.definition(str(spec[0]))
		for stage in definition.stages:
			for res in stage.materials:bill[res]=int(bill.get(res,0))+int(stage.materials[res])
	for res in bill:check(s.production.credit_external(res,int(bill[res]),"fixture:housing-inspection:"+str(res)),"Exact finite shelter materials and rations")
	var home_record:Dictionary=s.construction.get_instance(ids[0])
	var point:Array=[home_record.lat,home_record.lon]
	var pending:Dictionary=s.planning_coverage(point,"housing",0)
	check(pending.ok and pending.cell_m==40.0 and pending.sites.size()==2 and pending.cells[40].grade==1 and pending.summary.counted_shelter_beds==0 and pending.summary.current_bed_shortage==30 and pending.summary.daily_location_observations==0,"Actual local planned houses red and no invented occupants or beds")
	if not pending.ok:printerr(pending);return
	check(pending.sites.all(func(row):return row.definition_id!="BLD-000031" and int(row.housing.observed)==0),"Nonhousing hearth never painted; no day-zero observation")
	var day:=0
	while day<20 and not (s.construction.is_operational(ids[0]) and s.construction.is_operational(ids[2])):
		day+=1;check(_advance(s,day),"Actual named paid housing calendar")
	check(s.construction.is_operational(ids[0]) and s.construction.is_operational(ids[2]) and not s.construction.is_operational(ids[1]),"Two actually paid shelters, one unfinished")
	if not s.construction.is_operational(ids[0]) or not s.construction.is_operational(ids[2]):return
	day+=1;check(_advance(s,day),"Completed day housing observations after construction")
	var before:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()
	var data:Dictionary=s.planning_coverage(point,"housing",day)
	check(data.ok and data.sites.size()==2 and data.cells[40].grade==3 and data.summary.counted_shelter_beds==4 and data.summary.current_bed_shortage==26 and data.summary.daily_sheltered==4,"Actual eligible four-bed shelter and current city deficit")
	if not data.ok:return
	var local:Array=data.sites.filter(func(row):return row.id==ids[0])
	if local.size()!=1:check(false,"Exact local house row");return
	var home:Dictionary=local[0].housing
	check(home.eligible and home.operational and home.capacity==4 and home.tiles==home_record.tiles and home.condition==s.construction.get_instance(ids[0]).condition,"Exact actual owner capacity, condition and occupied tile envelope")
	var expected_names:Array=[];var feels:Dictionary={"cold":0,"comfortable":0,"hot":0}
	for id in s.survival.states:
		if int(s.survival.states[id].death_day)>=0:continue
		var observation:Dictionary=s.survival.thermal_status(str(id))
		if int(observation.get("day",-1))==day and observation.get("location_kind")=="shelter" and observation.get("location_id")==ids[0]:
			expected_names.append(str(s.survival.resident_profile(str(id)).display_name))
			feels[str(observation.feels)]=int(feels[str(observation.feels)])+1
	expected_names.sort()
	check(not expected_names.is_empty() and home.observed==expected_names.size() and home.observed_names==expected_names and home.cold==feels.cold and home.comfortable==feels.comfortable and home.hot==feels.hot,"At-home names and comfort exactly match latest actual living thermal observations, not fabricated occupants")
	var remote:Dictionary=s.construction.get_instance(ids[2]);var far:Array=[remote.lat,remote.lon]
	var distant:Dictionary=s.planning_coverage(far,"housing",day)
	check(distant.ok and distant.sites.size()==1 and distant.cells[40].grade==2 and distant.sites[0].housing.operational and not distant.sites[0].housing.eligible and distant.sites[0].housing.observed==0 and distant.summary.counted_shelter_beds==4,"Paid distant two-bed home is amber outside actual camp radius and adds no city beds")
	check(s.survival.housing_inspection(day,[ids[3]]).is_empty() and s.survival.housing_inspection(day,[ids[0],ids[0]]).is_empty() and not s.planning_coverage(point,"housing",day-1).ok,"Nonhousing, duplicate and stale owner queries rejected")
	for i in 5:check(s.planning_coverage(point,"housing",day)==data,"Deterministic repeated actual housing inspection")
	check(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.survival.snapshot()],"",true,true).sha256_text()==before,"Housing inspector does not allocate inhabitants, change stock or persist extra state")
	var repair:Dictionary=s.command({"api":1,"action":"repair","instance_id":ids[0]},day)
	check(repair.ok,"Ordinary explicit paid home repair request")
	var suspended:Dictionary=s.planning_coverage(point,"housing",day)
	check(suspended.ok and suspended.cells[40].grade==1 and suspended.summary.counted_shelter_beds==0 and suspended.summary.current_bed_shortage==30 and suspended.summary.daily_sheltered==4,"Repair immediately closes currently counted beds without erasing the earlier daily observation")
	check(s.production.audit().valid,"Housing inspection and actual repair conserve production")
	print("CITY_HOUSING_INSPECTION_EVIDENCE day=",day," counted_beds=",data.summary.counted_shelter_beds," shortage=",data.summary.current_bed_shortage," at_home=",home.observed," observed_names=",home.observed_names," repaired_beds=",suspended.summary.counted_shelter_beds," state=",before)
