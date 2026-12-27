class_name OriginFallPlantEcology
extends RefCounted
## Authoritative per-materialized-plant stock, in abstract integer game units.
## Weather and clock are explicit simulation inputs; never a render hook.
const SCHEMA:=2
const MAX_PLANTS:=50000
const MAX_CALL_WORK:=10000
const MAX_SEEDS:=3
const PATH:="res://data/plant_ecology_profiles.json"
var world_seed:int
var profiles:Dictionary={}
var plants:Dictionary={}
var clock:int=0
var ordered_ids:Array[String]=[]
var cursor:int=0
var pending:bool=false
var changed:Dictionary={}
# Optional independent-world occupied-footprint policy. Derived callback never saved.
var _occupation_guard:Callable

func set_occupation_guard(guard:Callable=Callable())->void:
	_occupation_guard=guard

func growth_occupation(id:String,asset:String)->String:
	return str(_occupation_guard.call(id,asset)) if _occupation_guard.is_valid() else ""

func _init(seed:int=0)->void:
	world_seed=seed
	var data=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if data is Dictionary:profiles=data

func _id_ok(id:String)->bool:
	return not id.is_empty() and id.length()<=160 and (not id.begins_with("PLANT:") or id.begins_with("PLANT:"+str(world_seed)+":"))

func _weather_precision(value:float)->float:
	# Quantize ONLY derived environmental scalar samples. This keeps identical
	# weather values after JSON floating-point roundtrip, never changes stocks,
	# age, species, development or source location.
	var normalized:=roundf(value*1000000.0)/1000000.0
	return 0.0 if normalized==0.0 else normalized

func _habitat(input:Dictionary)->Dictionary:
	var temperature:float=input.get("temperature_c",input.get("temp",20.0))
	var moisture:float=input.get("humidity",input.get("moisture",0.5))
	if not is_finite(temperature) or not is_finite(moisture):return {}
	return {"temperature":_weather_precision(clampf(temperature,-100,100)),"moisture":_weather_precision(clampf(moisture,0,1)),"water":str(input.get("water","none")),"suitable":bool(input.get("suitable",true)),"bloom":bool(input.get("bloom",true)),"growth_active":bool(input.get("growth_active",true)),"dormant_survival":bool(input.get("dormant_survival",false))}

func register_initial(id:String,asset:String,habitat:Dictionary={},planted:bool=false)->bool:
	if not _id_ok(id) or not profiles.has(asset):return false
	if plants.has(id):return plants[id].asset==asset # No respawn, no stock increase.
	if pending or plants.size()>=MAX_PLANTS or planted:return false
	var h:=_habitat(habitat)
	if h.is_empty():return false
	var p:Dictionary=profiles[asset]
	# Initial world-distribution materialization only; actual new plants
	# must use plant_from_seed or seed_or_replant.
	var row:Dictionary={"asset":asset,"stage":"mature","growth":int(p.growth_ticks),"stress":0,"edible":int(p.edible_capacity),"nectar":int(p.nectar_capacity) if h.bloom else 0,"wood":int(p.wood_capacity),"seeds":1,"age":int(p.growth_ticks),"last_size":int(p.growth_ticks),"generation":0,"last_seed_tick":clock,"ready_tick":clock,"habitat":h,"home":h.duplicate(true),"natural_regeneration":bool(habitat.get("natural_regeneration",not planted)),"registered_tick":clock}
	if not _suitable(row):return false
	plants[id]=row
	ordered_ids.insert(ordered_ids.bsearch(id),id)
	changed[id]=true
	return true

func plant_from_seed(source:String,id:String,habitat:Dictionary)->bool:
	if pending or not plants.has(source) or plants.has(id) or not _id_ok(id) or plants.size()>=MAX_PLANTS:return false
	var parent:Dictionary=plants[source]
	if parent.stage!="mature" or parent.seeds<1:return false
	if not growth_occupation(id,parent.asset).is_empty():return false
	var h:=_habitat(habitat)
	if h.is_empty():return false
	var row:Dictionary={"asset":parent.asset,"stage":"seed","growth":0,"stress":0,"edible":0,"nectar":0,"wood":0,"seeds":0,"age":0,"last_size":0,"generation":0,"last_seed_tick":clock,"ready_tick":clock,"habitat":h,"home":parent.home.duplicate(true),"natural_regeneration":bool(habitat.get("natural_regeneration",true)),"registered_tick":clock}
	if not _suitable(row):return false
	parent.seeds=int(parent.seeds)-1
	plants[id]=row;ordered_ids.insert(ordered_ids.bsearch(id),id)
	changed[source]=true;changed[id]=true
	return true

