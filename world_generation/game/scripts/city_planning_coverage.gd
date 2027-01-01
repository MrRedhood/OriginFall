extends RefCounted
## Explicit 9×9 local planning grid, generated on demand from implemented
## owner evidence. No new infrastructure network, population projection or
## promise of district-wide treatment is inferred from a colored cell.
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Tank=preload("res://game/scripts/city_raw_water_catalog.gd")
const TankOwner=preload("res://game/scripts/city_raw_water_tanks.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_catalog.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
const Safety=preload("res://game/scripts/city_safety_buildings.gd")
const ResearchSupport=preload("res://game/scripts/city_research_support_catalog.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const GRID:=9
const CELL_M:=40.0
const THERMAL_CELL_M:=8.0
const SITE_REACH_M:=160.0
const LOCAL_PROJECT_M:=32.0
const MODES:=["water","hygiene","services","bottlenecks","routes","frontage","heat","cool","housing","condition","development"]
const DEVELOPMENT_FOOTPRINT_M:=8.0
const DEVELOPMENT_ROAD_REACH_M:=30.0
const DEVELOPMENT_SERVICE_REACH_M:=160.0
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
		"water":return [Water.BASIN_TYPE]+Tank.active_ids()
		"hygiene":return [Hygiene.BATH,Hygiene.CENTER,Hygiene.LATRINE]
		"services":return Civic.SPECS.keys()+Safety.IDS+Play.SCHOOL_TIERS.keys()
		"routes":return [Routes.ID,Routes.ROAD_ID]
		"heat","cool":return Thermal.IDS.filter(func(id):return str(Thermal.spec(id,mode).get("mode",""))==mode)
	return []
static func _fail(msg:String)->Dictionary:return {"ok":false,"reason":msg,"cells":[]}
static func _severity(site:Dictionary,mode:String)->int:
	if mode in ["bottlenecks","routes","frontage","heat","cool","housing","condition"]:return int(site.get("severity",0))
	if not site.operational:return 1
	return 3 if int(site.get("evidence",0))>0 else 2
## Exact positive-area intersection of a reserved tile footprint and the
## displayed 40m cell, rather than an approximate center-point radius.
static func _tiles_in_cell(tiles:Dictionary,x:float,z:float)->bool:
	return float(tiles.x)<x+CELL_M*.5 and float(tiles.x+tiles.width)>x-CELL_M*.5 and float(tiles.z)<z+CELL_M*.5 and float(tiles.z+tiles.depth)>z-CELL_M*.5

# An on-demand, local settlement development survey. Every sampled 8m
# candidate is scored from actual geography and maintained route rectangles;
# nearby services use actual built/operational records, not fictional land
# values, money, zoning demand, or a promise of a free construction site.
static func _development_view(session,p:Array,point:Array,day:int)->Dictionary:
	var w=session.world;var owner=session.construction
	var road_query:Dictionary=owner.planning_sites(point[0],point[1],400.0,[Routes.ID,Routes.ROAD_ID])
	var service_ids:Array=_site_ids("services")+_site_ids("water")
	var service_query:Dictionary=owner.planning_sites(point[0],point[1],400.0,service_ids)
	var roads:Array=[];var services:Array=[];var sites:Array=[]
	for r in road_query.rows:
		if not r.operational:continue
		var record:Dictionary=owner.get_instance(str(r.id))
		var rect:Dictionary=record.get("tiles",{})
		if not Tiles.valid_rectangle(rect):continue
		roads.append(rect);sites.append(r)
	for r in service_query.rows:
		if not r.operational:continue
		var geo:Array=w.global_meters(r.lat,r.lon)
		if geo.size()!=2 or not is_finite(geo[0]) or not is_finite(geo[1]):continue
		services.append(geo);sites.append(r)
	var summary:Dictionary={"maintained_route_segments":roads.size(),"operational_service_sites":services.size(),"suitable_near_road_and_service":0,"terrain_or_access_caution":0,"prohibited_or_route_surface":0,"outside_world":0}
	var cells:Array=[]
	for iz in GRID:
		for ix in GRID:
			var x:float=float(p[0])+(ix-4)*CELL_M
			var z:float=float(p[1])+(iz-4)*CELL_M
			if x<DEVELOPMENT_FOOTPRINT_M*.5 or z<DEVELOPMENT_FOOTPRINT_M*.5 or x>w.side_length_m-DEVELOPMENT_FOOTPRINT_M*.5 or z>w.side_length_m-DEVELOPMENT_FOOTPRINT_M*.5:
				summary.outside_world+=1
				cells.append({"column":ix,"row":iz,"outside":true,"grade":0,"sites":0})
				continue
			var geo:Array=w.from_global_meters(x,z)
			var survey:Dictionary=w.assess_site(geo[0],geo[1],DEVELOPMENT_FOOTPRINT_M,day)
			var terrain:String=str(survey.get("result","prohibited"))
			if terrain not in ["suitable","conditional","prohibited"]:terrain="prohibited"
			var min_gap:=INF;var route_surface:=false
			for rect in roads:
				var dx:=maxf(0.0,maxf(float(rect.x)-x,x-float(rect.x+rect.width)))
				var dz:=maxf(0.0,maxf(float(rect.z)-z,z-float(rect.z+rect.depth)))
				min_gap=minf(min_gap,Vector2(dx,dz).length())
				if dx<DEVELOPMENT_FOOTPRINT_M*.5 and dz<DEVELOPMENT_FOOTPRINT_M*.5:route_surface=true
			var count:=0
			for site in services:
				if Vector2(x-float(site[0]),z-float(site[1])).length_squared()<=DEVELOPMENT_SERVICE_REACH_M*DEVELOPMENT_SERVICE_REACH_M:count+=1
			var grade:=1 if terrain=="prohibited" or route_surface else 3 if terrain=="suitable" and min_gap<=DEVELOPMENT_ROAD_REACH_M and count>0 else 2
			var status_key:String=["","prohibited_or_route_surface","terrain_or_access_caution","suitable_near_road_and_service"][grade]
			summary[status_key]+=1
			var gap:float=min_gap if is_finite(min_gap) else -1.0
			cells.append({"column":ix,"row":iz,"x_m":x,"z_m":z,"outside":false,"grade":grade,"sites":count,"terrain":terrain,"route_gap_m":gap,"route_surface":route_surface})
			if ix==4 and iz==4:
				summary["center_terrain"]=terrain
				summary["center_road_gap_m"]=snappedf(gap,.1)
				summary["center_operational_services"]=count
	var truncated:bool=road_query.truncated or service_query.truncated
	return {"ok":true,"mode":"development","day":day,"grid_size":GRID,"cell_m":CELL_M,"cells":cells,"sites":sites,"site_count":int(road_query.total)+int(service_query.total),"truncated":truncated,"summary":summary,"scope":"Actual 8m indicative terrain footprint at each cell center. Green: suitable terrain, maintained route within 30m and operational supported service/water site within 160m. Red: prohibited or route surface. Does not test other occupied structures, materials, ownership, staff, utility capacity, demand or land price. Use the actual Build review before placement.","reason":"Nearest 128 per category inspected; dense areas may omit sites." if truncated else "Current completed-day development survey; no building is placed or reserved."}

static func view(session,point:Variant,mode:String,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or not Tiles.enabled(session.world) or mode not in MODES:return _fail("Select a planning layer at the completed city calendar boundary.")
	if not point is Array or point.size()!=2 or not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float) or not is_finite(float(point[0])) or not is_finite(float(point[1])) or absf(float(point[0]))>PI/2 or absf(float(point[1]))>PI:return _fail("Invalid map center.")
	var w=session.world;var c=session.construction;var stock=session.production
	var p:Array=w.global_meters(point[0],point[1])
	if p.size()!=2 or not is_finite(p[0]) or not is_finite(p[1]) or not w.valid_location(point[0],point[1]):return _fail("Map center outside the world.")
	if mode=="development":return _development_view(session,p,point,day)
	var query_radius:=400.0
	var cell_m:=cell_size(mode)
	var thermal_owner=null
	if mode=="water":
		query_radius=ceilf(float(GRID-1)*.5*cell_m*sqrt(2.0)+maxf(Water.REACH_M,TankOwner.REACH_M)+1.0)
		if query_radius>600.0:return _fail("Manual water access exceeds bounded local inspection range.")
	if mode in ["heat","cool"]:
		if session.survival==null or session.survival.thermal==null:return _fail("Thermal service is unavailable for this session.")
		thermal_owner=session.survival.thermal
		# Broad phase includes the furthest grid sample center plus the
		# greatest actual service radius; no whole-world search or fixed fake range.
		var extent:=float(GRID-1)*.5*cell_m*sqrt(2.0)
		var reach:=0.0
		for id in _site_ids(mode):reach=maxf(reach,float(Thermal.spec(id,mode).get("radius_m",0)))
		query_radius=ceilf(extent+reach+1.0)
		if not is_finite(query_radius) or query_radius>600.0:return _fail("Thermal service exceeds the bounded local inspection range.")
	var selected:Dictionary=c.planning_frontage(float(point[0]),float(point[1])) if mode=="frontage" else c.planning_condition(float(point[0]),float(point[1])) if mode=="condition" else c.planning_sites(float(point[0]),float(point[1]),query_radius,_site_ids(mode),mode=="bottlenecks","shelter" if mode=="housing" else "")
	if mode in ["frontage","condition"] and not selected.get("ok",false):return _fail("Current local "+mode+" unavailable.")
	var sites:Array=selected.rows;var staff:Dictionary={};var visits:Dictionary={};var summary:Dictionary={};var scope:=""
	var route_adjacency:Dictionary={};var housing:Dictionary={};var water_workers:Dictionary={}
	match mode:
		"water":
			if session.water_service==null or session.raw_tanks==null:return _fail("Current raw-water owners unavailable.")
			var total:=0
			for id in Survival.WATER_IDS:
				if stock.catalog.has_resource(id):total+=stock.available(id)
			var assignments:Array=session.water_service.staffed_assignments(day);var collected:=0
			for assignment in assignments:
				var id:String=str(assignment.building_id)
				if not water_workers.has(id):water_workers[id]={"workers":0,"units":0,"names":[]}
				water_workers[id].workers+=1;water_workers[id].units+=int(assignment.units);collected+=int(assignment.units)
				if session.survival!=null:
					var person:Dictionary=session.survival.resident_profile(str(assignment.entity_id))
					if not str(person.get("display_name","")).is_empty():water_workers[id].names.append(str(person.display_name))
			summary={"communal_water_units":total,"communal_raw_rainwater_units":stock.available(Water.RESOURCE),"living_citizens":session.living_population(),"displayed_stored_raw_units":0,"displayed_incoming_raw_units":0,"displayed_manual_action_sites":0,"ready_at_camera_sites":0,"settlement_water_workers_today":assignments.size(),"settlement_staffed_collected_units_today":collected}
			scope="Actual manual raw-water collection/withdrawal reach at cell centers, using real liquid stock, receipt capacity and held whole lots. Green: at least one currently eligible manual action; amber: operational but no eligible action; red: unavailable structure. Incoming water is not withdrawable. Shared communal capacity is rechecked for every action. Named worker counts are actual completed shifts. Not potable water, pipes, dry-route coverage or automatic delivery."
		"hygiene":
			if session.hygiene!=null:
				var v:Dictionary=session.hygiene.view();staff=_staff(v.staff);visits=_staff(v.visits);summary={"staff_today":v.staff.size(),"visits_today":v.visits.size(),"supplies_used_today":v.supplies_used_today}
			scope="Nearby wash/comfort and latrine sites (160m planning radius); green means real staffed visits today. A full latrine is closed, not an operational sanitation service. Not a disease, sewage or cure prediction."
		"services":
			if session.civic!=null:
				var v:Dictionary=session.civic.view();_merge_staff(staff,_staff(v.staff));_merge_staff(visits,_staff(v.visits));summary["supportive_visits_today"]=v.visits_today
			if session.education!=null:
				var personnel:Array=session.education.teacher_assignments()
				var teachers:Array=personnel.filter(func(row):return row.tier!=ResearchSupport.TIER)
				_merge_staff(staff,_staff(teachers,"school_id"));summary["teachers_today"]=teachers.size()
				summary["research_mentors_today"]=personnel.size()-teachers.size()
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
			scope="Actual reserved road and path tiles. A maintained segment is connected when an edge touches another maintained segment. Cells show the most urgent route status. Builders and workshop workers can exchange equivalent jobs when an unbroken route improves the commute estimate."
		"frontage":
			summary={"displayed_maintained_sites":sites.size(),"shared_route_edge":0,"near_route_without_edge":0,"no_near_maintained_tile_route":0,"proximity_limit_m":selected.proximity_limit_m,"legacy_sites_omitted":selected.legacy_sites_omitted,"legacy_routes_omitted_within_2km":selected.legacy_routes_omitted_within_2km}
			scope="Completed maintained tile sites. Green: positive shared edge with a maintained tile route; amber: geometric gap within %dm but no shared edge (corner contact included); red: no maintained tile route within %dm. Planned/unusable and legacy untiled routes do not count. Only shared edges count for commute estimates. Freight is unchanged."%[int(selected.proximity_limit_m),int(selected.proximity_limit_m)]
		"condition":
			summary={"displayed_structures":sites.size(),"structurally_unavailable":0,"worn_at_or_below_50_percent":0,"above_50_percent":0,"untiled_omitted":selected.untiled,"moving_omitted":selected.moving}
			scope="Real reserved tiles of completed and repairing structures centered within 400m. Green: above 50%% condition; amber: at or below 50%% but structurally usable; red: repairing or below the %d%% operating threshold. Does not establish staffing or active service. Estimated days to threshold assume unchanged current fixed wear, no repair, no moving; siting caution increases wear, not a storm forecast. A repair request suspends structural use until paid work completes."%int(selected.operating_condition/100)
		"heat","cool":
			summary={"displayed_sites":sites.size(),"planned_or_blocked":0,"inactive_today":0,"active_today":0}
			scope=("Heating" if mode=="heat" else "Cooling / shade")+" service eligibility at the 8m cell centers (not the entire colored cell). Green: owner reports active service today; amber: built but inactive today; red: planned, unavailable or research blocked. Actual relief depends on eligible location, weather, capacity and operating requirements. No guarantee of indoor climate, electricity or service to every citizen. Inspect again after site or day changes."
		"housing":
			if session.survival==null:return _fail("Housing inspection requires a living settlement owner.")
			housing=session.survival.housing_inspection(day,sites.map(func(row):return str(row.id)))
			if housing.is_empty():return _fail("Current housing owner evidence unavailable.")
			summary=housing.summary.duplicate();summary["displayed_shelters"]=sites.size();summary["displayed_nominal_beds"]=0;summary["displayed_eligible_nominal_beds"]=0;summary["legacy_sites_not_painted"]=0
			scope="Actual reserved shelter tiles. Green: operational and eligible for the settlement shelter pool within %dm; amber: operational but outside that radius; red: planned, repairing or otherwise unavailable. Residents retain their homes while eligible. New assignments settle at day end. Daily at-home observations are actual living citizens' recorded locations, excluding work or visits; absent observation does not mean a vacant home. Settlement bed count is capped by the living population limit; local nominal beds may exceed it."%int(summary.shelter_radius_m)
	for site in sites:
		site["evidence"]=0
		match mode:
			"water":
				var access:Dictionary=session.water_service.view(site.id,site.lat,site.lon,day) if site.definition_id==Water.BASIN_TYPE else session.raw_tanks.access_view(site.id,site.lat,site.lon,day)
				if access.is_empty() or not is_finite(float(access.get("reach_m",0))) or float(access.get("reach_m",0))<=0:return _fail("Current manual water access evidence unavailable.")
				var stored:=int(access.get("remaining",access.get("stored",0)));var incoming:=int(access.get("in_transit",0))
				site["water_access"]=access;site["capacity"]=int(access.get("capacity",0))
				site.evidence=int(access.get("collect_units",access.get("largest_withdrawal_units",0))) if bool(access.get("ready",false)) else 0
				site["camera_distance_m"]=float(w.distance_m(float(point[0]),float(point[1]),site.lat,site.lon))
				site["camera_ready"]=site.evidence>0 and site.camera_distance_m<=float(access.reach_m)
				var shift:Dictionary=water_workers.get(site.id,{"workers":0,"units":0,"names":[]})
				shift.names.sort();site["water_workers_today"]=int(shift.workers);site["water_collected_today"]=int(shift.units);site["water_worker_names"]=shift.names.slice(0,8)
				summary["displayed_stored_raw_units"]=int(summary.displayed_stored_raw_units)+stored
				summary["displayed_incoming_raw_units"]=int(summary.displayed_incoming_raw_units)+incoming
				if site.evidence>0:summary["displayed_manual_action_sites"]=int(summary.displayed_manual_action_sites)+1
				if site.camera_ready:summary["ready_at_camera_sites"]=int(summary.ready_at_camera_sites)+1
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
			"condition":
				var status_key:String=["","structurally_unavailable","worn_at_or_below_50_percent","above_50_percent"][int(site.severity)]
				summary[status_key]=int(summary[status_key])+1
			"heat","cool":
				var thermal:Dictionary=thermal_owner.coverage_site(str(site.id),day,mode)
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
			var geo:Array=[] if mode in ["routes","frontage","housing","condition"] else w.from_global_meters(x,z);var grade:=0;var nearby:=0
			for site in sites:
				if mode in ["routes","frontage","housing","condition"]:
					if mode=="housing" and not Tiles.valid_rectangle(site.tiles):continue
					if not _tiles_in_cell(site.tiles,x,z):continue
					var severity:=_severity(site,mode)
					grade=severity if nearby==0 else mini(grade,severity)
				else:
					var reach:=float(site.thermal.radius_m) if mode in ["heat","cool"] else float(site.water_access.reach_m) if mode=="water" else step
					if w.distance_m(geo[0],geo[1],site.lat,site.lon)>reach:continue
					grade=maxi(grade,_severity(site,mode))
				nearby+=1
			cells.append({"column":ix,"row":iz,"x_m":x,"z_m":z,"outside":false,"grade":grade,"sites":nearby})
	return {"ok":true,"mode":mode,"day":day,"grid_size":GRID,"cell_m":cell_m,"cells":cells,"sites":sites,"site_count":int(selected.total),"truncated":bool(selected.truncated),"summary":summary,"scope":scope,"reason":"Nearest 128 sites shown; dense-area cells may omit sites." if selected.truncated else "Current completed-day planning evidence."}
