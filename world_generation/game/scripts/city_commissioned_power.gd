extends RefCounted
## One lifetime, explicitly paid civilian feeder in independent V2.
## Fixed topology, direct high/low links, daily weather and finite integral
## buffer. No generic shell generates electricity; exact owned electrical
## hardware is consumed once. Only exact named-work sawmill or panel press batches.
const Grid=preload("res://game/scripts/city_renewable_grid.gd")
const SOLAR:=Grid.SOLAR
const HUB:=Grid.TRANSFORMER
const LOAD:=Grid.SAWMILL
const TYPES:=[SOLAR,HUB,LOAD] # historical sawmill fixture order
const PANEL_PRESS:=Grid.PANEL_PRESS
const LOAD_TYPES:=[LOAD,PANEL_PRESS]
const SUPPORTED_TYPES:=[SOLAR,HUB,LOAD,PANEL_PRESS]
const PRESS_BLOCKER:=["Powered industrial process equipment is not yet simulated"]
const PRESS_RECIPE:="plywood_panel"
const PRESS_MOTOR_UNITS:=1
const SAWMILL_BLOCKER:=["Electricity network and powered sawmill equipment are not yet simulated"]
# Only these three exact log inputs have verified acquisition witnesses.
# Other seven original botanical plank recipes remain reference-only.
const RECIPE_IDS:=["plank_oak_log","plank_pine_log","plank_stone_pine_log"]
const REFERENCE_RECIPE_IDS:=["plank_english_oak_log","plank_sessile_oak_log","plank_white_oak_log","plank_northern_red_oak_log","plank_scots_pine_log","plank_eastern_white_pine_log","plank_lodgepole_pine_log"]
const SOLAR_CELLS:=8
const CORE_UNITS:=2
const MOTOR_UNITS:=1
const CABLE_MAX:=64
const CABLE_METRES:=10.0
const RESERVE_CAP:=8
const CHARGE_LIMIT:=4
const HISTORY_MAX:=2048
const GATE:="research.family_8_industry"
const SCOPE:="One paid solar feeder with electric sawmill or plywood press; bounded abstract game units, no engineering power, grid-wide supply, lab instrumentation, free stock or productivity."
var world
var owner
var stock
var route:Dictionary={}
var history:Array[Dictionary]=[]
var reserve:=0
var retired_day:=-1
var retired_charge:=0
var _maintenance_enabled:=false
# Transient cache only; rebuilt from authoritative receipts after restore.
var _maintenance_cache:Dictionary={}
var _maintenance_key:Array=[]
var _prepared:Dictionary={}
var _restore_candidate:Dictionary={}

func _init(w,c,p)->void:
	world=w;owner=c;stock=p
	if p!=null:p.enable_electricity_gate()

static func supported(d:Dictionary)->bool:
	var id:String=str(d.get("id",""))
	return id in SUPPORTED_TYPES and Grid.supported(d) and (id!=LOAD or d.get("operation_blockers",[])==SAWMILL_BLOCKER) and (id!=PANEL_PRESS or d.get("operation_blockers",[])==PRESS_BLOCKER)

static func recipe_id_allowed(type:String,id:String)->bool:
	return (type==LOAD and id in RECIPE_IDS) or (type==PANEL_PRESS and id==PRESS_RECIPE)

static func accepts(d:Dictionary,recipe:Dictionary,tile:bool)->bool:
	var type:String=str(d.get("id",""))
	if not tile or not supported(d) or recipe.get("workstation")!=type or not recipe_id_allowed(type,str(recipe.get("id",""))):return false
	if type==LOAD:return recipe.get("tech")=="wood.sawmill"
	# Accept only the exact unchanged authored batch. No generic processing
	# blocker bypass or another factory/recipe with similar name.
	var inputs:Variant=recipe.get("inputs")
	var outputs:Variant=recipe.get("outputs")
	return recipe.get("tech")=="wood.panels" and recipe.get("era")=="Industrial" and inputs is Dictionary and inputs.size()==2 and _whole(inputs.get("oak_plank"),6,6) and _whole(inputs.get("pine_plank"),6,6) and outputs is Dictionary and outputs.size()==1 and _whole(outputs.get("plywood"),10,10) and _whole(recipe.get("loss_units"),2,2) and _whole(recipe.get("min_hours"),5,5) and _whole(recipe.get("labor_hours"),8,8) and _whole(recipe.get("max_workers"),2,2)

