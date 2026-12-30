extends RefCounted
## Pure bounded relocation progress. Construction owns coordinates, occupancy,
## paid materials and condition. A named builder must advance each distinct
## calendar day. No population or ledger mutation occurs in this helper.
const Policy="originfall.portable_relocation.v1"
const MAX_MOVES:=16
const MAX_ACTIVE:=32
const REACH:=96.0
const TRAVEL_PER_DAY_MM:=24000
const Catalog=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
static func active(r:Dictionary)->bool:
	var moves:Variant=r.get("portable_moves",[])
	return moves is Array and not moves.is_empty() and moves.back() is Dictionary and moves.back().get("completed_day",-1)==-1
static func total_work(r:Dictionary)->int:
	var n:=0
	for m in r.get("portable_moves",[]):n+=m.get("work",[]).size()
	return n
static func work_before(r:Dictionary,day:int)->int:
	var n:=0
	for m in r.get("portable_moves",[]):
		for w in m.work:
			if int(w.day)<day:n+=1
	return n
static func worked_on(r:Dictionary,day:int)->bool:
	for m in r.get("portable_moves",[]):
		for w in m.work:
			if int(w.day)==day:return true
	return false
static func site(r:Dictionary)->Dictionary:
	return {"lat":float(r.lat),"lon":float(r.lon),"height_m":float(r.height_m),"tiles":r.tiles.duplicate(true),"orientation_deg":int(r.orientation_deg),"site_conditional":bool(r.site_conditional)}
static func _same(a:Dictionary,b:Dictionary)->bool:
	if a.size()!=b.size():return false
	for key in ["lat","lon","height_m"]:
		if absf(float(a.get(key,INF))-float(b.get(key,-INF)))>0.00000001:return false
	if a.get("orientation_deg")!=b.get("orientation_deg") or a.get("site_conditional")!=b.get("site_conditional"):return false
	for k in ["x","z","width","depth"]:
		if int(a.tiles.get(k,-1))!=int(b.tiles.get(k,-2)):return false
	return true
static func _whole(v:Variant,lo:int,hi:int)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and floorf(float(v))==float(v) and int(v)>=lo and int(v)<=hi
static func _num(v:Variant)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v))
static func valid_site(s:Variant,world,d:Dictionary)->bool:
	if not s is Dictionary or s.size()!=6 or not s.get("site_conditional") is bool or not _whole(s.get("orientation_deg"),0,270) or int(s.orientation_deg)%90!=0 or not Tiles.valid_rectangle(s.get("tiles",{})):return false
	for k in ["lat","lon","height_m"]:
		if not _num(s.get(k)):return false
	var t:Dictionary=Tiles.snap(world,float(s.lat),float(s.lon),Tiles.dimensions(d,int(s.orientation_deg)))
	if t.is_empty() or world.distance_m(float(s.lat),float(s.lon),float(t.lat),float(t.lon))>.00001:return false
	for k in t.tiles:
		if int(s.tiles.get(k,-1))!=int(t.tiles[k]):return false
	return absf(float(world.sample(float(s.lat),float(s.lon),0).get("height",INF))-float(s.height_m))<=.05
static func distance_mm(world,a:Dictionary,b:Dictionary)->int:
	var d:float=world.distance_m(a.lat,a.lon,b.lat,b.lon)
	return roundi(d*1000) if is_finite(d) and d>0 and d<=REACH else -1
static func dry_route(world,a:Dictionary,b:Dictionary,day:int)->bool:
	var dist:=distance_mm(world,a,b)
	if dist<1:return false
	var steps:=maxi(1,ceili(float(dist)/8000))
	for i in range(steps+1):
		var t:=float(i)/steps
		var sample:Dictionary=world.sample(lerpf(a.lat,b.lat,t),lerpf(a.lon,b.lon,t),180+day)
		var cost:=float(sample.get("travel_cost",INF))
		if sample.get("water","unknown")!="none" or not is_finite(cost) or cost>4.0 or "steep terrain" in sample.get("hazards",[]):return false
	return true
static func requirements(d:Dictionary,dist:int)->Array[int]:
	var hours:=0
	for s in d.stages:hours+=int(s.labor_hours)
	return [maxi(8,ceili(hours*.30)),dist,maxi(8,ceili(hours*.40))]
