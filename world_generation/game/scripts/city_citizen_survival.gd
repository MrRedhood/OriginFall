extends RefCounted
## Independent V2 camp survival. Canonical camp identities remain immutable.
## Food/water are drawn only from the same finite production ledger as crafting.
## Day-level abstract exposure, wellbeing, and nonviolent work refusal.
## Not a clinical model, not a crime simulator, and never a second stock ledger.
const SCHEMA:=1
const MAX_EVENTS:=96
const MAX_DAY:=40000000
const WATER_IDS:=[ "potable_water","spring_water","well_water","river_freshwater","stream_freshwater","lake_freshwater","rainwater","desalinated_water" ]
const FOOD_FIRST:=[ "camp_fruit_nut_ration","camp_dried_wild_forage","flatbread","leavened_bread","grain_porridge","dried_fruit","dried_fish","smoked_meat","hazelnut","deer_meat","rabbit_meat" ]
const EDIBLE_NUTS:=[ "hazelnut","chestnut","walnut","pine_nut","hickory_nut","pecan","coconut","brazil_nut","macadamia_nut" ]
const PREPARED_FOOD:=[ "flatbread","leavened_bread","dried_fish","smoked_meat","cheese","yogurt","dried_fruit","fruit_jam","pickled_vegetables","grain_porridge","canned_beans","canned_fish" ]
const RAW_MEALS:=[ "deer_meat","rabbit_meat","boar_meat","bison_meat","reindeer_meat","wild_bird_meat","wild_bird_egg","cow_milk","beef","sheep_milk","mutton","goat_milk","goat_meat","chicken_meat","chicken_egg" ]
const CAUSES:=[ "starvation","dehydration","cold exposure","heat exposure" ]
const CAMP_RADIUS_M:=2000.0
var _world
var _stock
var _construction
var _camp
var last_day:=0
var start_day:=0
var states:Dictionary={}
var _people:Dictionary={}
var _food_ids:Array[String]=[]
var _water_ids:Array[String]=[]
var _events:Array=[]
var _ration_ids:Dictionary={}
var ration_days:=0
var total_food:=0
var total_water:=0
var last_summary:Dictionary={}

func _init(world,production,construction,camp)->void:
	_world=world;_stock=production;_construction=construction;_camp=camp
	if camp!=null:
		for resident in camp.residents:
			var id:=str(resident.entity_id)
			_people[id]=resident.duplicate(true)
			states[id]={"hunger":0,"thirst":0,"cold":0,"heat":0,"wellbeing":75,"withholding":false,"sheltered":false,"death_day":-1,"cause":"","profession":""}
	if production!=null and production.catalog!=null and production.catalog.valid:
		for id in WATER_IDS:
			if production.catalog.has_resource(id):_water_ids.append(id)
		for id in FOOD_FIRST:
			if production.catalog.has_resource(id):_food_ids.append(id)
		for id in production.catalog.resource_ids():
			if id in _food_ids:continue
			var meta:Dictionary=production.catalog.resource(id)
			# Raw seed/cutting stocks, materials, hides, fat and inedible plant
			# anatomy are intentionally not accepted as ready meal stock.
			if str(meta.get("category",""))=="Wild fruits" and id not in ["elderberry","sloe","hawthorn_berry","rose_hip","tamarind_pod"] or id in EDIBLE_NUTS or id in PREPARED_FOOD or id in RAW_MEALS:
				_food_ids.append(id)

func _stable_ids()->Array:
	var ids:=states.keys();ids.sort();return ids

func synchronized(day:int)->bool:return last_day==day
func living_count()->int:
	var n:=0
	for st in states.values():
		if int(st.death_day)<0:n+=1
	return n
func workforce_capacity()->int:
	var n:=0
	for st in states.values():
		if int(st.death_day)<0 and not bool(st.withholding):n+=1
	return n
func living_residents()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0:out.append(_people[id].duplicate(true))
	return out
func workforce_residents()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0 and not bool(states[id].withholding):out.append(_people[id].duplicate(true))
	return out
func expected_reservation_ids()->Dictionary:return _ration_ids.duplicate()
func _receipt(day:int)->String:return "survival:%s:%d"%[str(_world.world_seed),day]