static func motors_for(type:String)->int:return PRESS_MOTOR_UNITS if type==PANEL_PRESS else MOTOR_UNITS if type==LOAD else 0

# The earlier schema1/2 route has no load_type and always means sawmill.
# New plywood routes carry the exact additional type in their paid digest.
static func _candidate_load_type(r:Dictionary)->String:
	return PANEL_PRESS if r.get("load_type","")==PANEL_PRESS else LOAD if not r.has("load_type") else ""

static func equipment_description(id:String)->String:
	match id:
		SOLAR:return "Requires one paid feeder commissioning: 8 imported solar cells plus shared cable. A completed shell alone generates nothing."
		HUB:return "Commissioning requires two imported transformer-core units, actual connected solar and one selected sawmill or plywood press, length-priced insulated cable. One lifetime feeder, 2048 recorded days; paid endpoint maintenance pauses its service, but keeps the feeder. Permanent retirement before demolition, no hardware refund."
		LOAD:return "Requires one imported electric motor and commissioned feeder. Three exact witnessed oak, pine and stone-pine plank recipes wait for a full powered named shift."
		PANEL_PRESS:return "Requires one imported motor and commissioned feeder. The exact 6 oak and 6 pine planks yield 10 plywood with a full 10-unit powered named shift. Manual plank production is available before this feeder."
	return ""

static func _whole(v:Variant,lo:int,hi:int)->bool:return (v is int or v is float) and is_finite(float(v)) and float(v)==floorf(float(v)) and int(v)>=lo and int(v)<=hi

func _boundary(day:int)->bool:
	return world!=null and owner!=null and stock!=null and owner.tile_placement_enabled() and owner.current_day()==day and not owner.pending_work() and stock.clock==day*24 and not stock.is_tick_pending() and _prepared.is_empty()

func _sites(source:String,hub:String,load:String)->Array:
	var ids:=[source,hub,load]
	var rows:Array=[]
	for i in 3:
		var row:Dictionary=owner.get_instance(ids[i])
		var type:String=str(row.get("definition_id",""))
		if (i<2 and type!=TYPES[i]) or (i==2 and type not in LOAD_TYPES) or not supported(owner.definition(type)):return []
		rows.append(row)
	return rows

func _distance(a:Dictionary,b:Dictionary)->float:return world.distance_m(float(a.lat),float(a.lon),float(b.lat),float(b.lon))

func _bill(rows:Array)->Dictionary:
	if rows.size()!=3:return {}
	var high:=_distance(rows[0],rows[1]);var low:=_distance(rows[1],rows[2])
	if not is_finite(high) or not is_finite(low) or high<=0.0 or low<=0.0 or high>Grid.SOURCE_LINK_M or low>Grid.LOAD_LINK_M:return {}
	var cable:=ceili(high/CABLE_METRES)+ceili(low/CABLE_METRES)
	if cable<2 or cable>CABLE_MAX:return {}
	return {"solar_cell":SOLAR_CELLS,"transformer_core":CORE_UNITS,"electric_motor":motors_for(str(rows[2].definition_id)),"insulated_cable":cable}

func _research_ok(techs:Array,era:String,type:String=LOAD)->bool:
	if not owner.research_active() or GATE not in techs or not stock.catalog.era_allows(era,"Modern"):return false
	if type not in LOAD_TYPES:return false
	for id in [SOLAR,HUB,type]:
		if not Grid._researched(owner,owner.definition(id),techs):return false
	return true