static func create(r:Dictionary,target:Dictionary,day:int,world)->Dictionary:
	if not Catalog.has(str(r.definition_id)) or not r.has("tiles") or active(r) or r.get("portable_moves",[]).size()>=MAX_MOVES:return {}
	var a:=site(r);var dist:=distance_mm(world,a,target)
	if dist<1 or not dry_route(world,a,target,day):return {}
	return {"from":a,"to":target.duplicate(true),"requested_day":day,"distance_mm":dist,"work":[],"completed_day":-1}
static func phase(m:Dictionary,d:Dictionary)->Dictionary:
	var req:=requirements(d,int(m.distance_mm))
	var progress:=[0,0,0]
	for w in m.work:progress[int(w.phase)]+=int(w.amount)
	for i in 3:
		if int(progress[i])<req[i]:return {"phase":i,"done":progress[i],"required":req[i]}
	return {"phase":3,"done":0,"required":0}
static func advance(m:Dictionary,d:Dictionary,day:int)->bool:
	if m.completed_day!=-1 or day<=int(m.requested_day) or (not m.work.is_empty() and day<=int(m.work.back().day)):return false
	var p:=phase(m,d)
	if p.phase==3:return false
	var amount:=mini(TRAVEL_PER_DAY_MM if p.phase==1 else 8,int(p.required)-int(p.done))
	m.work.append({"day":day,"phase":int(p.phase),"amount":amount})
	if phase(m,d).phase==3:m.completed_day=day
	return true
static func valid_record(r:Dictionary,world,d:Dictionary,day:int)->bool:
	if not r.has("portable_moves"):return true
	var moves:Variant=r.portable_moves
	if not Catalog.has(str(r.definition_id)) or not r.has("tiles") or not moves is Array or moves.is_empty() or moves.size()>MAX_MOVES or r.status not in ["complete","repairing","cancelled"]:return false
	var previous:Dictionary={};var last_day:=int(r.created_day)
	for i in moves.size():
		var m:Variant=moves[i]
		if not m is Dictionary or m.size()!=6 or not valid_site(m.get("from"),world,d) or not valid_site(m.get("to"),world,d) or not _whole(m.get("requested_day"),last_day,day) or not _whole(m.get("distance_mm"),1,96000) or distance_mm(world,m.from,m.to)!=int(m.distance_mm) or not _whole(m.get("completed_day"),-1,day+1) or not m.get("work") is Array:return false
		if Tiles.overlaps(m.from.tiles,m.to.tiles) or (not previous.is_empty() and not _same(previous,m.from)):return false
		if not dry_route(world,m.from,m.to,int(m.requested_day)):return false
		var req:=requirements(d,int(m.distance_mm));var replay:Dictionary=m.duplicate(true);replay.work=[];replay.completed_day=-1
		if m.work.size()>ceili(req[0]/8.0)+ceili(req[1]/float(TRAVEL_PER_DAY_MM))+ceili(req[2]/8.0):return false
		for w in m.work:
			if not w is Dictionary or w.size()!=3 or not _whole(w.get("day"),int(m.requested_day)+1,int(r.last_day)) or not _whole(w.get("phase"),0,2) or not _whole(w.get("amount"),1,TRAVEL_PER_DAY_MM):return false
			if int(w.phase)==1 and not dry_route(world,m.from,m.to,int(w.day)):return false
			if not advance(replay,d,int(w.day)):return false
			var actual:Dictionary=replay.work.back()
			if int(actual.phase)!=int(w.phase) or int(actual.amount)!=int(w.amount):return false
		if int(replay.completed_day)!=int(m.completed_day):return false
		if int(m.completed_day)==-1:
			if i!=moves.size()-1 or r.status!="complete" or int(r.crew)>1 or not _same(site(r),m.from):return false
		else:
			previous=m.to;last_day=int(m.completed_day)
			if i==moves.size()-1 and not _same(site(r),m.to):return false
	return true

static func normalize_record(r:Dictionary,world)->void:
	for m in r.get("portable_moves",[]):
		for k in ["requested_day","distance_mm","completed_day"]:m[k]=int(m[k])
		for key in ["from","to"]:
			var t:Dictionary=m[key]
			for k in t.tiles:t.tiles[k]=int(t.tiles[k])
			var p:Array=world.from_global_meters(float(t.tiles.x)+float(t.tiles.width)/2,float(t.tiles.z)+float(t.tiles.depth)/2)
			t.lat=p[0];t.lon=p[1];t.height_m=float(t.height_m);t.orientation_deg=int(t.orientation_deg)
		for w in m.work:
			for k in ["day","phase","amount"]:w[k]=int(w[k])
