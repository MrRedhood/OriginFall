extends RefCounted
## A finite, permanent memorial service on the exact retained cemetery.
## Real deceased citizen identities and existing parents/children only.
## One willing care-worker shift and two stone units plus one branch per
## grave. No organism is created/deleted, no direct death prevention.
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const ID:="PBL-000198"
const MATERIALS:={"river_pebble":2,"oak_branch":1}
const REACH:=160.0
const MAX_MOURNERS:=3
const MAX_SITES:=32
const RELIEF:=2
static func matches(d:Dictionary)->bool:
	return d.get("id")==ID and d.get("name")=="Cemetery and memorial ground module" and d.get("role")=="exterior" and Exteriors.matches(d)
static func capacity(d:Dictionary)->int:
	return clampi(floori(float(d.width_m)*float(d.depth_m)/4.0),1,200) if matches(d) else 0
static func notes(d:Dictionary)->String:
	return "Permanent local cemetery: %d finite memorial lots, one willing care-worker shift, two owned river pebbles and one owned oak branch per burial. Only actual prior-day deceased citizens; burials record name, last profession, cause and death date. Up to three available living parents/children receive modest one-time wellbeing support. Completed sites within 160m; full grounds require another cemetery. No death prevention or identity deletion."%capacity(d)
static func _near(world,owner,b:Dictionary)->bool:
	var center:Array=owner.camp_center
	return center.size()==2 and not b.is_empty() and world.distance_m(center[0],center[1],float(b.lat),float(b.lon))<=REACH
static func active_sites(world,owner,stock,techs:Array,era:String,graves:Dictionary,day:int)->Array:
	var d:Dictionary=owner.definition(ID)
	if not owner.tile_placement_enabled() or not matches(d):return []
	var gate:String=owner.research_family(ID)
	if gate.is_empty() or "research."+gate not in techs or not stock.catalog.era_allows(era,str(d.era)):return []
	var center:Array=owner.camp_center
	if center.size()!=2:return []
	var rows:Array=owner.building_view_nearest(center[0],center[1],REACH,MAX_SITES+1,[ID])
	var selected:Array=[]
	# When nearest cemetery sites overflow, don't let permanently full
	# sites hide an available ground elsewhere in the local settlement.
	# Scalar rows are bounded by the existing construction cap; only 32
	# eligible sites survive this on-demand fallback.
	if rows.size()>MAX_SITES:rows=owner.building_view_rows()
	for b in rows:
		if b.definition_id!=ID or int(graves.get(b.id,0))>=capacity(d) or not _near(world,owner,b) or not owner.is_operational(str(b.id)) or not paid_site(world,owner,stock,str(b.id),day):continue
		var meters:=float(world.distance_m(center[0],center[1],float(b.lat),float(b.lon)))
		selected.append({"id":str(b.id),"distance":meters})
		selected.sort_custom(func(a,c):return a.distance<c.distance if a.distance!=c.distance else a.id<c.id)
		if selected.size()>MAX_SITES:selected.pop_back()
	return selected
static func awaiting(people:Dictionary,buried:Dictionary,day:int)->Array:
	var queue:Array=[]
	for id in people:
		var p:Dictionary=people[id]
		if bool(p.alive) or int(p.death_day)<0 or int(p.death_day)>=day or buried.has(id):continue
		queue.append(p)
	queue.sort_custom(func(a,b):return int(a.death_day)<int(b.death_day) if a.death_day!=b.death_day else str(a.entity_id)<str(b.entity_id))
	return queue
static func waiting_count(people:Dictionary,buried:Dictionary,day:int)->int:
	var count:=0
	for id in people:
		var p:Dictionary=people[id]
		if not bool(p.alive) and int(p.death_day)>=0 and int(p.death_day)<day and not buried.has(id):count+=1
	return count
static func kin(a:Dictionary,b:Dictionary)->bool:
	var x:String=a.entity_id;var y:String=b.entity_id
	return x!=y and (a.get("mother_id","")==y or a.get("father_id","")==y or b.get("mother_id","")==x or b.get("father_id","")==x)
static func mourners(dead:Dictionary,people:Dictionary,blocked:Dictionary,day:int,limit:int)->Array:
	var rows:Array=[]
	for id in people:
		var p:Dictionary=people[id]
		if bool(p.alive) and int(p.joined_day)<day and not blocked.has(id) and kin(dead,p):rows.append(str(id))
	rows.sort()
	return rows.slice(0,mini(MAX_MOURNERS,limit))
static func make_record(dead:Dictionary,site:String,worker:String,mourn:Array)->Dictionary:
	return {"resident":str(dead.entity_id),"name":str(dead.display_name),"profession":str(dead.profession),"cause":str(dead.cause),"death_day":int(dead.death_day),"station":site,"worker":worker,"mourners":mourn.duplicate()}
static func paid_site(world,owner,stock,station:String,day:int)->bool:
	var b:Dictionary=owner.get_instance(station);var d:Dictionary=owner.definition(ID)
	if not owner.tile_placement_enabled() or b.is_empty() or b.definition_id!=ID or not matches(d) or int(b.created_day)>=day or int(b.stage_index)!=d.stages.size() or not _near(world,owner,b):return false
	if b.has("demolition"):return false
	var receipt:Dictionary=stock.reservation("build:"+station+":stage:"+str(d.stages.size()-1))
	return receipt.get("status")=="consumed" and int(receipt.get("hour",-1))>=0 and int(receipt.hour)<=day*24
static func validate_row(raw:Variant,people:Dictionary,world,owner,stock,day:int)->Dictionary:
	if not raw is Dictionary or raw.size()!=8 or not raw.get("resident") is String or not raw.get("station") is String or not raw.get("worker") is String or not raw.get("mourners") is Array or raw.mourners.size()>MAX_MOURNERS:return {}
	var dead:Dictionary=people.get(raw.resident,{});var worker:Dictionary=people.get(raw.worker,{})
	if dead.is_empty() or worker.is_empty() or bool(dead.alive) or int(dead.death_day)<0 or int(dead.death_day)>=day or int(worker.joined_day)>=day or day-int(worker.birth_day)<18*365 or (int(worker.death_day)>=0 and int(worker.death_day)<day) or not paid_site(world,owner,stock,raw.station,day):return {}
	var expected:=make_record(dead,raw.station,raw.worker,raw.mourners)
	for field in ["name","profession","cause"]:
		if not raw.get(field) is String or raw[field]!=expected[field]:return {}
	var date:Variant=raw.get("death_day")
	if not (date is int or date is float) or not is_finite(float(date)) or date!=expected.death_day:return {}
	var seen:Dictionary={}
	for id in raw.mourners:
		if not id is String or id==raw.worker or seen.has(id) or not people.has(id):return {}
		var p:Dictionary=people[id]
		if int(p.joined_day)>=day or (int(p.death_day)>=0 and int(p.death_day)<day) or not kin(dead,p):return {}
		seen[id]=true
	return expected