func quote(source:String,hub:String,load:String,day:int,techs:Array,era:String)->Dictionary:
	if not _boundary(day) or not route.is_empty():return {"ok":false,"reason":"One lifetime feeder, commissioned only on a completed local day."}
	var rows:=_sites(source,hub,load)
	if rows.is_empty():return {"ok":false,"reason":"Select an exact solar house, transformer and supported powered facility."}
	if not _research_ok(techs,era,str(rows[2].definition_id)):return {"ok":false,"reason":"Requires Modern and the exact researched solar, transformer and selected powered load."}
	var bill:=_bill(rows)
	if bill.is_empty():return {"ok":false,"reason":"Select exact direct feeder endpoints within 250 m high / 120 m low."}
	if not rows.all(func(r):return owner.is_operational(str(r.id))):return {"ok":false,"reason":"Complete and maintain all three exact endpoints."}
	var missing:Dictionary={}
	for id in bill:
		var need:=int(bill[id])-int(stock.available(id))
		if need>0:missing[id]=need
	var out:Dictionary={"ok":missing.is_empty(),"reason":"Confirm one lifetime paid feeder. Paid endpoint maintenance interrupts service without retiring. Retire before demolition; finish repairs and cancel pending powered jobs first." if missing.is_empty() else "Insufficient owned electrical commissioning materials.","source":source,"hub":hub,"load":load,"load_type":str(rows[2].definition_id),"day":day,"requirements":bill,"missing":missing}
	out["token"]=JSON.stringify([source,hub,load,day,bill,stock.economy_revision()],"",true,true).sha256_text()
	return out

func quote_for_hub(hub:String,day:int,techs:Array,era:String,type:String=LOAD)->Dictionary:
	if not route.is_empty():
		return view(hub)
	if not _boundary(day):return {"ok":false,"reason":"Wait for completed city day."}
	var target:Dictionary=owner.get_instance(hub)
	if target.get("definition_id")!=HUB or type not in LOAD_TYPES:return {}
	var sources:Array=owner.building_view_nearest(target.lat,target.lon,Grid.SOURCE_LINK_M,Grid.MAX_NODES+1,[SOLAR])
	var loads:Array=owner.building_view_nearest(target.lat,target.lon,Grid.LOAD_LINK_M,Grid.MAX_NODES+1,[type])
	if sources.size()>Grid.MAX_NODES or loads.size()>Grid.MAX_NODES:return {"ok":false,"reason":"Too many local endpoints; use a smaller independent site."}
	var source:=""
	var load_id:=""
	for row in sources:
		if owner.is_operational(str(row.id)):source=str(row.id);break
	for row in loads:
		if owner.is_operational(str(row.id)):load_id=str(row.id);break
	if source.is_empty() or load_id.is_empty():return {"ok":false,"reason":"Complete a solar generation house within 250 m and the selected powered facility within 120 m."}
	return quote(source,hub,load_id,day,techs,era)

# Bind the exact route, commissioning baseline and material quantities into
# the independently consumed stock receipt identity. A later retirement or
# repair cannot rewrite history just by replacing a proposed power record.
static func receipt(r:Dictionary)->String:
	var ids:Array=[r.get("source",""),r.get("hub",""),r.get("load","")]
	if not r.get("conditions") is Dictionary or not r.get("requirements") is Dictionary or not _whole(r.get("installed_day"),0,40000000):return ""
	var conditions:Array=[]
	for id in ids:
		if not id is String or id.is_empty() or not _whole(r.conditions.get(id),0,10000):return ""
		conditions.append(int(r.conditions[id]))
	var bill:Array=[]
	for key in ["solar_cell","transformer_core","electric_motor","insulated_cable"]:
		if not _whole(r.requirements.get(key),1,CABLE_MAX):return ""
		bill.append(int(r.requirements[key]))
	var identity:Array=[ids,int(r.installed_day),conditions,bill]
	if r.has("load_type"):
		if r.load_type!=PANEL_PRESS:return ""
		identity.append(PANEL_PRESS)
	return "power-commission:"+str(ids[1])+":"+JSON.stringify(identity,"",true,true).sha256_text()

