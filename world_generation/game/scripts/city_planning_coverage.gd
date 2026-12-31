extends RefCounted
## Explicit 9×9 local planning grid, generated on demand from implemented
## owner evidence. No new infrastructure network, population projection or
## promise of district-wide treatment is inferred from a colored cell.
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Tank=preload("res://game/scripts/city_raw_water_catalog.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_catalog.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
const Safety=preload("res://game/scripts/city_safety_buildings.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const GRID:=9
const CELL_M:=40.0
const THERMAL_CELL_M:=8.0
const SITE_REACH_M:=160.0
const LOCAL_PROJECT_M:=32.0
const MODES:=["water","hygiene","services","bottlenecks","routes","frontage","heat","cool","housing"]
static func cell_size(mode:String)->float:return THERMAL_CELL_M if mode in ["heat","cool"] else CELL_M
static func _staff(rows:Array,key:String="station")->Dictionary:
	var out:Dictionary={}
	for r in rows:
		var id:=str(r.get(key,""))
		if not id.is_empty():out[id]=int(out.get(id,0))+1
	return out
static func _merge_staff(target:Dictionary,other:Dictionary)->void:
	for id in other:target[id]=int(target.get(id,0))+int(other[id])
static func _site_ids(mode:String)->Array:
	match mode:
		"water":return [Water.BASIN_TYPE]+Tank.IDS
		"hygiene":return [Hygiene.BATH,Hygiene.CENTER,Hygiene.LATRINE]
		"services":return Civic.SPECS.keys()+Safety.IDS+Play.SCHOOL_TIERS.keys()
		"routes":return [Routes.ID,Routes.ROAD_ID]
		"heat","cool":return Thermal.IDS.filter(func(id):return str(Thermal.spec(id).get("mode",""))==mode)
	return []
static func _fail(msg:String)->Dictionary:return {"ok":false,"reason":msg,"cells":[]}
static func _severity(site:Dictionary,mode:String)->int:
	if mode in ["bottlenecks","routes","frontage","heat","cool","housing"]:return int(site.get("severity",0))
	if not site.operational:return 1
	return 3 if int(site.get("evidence",0))>0 else 2
## Exact positive-area intersection of a reserved tile footprint and the
## displayed 40m cell, rather than an approximate center-point radius.
static func _tiles_in_cell(tiles:Dictionary,x:float,z:float)->bool:
	return float(tiles.x)<x+CELL_M*.5 and float(tiles.x+tiles.width)>x-CELL_M*.5 and float(tiles.z)<z+CELL_M*.5 and float(tiles.z+tiles.depth)>z-CELL_M*.5

static func view(session,point:Variant,mode:String,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or not Tiles.enabled(session.world) or mode not in MODES:return _fail("Select a planning layer at the completed city calendar boundary.")
	if not point is Array or point.size()!=2 or not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float) or not is_finite(float(point[0])) or not is_finite(float(point[1])) or absf(float(point[0]))>PI/2 or absf(float(point[1]))>PI:return _fail("Invalid map center.")
	var w=session.world;var c=session.construction;var stock=session.production
	var p:Array=w.global_meters(point[0],point[1])
	if p.size()!=2 or not is_finite(p[0]) or not is_finite(p[1]) or not w.valid_location(point[0],point[1]):return _fail("Map center outside the world.")
	var query_radius:=400.0
	var cell_m:=cell_size(mode)
	var thermal_owner=null
	if mode in ["heat","cool"]:
		if session.survival==null or session.survival.thermal==null:return _fail("Thermal service is unavailable for this session.")
		thermal_owner=session.survival.thermal
		# Broad phase includes the furthest grid sample center plus the
		# greatest actual service radius; no whole-world search or fixed fake range.
		var extent:=float(GRID-1)*.5*cell_m*sqrt(2.0)
		var reach:=0.0
		for id in _site_ids(mode):reach=maxf(reach,float(Thermal.spec(id).get("radius_m",0)))
		query_radius=ceilf(extent+reach+1.0)
		if not is_finite(query_radius) or query_radius>600.0:return _fail("Thermal service exceeds the bounded local inspection range.")
	var selected:Dictionary=c.planning_frontage(float(point[0]),float(point[1])) if mode=="frontage" else c.planning_sites(float(point[0]),float(point[1]),query_radius,_site_ids(mode),mode=="bottlenecks","shelter" if mode=="housing" else "")
	if mode=="frontage" and not selected.get("ok",false):return _fail("Current local frontage unavailable.")
	var sites:Array=selected.rows;var staff:Dictionary={};var visits:Dictionary={};var summary:Dictionary={};var scope:=""
	var route_adjacency:Dictionary={};var housing:Dictionary={}
	match mode:
		"water":
			var total:=0
			for id in Survival.WATER_IDS:
				if stock.catalog.has_resource(id):total+=stock.available(id)
			summary={"communal_water_units":total,"living_citizens":session.living_population()}
			scope="Distance to operational raw-water catchments and receiving tanks (160m): stored units only, not potable network coverage, dry route or automatic delivery."
		"hygiene":
			if session.hygiene!=null:
				var v:Dictionary=session.hygiene.view();staff=_staff(v.staff);visits=_staff(v.visits);summary={"staff_today":v.staff.size(),"visits_today":v.visits.size(),"supplies_used_today":v.supplies_used_today}
			scope="Nearby wash/comfort and latrine sites (160m planning radius); green means real staffed visits today. A full latrine is closed, not an operational sanitation service. Not a disease, sewage or cure prediction."
		"services":
			if session.civic!=null:
				var v:Dictionary=session.civic.view();_merge_staff(staff,_staff(v.staff));_merge_staff(visits,_staff(v.visits));summary["supportive_visits_today"]=v.visits_today
			if session.education!=null:
				var teachers:Array=session.education.teacher_assignments();_merge_staff(staff,_staff(teachers,"school_id"));summary["teachers_today"]=teachers.size()
			if session.safety!=null:
				var officers:Array=session.safety.staff_assignments();_merge_staff(staff,_staff(officers));summary["safety_staff_today"]=officers.size()
			scope="Proximity to operational supported care, school and safety sites (160m planning radius); green indicates real named staff today, not guaranteed resident service or crime protection."
		"bottlenecks":
			var supply:Dictionary=c.project_supply_report();summary={"projects":supply.projects,"stock_shortages":supply.rows.slice(0,12),"total_shortage_ids":supply.rows.size()}
			scope="Current local construction shortages and crew/repair delays (32m around a project), with communal aggregate missing material summary. Not a transport traffic model."
		"routes":
			route_adjacency=c.planning_route_adjacency(float(point[0]),float(point[1]),sites.map(func(row):return str(row.id)))
			if route_adjacency.size()!=sites.size():return _fail("Current route geometry unavailable.")
			summary={"displayed_segments":sites.size(),"incomplete_or_unusable":0,"maintained_isolated":0,"maintained_connected":0}
			scope="Actual reserved road and path tiles. A maintained segment is connected when an edge touches another maintained segment. Cells show the most urgent route status. No guarantee of access, walking routes, freight, speed or traffic."
		"frontage":
			summary={"displayed_maintained_sites":sites.size(),"shared_route_edge":0,"near_route_without_edge":0,"no_near_maintained_tile_route":0,"proximity_limit_m":selected.proximity_limit_m,"legacy_sites_omitted":selected.legacy_sites_omitted,"legacy_routes_omitted_within_2km":selected.legacy_routes_omitted_within_2km}
			scope="Completed maintained tile sites. Green: positive shared edge with a maintained tile route; amber: geometric gap within %dm but no shared edge (corner contact included); red: no maintained tile route within %dm. Planned/unusable and legacy untiled routes do not count. Not door access, travel, freight, traffic or a gameplay bonus."%[int(selected.proximity_limit_m),int(selected.proximity_limit_m)]
		"heat","cool":
			summary={"displayed_sites":sites.size(),"planned_or_blocked":0,"inactive_today":0,"active_today":0}
			scope=("Heating" if mode=="heat" else "Cooling / shade")+" service eligibility at the 8m cell centers (not the entire colored cell). Green: owner reports active service today; amber: built but inactive today; red: planned, unavailable or research blocked. Actual relief depends on eligible location, weather, capacity and operating requirements. No guarantee of indoor climate, electricity or service to every citizen. Inspect again after site or day changes."
		"housing":
			if session.survival==null:return _fail("Housing inspection requires a living settlement owner.")
			housing=session.survival.housing_inspection(day,sites.map(func(row):return str(row.id)))
			if housing.is_empty():return _fail("Current housing owner evidence unavailable.")
			summary=housing.summary.duplicate();summary["displayed_shelters"]=sites.size();summary["displayed_nominal_beds"]=0;summary["displayed_eligible_nominal_beds"]=0;summary["legacy_sites_not_painted"]=0
			scope="Actual reserved shelter tiles. Green: operational and eligible for the settlement shelter pool within %dm; amber: operational but outside that radius; red: planned, repairing or otherwise unavailable. Capacity is not a permanent household assignment. Daily at-home observations are actual living citizens' recorded locations, excluding work or visits; absent observation does not mean a vacant home. Settlement bed count is capped by the living population limit; local nominal beds may exceed it."%int(summary.shelter_radius_m)
	for site in sites:
		site["evidence"]=0
		match mode:
			"water":
				if site.definition_id==Water.BASIN_TYPE and session.water_service!=null:
					var basin:Dictionary=session.water_service.view(site.id,site.lat,site.lon,day);site.evidence=int(basin.get("remaining",0));site["capacity"]=int(basin.get("capacity",0))
				elif session.raw_tanks!=null:
					var tank:Dictionary=session.raw_tanks.view(site.id);site.evidence=int(tank.get("stored",0));site["capacity"]=int(tank.get("capacity",0))
			"hygiene":
				site.evidence=int(visits.get(site.id,0));site["staff_today"]=int(staff.get(site.id,0))
				if site.definition_id==Hygiene.LATRINE and session.hygiene!=null:
					var pit:Dictionary=session.hygiene.latrine_view(str(site.id),day);site["latrine"]=pit
					if not pit.get("available",false):site["operational"]=false
					summary["closed_latrines"]=int(summary.get("closed_latrines",0))+(1 if pit.get("closed",false) else 0)
			"services":site.evidence=int(staff.get(site.id,0));site["visits_today"]=int(visits.get(site.id,0))
			"bottlenecks":
				var progress:Dictionary=c.progress(site.id);var short:Dictionary=progress.get("material_shortage",{})
				site["shortage"]=short;site["blocker"]=str(progress.get("blocker",""));site["severity"]=3 if not short.is_empty() else 2 if site.crew<=0 or site.status=="repairing" or not str(site.blocker).is_empty() else 1
			"routes":
				var record:Dictionary=c.get_instance(str(site.id));var footprint:Dictionary=record.get("tiles",{})
				if not Tiles.valid_rectangle(footprint) or not route_adjacency.has(str(site.id)):return _fail("Current route geometry unavailable.")
				site["tiles"]=footprint;site["maintained_neighbors"]=int(route_adjacency[str(site.id)])
				site["severity"]=1 if not bool(site.operational) else 3 if int(site.maintained_neighbors)>0 else 2
				var status_key:String=["","incomplete_or_unusable","maintained_isolated","maintained_connected"][int(site.severity)]
				summary[status_key]=int(summary[status_key])+1
			"frontage":
				var status_key:String=["","no_near_maintained_tile_route","near_route_without_edge","shared_route_edge"][int(site.severity)]
				summary[status_key]=int(summary[status_key])+1
			"heat","cool":
				var thermal:Dictionary=thermal_owner.coverage_site(str(site.id),day)
				if thermal.is_empty() or str(thermal.get("mode",""))!=mode or str(thermal.get("instance_id",""))!=str(site.id) or not is_finite(float(thermal.get("radius_m",0))) or float(thermal.get("radius_m",0))<=0:return _fail("Current thermal owner evidence unavailable.")
				site["thermal"]=thermal
				site["severity"]=1 if not bool(thermal.get("operational",false)) or not bool(thermal.get("researched",false)) else 3 if bool(thermal.get("active",false)) else 2
				var status_key:String=["","planned_or_blocked","inactive_today","active_today"][int(site.severity)]
				summary[status_key]=int(summary[status_key])+1
			"housing":
				var evidence:Dictionary=housing.sites.get(str(site.id),{})
				if evidence.is_empty():return _fail("Current shelter site unavailable.")
				site["housing"]=evidence;site["tiles"]=evidence.tiles
				site["severity"]=1 if not evidence.operational else 3 if evidence.eligible else 2
				summary["displayed_nominal_beds"]=int(summary.displayed_nominal_beds)+int(evidence.capacity)
				if evidence.eligible:summary["displayed_eligible_nominal_beds"]=int(summary.displayed_eligible_nominal_beds)+int(evidence.capacity)
				if not Tiles.valid_rectangle(site.tiles):summary["legacy_sites_not_painted"]=int(summary.legacy_sites_not_painted)+1
	var cells:Array=[];var step:=LOCAL_PROJECT_M if mode=="bottlenecks" else SITE_REACH_M
	for iz in range(GRID):
		for ix in range(GRID):
			# Integer metre cells: positive z follows the map coordinate system.
			var x:=float(p[0])+(ix-4)*cell_m;var z:=float(p[1])+(iz-4)*cell_m
			if x<0 or z<0 or x>=w.side_length_m or z>=w.side_length_m:
				cells.append({"column":ix,"row":iz,"outside":true,"grade":0,"sites":0});continue
			var geo:Array=[] if mode in ["routes","frontage","housing"] else w.from_global_meters(x,z);var grade:=0;var nearby:=0
			for site in sites:
				if mode in ["routes","frontage","housing"]:
					if mode=="housing" and not Tiles.valid_rectangle(site.tiles):continue
					if not _tiles_in_cell(site.tiles,x,z):continue
					var severity:=_severity(site,mode)
					grade=severity if nearby==0 else mini(grade,severity)
				else:
					var reach:=float(site.thermal.radius_m) if mode in ["heat","cool"] else step
					if w.distance_m(geo[0],geo[1],site.lat,site.lon)>reach:continue
					grade=maxi(grade,_severity(site,mode))
				nearby+=1
			cells.append({"column":ix,"row":iz,"x_m":x,"z_m":z,"outside":false,"grade":grade,"sites":nearby})
	return {"ok":true,"mode":mode,"day":day,"grid_size":GRID,"cell_m":cell_m,"cells":cells,"sites":sites,"site_count":int(selected.total),"truncated":bool(selected.truncated),"summary":summary,"scope":scope,"reason":"Nearest 128 sites shown; dense-area cells may omit sites." if selected.truncated else "Current completed-day planning evidence."}
