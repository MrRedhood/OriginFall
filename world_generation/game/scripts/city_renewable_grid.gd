extends RefCounted
## Bounded, deterministic local electricity planning/dispatch model.
## Uses actual researched, maintained, paid building records and the generated
## weather. Integer game energy units are allocated once along finite edges.
## NO stock grant, bill, electricity inventory or powered-recipe claim.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const SOLAR:="BLD-000718"
const SOLAR_SUB:="BLD-000748"
const TRANSFORMER:="PBL-000181"
const SAWMILL:="BLD-000139"
const PANEL_PRESS:="BLD-000159"
const LAB:="BLD-000928"
const IDS:=[SOLAR,SOLAR_SUB,TRANSFORMER,SAWMILL,LAB,PANEL_PRESS]
const MAX_NODES:=32
const QUERY_M:=1000.0
const SOURCE_LINK_M:=250.0
const LOAD_LINK_M:=120.0
const RELAY_LINK_M:=200.0
const SOLAR_MAX:=12
const RELAY_CAP:=16
const RELAY_LINK_CAP:=12

static func role(id:String)->String:
	if id==SOLAR:return "generator"
	if id in [SOLAR_SUB,TRANSFORMER]:return "relay"
	if id in [SAWMILL,LAB,PANEL_PRESS]:return "load"
	return ""

static func demand(id:String)->int:return 8 if id==SAWMILL else 10 if id==PANEL_PRESS else 5 if id==LAB else 0

# Existing wind-house exterior's generated era/materials are not established
# as a modern turbine. Do not infer a working wind power plant from its title.
static func supported(d:Dictionary)->bool:
	var id:=str(d.get("id",""))
	if role(id).is_empty():return false
	if id in [SOLAR,SOLAR_SUB,TRANSFORMER]:
		return d.get("era")=="Modern" and d.get("role")=="exterior" and Exteriors.matches(d)
	return d.get("role")=="processing" and d.get("era") in ["Industrial","Modern"] and id in [SAWMILL,LAB,PANEL_PRESS]

static func _number(raw:Variant,lo:float,hi:float)->bool:
	return typeof(raw) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(raw)) and float(raw)>=lo and float(raw)<=hi

# Deliberately abstract daily generation potential from actual location
# weather. Not watts/kWh, an engineering irradiance model or stored energy.
static func solar_capacity(climate:Dictionary)->int:
	if not _number(climate.get("humidity"),0,1) or not _number(climate.get("precipitation_mm_day"),0,1000) or not climate.get("storm") is bool:return 0
	var precipitation:=float(climate.precipitation_mm_day)
	var humidity:=float(climate.humidity)
	var cap:=int(floorf(float(SOLAR_MAX)*(1.0-maxf(clampf((humidity-.72)/.28,0.0,1.0)*.35,clampf(precipitation/20.0,0.0,1.0)*.75))))
	if climate.storm:cap=mini(cap,2)
	if _number(climate.get("snow_cover_m"),0,20) and float(climate.snow_cover_m)>=.05:cap=mini(cap,4)
	return clampi(cap,0,SOLAR_MAX)

static func _researched(construction,definition:Dictionary,techs:Array)->bool:
	if not construction.research_active():return false
	var gate:String=construction.research_family(str(definition.id))
	if gate.is_empty() or "research."+gate not in techs:return false
	for t in definition.get("techs",[]):
		if t not in techs:return false
	return true