func install(raw:Dictionary,day:int,techs:Array,era:String)->Dictionary:
	if raw.size()!=7 or raw.get("api")!=1 or raw.get("action")!="commission_power" or not raw.get("source") is String or not raw.get("hub") is String or not raw.get("load") is String or not raw.get("token") is String or not _whole(raw.get("day"),day,day):return {"ok":false,"reason":"Invalid exact feeder confirmation."}
	var q:=quote(raw.source,raw.hub,raw.load,day,techs,era)
	if not q.ok:return q
	if raw.token!=q.token:return {"ok":false,"reason":"Commissioning quote changed; review again."}
	var rows:=_sites(q.source,q.hub,q.load)
	var conditions:Dictionary={}
	for r in rows:conditions[r.id]=int(r.condition)
	var commissioned:Dictionary={"source":q.source,"hub":q.hub,"load":q.load,"installed_day":day,"requirements":q.requirements.duplicate(),"conditions":conditions}
	if q.load_type==PANEL_PRESS:commissioned["load_type"]=PANEL_PRESS
	var id:=receipt(commissioned)
	if id.is_empty() or not stock.commit_power_hardware(q.requirements,id):return {"ok":false,"reason":"Owned hardware or receipt capacity changed; no debit."}
	route=commissioned
	return {"ok":true,"reason":"Paid feeder commissioned. Actual daily named work still depends on generated power."}

func active()->bool:return not route.is_empty() and retired_day<0
func locked_endpoint(id:String)->bool:return active() and id in [str(route.source),str(route.hub),str(route.load)]
func commission_receipt()->String:return receipt(route)
func can_begin_maintenance(id:String)->bool:return locked_endpoint(id) and _boundary(owner.current_day())
func note_maintenance()->void:
	_maintenance_enabled=true;_maintenance_cache={};_maintenance_key=[]
func _repair_pending()->bool:
	if not active():return false
	for id in [route.source,route.hub,route.load]:
		if owner.repair_in_progress(str(id)):return true
	return false
func exhausted()->bool:return history.size()>=HISTORY_MAX
func pending()->bool:return not _prepared.is_empty()
func settled(day:int)->bool:return not pending() and (not active() or exhausted() or history.size()==maxi(0,day-int(route.installed_day)))
func expected_reservation_ids()->Array:
	var candidate:Dictionary=route if not route.is_empty() else _restore_candidate.get("route",{})
	var key:=receipt(candidate)
	return [key] if not key.is_empty() else []

func _load_jobs()->Array:
	var out:Array=[]
	if route.is_empty():return out
	var j:Dictionary=stock.active_job_at_station(str(route.load))
	if j.get("station_instance")==route.load and recipe_id_allowed(str(j.get("station_type","")),str(j.get("recipe_id",""))) and str(j.get("station_type",""))==_candidate_load_type(route):out.append(j)
	return out

func recipe_allowed(instance:String)->bool:return active() and not exhausted() and instance==route.load

func retire(hub:String,day:int)->Dictionary:
	if not _boundary(day) or not active() or hub!=route.hub or not _load_jobs().is_empty() or _repair_pending():return {"ok":false,"reason":"Select the live settled feeder, finish any paid endpoint repairs and cancel any pending powered job first."}
	retired_day=day;retired_charge=reserve;reserve=0
	return {"ok":true,"reason":"Feeder permanently retired. Stored charge dissipated; hardware and history retained with no refund. Endpoints may be repaired."}