func update_habitat(id:String,habitat:Dictionary)->bool:
	if pending or not plants.has(id):return false
	var h:=_habitat(habitat)
	if h.is_empty():return false
	plants[id].habitat=h
	if not h.bloom or not h.growth_active or not _suitable(plants[id]):plants[id].nectar=0
	return true

func _suitable(r:Dictionary)->bool:
	var h:Dictionary=r.habitat;var home:Dictionary=r.home;var p:Dictionary=profiles[r.asset]
	if not h.suitable:return false
	if bool(p.water_habitat)!=(h.water!="none"):return false
	if p.water_habitat and h.water!=home.water:return false
	# Regional habitat eligibility is determined by world catalog. Local
	# changing climate acts relative to its registered normal, provisional.
	var temperature_ok:=absf(float(h.temperature)-float(home.temperature))<=25.0
	# Trusted daily habitat adapter uses canonical species winter envelope
	# for dormant hardy perennials, not a generic cold immunity.
	if not bool(h.get("growth_active",true)) and bool(h.get("dormant_survival",false)):temperature_ok=true
	return temperature_ok and float(h.moisture)>=maxf(0.02,float(home.moisture)*0.35)

func view(id:String)->Dictionary:
	return plants.get(id,{}).duplicate(true)

## Minimal read-only plant inspection for a visible seeded instance. The
## habitat, owner tables and growth internals are not exposed to the UI.
func inspect_stock(id:String)->Dictionary:
	if not plants.has(id):return {}
	var r:Dictionary=plants[id]
	return {"stage":str(r.stage),"edible":int(r.get("edible",0)),"wood":int(r.get("wood",0))}

func growth_fraction(id:String)->float:
	if not plants.has(id):return 0.0
	var r:Dictionary=plants[id];var p:Dictionary=profiles[r.asset]
	var size:int=int(r.last_size) if r.stage in ["dead","felled"] else int(r.growth)
	return clampf(float(size)/float(p.growth_ticks),0.0,1.0)

func visual_scale(id:String)->float:
	# Normalized to full mature model height. Renderer compensates source
	# mesh's AABB height when switching seedling or mature meshes.
	if not plants.has(id) or plants[id].stage=="seed":return 0.0
	var r:Dictionary=plants[id];var p:Dictionary=profiles[r.asset]
	var fraction:=growth_fraction(id)
	if fraction>=1.0:return 1.0
	if r.stage=="dead" and int(r.last_size)<int(p.germination_days):return 0.0
	var first:=float(p.germination_days)/float(p.growth_ticks)
	var initial_scale:=.015 if int(p.wood_capacity)>0 else .12
	return lerpf(initial_scale,1.0,clampf((fraction-first)/maxf(.001,1.0-first),0.0,1.0))

func life_stage(id:String)->String:
	if not plants.has(id):return ""
	var r:Dictionary=plants[id]
	if r.stage!="seedling":return str(r.stage)
	if growth_fraction(id)<.15:return "seedling"
	return "sapling" if int(profiles[r.asset].wood_capacity)>0 else "juvenile"

func visual_stage(id:String)->String:
	if not plants.has(id):return ""
	var r:Dictionary=plants[id]
	if r.stage=="seed" or (r.stage=="dead" and int(r.last_size)<int(profiles[r.asset].germination_days)):return "removed"
	if r.stage=="mature" and int(profiles[r.asset].edible_capacity)>0 and r.edible==0:return "harvested"
	if r.stage=="mature" and r.stress>0 and str(r.asset).begins_with("CRP-"):return "stressed"
	return r.stage

func drain_changes(limit:int=10000)->Array[String]:
	var out:Array[String]=[]
	for id in changed.keys():
		if out.size()>=clampi(limit,0,MAX_CALL_WORK):break
		out.append(id)
	for id in out:changed.erase(id)
	return out