# Actual selected physical building and a bounded local neighborhood.
# Omitted nodes cannot silently turn into imaginary energy; fail closed if
# local graph exceeds the limit. No offscreen global network is implied.
static func read(world,construction,selected:String,day:int,techs:Array)->Dictionary:
	if world==null or construction==null or day<0 or day>40000000 or construction.current_day()!=day or construction.pending_work() or not construction.matches_view_world(world):return {}
	var target:Dictionary=construction.get_instance(selected)
	if target.is_empty() or not supported(construction.definition(str(target.definition_id))) or target.status=="cancelled":return {}
	var nearby:Array=construction.building_view_nearest(float(target.lat),float(target.lon),QUERY_M,MAX_NODES+1,IDS)
	if nearby.size()>MAX_NODES:return {"ok":false,"reason":"Grid survey exceeds 32 nearby registered structures; use a smaller independent grid."}
	var rows:Array[Dictionary]=[]
	for row in nearby:
		var d:Dictionary=construction.definition(str(row.definition_id))
		if not supported(d):continue
		var r:=role(str(row.definition_id))
		var active:bool=construction.is_operational(str(row.id)) and _researched(construction,d,techs)
		var cap:=0
		if r=="generator" and active:
			var sample:Dictionary=world.sample(float(row.lat),float(row.lon),180+day)
			var climate:Variant=sample.get("climate",{})
			if climate is Dictionary:cap=solar_capacity(climate)
		elif r=="relay" and active:cap=RELAY_CAP
		rows.append({"id":str(row.id),"definition_id":str(row.definition_id),"role":r,"lat":float(row.lat),"lon":float(row.lon),"active":active,"capacity":cap,"demand":demand(str(row.definition_id)) if active else 0})
	var result:=allocate(world,rows)
	if result.is_empty():return {"ok":false,"reason":"Invalid bounded grid survey."}
	result["ok"]=true;result["day"]=day;result["selected"]=selected
	result["scope"]="Local proposed dispatch, game units/day. This is capacity planning; does not deliver power to recipes or buildings."
	return result

static func _arc(matrix:Array,a:int,b:int,capacity:int)->void:
	matrix[a][b]=capacity

