extends RefCounted
const ReserveResearch=preload("res://game/scripts/city_inventory_reserve_research.gd")
const Aromatic=preload("res://game/scripts/city_aromatic_process.gd")
## A bounded manual-workshop policy, not a second producer or stock owner.
## One batch at an actual station per settled day; the existing owner alone
## quotes inputs, reserves, works, consumes and commits output.
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Production=preload("res://production_engine.gd")
const MAX_RULES:=24
const SCHEMA:=1
const RESERVE_SCHEMA:=2
const MAX_DAY:=40000000
var rows:Dictionary={}
var clock:=0
var cursor:=0
var _construction
var _stock
var _techs:Array
var _era:String

func _init(construction,stock,techs:Array,era:String)->void:
	_construction=construction;_stock=stock;_techs=techs.duplicate();_era=era
	clock=_construction.current_day()
func _whole(v:Variant,min_value:int,max_value:int)->bool:
	return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and float(v)==floorf(float(v)) and v>=min_value and v<=max_value
func settled(day:int)->bool:return rows.is_empty() or (clock==day and cursor==0)
func _valid_rule(r:Variant,station:String)->bool:
	if not r is Dictionary or r.size() not in [7,9,12] or not r.get("station") is String or r.station!=station or station.is_empty() or station.length()>160 or not r.get("recipe") is String or r.recipe.length()>160 or not r.get("output") is String or r.output.length()>160 or not r.get("enabled") is bool:return false
	var b:Dictionary=_construction.get_instance(station)
	var recipe:Dictionary=_stock.recipe(r.recipe)
	if b.is_empty() or recipe.is_empty() or Industry.station(str(b.definition_id))!=recipe.workstation or not Industry.supports_recipe(str(b.definition_id),str(r.recipe)) or not recipe.outputs.has(r.output) or recipe.tech not in _techs or not _stock.catalog.era_allows(_era,recipe.era):return false
	if r.size()>=9:
		if not r.get("retain_input") is String or not Aromatic.ingredients(recipe).has(r.retain_input) or not _whole(r.get("retain_units"),1,Production.MAX_STOCK):return false
	elif r.has("retain_input") or r.has("retain_units"):return false
	if r.size()==12:
		if not _whole(r.get("created_day"),0,_construction.current_day()):return false
		if not ReserveResearch.allowed(_techs,_era,_stock.catalog) or not r.get("secondary_input") is String or r.secondary_input==r.retain_input or not Aromatic.ingredients(recipe).has(r.secondary_input) or not _whole(r.get("secondary_units"),1,Production.MAX_STOCK) or not _whole(r.get("secondary_set_day"),int(r.get("created_day",0)),_construction.current_day()):return false
	elif r.has("secondary_input") or r.has("secondary_units") or r.has("secondary_set_day"):return false
	return _whole(r.get("target"),1,Production.MAX_STOCK) and _whole(r.get("workers"),1,mini(int(recipe.max_workers),_construction.crew_capacity())) and _whole(r.get("created_day"),0,_construction.current_day())