func _order(ids:Array,field:String,day:int)->Array:
	var ordered:=ids.duplicate()
	var ids_sorted:=_stable_ids()
	# Rotate equal-priority residents rather than feeding fixed IDs first.
	var pos:Dictionary={}
	for i in ids_sorted.size():pos[ids_sorted[i]]=posmod(i-day,ids_sorted.size())
	ordered.sort_custom(func(a,b):
		var av:int=int(states[a][field]);var bv:int=int(states[b][field])
		if av!=bv:return av>bv
		return int(pos[a])<int(pos[b]))
	return ordered

func _allocate(ids:Array,food_ids:Array[String],field:String,day:int)->Dictionary:
	var available:=ids.size()
	var fed:int=0;var requirements:Dictionary={}
	for resource in food_ids:
		var n:=mini(available-fed,_stock.available(resource))
		if n>0:requirements[resource]=n;fed+=n
		if fed>=available:break
	var people:Dictionary={}
	var ordered:=_order(ids,field,day)
	for i in fed:people[ordered[i]]=true
	return {"requirements":requirements,"people":people,"count":fed}

func _shelter_capacity()->int:
	if _construction==null or _camp==null or _camp.point.size()!=2:return 0
	var count:=0
	for row in _construction.list_instances():
		var id:String=str(row.get("id",""))
		if not _construction.is_operational(id):continue
		var d:Dictionary=_construction.definition(str(row.get("definition_id","")))
		if d.get("role")!="shelter" or int(d.get("capacity",0))<=0:continue
		if _world.distance_m(_camp.point[0],_camp.point[1],float(row.lat),float(row.lon))>CAMP_RADIUS_M:continue
		count+=int(d.capacity)
	return mini(count,living_count())

func _sheltered(ids:Array,day:int,temp:float)->Dictionary:
	var people:Dictionary={}
	var candidates:=_order(ids,"cold" if temp<15 else "heat",day)
	for i in mini(_shelter_capacity(),candidates.size()):people[candidates[i]]=true
	return people

func _severity(value:float)->int:return clampi(ceili(value/5.0),1,15)

func _death_row(id:String)->Dictionary:
	var st:Dictionary=states[id]
	var resident:Dictionary=_people[id]
	var name:String=str(resident.display_name)
	var profession:String=str(st.profession)
	var text:="%s%s died: %s."%[name," ("+profession+")" if not profession.is_empty() else "",str(st.cause)]
	return {"key":"death:"+id,"day":int(st.death_day),"kind":"event","entity_id":id,"name":name,"profession":profession,"cause":str(st.cause),"text":text}
func _append_event(day:int,key:String,text:String)->Dictionary:
	var e:Dictionary={"day":day,"key":key,"kind":"event","text":text}
	_events.append(e)
	while _events.size()>MAX_EVENTS:_events.pop_front()
	return e

func report_since(day:int)->Array:
	var result:Array=[]
	for event in _events:
		if int(event.day)>day:result.append(event.duplicate(true))
	for id in _stable_ids():
		if int(states[id].death_day)>day and int(states[id].death_day)>=0:result.append(_death_row(id))
	result.sort_custom(func(a,b):return int(a.day)<int(b.day) if int(a.day)!=int(b.day) else str(a.key)<str(b.key))
	return result