func consume_forage(id:String,requested:int,diet:String="any_plant")->int:
	if pending or requested<=0 or not plants.has(id):return 0
	var r:Dictionary=plants[id];var p:Dictionary=profiles[r.asset]
	if r.stage!="mature":return 0
	if diet=="nectar":
		if not r.habitat.bloom or not r.habitat.growth_active or not _suitable(r):return 0
		var nectar:=mini(int(r.nectar),requested)
		r.nectar=int(r.nectar)-nectar
		if nectar>0:changed[id]=true
		return nectar
	if p.diets.is_empty() or (diet!="any_plant" and diet not in p.diets):return 0
	var accepted:=mini(int(r.edible),requested)
	if accepted<=0:return 0
	r.edible=int(r.edible)-accepted
	changed[id]=true
	return accepted

func local_forage(ids:Array,requested:int,diet:String="any_plant")->int:
	if pending or requested<=0:return 0
	# Candidate IDs are supplied by the caller's spatial index. Deduplicate,
	# bound the work and preserve deterministic competition order.
	var unique:Dictionary={}
	for i in range(mini(ids.size(),MAX_CALL_WORK)):
		if ids[i] is String:unique[ids[i]]=true
	var keys:=unique.keys();keys.sort()
	var got:=0
	for id in keys:
		got+=consume_forage(id,requested-got,diet)
		if got>=requested:break
	return got

func harvest(id:String,requested:int,kind:String="edible")->int:
	if kind=="edible":return consume_forage(id,requested)
	if kind=="seed":return collect_seed(id,requested)
	return 0 # Wood is only granted by fell() transaction.

func collect_seed(id:String,requested:int)->int:
	if pending or requested<=0 or not plants.has(id) or plants[id].stage!="mature":return 0
	var got:=mini(requested,int(plants[id].seeds));plants[id].seeds=int(plants[id].seeds)-got
	if got>0:changed[id]=true
	return got

func fell(id:String)->int:
	if pending or not plants.has(id):return 0
	var r:Dictionary=plants[id]
	if r.stage!="mature" or int(r.wood)==0:return 0
	var wood:=int(r.wood)
	r.wood=0;r.edible=0;r.nectar=0;r.stage="felled";r.last_size=r.growth;r.growth=0;r.stress=0
	r.ready_tick=clock+int(profiles[r.asset].seed_delay_ticks)
	changed[id]=true
	return wood

func seed_or_replant(id:String,seed_units:int=1)->bool:
	# The existing local seed bank is the only seed source for this API.
	if pending or seed_units!=1 or not plants.has(id):return false
	return _plant_seed(id,clock)

func _plant_seed(id:String,at:int)->bool:
	var r:Dictionary=plants[id]
	if r.stage not in ["felled","dead"] or int(r.seeds)<1 or at<int(r.ready_tick) or not _suitable(r):return false
	if not growth_occupation(id,r.asset).is_empty():return false
	r.seeds=int(r.seeds)-1;r.stage="seed";r.growth=0;r.stress=0;r.age=0;r.last_size=0;r.generation=int(r.generation)+1;r.edible=0;r.nectar=0;r.wood=0;r.last_seed_tick=at
	changed[id]=true
	return true