func _reply(ok:bool,reason:String)->Dictionary:return {"ok":ok,"reason":reason}
func command(raw:Dictionary,day:int)->Dictionary:
	if not settled(day) or day!=_construction.current_day() or not raw.get("station") is String:return _reply(false,"Wait for the repeat production day boundary")
	var station:String=raw.station
	match raw.get("action"):
		"quota_set":
			var r:Dictionary={"station":station,"recipe":raw.get("recipe"),"output":raw.get("output"),"target":raw.get("target"),"workers":raw.get("workers"),"enabled":true,"created_day":day}
			if raw.has("retain_input") or raw.has("retain_units"):
				r["retain_input"]=raw.get("retain_input");r["retain_units"]=raw.get("retain_units")
			if raw.has("secondary_input") or raw.has("secondary_units"):
				r["secondary_input"]=raw.get("secondary_input");r["secondary_units"]=raw.get("secondary_units");r["secondary_set_day"]=day
				if not ReserveResearch.allowed(_techs,_era,_stock.catalog):return _reply(false,"Research Inventory Reserve Planning to protect a second recipe ingredient.")
			if not _valid_rule(r,station) or not _construction.is_operational(station):return _reply(false,"Select a completed matching station, supported recipe, valid crew, target and actual recipe-input reserve")
			if rows.has(station) and (rows[station].recipe!=r.recipe or rows[station].output!=r.output):return _reply(false,"Stop the existing repeat rule before changing its recipe or output")
			if not rows.has(station) and rows.size()>=MAX_RULES:return _reply(false,"Repeat rule limit reached")
			# Stations making the same stock cooperate on one settlement target.
			# Adding a station must match the existing target; updating a rule
			# explicitly edits that shared target, never another station's crew.
			var existing:=rows.has(station)
			for id in rows:
				if id!=station and rows[id].output==r.output and not existing and int(rows[id].target)!=int(r.target):
					return _reply(false,"Match the existing shared stock target of %d units"%int(rows[id].target))
			r.target=int(r.target);r.workers=int(r.workers)
			if r.has("retain_units"):r.retain_units=int(r.retain_units)
			if r.has("secondary_units"):r.secondary_units=int(r.secondary_units)
			if existing:r.created_day=rows[station].created_day
			for id in rows:
				if rows[id].output==r.output:rows[id].target=r.target
			rows[station]=r;clock=day
			return _reply(true,"Shared repeat target saved. First attempt on the next completed game day.")
		"quota_pause","quota_resume","quota_stop":
			if not rows.has(station):return _reply(false,"Repeat rule unavailable")
			# Stop/pause never cancel or alter a reserved production job; the
			# ordinary job cancellation remains the explicit refund operation.
			if raw.action=="quota_stop":rows.erase(station)
			else:rows[station].enabled=raw.action=="quota_resume"
			return _reply(true,"Repeat policy updated; current job remains under ordinary production")
	return _reply(false,"Unsupported repeat action")
func manual_job_cancelled(job:Dictionary)->void:
	var station:String=str(job.get("station_instance",""))
	if rows.has(station) and rows[station].recipe==job.get("recipe_id"):rows[station].enabled=false
func _projection(output:String)->int:
	var n:=0
	for jid in _stock.active_jobs():
		var job:Dictionary=_stock.job(jid)
		var recipe:Dictionary=_stock.recipe(str(job.get("recipe_id","")))
		n+=int(recipe.get("outputs",{}).get(output,0))
	return n
func _status(r:Dictionary)->Dictionary:
	var recipe:Dictionary=_stock.recipe(r.recipe)
	var owned:int=_stock.available(r.output)
	var incoming:=_projection(r.output)
	var result:Dictionary={"station":r.station,"recipe":r.recipe,"output":r.output,"name":str(recipe.get("name",r.recipe)),"resource":str(_stock.resource(r.output).get("name",r.output)),"target":r.target,"owned":owned,"incoming":incoming,"enabled":r.enabled,"workers":r.workers,"ready":false,"reason":""}
	var bill:=Aromatic.ingredients(recipe)
	if Aromatic.match_recipe(recipe):result["batch_inputs"]=bill
	if r.has("retain_input"):
		var resource:String=r.retain_input
		var input_owned:int=_stock.available(resource)
		result["retain_input"]=resource
		result["retain_units"]=int(r.retain_units)
		result["input_available"]=input_owned
		result["input_after_batch"]=input_owned-int(bill[resource])
	if r.has("secondary_input"):
		var resource:String=r.secondary_input
		var input_owned:int=_stock.available(resource)
		result["secondary_input"]=resource
		result["secondary_units"]=int(r.secondary_units)
		result["secondary_available"]=input_owned
		result["secondary_after_batch"]=input_owned-int(bill[resource])
	if not r.enabled:result.reason="Paused; existing jobs may finish"
	elif owned>=r.target:result.reason="Target reached"
	elif owned+incoming>=r.target:result.reason="Awaiting existing production; not owned yet"
	elif not _construction.is_operational(r.station):result.reason="Station unavailable or needs repair"
	elif not _stock.has_new_job_capacity():result.reason="Production job or receipt limit reached"
	elif r.has("retain_input") and int(result.input_after_batch)<int(r.retain_units):
		result.reason="Input reserve: keep %d %s; %d available, %d requested per batch"%[int(r.retain_units),str(_stock.resource(r.retain_input).get("name",r.retain_input)),int(result.input_available),int(bill[r.retain_input])]
	elif r.has("secondary_input") and int(result.secondary_after_batch)<int(r.secondary_units):
		result.reason="Second input reserve: keep %d %s; %d available, %d requested per batch"%[int(r.secondary_units),str(_stock.resource(r.secondary_input).get("name",r.secondary_input)),int(result.secondary_available),int(bill[r.secondary_input])]
	else:
		for id in recipe.outputs:
			if _stock.available(id)>Production.MAX_STOCK-int(recipe.outputs[id]):
				result.reason="Output stock limit reached: "+str(_stock.resource(id).get("name",id))
				return result
		var q:Dictionary=_construction.recipe_quote(r.station,r.recipe,_techs,_era,int(r.workers))
		if q.ready:result.ready=true;result.reason="Ready for next daily attempt"
		else:
			var messages:PackedStringArray=[]
			for reason in q.get("reasons",[]):messages.append(str(reason))
			result.reason="; ".join(messages)
	return result