# Each in-service repair uses the *same* ordinary construction material
# escrow and consumes it exactly once. The typed stock receipt records the
# independent start and completion hours, matched to the construction
# repair serial/log. No duplicate repair journal is persisted.
func _maintenance_schedule(rows:Array,installed:Dictionary,last:int,retire:int,resolve:Callable)->Variant:
	var result:Dictionary={};var receipt_ids:Dictionary={}
	var baseline:=int(installed.installed_day)
	var commission:=receipt(installed)
	for row in rows:
		var events:Array=[]
		var reset:=baseline
		var condition:=int(installed.conditions.get(row.id,-1))
		var wear:int=owner._daily_condition_wear(row)
		if condition<0:return null
		var definition:Dictionary=owner.definition(str(row.definition_id))
		var maintenance:Dictionary=definition.maintenance
		var labor:=maxi(8,int(definition.stages[0].labor_hours)/4)
		for ev in row.repair_log:
			var end:=int(ev.day)
			var rec:String=owner._repair_receipt(str(row.id),int(ev.serial))
			var paid:Dictionary=resolve.call(rec)
			if end<=baseline:
				# Before commissioning, only ordinary repair receipts exist.
				if paid.has("power_repair"):return null
				continue
			if end>last:
				# Retirement requires any in-service repair to finish. A
				# subsequent ordinary repair cannot begin before retirement.
				if paid.has("power_repair") or retire<0 or int(paid.get("hour",-1))<retire*24:return null
				continue
			var evidence:Variant=paid.get("power_repair")
			if not evidence is Dictionary or evidence.size()!=2 or evidence.get("commission")!=commission or not _whole(evidence.get("completed_hour"),end*24,end*24) or paid.get("status")!="consumed" or _normalized(paid.get("requirements",{}))!=_normalized(maintenance) or not _whole(paid.get("hour"),reset*24,(end-1)*24) or int(paid.hour)%24!=0:return null
			var begin:=int(paid.hour)/24
			var worn:=maxi(0,condition-wear*(begin-reset))
			if worn>=owner.MAX_CONDITION or receipt_ids.has(rec) or labor>(end-begin)*owner.MAX_CREW*owner.HOURS_PER_DAY:return null
			events.append({"begin":begin,"end":end,"condition":worn})
			receipt_ids[rec]=true
			condition=owner.MAX_CONDITION;reset=end
		if row.get("status")=="repairing":
			var rec:String=owner._repair_receipt(str(row.id),int(row.repair_serial))
			var paid:Dictionary=resolve.call(rec)
			if retire<0:
				var evidence:Variant=paid.get("power_repair")
				if row.get("receipt")!=rec or not evidence is Dictionary or evidence.size()!=2 or evidence.get("commission")!=commission or evidence.get("completed_hour")!=-1 or paid.get("status")!="reserved" or _normalized(paid.get("requirements",{}))!=_normalized(maintenance) or not _whole(paid.get("hour"),reset*24,last*24) or int(paid.hour)%24!=0:return null
				var begin:=int(paid.hour)/24
				var worn:=maxi(0,condition-wear*(begin-reset))
				if worn>=owner.MAX_CONDITION or receipt_ids.has(rec) or int(row.repair_labor)>(last-begin)*owner.MAX_CREW*owner.HOURS_PER_DAY:return null
				events.append({"begin":begin,"end":-1,"condition":worn})
				receipt_ids[rec]=true
			elif paid.has("power_repair") or (not paid.is_empty() and int(paid.get("hour",-1))<retire*24):return null
		result[row.id]=events
	return {"sites":result,"receipt_ids":receipt_ids}

# Exact condition/readiness at the opening of a day. During paid repair
# condition freezes and the endpoint is offline; completion resets to MAX
# on its actual stock-consumed day. Binary search keeps historical replay
# bounded even for many maintenance events.
func _state_at(row:Dictionary,previous_day:int,installed:Dictionary,schedule:Dictionary)->Dictionary:
	var base:=int(installed.conditions.get(row.id,-1))
	var reset:=int(installed.installed_day)
	var wear:int=owner._daily_condition_wear(row)
	var events:Array=schedule.get(row.id,[])
	var lo:=0;var hi:=events.size()
	while lo<hi:
		var mid:=(lo+hi)/2
		if int(events[mid].begin)<=previous_day:lo=mid+1
		else:hi=mid
	if lo>0:
		var ev:Dictionary=events[lo-1]
		if int(ev.end)<0 or previous_day<int(ev.end):return {"ready":false,"condition":int(ev.condition)}
		base=owner.MAX_CONDITION;reset=int(ev.end)
	var condition:=maxi(0,base-wear*(previous_day-reset))
	return {"ready":base>=0 and condition>=owner.MIN_OPERATIONAL_CONDITION,"condition":condition}