func advance_day(day:int)->Dictionary:
	if day==last_day:return {"ok":true,"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":0,"water":0,"deaths":[],"events":[]}
	if day!=last_day+1 or day>MAX_DAY or _camp==null or _camp.point.size()!=2 or _construction.current_day()!=day or _stock.clock!=day*24 or _stock.is_tick_pending():
		return {"ok":false,"reason":"Survival waits for the completed stock and construction boundary."}
	var ids:Array=[]
	for id in _stable_ids():
		if int(states[id].death_day)<0:ids.append(id)
	if ids.is_empty():
		last_day=day;last_summary={"day":day,"living":0,"workforce":0,"food":0,"water":0,"food_missing":0,"water_missing":0,"sheltered":0}
		return {"ok":true,"day":day,"living":0,"workforce":0,"food":0,"water":0,"deaths":[],"events":[]}
	# V2 civil calendar begins in July; geography/weather use the same
	# +180-day seasonal origin as ecology, farm fields and the HUD.
	var sample:Dictionary=_world.sample(float(_camp.point[0]),float(_camp.point[1]),180+day)
	var raw_temp:Variant=sample.get("temp",sample.get("climate",{}).get("temperature_c",null))
	if not (raw_temp is float or raw_temp is int) or not is_finite(float(raw_temp)):
		return {"ok":false,"reason":"Authoritative settlement temperature unavailable."}
	var temp:=float(raw_temp)
	var food:=_allocate(ids,_food_ids,"hunger",day)
	var water:=_allocate(ids,_water_ids,"thirst",day)
	var req:Dictionary=food.requirements.duplicate()
	req.merge(water.requirements)
	if not req.is_empty():
		var receipt:=_receipt(day)
		if not _stock.reserve_inputs(req,receipt):return {"ok":false,"reason":"Daily ration stock reservation refused: "+str(_stock.last_error)}
		if not _stock.consume_reservation(receipt):
			# A successful synchronous reservation always admits consume. If
			# authority disagrees, fail closed; never advance citizen counters.
			_stock.release_reservation(receipt)
			return {"ok":false,"reason":"Daily ration consumption refused."}
		_ration_ids[receipt]=true;ration_days+=1
		total_food+=int(food.count);total_water+=int(water.count)
	var sheltered:=_sheltered(ids,day,temp)
	var deaths:Array=[];var events:Array=[]
	var old_food_missing:int=int(last_summary.get("food_missing",0));var old_water_missing:int=int(last_summary.get("water_missing",0))
	var food_missing:=ids.size()-int(food.count);var water_missing:=ids.size()-int(water.count)
	if food_missing>0 and old_food_missing==0:
		events.append(_append_event(day,"survival:food_shortage:"+str(day),"Food shortage: %d of %d residents missed today's ration. Gather edible stock or arrange food production."%[food_missing,ids.size()]))
	elif food_missing==0 and old_food_missing>0:
		events.append(_append_event(day,"survival:food_rations_restored:"+str(day),"Every living resident received a food ration today. Previous hunger still requires recovery."))
	if water_missing>0 and old_water_missing==0:
		events.append(_append_event(day,"survival:water_shortage:"+str(day),"Water shortage: %d of %d residents missed today's ration. Replenish usable water urgently."%[water_missing,ids.size()]))
	elif water_missing==0 and old_water_missing>0:
		events.append(_append_event(day,"survival:water_rations_restored:"+str(day),"Every living resident received a water ration today. Previous dehydration still requires recovery."))
	var before:Dictionary={"hunger":0,"thirst":0,"cold":0,"heat":0}
	for id in ids:
		for field in before:before[field]=maxi(int(before[field]),int(states[id][field]))
	var starts:Array[String]=[];var ends:Array[String]=[]
	for id in ids:
		var st:Dictionary=states[id]
		var person_index:=str(id).get_slice("-",1).to_int()
		var fed:bool=food.people.has(id);var hydrated:bool=water.people.has(id);var inside:bool=sheltered.has(id)
		st.sheltered=inside
		var cold_limit:= -8.0 if inside else 2.0
		var heat_limit:= 38.0 if inside else 32.0
		st.hunger=maxi(0,int(st.hunger)-2) if fed else mini(100,int(st.hunger)+1)
		st.thirst=maxi(0,int(st.thirst)-2) if hydrated else mini(100,int(st.thirst)+ (2 if temp>heat_limit+8 else 1))
		st.cold=mini(100,int(st.cold)+_severity(cold_limit-temp)) if temp<cold_limit else maxi(0,int(st.cold)-2)
		st.heat=mini(100,int(st.heat)+_severity(temp-heat_limit)) if temp>heat_limit else maxi(0,int(st.heat)-2)
		var distress:=int(not fed)*3+int(not hydrated)*5+int(temp<cold_limit or temp>heat_limit)*4
		st.wellbeing=clampi(int(st.wellbeing)+(2 if distress==0 else -distress),0,100)
		# Actual unmet necessities, not a presumed mental diagnosis, drive
		# temporary voluntary withdrawal of work. No violent behavior.
		var prior:bool=st.withholding
		if prior:
			st.withholding=not (int(st.hunger)<=2 and int(st.thirst)<=1 and int(st.cold)<=3 and int(st.heat)<=3)
		else:st.withholding=(int(st.hunger)>=7+person_index%3 or int(st.thirst)>=4+person_index%3 or int(st.cold)>=8+person_index%3 or int(st.heat)>=8+person_index%3) and int(st.wellbeing)<=32+person_index%9
		var cause:=""
		if int(st.thirst)>=7+person_index%3:cause="dehydration"
		elif int(st.cold)>=14+person_index%5:cause="cold exposure"
		elif int(st.heat)>=14+person_index%5:cause="heat exposure"
		elif int(st.hunger)>=22+person_index%7:cause="starvation"
		if not cause.is_empty():
			st.death_day=day;st.cause=cause;st.withholding=false;st.sheltered=false
			st.profession=str(_people[id].get("profession","")).left(80)
			deaths.append(_death_row(id));continue
		if bool(st.withholding)!=prior:
			if st.withholding:starts.append(str(_people[id].display_name))
			else:ends.append(str(_people[id].display_name))
	var risks:Dictionary={"hunger":12,"thirst":3,"cold":7,"heat":7}
	var labels:Dictionary={"hunger":"Prolonged hunger puts survival at risk. Provide food.", "thirst":"Danger: sustained lack of water can become fatal. Replenish water now.", "cold":"Danger: prolonged cold exposure. Build usable shelter and protect residents.", "heat":"Danger: prolonged extreme heat. Provide shelter and water."}
	for field in risks:
		var current:=0
		for id in ids:current=maxi(current,int(states[id][field]))
		if int(before[field])<int(risks[field]) and current>=int(risks[field]):
			events.append(_append_event(day,"survival:"+str(field)+"_danger:"+str(day),labels[field]))
	if not starts.is_empty():events.append(_append_event(day,"protest:start:"+str(day),"%d resident%s stopped work in protest over unmet basic needs: %s."%[starts.size(),"" if starts.size()==1 else "s",", ".join(starts)]))
	if not ends.is_empty():events.append(_append_event(day,"protest:end:"+str(day),"%d resident%s returned to work after their basic needs improved: %s."%[ends.size(),"" if ends.size()==1 else "s",", ".join(ends)]))
	last_day=day
	last_summary={"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":int(food.count),"water":int(water.count),"food_missing":ids.size()-int(food.count),"water_missing":ids.size()-int(water.count),"sheltered":sheltered.size()}
	return {"ok":true,"day":day,"living":living_count(),"workforce":workforce_capacity(),"food":food.count,"water":water.count,"deaths":deaths,"events":events}