func configuration()->Dictionary:return rows.duplicate(true)
func view()->Array[Dictionary]:
	var result:Array[Dictionary]=[]
	var stations:Array=rows.keys();stations.sort()
	for station in stations:result.append(_status(rows[station]))
	return result
func advance(day:int,budget:int)->Dictionary:
	if rows.is_empty():clock=day;cursor=0;return {"ok":true,"complete":true,"work":0}
	if day==clock and cursor==0:return {"ok":true,"complete":true,"work":0}
	if day!=clock+1 or day!=_construction.current_day() or budget<1:return {"ok":false,"reason":"Invalid repeat production calendar boundary","work":0,"complete":false}
	var stations:Array=rows.keys();stations.sort()
	var work:=0
	while cursor<stations.size() and work<budget:
		var r:Dictionary=rows[stations[cursor]]
		var q:=_status(r)
		if q.ready:
			# No pre-credit or reserved quantity is duplicated here. The live
			# station owner validates every requirement again and assigns its job.
			_construction.start_recipe(r.station,r.recipe,_techs,_era,int(r.workers))
		cursor+=1;work+=1
	if cursor==stations.size():clock=day;cursor=0
	return {"ok":true,"complete":clock==day,"work":work}
func snapshot()->Dictionary:
	if rows.is_empty():return {}
	var guarded:bool=rows.values().any(func(row):return row.has("retain_input"))
	var dual:bool=rows.values().any(func(row):return row.has("secondary_input"))
	return {"schema":ReserveResearch.SCHEMA if dual else RESERVE_SCHEMA if guarded else SCHEMA,"clock":clock,"cursor":cursor,"rows":rows.duplicate(true)}
func restore(data:Variant,base_settled:bool)->bool:
	if not data is Dictionary:return false
	if data.is_empty():return true
	if data.size()!=4 or not _whole(data.get("schema"),SCHEMA,ReserveResearch.SCHEMA) or not data.get("rows") is Dictionary or data.rows.is_empty() or data.rows.size()>MAX_RULES:return false
	var day:int=_construction.current_day()
	if not _whole(data.get("clock"),maxi(0,day-1),day) or not _whole(data.get("cursor"),0,data.rows.size()-1):return false
	if int(data.clock)==day and int(data.cursor)!=0:return false
	if int(data.cursor)>0 and (not base_settled or int(data.clock)!=day-1):return false
	var outputs:Dictionary={};var guarded:=false;var dual:=false
	for station in data.rows:
		if not station is String:return false
		var r:Variant=data.rows[station]
		if not _valid_rule(r,station) or r.created_day>data.clock:return false
		if outputs.has(r.output) and int(outputs[r.output])!=int(r.target):return false
		outputs[r.output]=int(r.target)
		if r.has("retain_input"):guarded=true
		if r.has("secondary_input"):
			if not _whole(r.secondary_set_day,int(r.created_day),int(data.clock)):return false
			dual=true
	if int(data.schema)!=(ReserveResearch.SCHEMA if dual else RESERVE_SCHEMA if guarded else SCHEMA):return false
	# Configurations represent no committed stock, and are admitted only
	# after all live ledger/structure records have validated independently.
	rows=data.rows.duplicate(true);clock=int(data.clock);cursor=int(data.cursor)
	for station in rows:
		for key in ["target","workers","created_day"]:rows[station][key]=int(rows[station][key])
		if rows[station].has("retain_units"):rows[station].retain_units=int(rows[station].retain_units)
		if rows[station].has("secondary_units"):
			rows[station].secondary_units=int(rows[station].secondary_units);rows[station].secondary_set_day=int(rows[station].secondary_set_day)
	return true

func validate_research(purchased:Dictionary)->bool:
	for rule in rows.values():
		if rule.has("secondary_input") and not ReserveResearch.minimum_purchase_day_valid(rule,purchased):return false
	return true