func _step(rows:Array,installed:Dictionary,day:int,opening:int,request:bool,schedule:Dictionary)->Dictionary:
	var source:bool=_state_at(rows[0],day-1,installed,schedule).ready
	var hub:bool=_state_at(rows[1],day-1,installed,schedule).ready
	var load_ready:bool=_state_at(rows[2],day-1,installed,schedule).ready
	var climate:Variant=world.sample(float(rows[0].lat),float(rows[0].lon),180+day).get("climate",{})
	var generation:=Grid.solar_capacity(climate) if source and climate is Dictionary else 0
	var feeder_loss:=mini(1,generation) if hub and source else 0
	var incoming:=mini(Grid.RELAY_CAP,generation-feeder_loss) if hub and source else 0
	var available:=mini(Grid.RELAY_CAP,incoming+mini(CHARGE_LIMIT,opening)) if hub else 0
	var demand:=Grid.demand(str(rows[2].definition_id))
	var delivered:=demand if request and load_ready and hub and available>=demand+1 else 0
	var wire_loss:=1 if delivered>0 else 0
	var balance:=incoming-delivered-wire_loss
	var delta:=mini(balance,mini(CHARGE_LIMIT,RESERVE_CAP-opening)) if hub else 0
	var closing:=opening+delta
	var curtailed:=generation-feeder_loss-incoming+balance-delta
	if closing<0 or closing>RESERVE_CAP or curtailed<0 or opening+generation!=closing+delivered+wire_loss+feeder_loss+curtailed:return {}
	return {"day":day,"opening":opening,"generation":generation,"feeder_loss":feeder_loss,"wire_loss":wire_loss,"delivered":delivered,"curtailed":curtailed,"closing":closing,"source_ready":source,"hub_ready":hub,"load_ready":load_ready}

func prepare_day(day:int,techs:Array,era:String)->bool:
	if not active() or exhausted():return stock.set_electric_workday(day,"")
	if not _prepared.is_empty():
		return int(_prepared.day)==day and stock.set_electric_workday(day,str(_prepared.job) if int(_prepared.delivered)>0 else "")
	if owner.current_day()!=day-1 or not _boundary(day-1) or day!=int(route.installed_day)+history.size()+1 or not _research_ok(techs,era,_candidate_load_type(route)):return false
	var rows:=_sites(route.source,route.hub,route.load)
	if rows.is_empty():return false
	var key:Array=[]
	for r in rows:key.append([int(r.repair_serial),str(r.status)])
	if _maintenance_cache.is_empty() or key!=_maintenance_key:
		var maintenance:Variant=_maintenance_schedule(rows,route,day-1,-1,stock.reservation)
		if maintenance==null:return false
		_maintenance_cache=maintenance;_maintenance_key=key
	for r in rows:
		var state:=_state_at(r,day-1,route,_maintenance_cache.sites)
		if not locked_endpoint(str(r.id)) or bool(owner.is_operational(str(r.id)))!=state.ready or int(r.condition)!=int(state.condition):return false
	var jobs:=_load_jobs()
	if jobs.size()>1:return false
	var job:Dictionary=jobs[0] if jobs.size()==1 else {}
	var assigned:=0
	if not job.is_empty() and int(job.labor_done)<int(stock.recipe(job.recipe_id).labor_hours):
		assigned=int(stock.named_workday_workers(day,str(job.id)))
		if assigned<0 or assigned>int(job.workers) or assigned>2:return false
	var row:=_step(rows,route,day,reserve,assigned>0,_maintenance_cache.sites)
	if row.is_empty():return false
	row["job"]=str(job.id) if assigned>0 else ""
	row["workers"]=assigned
	row["before"]=[int(job.elapsed_hours),int(job.labor_done)] if assigned>0 else [0,0]
	if not stock.set_electric_workday(day,str(row.job) if int(row.delivered)>0 else ""):return false
	_prepared=row
	return true

func finish_day(day:int)->bool:
	if _prepared.is_empty():return not active() or exhausted() or day<=int(route.installed_day)+history.size()
	if int(_prepared.day)!=day or owner.current_day()!=day or owner.pending_work() or stock.clock!=day*24 or stock.is_tick_pending():return false
	var row:=_prepared.duplicate(true)
	if row.job.is_empty():row["after"]=[0,0]
	else:
		var j:Dictionary=stock.job(str(row.job))
		if j.is_empty():return false
		row["after"]=[int(j.elapsed_hours),int(j.labor_done)]
		if row.after!=_expected_progress(row,stock.recipe(j.recipe_id)):return false
	history.append(row);reserve=int(row.closing);_prepared={}
	return true

static func _expected_progress(row:Dictionary,spec:Dictionary)->Array:
	if int(row.delivered)<=0:return [int(row.before[0]),int(row.before[1])]
	# The exact supported recipes require <=5 elapsed and <=8 crew-hours;
	# one named worker suffices for a whole 24-hour authorized game day.
	return [int(spec.min_hours),int(spec.labor_hours)]

