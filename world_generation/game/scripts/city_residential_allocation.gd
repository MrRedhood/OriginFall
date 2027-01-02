extends RefCounted
## Optional, individually reviewed road-front housing parcels. This is not
## the legacy annotation registry. A parcel may generate exactly one ordinary
## paid construction record; nothing grants it stock, labor or residents.
const GATE:="residential_allocation"
const PRIOR:="construction_mechanization"
const ERA:="Industrial"
const HOMES: Array[String]=["BLD-000016","BLD-000019"]
const MAX_PARCELS:=16
const MAX_SERIAL:=1000000000
const Tiles=preload("res://game/scripts/construction_tiles.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Upgrades=preload("res://game/scripts/city_construction_upgrades.gd")
var rows: Array[Dictionary]=[]
var next_id:=1
var last_evaluated_day:=-1

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(float(v)) and floorf(float(v))==float(v) and int(v)>=lo and int(v)<=hi

static func eligible(session)->bool:
	return session!=null and session.camp!=null and session.survival!=null and session.research!=null and session.construction.automatic_construction and Tiles.enabled(session.world) and session.construction.ERA_ORDER.find(session.current_era())>=session.construction.ERA_ORDER.find(ERA) and session.research.purchased.has(GATE)

static func _error(reason:String)->Dictionary:return {"ok":false,"reason":reason}

func _boundary(s,day:int)->bool:
	return eligible(s) and s.synchronized(day) and not s.extinct() and (not s._site_read_guard.is_valid() or bool(s._site_read_guard.call()))

## A single conservative number: current actual living residents without a
## counted shelter bed, minus already committed incomplete home capacity.
## Never count family split or gestation twice as resident demand.
func demand(s,day:int)->Dictionary:
	if not _boundary(s,day):return {}
	var living:int=s.living_population()
	var p:Array=s.camp.point
	var c=s.construction
	var existing:int=c.housing_capacity_in_radius(p[0],p[1],Survival.CAMP_RADIUS_M,living)
	var committed:=0
	for bucket in c._local_center_buckets(p[0],p[1]):
		for id in bucket:
			var r:Dictionary=c._records[id]
			if r.status not in ["planned","building","repairing"] or c.is_operational(id):continue
			if s.world.distance_m(float(p[0]),float(p[1]),float(r.lat),float(r.lon))>Survival.CAMP_RADIUS_M:continue
			committed+=c.housing_capacity_for_definition(str(r.definition_id))
	return {"living":living,"operational_beds":existing,"already_committed_beds":committed,"unmet_beds":maxi(0,living-existing-committed)}

func _lot(s,definition_id:String,point:Variant,orientation:int,day:int)->Dictionary:
	if definition_id not in HOMES or not point is Array or point.size()!=2 or not s.construction.valid_orientation(orientation):return _error("Choose a supported home on a road-front parcel.")
	for v in point:
		if not (v is int or v is float) or not is_finite(float(v)):return _error("Invalid location.")
	if not s.world.valid_location(float(point[0]),float(point[1])):return _error("Invalid location.")
	var c=s.construction
	if not s.research.locked_building(definition_id).is_empty():return _error("Research this specific housing family first.")
	if c.housing_capacity_for_definition(definition_id)<=0:return _error("This home has no actual shelter capacity.")
	var a:Dictionary=c.assess(definition_id,float(point[0]),float(point[1]),day,s.current_techs(),s.current_era(),orientation)
	if not a.get("ok",false) or a.get("result")!="suitable" or not Tiles.valid_rectangle(a.get("tiles",{})):return _error("Choose a suitable, clear parcel with no conditional hazards.")
	if s.world.distance_m(s.camp.point[0],s.camp.point[1],float(a.lat),float(a.lon))>Survival.CAMP_RADIUS_M:return _error("Housing parcel lies outside settlement reach.")
	var road:Dictionary=c.zoning_site_review(a.tiles,day)
	if not road.get("ok",false):return _error(str(road.get("reason","Maintained road frontage required.")))
	var d:Dictionary=c.placement_definition(definition_id)
	d.site_width_m=float(a.site_width_m);d.site_depth_m=float(a.site_depth_m)
	if s.cultivation!=null and not s.cultivation.obstruction(float(a.lat),float(a.lon),c._radius(d),day).is_empty():return _error("An active cultivation plot occupies this parcel.")
	var bill:Dictionary={}
	var labor:=0
	var effects:Dictionary=c.construction_upgrade_effects(s.current_techs())
	for stage in d.stages:
		var req:Dictionary=Upgrades.materials(stage.materials,int(effects.material_pct))
		for res in req:bill[res]=int(bill.get(res,0))+int(req[res])
		labor+=int(stage.labor_hours)
	return {"ok":true,"definition_id":definition_id,"name":d.name,"tiles":a.tiles.duplicate(),"point":[float(a.lat),float(a.lon)],"orientation":orientation,"frontage_m":int(road.frontage_m),"road_id":road.road_id,"capacity":c.housing_capacity_for_definition(definition_id),"bill":bill,"labor":labor,"materials_missing":c._local_construction_missing({"lat":a.lat,"lon":a.lon},bill)}

func review(s,definition_id:String,point:Variant,orientation:int,day:int)->Dictionary:
	if not _boundary(s,day):return _error("Research Residential Allocation and wait for the completed town day.")
	if rows.size()>=MAX_PARCELS or next_id>=MAX_SERIAL:return _error("Residential parcel history is full.")
	var q:=_lot(s,definition_id,point,orientation,day)
	if not q.ok:return q
	for row in rows:
		if Tiles.overlaps(row.tiles,q.tiles) and row.enabled:return _error("An active residential parcel already overlaps this location.")
	q["day"]=day
	q["demand"]=demand(s,day)
	q["token"]=JSON.stringify([str(s.world.world_seed),next_id,rows,q,s.construction.construction_serial()],"",true,true).sha256_text()
	return q

func create(s,raw:Dictionary,day:int)->Dictionary:
	if raw.size()!=6 or not raw.get("definition_id") is String or not raw.get("token") is String or not _whole(raw.get("orientation"),0,270):return _error("Review the parcel first.")
	var q:=review(s,raw.definition_id,raw.get("point"),int(raw.orientation),day)
	if not q.ok:return q
	if raw.token!=q.token:return _error("Parcel review changed; inspect again.")
	var id:=next_id;next_id+=1
	rows.append({"id":id,"definition_id":q.definition_id,"tiles":q.tiles.duplicate(),"orientation":int(q.orientation),"created_day":day,"enabled":true,"site":"","site_day":-1})
	return {"ok":true,"reason":"Parcel enabled. A paid home can be requested when real housing demand and supplies allow.","id":id}

func disable(s,id:int,day:int)->Dictionary:
	if not _boundary(s,day):return _error("Wait for the completed town day.")
	for row in rows:
		if int(row.id)==id and row.enabled:
			row.enabled=false
			return {"ok":true,"reason":"Future allocation disabled. Existing construction and materials are unchanged."}
	return _error("No enabled parcel.")

func mark_cancelled(site:String)->void:
	for row in rows:
		if str(row.site)==site:
			row.enabled=false
			return

## Exactly once per completed day. The session owns the ordinary command;
## one request at most, with no stock reservations in this component.
func evaluate(s,day:int)->Dictionary:
	if rows.is_empty() or day<=last_evaluated_day or not _boundary(s,day):return {}
	last_evaluated_day=day
	var d:=demand(s,day)
	if int(d.get("unmet_beds",0))<=0:return {}
	for row in rows:
		if not str(row.site).is_empty():
			var prior:Dictionary=s.construction.get_instance(row.site)
			if prior.get("status") in ["planned","building"]:return {}
			if prior.get("status")=="cancelled":row.enabled=false
	for row in rows:
		if not row.enabled or not str(row.site).is_empty() or int(row.created_day)>=day:continue
		var t:Dictionary=row.tiles
		var point:Array=s.world.from_global_meters(float(t.x)+float(t.width)*.5,float(t.z)+float(t.depth)*.5)
		var q:=_lot(s,row.definition_id,point,int(row.orientation),day)
		if not q.ok or q.tiles!=t or not q.materials_missing.is_empty():continue
		var result:Dictionary=s.command({"api":1,"action":"place","definition_id":q.definition_id,"lat":q.point[0],"lon":q.point[1],"orientation_deg":q.orientation,"accept_conditional":false},day)
		if not result.get("ok",false):continue
		row.site=result.instance.id
		row.site_day=day
		# Tag the exact newly created ordinary record. No material or labor edits.
		s.construction._records[row.site]["residential_parcel"]=int(row.id)
		return {"ok":true,"site":row.site,"parcel":row.id,"capacity":q.capacity}
	return {}

func snapshot(world)->Dictionary:
	if rows.is_empty():return {}
	return {"schema":1,"seed":str(world.world_seed),"next":next_id,"last_day":last_evaluated_day,"rows":rows.duplicate(true)}

func restore(world,c,research,raw:Variant,day:int)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():
		for r in c._records.values():
			if r.has("residential_parcel"):return false
		return true
	if raw.size()!=5 or raw.get("schema")!=1 or raw.get("seed")!=str(world.world_seed) or not _whole(raw.get("next"),1,MAX_SERIAL) or not _whole(raw.get("last_day"),-1,day) or not raw.get("rows") is Array or raw.rows.is_empty() or raw.rows.size()>MAX_PARCELS or research==null or not research.purchased.has(GATE):return false
	var output:Array[Dictionary]=[]
	var sites:Dictionary={}
	var previous:=0
	for r in raw.rows:
		if not r is Dictionary or r.size()!=8 or not _whole(r.get("id"),previous+1,int(raw.next)-1) or r.get("definition_id") not in HOMES or not _whole(r.get("orientation"),0,270) or not c.valid_orientation(r.orientation) or not _whole(r.get("created_day"),int(research.purchased[GATE]),day) or not r.get("enabled") is bool or not r.get("site") is String or not _whole(r.get("site_day"),-1,day):return false
		var t=r.get("tiles")
		if not Tiles.valid_rectangle(t) or t.width>32 or t.depth>32 or t.x+t.width>world.side_length_m or t.z+t.depth>world.side_length_m:return false
		t=t.duplicate()
		for k in ["x","z","width","depth"]:t[k]=int(t[k])
		var p:Array=world.from_global_meters(float(t.x)+float(t.width)*.5,float(t.z)+float(t.depth)*.5)
		var snap:Dictionary=c.snap_tile_site(r.definition_id,p[0],p[1],int(r.orientation))
		if snap.is_empty() or snap.tiles!=t:return false
		for other in output:
			if r.enabled and other.enabled and Tiles.overlaps(t,other.tiles):return false
		if r.site.is_empty():
			if int(r.site_day)!=-1:return false
		else:
			var record:Dictionary=c.get_instance(r.site)
			if sites.has(r.site) or record.is_empty() or int(record.get("residential_parcel",-1))!=int(r.id) or (record.get("definition_id")!=r.definition_id and not c._same_housing_style_group(str(record.get("definition_id","")),str(r.definition_id))) or record.get("tiles")!=t or int(record.orientation_deg)!=int(r.orientation) or int(record.created_day)!=int(r.site_day) or int(r.site_day)<int(r.created_day) or int(r.site_day)>int(raw.last_day) or "research."+GATE not in record.accepted_techs:return false
			sites[r.site]=true
		var row:Dictionary=r.duplicate(true)
		for k in ["id","orientation","created_day","site_day"]:row[k]=int(row[k])
		for k in ["x","z","width","depth"]:row.tiles[k]=int(row.tiles[k])
		output.append(row);previous=int(row.id)
	for record in c._records.values():
		if record.has("residential_parcel") and not sites.has(record.id):return false
	rows=output;next_id=int(raw.next);last_evaluated_day=int(raw.last_day)
	return true
