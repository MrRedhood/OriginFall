extends RefCounted
## Explicit 9×9 local planning grid, generated on demand from implemented
## owner evidence. No new infrastructure network, population projection or
## promise of district-wide treatment is inferred from a colored cell.
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const Tank=preload("res://game/scripts/city_raw_water_catalog.gd")
const Hygiene=preload("res://game/scripts/city_hygiene_catalog.gd")
const Civic=preload("res://game/scripts/city_civic_services.gd")
const Safety=preload("res://game/scripts/city_safety_buildings.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const GRID:=9
const CELL_M:=40.0
const SITE_REACH_M:=160.0
const LOCAL_PROJECT_M:=32.0
const MODES:=["water","hygiene","services","bottlenecks"]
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
		"hygiene":return [Hygiene.BATH,Hygiene.CENTER]
		"services":return Civic.SPECS.keys()+Safety.IDS+Play.SCHOOL_TIERS.keys()
	return []
static func _fail(msg:String)->Dictionary:return {"ok":false,"reason":msg,"cells":[]}
static func _severity(site:Dictionary,mode:String)->int:
	if mode=="bottlenecks":return int(site.get("severity",0))
	if not site.operational:return 1
	return 3 if int(site.get("evidence",0))>0 else 2
static func view(session,point:Variant,mode:String,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or not Tiles.enabled(session.world) or mode not in MODES:return _fail("Select a planning layer at the completed city calendar boundary.")
	if not point is Array or point.size()!=2 or not (point[0] is int or point[0] is float) or not (point[1] is int or point[1] is float) or not is_finite(float(point[0])) or not is_finite(float(point[1])) or absf(float(point[0]))>PI/2 or absf(float(point[1]))>PI:return _fail("Invalid map center.")
	var w=session.world;var c=session.construction;var stock=session.production
	var p:Array=w.global_meters(point[0],point[1])
	if p.size()!=2 or not is_finite(p[0]) or not is_finite(p[1]) or not w.valid_location(point[0],point[1]):return _fail("Map center outside the world.")
	var selected:Dictionary=c.planning_sites(float(point[0]),float(point[1]),400.0,_site_ids(mode),mode=="bottlenecks")
	var sites:Array=selected.rows;var staff:Dictionary={};var visits:Dictionary={};var summary:Dictionary={};var scope:=""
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
			scope="Nearby wash/comfort sites (160m planning radius); green means real staffed visits today. Not a disease, sanitation or cure prediction."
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
	for site in sites:
		site["evidence"]=0
		match mode:
			"water":
				if site.definition_id==Water.BASIN_TYPE and session.water_service!=null:
					var basin:Dictionary=session.water_service.view(site.id,site.lat,site.lon,day);site.evidence=int(basin.get("remaining",0));site["capacity"]=int(basin.get("capacity",0))
				elif session.raw_tanks!=null:
					var tank:Dictionary=session.raw_tanks.view(site.id);site.evidence=int(tank.get("stored",0));site["capacity"]=int(tank.get("capacity",0))
			"hygiene":site.evidence=int(visits.get(site.id,0));site["staff_today"]=int(staff.get(site.id,0))
			"services":site.evidence=int(staff.get(site.id,0));site["visits_today"]=int(visits.get(site.id,0))
			"bottlenecks":
				var progress:Dictionary=c.progress(site.id);var short:Dictionary=progress.get("material_shortage",{})
				site["shortage"]=short;site["blocker"]=str(progress.get("blocker",""));site["severity"]=3 if not short.is_empty() else 2 if site.crew<=0 or site.status=="repairing" or not str(site.blocker).is_empty() else 1
	var cells:Array=[];var step:=LOCAL_PROJECT_M if mode=="bottlenecks" else SITE_REACH_M
	for iz in range(GRID):
		for ix in range(GRID):
			# Integer metre cells: positive z follows the map coordinate system.
			var x:=float(p[0])+(ix-4)*CELL_M;var z:=float(p[1])+(iz-4)*CELL_M
			if x<0 or z<0 or x>=w.side_length_m or z>=w.side_length_m:
				cells.append({"column":ix,"row":iz,"outside":true,"grade":0,"sites":0});continue
			var geo:Array=w.from_global_meters(x,z);var grade:=0;var nearby:=0
			for site in sites:
				if w.distance_m(geo[0],geo[1],site.lat,site.lon)>step:continue
				nearby+=1;grade=maxi(grade,_severity(site,mode))
			cells.append({"column":ix,"row":iz,"x_m":x,"z_m":z,"outside":false,"grade":grade,"sites":nearby})
	return {"ok":true,"mode":mode,"day":day,"grid_size":GRID,"cell_m":CELL_M,"cells":cells,"sites":sites,"site_count":int(selected.total),"truncated":bool(selected.truncated),"summary":summary,"scope":scope,"reason":"Nearest 128 sites shown; dense-area cells may omit sites." if selected.truncated else "Current completed-day planning evidence."}