func view(hub:String)->Dictionary:
	if route.is_empty():return {"ok":false,"reason":"No commissioned feeder here."}
	if hub!=route.hub:return {"ok":false,"reason":"The one lifetime feeder belongs to another transformer."}
	return {"ok":true,"installed":true,"active":active(),"retired":retired_day>=0,"exhausted":exhausted(),"route":route.duplicate(true),"reserve":reserve,"record":history.back().duplicate(true) if not history.is_empty() else {},"job_pending":not _load_jobs().is_empty(),"repair_pending":_repair_pending(),"remaining_history_days":HISTORY_MAX-history.size(),"scope":SCOPE}

func snapshot()->Dictionary:
	if route.is_empty():return {}
	return {"schema":(4 if _maintenance_enabled else 3) if _candidate_load_type(route)==PANEL_PRESS else (2 if _maintenance_enabled else 1),"route":route.duplicate(true),"history":history.duplicate(true),"reserve":reserve,"retired_day":retired_day,"retired_charge":retired_charge}

# Used only before candidate construction.restore: that owner must still
# reject arbitrary powered jobs unless an exact candidate route is present.
func prepare_restore(raw:Variant)->bool:
	if not raw is Dictionary:return false
	if raw.is_empty():return true
	if raw.size()!=6 or not _whole(raw.get("schema"),1,4) or not raw.get("route") is Dictionary or not raw.get("history") is Array or raw.history.size()>HISTORY_MAX:return false
	var r:Dictionary=raw.route
	if r.size()!=(7 if int(raw.schema)>=3 else 6) or (int(raw.schema)>=3 and r.get("load_type")!=PANEL_PRESS) or (int(raw.schema)<=2 and r.has("load_type")) or not r.get("source") is String or not r.get("hub") is String or not r.get("load") is String or not r.get("conditions") is Dictionary or not r.get("requirements") is Dictionary or not _whole(r.get("installed_day"),0,40000000):return false
	_restore_candidate=raw.duplicate(true)
	return true

func can_restore_job(job:Dictionary)->bool:
	var candidate:Dictionary=_restore_candidate.get("route",{})
	return not candidate.is_empty() and job.get("station_instance")==candidate.load and job.get("station_type")==_candidate_load_type(candidate) and recipe_id_allowed(str(job.get("station_type","")),str(job.get("recipe_id","")))

func _normalized(v:Variant)->Variant:return JSON.parse_string(JSON.stringify(v,"",true,true))