func snapshot()->Dictionary:
	return {"schema":SCHEMA,"start_day":start_day,"last_day":last_day,"states":states.duplicate(true),"events":_events.duplicate(true),"ration_days":ration_days,"total_food":total_food,"total_water":total_water,"summary":last_summary.duplicate(true)}

static func _whole(value:Variant,minimum:int,maximum:int)->bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value)==floorf(float(value)) and int(value)>=minimum and int(value)<=maximum

func restore(raw:Variant,completed_day:int,production_data:Dictionary)->bool:
	if not _whole(completed_day,0,MAX_DAY) or not production_data.get("reservations") is Dictionary:return false
	# Backward-compatible: previous V2 saves had no survival accounting.
	# Begin new survival at that save's completed day, not at an invented
	# historical ration/death record.
	var candidate:=snapshot()
	if raw==null or raw is Dictionary and raw.is_empty():
		candidate.start_day=completed_day;candidate.last_day=completed_day
	elif raw is Dictionary:
		candidate=raw
	else:return false
	if candidate.size()!=9 or candidate.get("schema")!=SCHEMA or not _whole(candidate.get("last_day"),maxi(0,completed_day-1),completed_day) or not _whole(candidate.get("start_day"),0,int(candidate.last_day)):return false
	var first:=int(candidate.start_day);var day:=int(candidate.last_day)
	if not _whole(candidate.get("ration_days"),0,day-first) or not _whole(candidate.get("total_food"),0,(day-first)*_people.size()) or not _whole(candidate.get("total_water"),0,(day-first)*_people.size()):return false
	if not candidate.get("states") is Dictionary or candidate.states.size()!=_people.size() or not candidate.get("events") is Array or candidate.events.size()>MAX_EVENTS or not candidate.get("summary") is Dictionary:return false
	var restored:Dictionary={}
	for id in _stable_ids():
		var st:Variant=candidate.states.get(id)
		if not st is Dictionary or st.size()!=10:return false
		for field in ["hunger","thirst","cold","heat","wellbeing"]:
			if not _whole(st.get(field),0,100):return false
		if not st.get("withholding") is bool or not st.get("sheltered") is bool or not _whole(st.get("death_day"),-1,day) or not st.get("cause") is String or not st.get("profession") is String:return false
		var dead:=int(st.death_day)>=0
		var index:=str(id).get_slice("-",1).to_int()
		var expected_cause:=""
		if int(st.thirst)>=7+index%3:expected_cause="dehydration"
		elif int(st.cold)>=14+index%5:expected_cause="cold exposure"
		elif int(st.heat)>=14+index%5:expected_cause="heat exposure"
		elif int(st.hunger)>=22+index%7:expected_cause="starvation"
		if dead:
			if int(st.death_day)<=first or st.cause not in CAUSES or st.withholding or st.sheltered:return false
			if st.profession!=str(_people[id].get("profession","")).left(80):return false
			if st.cause!=expected_cause:return false
		elif not st.cause.is_empty() or not st.profession.is_empty() or not expected_cause.is_empty():return false
		var copy:Dictionary=st.duplicate(true)
		for field in ["hunger","thirst","cold","heat","wellbeing","death_day"]:copy[field]=int(copy[field])
		restored[id]=copy
	var restored_events:Array=[];var keys:Dictionary={};var previous_day:=first
	for row in candidate.events:
		if not row is Dictionary or row.size()!=4 or not _whole(row.get("day"),previous_day,day) or int(row.day)<=first or row.get("kind")!="event" or not row.get("key") is String or not row.get("text") is String or row.text.is_empty() or row.text.length()>512:return false
		var suffix:=":"+str(int(row.day))
		var prefix:String=str(row.key).trim_suffix(suffix)
		if str(row.key)!=prefix+suffix or prefix not in ["protest:start","protest:end","survival:food_shortage","survival:food_rations_restored","survival:water_shortage","survival:water_rations_restored","survival:hunger_danger","survival:thirst_danger","survival:cold_danger","survival:heat_danger"] or keys.has(row.key):return false
		keys[row.key]=true;previous_day=int(row.day)
		restored_events.append({"key":row.key,"day":previous_day,"kind":"event","text":row.text})
	var summary:Dictionary=candidate.summary.duplicate(true)
	if summary.is_empty() and day>first:return false
	if not summary.is_empty():
		if summary.size()!=8 or not _whole(summary.get("day"),day,day):return false
		var before:=0;var alive:=0;var workforce:=0
		for st in restored.values():
			if int(st.death_day)<0 or int(st.death_day)>=day:before+=1
			if int(st.death_day)<0:alive+=1;workforce+=int(not st.withholding)
		for field in ["living","workforce","food","water","food_missing","water_missing","sheltered"]:
			if not _whole(summary.get(field),0,before):return false
			summary[field]=int(summary[field])
		if summary.living!=alive or summary.workforce!=workforce or summary.food+summary.food_missing!=before or summary.water+summary.water_missing!=before:return false
		summary.day=day
	var receipt_ids:Dictionary={};var counted_food:=0;var counted_water:=0
	var prefix:="survival:%s:"%str(_world.world_seed)
	for id in production_data.reservations:
		if not str(id).begins_with("survival:"):continue
		if not str(id).begins_with(prefix):return false
		var suffix:String=str(id).substr(prefix.length())
		if not suffix.is_valid_int():return false
		var ration_day:=int(suffix)
		if ration_day<=first or ration_day>day or str(id)!=_receipt(ration_day):return false
		var receipt:Variant=production_data.reservations[id]
		if not receipt is Dictionary or receipt.get("status")!="consumed" or not _whole(receipt.get("hour"),ration_day*24,ration_day*24) or not receipt.get("requirements") is Dictionary or receipt.requirements.is_empty():return false
		var ration_food:=0;var ration_water:=0
		for resource in receipt.requirements:
			var amount:Variant=receipt.requirements[resource]
			if not _whole(amount,1,_people.size()):return false
			if resource in _food_ids:ration_food+=int(amount)
			elif resource in _water_ids:ration_water+=int(amount)
			else:return false
		var alive_before:=0
		for st in restored.values():
			if int(st.death_day)<0 or int(st.death_day)>=ration_day:alive_before+=1
		if ration_food>alive_before or ration_water>alive_before:return false
		counted_food+=ration_food;counted_water+=ration_water;receipt_ids[id]=true
	if receipt_ids.size()!=int(candidate.ration_days) or counted_food!=int(candidate.total_food) or counted_water!=int(candidate.total_water):return false
	states=restored;_events=restored_events;_ration_ids=receipt_ids
	start_day=first;last_day=day;ration_days=receipt_ids.size();total_food=counted_food;total_water=counted_water;last_summary=summary
	return true
