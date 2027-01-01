extends RefCounted
## Read-only household evidence plus explicitly confirmed ordinary commands.
## Recent closures are indexed by the incident day, never a copied occupancy list.
const Tents=preload("res://game/scripts/city_portable_shelter_catalog.gd")

static func report(net,s,day:int,event_day:int,site:String)->Dictionary:
	if net==null or s==null or net._owner!=s.construction or net._people!=s.survival or net._stock!=s.production:return {}
	if net._last!=day or not s.synchronized(day) or event_day>day or net._history.is_empty():return {}
	var index:int=event_day-int(net._history[0].day)
	if index<0 or index>=net._history.size():return {}
	var event:Dictionary=net._history[index]
	if event.day!=event_day or not event.sites.has(site) or site not in event.displaced.values():return {}
	var c=s.construction
	var b:Dictionary=c.get_instance(site)
	if b.is_empty():return {}
	var layout:Dictionary=s.survival._current_households()
	var registered:Dictionary=s.survival.registered_locations()
	var rows:Array=[]
	var counts:={"unassigned":0,"planned":0,"interim":0,"relocated":0,"returned":0,"deceased":0}
	var ids:Array=event.displaced.keys()
	ids.sort()
	for person in ids:
		if event.displaced[person]!=site:continue
		var identity:Dictionary=s.survival.career_identity(person)
		if identity.is_empty():return {}
		var current:Dictionary=layout.assigned.get(person,{})
		var bed:String=current.get("id","")
		var status:="unassigned"
		if int(identity.death_day)>=0:status="deceased"
		elif not bed.is_empty():
			if registered.get(person,{}).get("id")!=bed:status="planned"
			elif bed==site:status="returned"
			elif current.get("interim",false):status="interim"
			else:status="relocated"
		counts[status]+=1
		rows.append({"person":person,"name":identity.display_name,"initial_plan":event.bed_plan.get(person,""),"bed":bed,"status":status})
	var receipt:=""
	var restored_day:=-1
	for repair in b.repair_log:
		if int(repair.day)<=event_day:continue
		var key:String=c._repair_receipt(site,int(repair.serial))
		if s.production.reservation(key).get("status")!="consumed":return {}
		receipt=key
		restored_day=int(repair.day)
		break
	var state:="damaged"
	if restored_day>=0:state="repaired"
	elif int(net._burning.get(site,0))>0:state="burning"
	elif b.status=="repairing":state="repairing"
	elif b.status!="complete":state="unavailable"
	var quote:Dictionary={}
	if state=="damaged":quote=net.recovery(site,day)
	var can_request:bool=quote.get("ok",false) and quote.missing.is_empty() and quote.initial_requested_workers>0 and int(quote.receipt_capacity)>0
	return {"day":day,"event_day":event_day,"site":site,"rows":rows,"counts":counts,"state":state,"operational":c.is_operational(site),"restored_day":restored_day,"receipt":receipt,"repair":quote,"can_request":can_request}

static func repair(net,s,review:Dictionary)->Dictionary:
	if not review.get("can_request",false) or not review.get("site") is String or not review.get("day") is int or not review.get("event_day") is int:return {}
	var fresh:=report(net,s,review.day,review.event_day,review.site)
	if fresh!=review:return {}
	var result:Dictionary=s.command({"api":1,"action":"repair","instance_id":fresh.site},fresh.day)
	if result.ok and net._journal!=null:
		net._journal.record(fresh.day,"Day %d incident · Repair requested for %s. Work pending."%[fresh.event_day,fresh.site],"decision")
	return result

static func shelter(net,s,day:int,event_day:int,site:String,type:String,point:Array)->Dictionary:
	var current:=report(net,s,day,event_day,site)
	if current.is_empty() or current.counts.unassigned==0 or not Tents.has(type) or point.size()!=2:return {}
	for value in point:
		if typeof(value) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(value):return {}
	var c=s.construction
	var def:Dictionary=c.definition(type)
	if def.is_empty() or not def.get("procedural_portable_shelter",false):return {}
	var q:Dictionary=c.assess(type,point[0],point[1],day,s.current_techs(),s.current_era())
	if not q.get("ok",false) or q.get("result")=="conditional":return {}
	var distance:float=s.world.distance_m(s.camp.point[0],s.camp.point[1],q.lat,q.lon)
	if distance>s.survival.CAMP_RADIUS_M:return {}
	var bill:Dictionary={}
	var hours:=0
	for stage in def.stages:
		hours+=int(stage.labor_hours)
		for item in stage.materials:bill[item]=int(bill.get(item,0))+int(stage.materials[item])
	var missing:Dictionary={}
	for item in bill:
		var gap:int=bill[item]-s.production.available(item)
		if gap>0:missing[item]=gap
	return {"day":day,"event_day":event_day,"site":site,"type":type,"point":point.duplicate(),"capacity":int(def.capacity),"materials":bill,"hours":hours,"missing":missing,"need":current.counts.unassigned,"ready":missing.is_empty() and s.production.receipt_capacity_remaining()>=def.stages.size()}

static func place(net,s,q:Dictionary)->Dictionary:
	if not q.get("ready",false) or not q.get("point") is Array or not q.get("day") is int or not q.get("event_day") is int or not q.get("site") is String or not q.get("type") is String:return {}
	var fresh:=shelter(net,s,q.day,q.event_day,q.site,q.type,q.point)
	if fresh!=q:return {}
	var result:Dictionary=s.command({"api":1,"action":"place","definition_id":q.type,"lat":q.point[0],"lon":q.point[1],"accept_conditional":false},q.day)
	if result.ok and net._journal!=null:
		net._journal.record(q.day,"Day %d incident · Temporary shelter %s planned for %d beds. Construction pending."%[q.event_day,result.instance.id,q.capacity],"decision")
	return result