func _step_plant(id:String,at:int)->void:
	var r:Dictionary=plants[id];var p:Dictionary=profiles[r.asset]
	var prior:=visual_stage(id)
	var prior_growth:int=r.growth
	if r.stage in ["dead","felled"]:
		if r.natural_regeneration and r.habitat.growth_active:_plant_seed(id,at)
		return
	# Existing seed/seedling remains retained and dormant while its mature canopy
	# would intersect an occupied site. No new seeds/wood/edible stock or age loss.
	if r.stage in ["seed","seedling"] and not growth_occupation(id,r.asset).is_empty():return
	r.age=int(r.age)+1
	if r.age>=int(p.lifespan_days):
		r.stage="dead";r.last_size=r.growth;r.edible=0;r.nectar=0;r.wood=0;r.growth=0;r.ready_tick=at+int(p.seed_delay_ticks)
		changed[id]=true
		return
	if not _suitable(r):
		r.stress=int(r.stress)+1;r.nectar=0
		if r.stress>=int(p.stress_limit_ticks):
			r.stage="dead";r.last_size=r.growth;r.edible=0;r.nectar=0;r.wood=0;r.growth=0;r.ready_tick=at+int(p.seed_delay_ticks)
	else:
		r.stress=maxi(0,int(r.stress)-1)
		if not r.habitat.growth_active:
			r.nectar=0
			return
		if r.stage in ["seed","seedling"]:
			r.growth=mini(int(p.growth_ticks),int(r.growth)+1)
			if r.growth>=int(p.growth_ticks):
				r.stage="mature";r.wood=int(p.wood_capacity);r.edible=int(p.edible_capacity) if p.annual else 0;r.nectar=0;r.last_seed_tick=at;r.seeds=mini(MAX_SEEDS,int(r.seeds)+1)
			elif r.growth>=int(p.germination_days):r.stage="seedling"
		elif r.stage=="mature":
			if not p.annual:r.edible=mini(int(p.edible_capacity),int(r.edible)+int(p.edible_regen_units))
			r.nectar=mini(int(p.nectar_capacity),int(r.nectar)+int(p.nectar_regen_units)) if r.habitat.bloom else 0
			if at-int(r.last_seed_tick)>=int(p.seed_interval_ticks):
				r.seeds=mini(MAX_SEEDS,int(r.seeds)+1);r.last_seed_tick=at
	if prior!=visual_stage(id) or prior_growth!=int(r.growth):changed[id]=true

func advance_budget(target_tick:int,budget:int)->Dictionary:
	if target_tick<clock or target_tick>1000000000 or (pending and target_tick==clock) or budget<=0:return {"clock":clock,"work":0,"complete":target_tick==clock and not pending}
	var work:=0;var cap:=mini(budget,MAX_CALL_WORK)
	while work<cap and (clock<target_tick or pending):
		if not pending:
			cursor=0;pending=true
		if cursor<ordered_ids.size():
			_step_plant(ordered_ids[cursor],clock+1);cursor+=1;work+=1
		else:
			clock+=1;pending=false;cursor=0
			if ordered_ids.is_empty():work+=1
	# Commit completed last cursor even when exactly exhausting budget.
	if pending and cursor==ordered_ids.size():
		clock+=1;pending=false;cursor=0
	return {"clock":clock,"work":work,"complete":clock>=target_tick and not pending}

func snapshot()->Dictionary:
	return {"schema":SCHEMA,"time_unit":"simulated_day","world_seed":str(world_seed),"clock":clock,"plants":plants.duplicate(true),"pending":pending,"pending_ids":ordered_ids.duplicate() if pending else [],"cursor":cursor,"changed":changed.keys()}

func _integer(x:Variant,minimum:int,maximum:int)->bool:
	return typeof(x) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(x)) and float(x)==floorf(float(x)) and float(x)>=minimum and float(x)<=maximum