func restore_validated(research,final_day:int,production:Dictionary,era:String)->bool:
	if _restore_candidate.is_empty():return true
	if research==null:return false
	var raw:=_restore_candidate
	var r:Dictionary=raw.route
	var installed:=int(r.installed_day)
	if installed<210 or installed>final_day or not _whole(raw.get("retired_day"),-1,final_day) or not _whole(raw.get("reserve"),0,RESERVE_CAP) or not _whole(raw.get("retired_charge"),0,RESERVE_CAP) or not _research_ok(research.techs(),era,_candidate_load_type(r)):return false
	var retire:=int(raw.retired_day)
	if retire>=0 and retire<installed:return false
	var last:=retire if retire>=0 else final_day
	if raw.history.size()!=mini(HISTORY_MAX,last-installed):return false
	var rows:=_sites(str(r.source),str(r.hub),str(r.load))
	var bill:=_bill(rows)
	if bill.is_empty() or str(rows[2].definition_id)!=_candidate_load_type(r) or _normalized(r.requirements)!=_normalized(bill) or r.conditions.size()!=3:return false
	var payment:Dictionary=production.reservations.get(receipt(r),{})
	if payment.get("status")!="consumed" or int(payment.get("hour",-1))!=installed*24 or _normalized(payment.get("requirements",{}))!=_normalized(bill):return false
	var maintenance:Variant=_maintenance_schedule(rows,r,last,retire,func(id):return production.reservations.get(id,{}))
	if maintenance==null or (int(raw.schema) in [2,4])!=(not maintenance.receipt_ids.is_empty()):return false
	for id in production.reservations:
		if production.reservations[id].has("power_repair") and not maintenance.receipt_ids.has(id):return false
	for i in 3:
		var site:Dictionary=rows[i]
		var type:String=str(site.definition_id)
		var d:Dictionary=owner.definition(type)
		var gate:String=owner.research_family(type)
		if gate.is_empty() or not research.purchased.has(gate) or int(research.purchased[gate])>installed:return false
		var paid:Dictionary=production.reservations.get("build:"+str(site.id)+":stage:"+str(d.stages.size()-1),{})
		if paid.get("status")!="consumed" or int(paid.get("hour",-1))<0 or int(paid.hour)>installed*24:return false
		var reset_day:=-1
		var repair_after:=false
		for event in site.repair_log:
			var repair_day:=int(event.day)
			if repair_day<=installed:reset_day=maxi(reset_day,repair_day)
			elif repair_day>last:repair_after=true
		if site.has("demolition") and int(site.demolition.day)<=last:return false
		var wear:int=owner._daily_condition_wear(site)
		if not _whole(r.conditions.get(site.id),owner.MIN_OPERATIONAL_CONDITION,owner.MAX_CONDITION):return false
		var base:=int(r.conditions[site.id])
		if reset_day>=0:
			if base!=maxi(0,owner.MAX_CONDITION-wear*(installed-reset_day)):return false
		else:
			# Final-stage receipt hour is its reservation, not completion.
			# Derive the actual completed-day reset from the paid baseline
			# and condition wear; it cannot precede the final reservation.
			var shortfall:=int(owner.MAX_CONDITION)-base
			if wear<=0 or shortfall%wear!=0 or installed-int(shortfall/wear)<ceili(float(paid.hour)/24.0):return false
		if retire<0 and site.get("status") not in ["complete","repairing"]:return false
		if not repair_after and (site.get("status")=="complete" or (retire<0 and site.get("status")=="repairing")):
			if int(site.condition)!=int(_state_at(site,final_day,r,maintenance.sites).condition):return false
	var opening:=0
	var progress:Dictionary={}
	var records:Array[Dictionary]=[]
	for n in raw.history.size():
		var row:Variant=raw.history[n];var day:int=installed+n+1
		if not row is Dictionary or not _whole(row.get("day"),day,day) or not row.get("job") is String or not _whole(row.get("workers"),0,2) or not row.get("before") is Array or row.before.size()!=2 or not row.get("after") is Array or row.after.size()!=2:return false
		var result:=_step(rows,r,day,opening,int(row.workers)>0,maintenance.sites)
		if result.is_empty():return false
		result["job"]=row.job;result["workers"]=int(row.workers)
		result["before"]=[0,0];result["after"]=[0,0]
		if row.job.is_empty():
			if int(row.workers)!=0:return false
		else:
			var j:Dictionary=production.jobs.get(row.job,{})
			if not can_restore_job(j) or int(row.workers)<1 or int(j.started_at)>=(day*24) or int(j.started_at)>(day-1)*24 or (int(j.completed_at)>=0 and int(j.completed_at)<=(day-1)*24):return false
			result.before=progress.get(row.job,[0,0]).duplicate()
			result.after=_expected_progress(result,stock.recipe(str(j.recipe_id)))
			progress[row.job]=result.after.duplicate()
		if _normalized(result)!=_normalized(row):return false
		opening=int(result.closing);records.append(result)
	for id in production.jobs:
		var j:Dictionary=production.jobs[id]
		if j.get("station_type") not in LOAD_TYPES:continue
		if not can_restore_job(j) or int(j.started_at)<installed*24 or (retire>=0 and int(j.started_at)>retire*24):return false
		var done:Array=progress.get(id,[0,0])
		if done!=[int(j.elapsed_hours),int(j.labor_done)]:return false
		if retire>=0 and (j.status in ["running","blocked_output"] or int(j.completed_at)>retire*24):return false
	if int(raw.reserve)!=(0 if retire>=0 else opening) or int(raw.retired_charge)!=(opening if retire>=0 else 0):return false
	route=r.duplicate(true);route.installed_day=installed
	for id in route.conditions:route.conditions[id]=int(route.conditions[id])
	for id in route.requirements:route.requirements[id]=int(route.requirements[id])
	history=records;reserve=int(raw.reserve);retired_day=retire;retired_charge=int(raw.retired_charge);_maintenance_enabled=int(raw.schema) in [2,4];_restore_candidate={}
	return true
