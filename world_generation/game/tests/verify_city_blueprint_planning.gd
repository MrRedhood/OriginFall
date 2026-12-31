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
class FlatWorld extends World:
	var conditional:=false
	var flooded:=false
	func assess_site(_lat:float,_lon:float,_footprint_m:float,_day:int=0)->Dictionary:
		return {"result":"prohibited" if flooded else "conditional" if conditional else "suitable","slope_degrees":0.0,"submerged":flooded,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":["damp ground"] if conditional else []}
	func sample(_lat:float,_lon:float,_day:int=0)->Dictionary:
		return {"height":10.0,"water_height":10.0,"water":"lake" if flooded else "none","soil_moisture":.4,"biome":4,"climate":{"rain_mm_day":4.0,"precipitation_mm_day":4.0,"freeze":false,"humidity":.5,"temperature_c":18.0},"soil_type":"loam","landform":"plain","freshwater_distance_m":100.0}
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
	for mode in ["water","hygiene","services","bottlenecks","routes"]:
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
	_route_coverage_test()
	_hygiene_coverage_test()
	_bounded_capacity_test()
	print("CITY_BLUEPRINT_PLANNING_QA checks=%d failures=%d plans=%d state_hash=%s"%[checks,failures,s.construction.instance_count(),_state(s)])
	quit(1 if failures else 0)