func restore(s:Dictionary)->bool:
	if s.get("schema")!=SCHEMA or s.get("time_unit")!="simulated_day" or s.get("world_seed")!=str(world_seed) or not s.get("plants") is Dictionary:return false
	if not _integer(s.get("clock"),0,1000000000) or typeof(s.get("pending"))!=TYPE_BOOL or not s.get("pending_ids") is Array or not s.get("changed") is Array:return false
	var rows:Dictionary=s.plants
	if rows.size()>MAX_PLANTS or s.changed.size()>rows.size():return false
	for id in rows:
		if not id is String or not _id_ok(id):return false
		var r=rows[id]
		if not r is Dictionary or not profiles.has(r.get("asset")) or r.get("stage") not in ["seed","seedling","mature","dead","felled"]:return false
		var p:Dictionary=profiles[r.asset]
		for pair in [["growth",int(p.growth_ticks)],["last_size",int(p.growth_ticks)],["stress",int(p.stress_limit_ticks)],["edible",int(p.edible_capacity)],["nectar",int(p.nectar_capacity)],["wood",int(p.wood_capacity)],["seeds",MAX_SEEDS],["age",int(p.lifespan_days)],["generation",1000000000],["registered_tick",int(s.clock)],["last_seed_tick",int(s.clock)+1],["ready_tick",int(s.clock)+int(p.seed_delay_ticks)+1]]:
			if not _integer(r.get(pair[0],0 if pair[0]=="nectar" else null),0,pair[1]):return false
		if r.stage!="mature" and (r.wood!=0 or r.edible!=0 or r.get("nectar",0)!=0):return false
		if r.stage=="mature" and r.growth!=p.growth_ticks:return false
		if r.stage=="seed" and r.growth>=p.germination_days:return false
		if r.stage=="seedling" and (r.growth<p.germination_days or r.growth>=p.growth_ticks):return false
		if r.stage in ["dead","felled"] and r.growth!=0:return false
		if r.age<r.growth or (r.stage not in ["dead","felled"] and r.age>=p.lifespan_days):return false
		if r.stage=="felled" and p.wood_capacity==0:return false
		if typeof(r.get("natural_regeneration"))!=TYPE_BOOL:return false
		for key in ["habitat","home"]:
			var h=r.get(key)
			if not h is Dictionary or typeof(h.get("suitable"))!=TYPE_BOOL or not h.get("water") is String or typeof(h.get("bloom",true))!=TYPE_BOOL or typeof(h.get("growth_active",true))!=TYPE_BOOL or typeof(h.get("dormant_survival",false))!=TYPE_BOOL:return false
			if typeof(h.get("temperature")) not in [TYPE_INT,TYPE_FLOAT] or typeof(h.get("moisture")) not in [TYPE_INT,TYPE_FLOAT]:return false
			if not is_finite(float(h.temperature)) or absf(float(h.temperature))>100 or not is_finite(float(h.moisture)) or float(h.moisture)<0 or float(h.moisture)>1:return false
	var ids:Array=s.pending_ids
	if not _integer(s.get("cursor"),0,ids.size()):return false
	var sorted:=rows.keys();sorted.sort()
	if s.pending:
		if ids!=sorted or int(s.cursor)>=ids.size():return false
	elif not ids.is_empty() or s.cursor!=0:return false
	var c:Dictionary={}
	for id in s.changed:
		if not rows.has(id) or c.has(id):return false
		c[id]=true
	# Validation completes before mutation.
	plants=rows.duplicate(true)
	for id in plants:
		for k in ["growth","last_size","stress","edible","nectar","wood","seeds","age","generation","registered_tick","last_seed_tick","ready_tick"]:
			plants[id][k]=int(plants[id].get(k,0))
		for k in ["habitat","home"]:
			plants[id][k].bloom=bool(plants[id][k].get("bloom",true))
			plants[id][k].growth_active=bool(plants[id][k].get("growth_active",true))
			plants[id][k].dormant_survival=bool(plants[id][k].get("dormant_survival",false))
			plants[id][k].temperature=_weather_precision(float(plants[id][k].temperature))
			plants[id][k].moisture=_weather_precision(float(plants[id][k].moisture))
	clock=int(s.clock);pending=bool(s.pending)
	ordered_ids.assign(sorted);cursor=int(s.cursor);changed=c
	return true

func transfer_stock(id:String,kind:String,quantity:int,sink:Callable)->int:
	## Atomic synchronous cross-owner transfer. The trusted sink may only
	## credit the exact returned units and return true on committed receipt.
	## If sink declines, restore only the affected source row and changed
	## flag, never copy or replace the entire world. No asynchronous calls.
	if pending or quantity<=0 or not plants.has(id) or not sink.is_valid():return 0
	var before:Dictionary=plants[id].duplicate(true)
	var was_changed:=changed.has(id)
	var amount:=0
	match kind:
		"edible":
			if int(before.edible)<quantity:return 0
			amount=consume_forage(id,quantity,"any_plant")
		"seed":
			if int(before.seeds)<quantity:return 0
			amount=collect_seed(id,quantity)
		"wood":
			if int(before.wood)!=quantity:return 0 # whole-tree removal
			amount=fell(id)
		_:return 0
	if amount<=0:return 0
	var accepted=false
	if amount==quantity:accepted=sink.call(amount)
	if typeof(accepted)==TYPE_BOOL and accepted:return amount
	plants[id]=before
	if was_changed:changed[id]=true
	else:changed.erase(id)
	return 0
