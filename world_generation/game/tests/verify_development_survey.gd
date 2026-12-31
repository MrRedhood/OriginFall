extends "res://game/tests/verify_city_blueprint_planning.gd"
## Real stock-funded construction and deterministic local survey. Flat terrain
## fixture isolates actual road and service state; an independent real seeded
## world below compares all cells to the unmodified geography owner.
const Coverage=preload("res://game/scripts/city_planning_coverage.gd")
const Overlay=preload("res://game/scripts/city_planning_coverage_mesh.gd")

func run()->void:
	var w:=FlatWorld.new()
	check(w.configure_virtual(20261231),"Deterministic terrain fixture")
	var s:=Session.new()
	check(s.configure(w),"Actual V2 city owner")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(camp[0],camp[1]),"Actual thirty-person camp")
	if s.camp==null:quit(1);return
	var supply:Dictionary={"hazelnut":1200,"rainwater":1200}
	var ids:Array=[]
	for spec in [[Routes.ID,750040,750040],[Water.BASIN_TYPE,750100,750040]]:
		var def:Dictionary=s.construction.placement_definition(spec[0])
		for stage in def.stages:
			for res in stage.materials:supply[res]=int(supply.get(res,0))+int(stage.materials[res])
		var q:=place(s,spec[0],spec[1],spec[2])
		check(q.ok,"Actual paid-plan "+str(spec[0]))
		if not q.ok:s.close_site_clearance();quit(1);return
		ids.append(str(q.instance.id))
		check(s.command({"api":1,"action":"set_crew","instance_id":q.instance.id,"workers":8},0).ok,"Willing assigned work")
	for res in supply:check(s.production.credit_external(res,int(supply[res]),"fixture:development:"+str(res)),"Finite explicit fixture supplies")
	var center:Array=w.from_global_meters(750055,750040)
	var before:=_state(s)
	var pending:Dictionary=s.planning_coverage(center,"development",0)
	check(pending.ok and pending.cells.size()==81 and pending.cells[40].grade==2 and pending.summary.maintained_route_segments==0 and pending.summary.operational_service_sites==0,"Unbuilt plans cannot generate a green access rating")
	check(_state(s)==before,"Initial survey read-only")
	var day:=0
	while day<15 and not ids.all(func(id):return s.construction.is_operational(id)):
		day+=1;check(_advance(s,day),"Actual completed workday")
	check(ids.all(func(id):return s.construction.is_operational(id)),"Paid path and basin completed")
	before=_state(s)
	var view:Dictionary=s.planning_coverage(center,"development",day)
	check(view.ok and view.cells[40].grade==3 and view.cells[40].sites==1 and view.cells[40].route_gap_m>0 and view.cells[40].route_gap_m<=30,"Actual near-road plus operational-service cell green")
	check(view.summary.maintained_route_segments==1 and view.summary.operational_service_sites==1,"Exact operational evidence counts")
	check(view.scope.contains("Does not test") and view.scope.contains("land price") and view.scope.contains("Build review"),"No fake zoning, service or price promises")
	check(view.summary.suitable_near_road_and_service+view.summary.terrain_or_access_caution+view.summary.prohibited_or_route_surface+view.summary.outside_world==81,"Every displayed cell counted exactly once")
	var route:Dictionary=s.construction.get_instance(ids[0])
	var on_road:Dictionary=s.planning_coverage([route.lat,route.lon],"development",day)
	check(on_road.cells[40].grade==1 and on_road.cells[40].route_surface,"Existing paid route surface not advertised as a green development site")
	var far:Dictionary=s.planning_coverage(w.from_global_meters(750600,750500),"development",day)
	check(far.cells[40].grade==2 and far.cells[40].sites==0 and far.cells[40].route_gap_m==-1.0,"Distant flat land does not inherit service or route access")
	w.conditional=true
	check(s.planning_coverage(center,"development",day).cells[40].grade==2,"Current conditional terrain overrides favorable access")
	w.conditional=false;w.flooded=true
	check(s.planning_coverage(center,"development",day).cells[40].grade==1,"Current prohibited terrain overrides all access")
	w.flooded=false
	check(_state(s)==before and s.production.audit().valid,"All inspections preserve authoritative state and stock")
	var mesh:=Overlay.new();root.add_child(mesh)
	check(mesh.show_coverage(w,view,day) and mesh.current_mode=="development" and mesh.triangles==324 and mesh.samples==181,"One bounded actual visual mesh, not per-cell actors")
	mesh.queue_free();await process_frame
	s.close_site_clearance()
	var real:=World.new();check(real.configure_virtual(202612311),"Actual seeded planar world")
	var other:=Session.new();check(other.configure(real),"Unmodified terrain owner")
	var origin:Array=real.from_global_meters(300000,500000)
	var t0:=Time.get_ticks_usec()
	var survey:Dictionary=other.planning_coverage(origin,"development",0)
	var usec:=Time.get_ticks_usec()-t0
	check(survey.ok and survey.cells.size()==81,"Actual seeded 81-cell survey")
	for cell in survey.cells:
		if cell.outside:continue
		var geo:Array=real.from_global_meters(cell.x_m,cell.z_m)
		var expected:String=real.assess_site(geo[0],geo[1],8.0,0).result
		check(cell.terrain==expected and cell.sites==0 and cell.grade==(1 if expected=="prohibited" else 2),"Exact real seeded geography without invented road/service")
	var boundary:Dictionary=other.planning_coverage(real.from_global_meters(1,1),"development",0)
	check(boundary.ok and boundary.summary.outside_world>0 and boundary.cells[40].outside,"Edge footprint stays inside world")
	check(not other.planning_coverage([INF,0],"development",0).ok and not other.planning_coverage(origin,"development",1).ok,"Invalid coordinates and future day rejected")
	other.close_site_clearance()
	print("DEVELOPMENT_SURVEY_QA checks=",checks," failures=",failures," cells=81 sampled_seed_us=",usec," built_day=",day)
	quit(1 if failures else 0)