# Node split enforces each transformer total throughput, even with multiple
# incoming and outgoing connections. Residual max flow never counts routing
# paths as new generation. Sorted nodes + BFS give deterministic allocation.
static func allocate(world,rows:Array)->Dictionary:
	if world==null or rows.size()>MAX_NODES:return {}
	var nodes:=rows.duplicate(true)
	if nodes.any(func(r):return not r is Dictionary or not r.get("id") is String):return {}
	nodes.sort_custom(func(a,b):return str(a.id)<str(b.id))
	var seen:Dictionary={};var supply:=0;var need:=0
	for row in nodes:
		if row.id.is_empty() or seen.has(row.id) or role(str(row.get("definition_id","")))!=row.get("role") or row.role.is_empty() or not row.get("active") is bool or not _number(row.get("lat"),-PI/2,PI/2) or not _number(row.get("lon"),-PI,PI) or not row.get("capacity") is int or not row.get("demand") is int:return {}
		var upper:=SOLAR_MAX if row.role=="generator" else RELAY_CAP if row.role=="relay" else 0
		if row.capacity<0 or row.capacity>upper or row.demand!=(demand(str(row.definition_id)) if row.active else 0) or (not row.active and row.capacity!=0):return {}
		seen[row.id]=true
		if row.role=="generator":supply+=row.capacity
		need+=row.demand
	var n:=2*nodes.size()+2;var source:=n-2;var sink:=n-1
	var matrix:Array=[]
	for i in n:
		var line:=PackedInt32Array();line.resize(n);matrix.append(line)
	var links:=0
	for i in nodes.size():
		var row:Dictionary=nodes[i];var incoming:=2*i;var outgoing:=incoming+1
		if not row.active:continue
		if row.role=="generator":_arc(matrix,source,outgoing,row.capacity)
		elif row.role=="relay":_arc(matrix,incoming,outgoing,row.capacity)
		elif row.role=="load":_arc(matrix,incoming,sink,row.demand)
		for j in nodes.size():
			if i==j or not nodes[j].active:continue
			var other:Dictionary=nodes[j]
			var metres:float=world.distance_m(float(row.lat),float(row.lon),float(other.lat),float(other.lon))
			if not is_finite(metres) or metres<0.0:return {}
			if row.role=="generator" and other.role=="relay" and metres<=SOURCE_LINK_M:
				_arc(matrix,outgoing,2*j,SOLAR_MAX);links+=1
			elif row.role=="relay" and other.role=="relay" and metres<=RELAY_LINK_M:
				_arc(matrix,outgoing,2*j,RELAY_LINK_CAP);links+=1
			elif row.role=="relay" and other.role=="load" and metres<=LOAD_LINK_M:
				_arc(matrix,outgoing,2*j,RELAY_LINK_CAP);links+=1
	var residual:Array=[]
	for line in matrix:residual.append(line.duplicate())
	var assigned:=0
	# At least one integer unit per augmentation, so <= MAX_NODES*SOLAR_MAX.
	while assigned<supply and assigned<need:
		var previous:=PackedInt32Array();previous.resize(n);previous.fill(-1);previous[source]=source
		var queue:Array[int]=[source];var head:=0
		while head<queue.size() and previous[sink]<0:
			var at:int=queue[head];head+=1
			for other in n:
				if previous[other]>=0 or residual[at][other]<=0:continue
				previous[other]=at;queue.append(other)
		if previous[sink]<0:break
		var flow:=mini(supply-assigned,need-assigned);var at:=sink
		while at!=source:
			var before:int=previous[at];flow=mini(flow,int(residual[before][at]));at=before
		at=sink
		while at!=source:
			var before:int=previous[at];residual[before][at]-=flow;residual[at][before]+=flow;at=before
		assigned+=flow
	var report:Array[Dictionary]=[];var used:=0;var served:=0
	for i in nodes.size():
		var row:Dictionary=nodes[i]
		var r:Dictionary={"id":row.id,"role":row.role,"active":row.active,"definition_id":row.definition_id,"capacity":row.capacity,"demand":row.demand,"allocation":0}
		if row.role=="generator":
			r.allocation=row.capacity-int(residual[source][2*i+1]);used+=r.allocation
		elif row.role=="relay":
			r.allocation=row.capacity-int(residual[2*i][2*i+1])
		elif row.role=="load":
			r.allocation=row.demand-int(residual[2*i][sink]);served+=r.allocation
		report.append(r)
	if assigned!=used or assigned!=served:return {}
	return {"generation_potential":supply,"requested":need,"allocated":assigned,"unused":supply-assigned,"shortfall":need-assigned,"links":links,"nodes":report}

static func caption(report:Dictionary)->String:
	if report.is_empty():return ""
	if not report.get("ok",false):return str(report.get("reason","Grid survey unavailable"))
	var selected:Dictionary={}
	for r in report.nodes:
		if r.id==report.selected:selected=r;break
	if selected.is_empty():return ""
	return "Renewable grid planning • %d allocated / %d requested units/day\nPotential %d • unused %d • shortage %d • %d links\nSelected %s: %d planned allocation / %d %s\n%s"%[report.allocated,report.requested,report.generation_potential,report.unused,report.shortfall,report.links,selected.role,selected.allocation,selected.demand if selected.role=="load" else selected.capacity,"demand" if selected.role=="load" else "capacity",report.scope]

# General utility inspector calls this near the selected camera point.
# Choose nearest registered actual building, no invented global grid.
static func view(session,point:Array,day:int)->Dictionary:
	if session==null or not session.ready or not session.synchronized(day) or point.size()!=2 or not _number(point[0],-PI/2,PI/2) or not _number(point[1],-PI,PI):return {}
	var sites:Array=session.construction.building_view_nearest(float(point[0]),float(point[1]),QUERY_M,MAX_NODES+1,IDS)
	if sites.is_empty():return {"ok":false,"reason":"No supported renewable-grid structures near this point."}
	for row in sites:
		if supported(session.construction.definition(str(row.definition_id))):
			return read(session.world,session.construction,str(row.id),day,session.current_techs())
	return {"ok":false,"reason":"No supported renewable-grid structures near this point."}
