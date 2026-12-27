class_name OriginFallIndependentSession
extends RefCounted
## Replaceable standalone authority for the development preview. The production
## and construction owners are not a second OriginAI engine. View consumers see
## copies of stable IDs + versioned commands. A future adapter must replace these
## local owners, never run two authoritative ledgers for the same stock.
const ProductionCatalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Gather=preload("res://game/scripts/natural_gathering.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const SCHEMA:=3
const MAX_PAYLOAD:=48000000
const ERA:="Stone Age"
## Preview-only basic handcraft knowledge; not a canonical research/founder rule.
const TECHS=["wood.basic","wood.drying","stone.cut","stone.aggregate","fiber.prepare","fiber.rope","food.hearth"]
var catalog
var production
var construction
var world
var definitions:Dictionary={}
var last_error:=""
var ready:=false
var gathering
var gather_serial:=0
var loose
var loose_serial:=0

func configure(w,catalog_override=null)->bool:
	world=w
	catalog=catalog_override if catalog_override!=null else ProductionCatalog.new()
	var d=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	if not d is Dictionary or not catalog.valid:return false
	definitions=d
	production=Production.new(catalog)
	construction=Construction.new()
	ready=construction.configure(world,production,definitions,0,2)
	return ready

func ensure_gathering(ecology)->bool:
	if not ready or ecology==null or ecology.world!=world:return false
	if gathering==null or gathering.ecology!=ecology:
		gathering=Gather.new(ecology,production)
		loose=Loose.new(ecology,production)
	return gathering.valid and loose!=null and loose.valid

func gather_plant(ecology,item:Dictionary,kind:String,actor_lat:float,actor_lon:float)->Dictionary:
	if not ensure_gathering(ecology) or not synchronized(int(ecology.tick)/Ecology.DAY_TICKS):return {"ok":false,"error":"Wait for game calendar"}
	if not ecology.plant_locations.has(item.get("id","")):
		if not gathering.register_candidate(item,actor_lat,actor_lon,true):return {"ok":false,"error":gathering.last_registration_error if not gathering.last_registration_error.is_empty() else "Selected plant is not an eligible reachable source"}
	var quote:Dictionary=gathering.quote(item.id,kind,actor_lat,actor_lon,ERA,true)
	if not quote.ready:return {"ok":false,"error":quote.reason}
	var units:int=int(quote.source_stock) if quote.whole else mini(10,int(quote.available))
	var serial:=gather_serial+1
	var receipt:Dictionary=gathering.gather({"api":1,"action":"gather_plant","request_id":"manual:"+str(serial),"source_id":item.id,"quantity":units,"kind":kind},actor_lat,actor_lon,ERA,true)
	if receipt.ok:gather_serial=serial
	return receipt

func gather_loose(source_id:String,actor_lat:float,actor_lon:float,day:int)->Dictionary:
	if loose==null or not synchronized(day):return {"ok":false,"error":"Wait for game calendar"}
	var q:Dictionary=loose.quote(source_id,actor_lat,actor_lon,ERA,true)
	if not q.ready:return {"ok":false,"error":q.reason}
	var serial:=loose_serial+1
	var result:Dictionary=loose.gather({"api":1,"action":"gather_loose","request_id":"manual:"+str(serial),"source_id":source_id,"quantity":mini(10,int(q.available))},actor_lat,actor_lon,ERA,true)
	if result.ok:loose_serial=serial
	return result

func context(lat:float,lon:float)->Dictionary:
	return {"lat":lat,"lon":lon,"day":construction.current_day() if ready else 0,"techs":TECHS.duplicate(),"era":ERA}

func synchronized(day:int)->bool:
	return ready and construction.current_day()==day and not construction.pending_work() and not production.is_tick_pending() and (loose==null or (loose.clock==day and not loose.pending))

func advance(day:int,budget:int=48)->Dictionary:
	if not ready:return {"ok":false,"reason":"Workshop not initialized"}
	if synchronized(day):return {"ok":true,"day":day,"pending":false}
	var r:Dictionary=construction.advance_calendar(day,budget)
	if not r.ok:last_error=str(r.get("reason","Calendar advancement failed"));return r
	if loose!=null and loose.clock<day and not construction.pending_work() and construction.current_day()==day:
		var remaining:int=budget-int(r.get("work",0))
		if remaining<=0:r["pending"]=true;return r
		var q:Dictionary=loose.advance_budget(day,remaining)
		if not q.complete:r["pending"]=true
	return r

func command(raw:Dictionary,expected_day:int)->Dictionary:
	if not synchronized(expected_day):return {"ok":false,"reason":"Wait for the game calendar to settle"}
	if raw.get("api")!=1:return {"ok":false,"reason":"Unsupported command version"}
	var cmd:=raw.duplicate(true)
	if cmd.get("action") in ["place","start_recipe"]:
		cmd["techs"]=TECHS.duplicate()
		cmd["era"]=ERA
	if cmd.get("action")=="place":cmd["day"]=construction.current_day()
	return construction.execute_command(cmd)

func snapshot(ecology)->Dictionary:
	if not ensure_gathering(ecology):return {}
	return {"schema":SCHEMA,"world_seed":str(world.world_seed),"atlas":world.atlas_hash(),"environment":world.environment_hash(),"preview_mode":"independent_manual_workshop","ecology":ecology.snapshot(),"production":production.snapshot(),"construction":construction.snapshot(),"gathering":gathering.snapshot(),"gather_serial":gather_serial,"loose":loose.snapshot(),"loose_serial":loose_serial}

func save(ecology,path:String,view:Dictionary={})->bool:
	var data:=snapshot(ecology)
	if data.is_empty():return false
	if not view.is_empty():data["view"]=view.duplicate(true)
	var payload:=JSON.stringify(data,"",true,true)
	if payload.to_utf8_buffer().size()>MAX_PAYLOAD:return false
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if f==null:return false
	f.store_string(JSON.stringify({"sha256":payload.sha256_text(),"payload":payload}));f.flush()
	var err:=f.get_error();f.close()
	if err!=OK:return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK

func _restore_validated(data:Dictionary)->Dictionary:
	# Validate all components in fresh owners before changing any live state.
	if not ready or data.get("schema")!=SCHEMA or data.get("world_seed")!=str(world.world_seed) or data.get("atlas")!=world.atlas_hash() or data.get("environment")!=world.environment_hash() or data.get("preview_mode")!="independent_manual_workshop":return {}
	if not data.get("ecology") is Dictionary or not data.get("production") is Dictionary or not data.get("construction") is Dictionary or not data.get("gathering") is Dictionary or not data.get("loose") is Dictionary:return {}
	var view:Dictionary={}
	if data.has("view"):
		if not data.view is Dictionary:return {}
		view=data.view
		for key in ["lat","lon","zoom"]:
			if not (view.get(key) is int or view.get(key) is float) or not is_finite(float(view[key])):return {}
		if absf(float(view.lat))>PI/2 or absf(float(view.lon))>PI or float(view.zoom)<35 or float(view.zoom)>600:return {}
	var next_stock=Production.new(catalog)
	if not next_stock.restore(data.production):return {}
	var next_construction=Construction.new()
	if not next_construction.configure(world,next_stock,definitions,0,2) or not next_construction.restore(data.construction):return {}
	var next_plants=Plants.new(world.world_seed)
	var next_ecology=Ecology.new()
	if not next_ecology.initialize(world,next_plants,null,false) or not next_ecology.restore(data.ecology):return {}
	if next_ecology.test_mode:return {}
	if next_construction.current_day()>int(next_ecology.tick)/Ecology.DAY_TICKS:return {}
	var serial= data.get("gather_serial",-1)
	if not (serial is int or serial is float) or not is_finite(float(serial)) or int(serial)!=float(serial) or serial<0 or serial>1000000000:return {}
	var next_gather=Gather.new(next_ecology,next_stock)
	if not next_gather.restore(data.gathering):return {}
	for id in next_gather.receipts:
		if str(id).begins_with("manual:") and (not str(id).get_slice(":",1).is_valid_int() or int(str(id).get_slice(":",1))>int(serial)):return {}
	var next_loose=Loose.new(next_ecology,next_stock)
	if not next_loose.restore(data.loose):return {}
	var lserial=data.get("loose_serial",-1)
	if not (lserial is int or lserial is float) or not is_finite(float(lserial)) or int(lserial)!=float(lserial) or lserial<0 or lserial>1000000000:return {}
	for id in next_loose.receipts:
		if str(id).begins_with("manual:") and (not str(id).get_slice(":",1).is_valid_int() or int(str(id).get_slice(":",1))>int(lserial)):return {}
	return {"production":next_stock,"construction":next_construction,"plants":next_plants,"ecology":next_ecology,"gathering":next_gather,"gather_serial":int(serial),"loose":next_loose,"loose_serial":int(lserial),"view":view.duplicate(true)}

func load_snapshot(data:Dictionary)->Dictionary:
	var validated:=_restore_validated(data)
	if validated.is_empty():return {}
	production=validated.production;construction=validated.construction;gathering=validated.gathering;gather_serial=validated.gather_serial;loose=validated.loose;loose_serial=validated.loose_serial
	return validated

func restore_file(path:String)->Dictionary:
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_PAYLOAD*2:return {}
	var envelope=JSON.parse_string(f.get_as_text());f.close()
	if not envelope is Dictionary or not envelope.get("payload") is String:return {}
	if str(envelope.payload).to_utf8_buffer().size()>MAX_PAYLOAD or envelope.payload.sha256_text()!=envelope.get("sha256",""):return {}
	var data=JSON.parse_string(envelope.payload)
	return load_snapshot(data) if data is Dictionary else {}
