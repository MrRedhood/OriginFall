class_name OriginFallNativeCanonicalSession
extends RefCounted
## Owns exactly one exclusive OriginAIWorldV20 handle through the native bridge.
## No spherical planet, local ecology, production, construction or district clock.
const EXTENSION:="res://native/canonical/canonical.gdextension"
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const ResourceView=preload("res://game/scripts/originai_resource_view.gd")
const VIEW_MIN:=-32
const VIEW_SIDE:=64
const CELL_LIMIT:=20000000
const CHUNK_SIDE:=32
const CHUNK_LIMIT:=625000
const MAX_BUDGET:=512
var _bridge: Object
var world_key:=""
var last_state: Dictionary={}
var error:=""
var chunk_queries:=0
var weather_queries:=0
var _weather_supported:Variant=null
var resident_profile_queries:=0
var _resident_cache_key:=""
var _resident_cache:Dictionary={}
var local_terrain_hash: String=""
var local_terrain_schema:=1
var _source_fault:=false
var _local_chunks:Dictionary={}

static func available()->bool:
	if not ClassDB.class_exists("OriginAICanonicalWorld"):
		if not FileAccess.file_exists(EXTENSION):return false
		GDExtensionManager.load_extension(EXTENSION)
	return ClassDB.class_exists("OriginAICanonicalWorld")

static func local_terrain_available()->bool:
	if not available():return false
	var bridge:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	if bridge==null or not bridge.has_method("request_local"):return false
	var result:Variant=JSON.parse_string(bridge.call("request","terrain_contract"))
	return result is Dictionary and result.get("ok",false) and result.get("schema")==1

static func local_expansion_available()->bool:
	if not local_terrain_available():return false
	var bridge:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var result:Variant=JSON.parse_string(bridge.call("request","terrain_contract"))
	return result is Dictionary and result.get("ok",false) and result.get("expansion")==2

func is_local_terrain()->bool:return not local_terrain_hash.is_empty()

func chunk_allowed(x:int,y:int)->bool:
	return not is_local_terrain() or _local_chunks.has(Vector2i(x,y))

static func _valid_local_mask(allowed:Dictionary,schema:int=1)->bool:
	if schema==1 and allowed.size()!=9:return false
	if schema==2:
		if allowed.size()<10 or allowed.size()>25:return false
		for c in allowed:
			if not c is Vector2i or absi(c.x)>2 or absi(c.y)>2 or allowed[c]!=true:return false
	elif schema!=1:return false
	for y in range(-1,2):
		for x in range(-1,2):
			if allowed.get(Vector2i(x,y))!=true:return false
	return true

static func _expanded_mask_matches(payload:String,allowed:Dictionary,prior:String)->bool:
	var receipt:Variant=JSON.parse_string(payload)
	if not receipt is Dictionary or receipt.get("schema")!=2 or receipt.get("parent_sha256")!=prior or not receipt.get("chunks") is Array or receipt.chunks.size()!=25:return false
	var known:=0
	for i in 25:
		var row:Variant=receipt.chunks[i]
		var x:=i/5-2;var y:=i%5-2
		if not row is Dictionary or row.get("x")!=x or row.get("y")!=y or row.get("classification") not in ["Plains","Forest","Hills","Mountains","Rivers","Lakes","Wetlands","Desert","Coast","Unmapped"]:return false
		var visible:bool=row.classification!="Unmapped"
		if visible!=allowed.has(Vector2i(x,y)):return false
		if visible:known+=1
	return known==allowed.size()

func _request_on(bridge: Object,text: String)->Dictionary:
	if bridge==null:return {"ok":false,"reason":"Native canonical extension unavailable"}
	var raw:Variant=JSON.parse_string(bridge.call("request",text))
	if not raw is Dictionary or not raw.get("ok") is bool:return {"ok":false,"reason":"Malformed native response"}
	return raw

func _request(text:String)->Dictionary:
	if _source_fault:return {"ok":false,"reason":"Native source receipt fault; recover validated saved world"}
	return _request_on(_bridge,text)

func _install(candidate:Object,expected_local:String="",allowed:Dictionary={},schema:int=1)->Dictionary:
	var state:=_request_on(candidate,"state")
	if not state.ok or state.get("scenario")!=0 or state.get("abi")!=20 or not state.get("world_key") is String:
		return {"ok":false,"reason":"Invalid native canonical state"}
	var digest:Variant=state.get("local_terrain_hash")
	if expected_local.is_empty():
		if digest!=null:return {"ok":false,"reason":"Mapped checkpoint requires explicit geography mode"}
	elif digest!=expected_local or not _valid_local_mask(allowed,schema):return {"ok":false,"reason":"Mapped source digest or chunk mask mismatch"}
	_bridge=candidate;world_key=state.world_key;last_state=state.duplicate(true);_weather_supported=null
	local_terrain_hash=expected_local;_local_chunks=allowed.duplicate();local_terrain_schema=schema;_source_fault=false
	return state

func start(seed:String,enable_autonomous_camp:bool=false)->Dictionary:
	if _bridge!=null or not Adapter._uint64_string(seed,true):return {"ok":false,"reason":"Invalid seed or world already active"}
	if not available():return {"ok":false,"reason":"Native canonical extension not staged"}
	var candidate:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var result:=_request_on(candidate,"start "+seed)
	if not result.ok:return result
	if result.get("day")!=0 or result.get("humans")!=5 or result.get("records")!=5:return {"ok":false,"reason":"Unexpected canonical arrival"}
	# Real player entry opts in to two existing native policies, before the
	# new world is installed. Neither creates stock, founders or forced consent.
	# Raw engine/session calls retain the disabled-policy compatibility default.
	if enable_autonomous_camp:
		var autonomy:=_request_on(candidate,"autonomy 1")
		if not autonomy.ok:return {"ok":false,"reason":"Native voluntary founding policy unavailable"}
		var camp:=_request_on(candidate,"camp 1")
		if not camp.ok:return {"ok":false,"reason":"Native voluntary reserve policy unavailable"}
	return _install(candidate)

func start_local(seed:String,payload:String,digest:String,allowed:Dictionary,enable_autonomous_camp:bool=false)->Dictionary:
	if _bridge!=null or not Adapter._uint64_string(seed,true) or digest.length()!=64 or payload.sha256_text()!=digest or not _valid_local_mask(allowed) or payload.to_utf8_buffer().size()>256*1024 or not local_terrain_available():
		return {"ok":false,"reason":"Invalid or unavailable verified local source"}
	var candidate:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var result:Variant=JSON.parse_string(candidate.call("request_local",seed+"\n"+payload))
	if not result is Dictionary or not result.get("ok",false):return {"ok":false,"reason":"Native local source rejected"}
	if result.get("day")!=0 or result.get("humans")!=5 or result.get("records")!=5 or result.get("local_terrain_hash")!=digest:return {"ok":false,"reason":"Unexpected native mapped arrival"}
	if enable_autonomous_camp:
		if not _request_on(candidate,"autonomy 1").ok or not _request_on(candidate,"camp 1").ok:return {"ok":false,"reason":"Native voluntary camp policies unavailable"}
	return _install(candidate,digest,allowed)

func extend_local(payload:String,prior:String,digest:String,allowed:Dictionary)->Dictionary:
	if _bridge==null or not is_local_terrain() or local_terrain_schema!=1 or prior!=local_terrain_hash or digest.length()!=64 or payload.sha256_text()!=digest or not _valid_local_mask(allowed,2) or payload.to_utf8_buffer().size()>256*1024 or not local_expansion_available() or int(last_state.get("pending_days",-1))!=0:
		return {"ok":false,"reason":"Local expansion unavailable, invalid or busy"}
	if not _expanded_mask_matches(payload,allowed,prior):return {"ok":false,"reason":"Expansion source and checked chunk mask mismatch"}
	var before:=last_state.duplicate(true)
	var result:Variant=JSON.parse_string(_bridge.call("request_local","extend:"+prior+"\n"+payload))
	if not result is Dictionary or not result.get("ok",false):
		# The native command might have committed before response rendering
		# failed. Only a verified state receipt can prove rejection unchanged.
		var observed:=_request_on(_bridge,"state")
		if observed.get("ok",false) and observed.get("world_key")==world_key and observed.get("local_terrain_hash")==prior and observed.get("hash")==before.get("hash"):
			return {"ok":false,"reason":"Native expansion rejected; previous source unchanged"}
		result=observed
	if not result.get("ok",false) or result.get("world_key")!=world_key or result.get("day")!=before.get("day") or result.get("pending_days")!=0 or result.get("humans")!=before.get("humans") or result.get("records")!=before.get("records") or result.get("local_terrain_hash")!=digest:
		_source_fault=true
		return {"ok":false,"reason":"Unexpected native expansion receipt; stop and restore previous saved source"}
	local_terrain_hash=digest;local_terrain_schema=2;_local_chunks=allowed.duplicate();last_state=result.duplicate(true)
	_resident_cache_key="";_resident_cache.clear()
	return result

func refresh_state()->Dictionary:
	var s:=_request("state")
	if not s.ok or s.get("world_key")!=world_key or s.get("local_terrain_hash")!=(local_terrain_hash if is_local_terrain() else null):return {"ok":false,"reason":"Invalid world state or source digest"}
	last_state=s.duplicate(true);return s

func step(days:int,budget:int=32)->Dictionary:
	if days not in [0,1] or budget<1 or budget>MAX_BUDGET:return {"ok":false,"reason":"Invalid step"}
	var result:=_request("step %d %d"%[days,budget])
	if result.ok:
		var state:=refresh_state()
		if not state.ok:return state
		if state.day!=result.day or state.pending_days!=result.pending_days:return {"ok":false,"reason":"Native clock mismatch"}
	return result

func citizen_page(cursor:String="0",origin:Vector2i=Vector2i(VIEW_MIN,VIEW_MIN))->Dictionary:
	if not Adapter._uint64_string(cursor,true) or origin.x< -CELL_LIMIT or origin.y< -CELL_LIMIT or origin.x>CELL_LIMIT-VIEW_SIDE or origin.y>CELL_LIMIT-VIEW_SIDE:
		return {"ok":false,"reason":"Invalid cursor or native view rectangle"}
	var raw:=_request("view %d %d %d %d %s"%[origin.x,origin.y,VIEW_SIDE,VIEW_SIDE,cursor])
	if not raw.ok:return raw
	if raw.get("world_key")!=world_key or raw.get("day")!=last_state.get("day") or not Adapter._uint64_string(raw.get("next"),true):
		return {"ok":false,"reason":"Stale native page"}
	var decoded:=Adapter.decode(raw)
	if decoded.ok:
		decoded["next"]=raw.next
		decoded["origin"]=origin
		for row in raw.rows:
			if not Adapter._integer(row.get("goal"),0,12) or not Adapter._integer(row.get("plan_status"),0,4) or not Adapter._integer(row.get("purpose"),0,12) or not Adapter._integer(row.get("health"),0,100) or not Adapter._integer(row.get("fatigue"),0,100) or not row.get("purpose_continuity") is bool:
				return {"ok":false,"reason":"Invalid public native objective fields"}
			for key in ["age","purpose_progress","purpose_required","purpose_review_day"]:
				if not Adapter._integer(row.get(key),0,4294967295):return {"ok":false,"reason":"Invalid public native objective count"}
			if row.purpose_progress>row.purpose_required:return {"ok":false,"reason":"Invalid native purpose progress"}
			if int(row.cell_x)<origin.x or int(row.cell_x)>=origin.x+VIEW_SIDE or int(row.cell_y)<origin.y or int(row.cell_y)>=origin.y+VIEW_SIDE:
				return {"ok":false,"reason":"Native citizen outside requested rectangle"}
		decoded["native_rows"]=raw.rows.duplicate(true)
	return decoded

func chunk(x:int,y:int)->Dictionary:
	# Actual native addressable chunk limit; presentation owns its own smaller cache.
	if x< -CHUNK_LIMIT or y< -CHUNK_LIMIT or x>=CHUNK_LIMIT or y>=CHUNK_LIMIT or not chunk_allowed(x,y):
		return {"ok":false,"reason":"Outside native chunk/source bounds"}
	if last_state.is_empty() or last_state.get("pending_days",1)>0:return {"ok":false,"reason":"Wait for a completed native day"}
	chunk_queries+=1
	var receipt:=_request("chunk %d %d"%[x,y])
	if not receipt.ok:return receipt
	if receipt.get("world_key")!=world_key or receipt.get("day")!=last_state.get("day") or receipt.get("x")!=x or receipt.get("y")!=y or not receipt.get("capacity") is Array or receipt.capacity.size()!=6 or not receipt.get("available") is Array or receipt.available.size()!=6:
		return {"ok":false,"reason":"Invalid completed-day native chunk receipt"}
	for amount in receipt.capacity+receipt.available:
		if not Adapter._uint64_string(amount,true):return {"ok":false,"reason":"Invalid native chunk units"}
	if receipt.get("storm_inundation")!=null and not Adapter._integer(receipt.storm_inundation,0,3):return {"ok":false,"reason":"Invalid storm proxy"}
	return receipt

## One read-only weather receipt from the current authoritative native chunk.
## Older bridge builds return unavailable, never an inferred zero rainfall.
func weather_chunk(chunk_coord:Vector2i)->Dictionary:
	var x:=chunk_coord.x;var y:=chunk_coord.y
	if x< -CHUNK_LIMIT or y< -CHUNK_LIMIT or x>=CHUNK_LIMIT or y>=CHUNK_LIMIT or not chunk_allowed(x,y):
		return {"ok":false,"reason":"Outside native chunk/source bounds"}
	if last_state.is_empty() or last_state.get("pending_days",1)>0:return {"ok":false,"reason":"Wait for a completed native day"}
	if _weather_supported==null:
		var capability:=_request("weather_contract")
		_weather_supported=capability.get("ok",false)==true and capability.get("schema")==1
	if _weather_supported!=true:return {"ok":false,"reason":"Native completed-day weather bridge unavailable"}
	weather_queries+=1
	return _request("weather %d %d"%[x,y])

func entity_stats(entity_id:String)->Dictionary:
	if not Adapter._uint64_string(entity_id):return {"ok":false,"reason":"Invalid entity ID"}
	var data:=_request("stats "+entity_id)
	if not data.ok:return data
	if data.get("owner_id")!=entity_id or data.get("completed_day")!=last_state.get("day") or not data.get("raw") is Array or not data.get("goods") is Array:
		return {"ok":false,"reason":"Stale native stock page"}
	var rows:Array=[]
	var goods:Array=[]
	for v in data.raw:
		if not Adapter._integer(v,0,4294967295):return {"ok":false,"reason":"Invalid raw amount"}
		rows.append(int(v))
	for v in data.goods:
		if not Adapter._integer(v,0,4294967295):return {"ok":false,"reason":"Invalid processed amount"}
		goods.append(int(v))
	data["resources"]=ResourceView.project("entity",entity_id,int(data.completed_day),rows,goods)
	return data

func offer_travel(entity_id:String,cell:Vector2i)->Dictionary:
	if not Adapter._uint64_string(entity_id) or cell.x< -CELL_LIMIT or cell.y< -CELL_LIMIT or cell.x>=CELL_LIMIT or cell.y>=CELL_LIMIT:
		return {"ok":false,"reason":"Outside native coordinates"}
	var result:=_request("offer %s %d %d"%[entity_id,cell.x,cell.y])
	if result.ok:refresh_state()
	return result

func save_checkpoint(directory:String)->Dictionary:
	if _bridge==null or is_local_terrain() or not directory.is_absolute_path() or directory.contains("\n") or directory.contains("\r"):return {"ok":false,"reason":"Invalid planar checkpoint directory or mapped mode"}
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return {"ok":false,"reason":"Cannot create native checkpoint directory"}
	return _request("save "+directory)

func load_checkpoint(directory:String)->Dictionary:
	if is_local_terrain():return {"ok":false,"reason":"Mapped session cannot enter ordinary checkpoint mode"}
	if not directory.is_absolute_path() or directory.contains("\n") or directory.contains("\r") or not available():return {"ok":false,"reason":"Native checkpoint/extension unavailable"}
	var candidate:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var report:=_request_on(candidate,"load "+directory)
	if not report.ok:return report
	var state:=_request_on(candidate,"state")
	if not state.ok or state.get("day")!=report.get("day") or state.get("pending_days")!=report.get("pending_days") or state.get("hash")!=report.get("hash"):
		return {"ok":false,"reason":"Checkpoint receipt mismatch"}
	var installed:=_install(candidate)
	if installed.ok:installed["checkpoint"]=report
	return installed

func save_local_checkpoint(directory:String,digest:String)->Dictionary:
	if _bridge==null or not is_local_terrain() or digest!=local_terrain_hash or not directory.is_absolute_path() or directory.contains("\n") or directory.contains("\r"):return {"ok":false,"reason":"Invalid mapped checkpoint"}
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return {"ok":false,"reason":"Cannot create mapped checkpoint directory"}
	return _request("save_local "+digest+" "+directory)

func load_local_checkpoint(directory:String,digest:String,allowed:Dictionary,schema:int=1)->Dictionary:
	if _bridge!=null and not is_local_terrain():return {"ok":false,"reason":"Ordinary session cannot enter mapped checkpoint mode"}
	if not directory.is_absolute_path() or directory.contains("\n") or directory.contains("\r") or digest.length()!=64 or not _valid_local_mask(allowed,schema) or not local_terrain_available() or (schema==2 and not local_expansion_available()):return {"ok":false,"reason":"Mapped checkpoint/source unavailable"}
	var candidate:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var report:=_request_on(candidate,"load_local "+digest+" "+directory)
	if not report.ok:return report
	var state:=_request_on(candidate,"state")
	if not state.ok or state.get("day")!=report.get("day") or state.get("pending_days")!=report.get("pending_days") or state.get("hash")!=report.get("hash") or state.get("local_terrain_hash")!=digest:return {"ok":false,"reason":"Mapped checkpoint/source receipt mismatch"}
	var installed:=_install(candidate,digest,allowed,schema)
	if installed.ok:installed["checkpoint"]=report
	return installed

# These optional policies only permit native autonomous decisions. No direct
# founding or forced gathering/worker assignment is exposed to the player.
func autonomy_status()->Dictionary:
	return _request("autonomy")

func set_settlement_autonomy(enabled:bool)->Dictionary:
	var r:=_request("autonomy %d"%int(enabled))
	if r.ok:refresh_state()
	return r

func set_camp_provisioning(enabled:bool)->Dictionary:
	var r:=_request("camp %d"%int(enabled))
	if r.ok:refresh_state()
	return r

func settlement_page(first:int=1,limit:int=50)->Dictionary:
	if first<1 or first>10001 or limit<1 or limit>50:return {"ok":false,"reason":"Invalid settlement page"}
	var p:=_request("settlements %d %d"%[first,limit])
	if not p.ok:return p
	if p.get("world_key")!=world_key or p.get("day")!=last_state.get("day") or not Adapter._integer(p.get("total"),0,10000) or not Adapter._integer(p.get("next"),0,10000) or not p.get("rows") is Array or p.rows.size()>limit:
		return {"ok":false,"reason":"Invalid native settlement page"}
	var valid:Array=[]
	for i in p.rows.size():
		var site:Variant=p.rows[i]
		if not site is Dictionary or site.get("id")!=str(first+i) or not site.get("name") is String or site.name.is_empty() or not Adapter._integer(site.get("cell_x"),-20000000,19999999) or not Adapter._integer(site.get("cell_y"),-20000000,19999999) or not Adapter._integer(site.get("members"),0,100000) or not Adapter._integer(site.get("lifecycle"),1,3) or not Adapter._integer(site.get("project"),0,2) or not Adapter._integer(site.get("work"),0,1000000) or not Adapter._integer(site.get("required"),0,1000000) or site.work>site.required:
			return {"ok":false,"reason":"Invalid native settlement row"}
		if not site.get("shelter") is bool or not site.get("storage") is bool or not site.get("autonomous") is bool or not site.get("raw") is Array or not site.get("goods") is Array:return {"ok":false,"reason":"Invalid native stock/structure"}
		var raw:Array=[];var goods:Array=[]
		for v in site.raw:
			if not Adapter._integer(v,0,4294967295):return {"ok":false,"reason":"Invalid native settlement amount"}
			raw.append(int(v))
		for v in site.goods:
			if not Adapter._integer(v,0,4294967295):return {"ok":false,"reason":"Invalid native goods amount"}
			goods.append(int(v))
		var stock:=ResourceView.project("settlement",site.id,int(p.day),raw,goods)
		if not stock.ok:return {"ok":false,"reason":"Invalid native resource page"}
		var row:Dictionary=site.duplicate(true);row.resources=stock;row.native_cell=Vector2i(int(site.cell_x),int(site.cell_y));valid.append(row)
	p.rows=valid
	return p

func propose_build(actor:String,site:String,kind:int)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(site) or kind not in [1,2]:
		return {"ok":false,"reason":"Invalid construction proposal"}
	var r:=_request("build %s %s %d"%[actor,site,kind])
	if r.ok:refresh_state()
	return r

func propose_supply(actor:String,site:String,resource:int,amount:int,priority:int=60)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(site) or resource<0 or resource>5 or amount<1 or amount>1000 or priority<0 or priority>100:
		return {"ok":false,"reason":"Invalid native supply proposal"}
	var r:=_request("supply %s %s %d %d %d"%[actor,site,resource,amount,priority])
	if r.ok:
		if not Adapter._uint64_string(r.get("task")):return {"ok":false,"reason":"Invalid native supply receipt"}
		refresh_state()
	return r

func supply_status(task:String)->Dictionary:
	if not Adapter._uint64_string(task):return {"ok":false,"reason":"Invalid native task"}
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"status":3,"reason":"Wait for completed native day"}
	var r:=_request("supply_status "+task)
	if not r.ok:return r
	if not _production_receipt(r) or r.get("id")!=task or not Adapter._uint64_string(r.get("site")) or not Adapter._integer(r.get("resource"),0,5) or not Adapter._integer(r.get("state"),1,3) or not Adapter._integer(r.get("priority"),0,100) or not Adapter._integer(r.get("required"),1,1000) or not Adapter._integer(r.get("progress"),0,int(r.required)) or not Adapter._integer(r.get("posted_day"),0,int(r.day)) or not Adapter._integer(r.get("workers"),0,4):
		return {"ok":false,"reason":"Invalid native supply status"}
	if int(r.state)!=1 and int(r.workers)!=0:return {"ok":false,"reason":"Closed native task retains workers"}
	return r

func cancel_supply(actor:String,task:String)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(task):return {"ok":false,"reason":"Invalid native cancellation IDs"}
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"status":3,"reason":"Wait for completed native day"}
	var r:=_request("supply_cancel %s %s"%[actor,task])
	if r.ok:
		if not _production_receipt(r) or r.get("task")!=task:return {"ok":false,"reason":"Invalid native cancellation receipt"}
		refresh_state()
	return r

# Read-only indexed ABI20 production material/condition/job receipts. No
# independent catalog amounts, direct gathering, skill setter or labor setter.
func _native_counts(values:Variant,size:int)->bool:
	if not values is Array or values.size()!=size:return false
	for amount in values:
		if not Adapter._integer(amount,0,4294967295):return false
	return true

func _production_receipt(r:Dictionary)->bool:
	return r.get("ok",false) and r.get("world_key")==world_key and r.get("day")==last_state.get("day") and last_state.get("pending_days",1)==0

func recipes_native()->Dictionary:
	var r:=_request("recipes")
	if not r.ok:return r
	if not _production_receipt(r) or not r.get("rows") is Array or r.rows.size()!=17:return {"ok":false,"reason":"Invalid native recipe catalog"}
	for i in r.rows.size():
		var row:Variant=r.rows[i]
		if not row is Dictionary or row.get("id")!=i or not Adapter._integer(row.get("labor"),1,1000000) or not Adapter._integer(row.get("skill"),0,100) or not row.get("needs_tool") is bool or not row.get("special") is bool or not _native_counts(row.get("raw"),6) or not _native_counts(row.get("input"),15) or not _native_counts(row.get("output"),15):
			return {"ok":false,"reason":"Invalid native recipe row"}
	return r

func production_site(site_id:String)->Dictionary:
	if not Adapter._uint64_string(site_id):return {"ok":false,"reason":"Invalid native settlement ID"}
	var r:=_request("production_site "+site_id)
	if not r.ok:return r
	if not _production_receipt(r) or r.get("id")!=site_id or not _native_counts(r.get("raw"),6) or not _native_counts(r.get("goods"),15) or not Adapter._integer(r.get("members"),0,100000) or not Adapter._integer(r.get("cell_x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(r.get("cell_y"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(r.get("terrain"),1,9):
		return {"ok":false,"reason":"Invalid native production site receipt"}
	for key in ["capacity","tool_uses","crop_yield","heat_jobs","last_heat_day"]:
		if not Adapter._integer(r.get(key),0,4294967295):return {"ok":false,"reason":"Invalid native production site quantity"}
	for key in ["shelter_present","storage_present","crop_present","crop_ripe"]:
		if not r.get(key) is bool:return {"ok":false,"reason":"Invalid native production site condition"}
	for key in ["shelter_durability","storage_durability"]:
		if not Adapter._integer(r.get(key),0,100):return {"ok":false,"reason":"Invalid native structure durability"}
	return r

func processing_page(first:int=0,limit:int=20)->Dictionary:
	if first<0 or first>20001 or limit<1 or limit>20:return {"ok":false,"reason":"Invalid processing page range"}
	var r:=_request("processing_page %d %d"%[first,limit])
	if not r.ok:return r
	if not _production_receipt(r) or not Adapter._integer(r.get("first"),1,20001) or not Adapter._integer(r.get("total"),0,20000) or not Adapter._integer(r.get("next"),0,20000) or not r.get("rows") is Array or r.rows.size()>limit or r.first>r.total+1:
		return {"ok":false,"reason":"Invalid native processing page"}
	for i in r.rows.size():
		var row:Variant=r.rows[i]
		if not row is Dictionary or row.get("id")!=str(int(r.first)+i) or not Adapter._uint64_string(row.get("site")) or not Adapter._uint64_string(row.get("worker"),true) or not Adapter._integer(row.get("recipe"),0,16) or not Adapter._integer(row.get("state"),1,3) or not Adapter._integer(row.get("priority"),0,100) or not _native_counts(row.get("raw"),6) or not _native_counts(row.get("goods"),15):
			return {"ok":false,"reason":"Invalid native processing row"}
		for key in ["posted_day","progress","required","lease_until","refusals","releases","result_units"]:
			if not Adapter._integer(row.get(key),0,4294967295):return {"ok":false,"reason":"Invalid native processing quantity"}
		if row.progress>row.required:return {"ok":false,"reason":"Invalid native processing progress"}
	return r

func propose_processing(actor_id:String,site_id:String,recipe_id:int,priority:int=60)->Dictionary:
	if not Adapter._uint64_string(actor_id) or not Adapter._uint64_string(site_id) or recipe_id<0 or recipe_id>16 or priority<0 or priority>100:
		return {"ok":false,"reason":"Invalid native processing proposal"}
	var r:=_request("processing_offer %s %s %d %d"%[actor_id,site_id,recipe_id,priority])
	if r.ok:
		if not Adapter._uint64_string(r.get("job")):return {"ok":false,"reason":"Invalid native processing receipt"}
		refresh_state()
	return r

func cancel_processing(actor_id:String,job_id:String)->Dictionary:
	if not Adapter._uint64_string(actor_id) or not Adapter._uint64_string(job_id):return {"ok":false,"reason":"Invalid native cancellation"}
	var r:=_request("processing_cancel %s %s"%[actor_id,job_id])
	if r.ok:
		if r.get("job")!=job_id:return {"ok":false,"reason":"Invalid native cancellation receipt"}
		refresh_state()
	return r


# Detail calls are bounded to a selected native ID at a completed day. The
# old lightweight entity_stats path remains unchanged for camera tracking.
func resident_profile(entity_id:String)->Dictionary:
	if not Adapter._uint64_string(entity_id):return {"ok":false,"reason":"Invalid native resident ID"}
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"status":3,"reason":"Wait for a completed native day"}
	var cache_key:=world_key+"|"+str(last_state.get("hash",""))+"|"+entity_id
	if cache_key==_resident_cache_key and not _resident_cache.is_empty():return _resident_cache.duplicate(true)
	resident_profile_queries+=1
	var r:=_request("resident "+entity_id)
	if not r.ok:return r
	if r.get("world_key")!=world_key or r.get("owner_id")!=entity_id or r.get("completed_day")!=last_state.get("day") or not r.get("name") is String or r.name.is_empty() or not _native_counts(r.get("raw"),6) or not _native_counts(r.get("goods"),15):
		return {"ok":false,"reason":"Invalid native resident receipt"}
	for key in ["health","fatigue","skill","injury","illness","injury_recovered","illness_recovered"]:
		if not Adapter._integer(r.get(key),0,100):return {"ok":false,"reason":"Invalid native health/skill value"}
	if not Adapter._integer(r.get("age"),0,4294967295) or not Adapter._integer(r.get("medical_day"),0,int(r.completed_day)) or not Adapter._integer(r.get("life"),1,4) or not r.get("medicine_used") is bool or not Adapter._integer(r.get("cell_x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(r.get("cell_y"),-CELL_LIMIT,CELL_LIMIT-1):
		return {"ok":false,"reason":"Invalid native resident fields"}
	if r.get("destination")!=null:
		var d:Variant=r.destination
		if not d is Dictionary or not Adapter._integer(d.get("x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(d.get("y"),-CELL_LIMIT,CELL_LIMIT-1):
			return {"ok":false,"reason":"Invalid native destination"}
	if r.get("practice")!=null:
		var p:Variant=r.practice
		if not p is Dictionary or not Adapter._uint64_string(p.get("last_job")) or not Adapter._integer(p.get("last_day"),0,int(r.completed_day)) or not Adapter._integer(p.get("last_domain"),0,4) or not Adapter._integer(p.get("last_units"),0,4294967295) or not _native_counts(p.get("days"),5) or not _native_counts(p.get("work"),5):
			return {"ok":false,"reason":"Invalid native work practice record"}
	if not Adapter._integer(r.get("processing_total"),0,20000) or not Adapter._integer(r.get("processing_window"),0,20) or int(r.processing_window)!=mini(20,int(r.processing_total)):
		return {"ok":false,"reason":"Invalid native bounded task receipt"}
	if r.get("active_processing")!=null:
		var a:Variant=r.active_processing
		if not a is Dictionary or not Adapter._uint64_string(a.get("id")) or not Adapter._uint64_string(a.get("site")) or not Adapter._integer(a.get("recipe"),0,16) or not Adapter._integer(a.get("progress"),0,4294967295) or not Adapter._integer(a.get("required"),1,4294967295) or a.progress>a.required or not Adapter._integer(a.get("lease_until"),0,4294967295):
			return {"ok":false,"reason":"Invalid native processing lease"}
	r["resources"]=ResourceView.project("entity",entity_id,int(r.completed_day),r.raw.map(func(x):return int(x)),r.goods.map(func(x):return int(x)))
	if not r.resources.ok:return {"ok":false,"reason":"Invalid resident-owned inventory"}
	_resident_cache_key=cache_key;_resident_cache=r.duplicate(true)
	return r

# Native science agenda: no direct assignment, resource creation or unlock.
var knowledge_queries:=0

func _knowledge_cell(row:Dictionary)->bool:
	return Adapter._integer(row.get("x"),-CELL_LIMIT,CELL_LIMIT-1) and Adapter._integer(row.get("y"),-CELL_LIMIT,CELL_LIMIT-1) and Adapter._integer(row.get("resource"),0,5)

func knowledge_status(site:String)->Dictionary:
	if not Adapter._uint64_string(site) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:
		return {"ok":false,"reason":"Wait for a completed native day and valid settlement"}
	knowledge_queries+=1
	var r:=_request("knowledge_status "+site)
	if not r.ok:return r
	var invalid:={"ok":false,"reason":"Invalid native science receipt"}
	if not _production_receipt(r) or r.get("site")!=site or not Adapter._integer(r.get("survey_days"),1,2):return invalid
	for key in ["archive_count","global_expeditions","global_research"]:
		if not Adapter._integer(r.get(key),0,4294967295):return invalid
	for key in ["observations","expeditions","research"]:
		if not r.get(key) is Array or r[key].size()>8:return invalid
	if r.observations.size()!=mini(8,int(r.archive_count)) or r.expeditions.size()>int(r.global_expeditions) or r.research.size()>int(r.global_research):return invalid
	var agenda:Variant=r.get("agenda")
	if agenda!=null and (not agenda is Dictionary or not _knowledge_cell(agenda) or not Adapter._uint64_string(agenda.get("proposer")) or not Adapter._integer(agenda.get("configured_day"),0,int(r.day))):return invalid
	var tech:Variant=r.get("technology")
	if tech!=null and (not tech is Dictionary or not Adapter._uint64_string(tech.get("research")) or not Adapter._integer(tech.get("learned_day"),0,int(r.day)) or tech.get("survey_days")!=1):return invalid
	for row in r.observations:
		if not row is Dictionary or not _knowledge_cell(row) or not Adapter._uint64_string(row.get("observer")) or not Adapter._uint64_string(row.get("expedition")) or not Adapter._uint64_string(row.get("capacity"),true) or not Adapter._uint64_string(row.get("available"),true) or not Adapter._integer(row.get("day"),0,int(r.day)):return invalid
	for row in r.expeditions:
		if not row is Dictionary or not _knowledge_cell(row) or not Adapter._uint64_string(row.get("id")) or not Adapter._uint64_string(row.get("actor")) or not Adapter._integer(row.get("status"),1,7) or not Adapter._integer(row.get("consent"),0,1) or not Adapter._integer(row.get("required"),1,2) or not Adapter._integer(row.get("progress"),0,int(row.required)) or not Adapter._integer(row.get("posted_day"),0,int(r.day)):return invalid
		for key in ["route_steps","food_used","water_used"]:
			if not Adapter._integer(row.get(key),0,4294967295):return invalid
	for row in r.research:
		if not row is Dictionary or not Adapter._uint64_string(row.get("id")) or not Adapter._uint64_string(row.get("lead"),true) or not Adapter._integer(row.get("status"),1,5) or not Adapter._integer(row.get("progress"),0,4) or not Adapter._integer(row.get("posted_day"),0,int(r.day)) or not Adapter._integer(row.get("refusals"),0,4294967295) or not _native_counts(row.get("reserved"),6):return invalid
	return r

func configure_knowledge(actor:String,site:String,target:Vector2i,resource:int)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(site) or not _knowledge_cell({"x":target.x,"y":target.y,"resource":resource}):
		return {"ok":false,"reason":"Invalid native survey proposal"}
	return _knowledge_write("knowledge_configure %s %s %d %d %d"%[actor,site,target.x,target.y,resource],site)

func clear_knowledge(actor:String,site:String)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(site):
		return {"ok":false,"reason":"Invalid native science agenda"}
	return _knowledge_write("knowledge_clear %s %s"%[actor,site],site)

func _knowledge_write(command:String,site:String)->Dictionary:
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Wait for a completed native day"}
	var r:=_request(command)
	if r.ok:
		if not _production_receipt(r) or r.get("site")!=site:return {"ok":false,"reason":"Invalid native science acknowledgement"}
		refresh_state()
	return r

# Native fictional health and communal sanitation only; no direct care setter.
var wellbeing_queries:=0

func _sanitation_row(row:Variant,day:int)->bool:
	if not row is Dictionary:return false
	for k in ["id","site","proposer"]:
		if not Adapter._uint64_string(row.get(k)):return false
	if not Adapter._uint64_string(row.get("worker"),true) or not Adapter._integer(row.get("posted_day"),0,day) or not Adapter._integer(row.get("status"),1,4) or not Adapter._integer(row.get("refusals"),0,4294967295):return false
	if row.status==1:return row.get("ended_day")==null and row.worker=="0"
	return Adapter._integer(row.get("ended_day"),int(row.posted_day),day) and ((row.status==2 and row.worker!="0") or (row.status!=2 and row.worker=="0"))

func wellbeing_status(site:String,actor:String="0")->Dictionary:
	if not Adapter._uint64_string(site) or not Adapter._uint64_string(actor,true) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Wait for completed native day"}
	wellbeing_queries+=1
	var r:=_request("wellbeing_status %s %s"%[site,actor])
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid wellbeing receipt"}
	if not _production_receipt(r) or r.get("site")!=site or not _native_counts(r.get("global_disease"),4) or not r.get("service_today") is bool or not r.get("service_next") is bool or not Adapter._integer(r.get("reserved"),0,1):return bad
	var humans:=0
	for n in r.global_disease:humans+=int(n)
	if humans!=int(last_state.get("humans",-1)):return bad
	for k in ["potable","medicine","global_jobs"]:
		if not Adapter._integer(r.get(k),0,4294967295):return bad
	for k in ["global_spent","global_aid"]:
		if not Adapter._uint64_string(r.get(k),true):return bad
	var resident:Variant=r.get("resident")
	if resident!=null:
		if not resident is Dictionary or resident.get("id")!=actor or not Adapter._integer(resident.get("stage"),1,4) or not Adapter._integer(resident.get("medical_day"),0,int(r.day)) or not Adapter._uint64_string(resident.get("donated"),true) or not resident.get("medicine_used") is bool or not Adapter._integer(resident.get("medicine_owned"),0,4294967295):return bad
		for k in ["health","injury","illness","injury_recovered","illness_recovered"]:
			if not Adapter._integer(resident.get(k),0,100):return bad
	for k in ["jobs","aid"]:
		if not r.get(k) is Array or r[k].size()>8:return bad
	for row in r.jobs:
		if not _sanitation_row(row,int(r.day)) or row.site!=site:return bad
	for row in r.aid:
		if not row is Dictionary or not Adapter._uint64_string(row.get("id")) or not Adapter._uint64_string(row.get("patient")) or not Adapter._uint64_string(row.get("donor")) or not Adapter._integer(row.get("day"),0,int(r.day)) or not Adapter._integer(row.get("x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(row.get("y"),-CELL_LIMIT,CELL_LIMIT-1):return bad
	return r

func sanitation_status(id:String)->Dictionary:
	if not Adapter._uint64_string(id) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid sanitation job or pending day"}
	var r:=_request("sanitation_status "+id)
	if not r.ok:return r
	if not _production_receipt(r) or not _sanitation_row(r.get("job"),int(r.day)) or r.job.id!=id:return {"ok":false,"reason":"Invalid native sanitation status"}
	return r

func offer_sanitation(actor:String,site:String)->Dictionary:
	return _sanitation_write("sanitation_offer",actor,site)

func cancel_sanitation(actor:String,id:String)->Dictionary:
	return _sanitation_write("sanitation_cancel",actor,id)

func _sanitation_write(command:String,actor:String,id:String)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(id) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid sanitation request or pending day"}
	var r:=_request("%s %s %s"%[command,actor,id])
	if r.ok:
		if not _production_receipt(r) or not Adapter._uint64_string(r.get("job")) or (command=="sanitation_cancel" and r.job!=id):return {"ok":false,"reason":"Invalid sanitation acknowledgement"}
		refresh_state()
	return r

# Native shelter/storage condition receipt, never an independent blueprint owner.
var construction_queries:=0
func construction_status(site:String)->Dictionary:
	if not Adapter._uint64_string(site) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid site or pending native day"}
	construction_queries+=1
	var r:=_request("construction_status "+site)
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid native construction receipt"}
	if not _production_receipt(r) or r.get("site")!=site or not Adapter._integer(r.get("x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(r.get("y"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(r.get("project"),0,2) or not Adapter._integer(r.get("required"),0,12) or not Adapter._integer(r.get("work"),0,int(r.required)) or not _native_counts(r.get("raw"),6):return bad
	if (r.project==0 and (r.required!=0 or r.work!=0)) or (r.project==1 and r.required!=12) or (r.project==2 and r.required!=8):return bad
	for k in ["capacity","members"]:
		if not Adapter._integer(r.get(k),0,4294967295):return bad
	if not r.get("conditions") is Array or r.conditions.size()!=2:return bad
	for i in 2:
		var row:Variant=r.conditions[i]
		if row==null:continue
		if not row is Dictionary or row.get("kind")!=i+1 or not Adapter._integer(row.get("built_day"),0,int(r.day)) or not Adapter._integer(row.get("last_inspection"),0,int(r.day)) or not Adapter._integer(row.get("durability"),0,100) or not Adapter._integer(row.get("repairs"),0,4294967295) or not _native_counts(row.get("material"),6):return bad
	return r

func cancel_construction(actor:String,site:String)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(site) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid construction cancellation or pending native day"}
	var r:=_request("construction_cancel %s %s"%[actor,site])
	if r.ok:
		if not _production_receipt(r) or r.get("site")!=site:return {"ok":false,"reason":"Invalid native cancellation receipt"}
		refresh_state()
	return r

# Bounded global record page. No private motives, romantic or reproductive
# choices, pregnancy state or private family events cross into this UI.
var society_queries:=0
func society_page(first:String="1",limit:int=20)->Dictionary:
	if not Adapter._uint64_string(first) or limit<1 or limit>20 or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid population page or pending native day"}
	society_queries+=1
	var r:=_request("society_page %s %d"%[first,limit])
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid public population receipt"}
	if not _production_receipt(r) or r.get("first")!=first or not Adapter._uint64_string(r.get("next"),true) or not _native_counts(r.get("tiers"),5):return bad
	for k in ["records","living","humans"]:
		if not Adapter._integer(r.get(k),0,4294967295) or r[k]!=last_state.get(k):return bad
	if r.humans>r.living or r.living>r.records or int(first)>int(r.records)+1:return bad
	var tier_total:=0
	for n in r.tiers:tier_total+=int(n)
	if tier_total!=int(r.living):return bad
	for k in ["births","life_ended","guardianships"]:
		if not Adapter._uint64_string(r.get(k),true):return bad
	if not r.get("rows") is Array or r.rows.size()!=mini(limit,int(r.records)+1-int(first)) or not r.get("events") is Array or r.events.size()>8:return bad
	var following:int=int(first)+r.rows.size()
	if r.next!=str(following if following<=int(r.records) else 0):return bad
	for i in r.rows.size():
		var row:Variant=r.rows[i]
		if not row is Dictionary or row.get("id")!=str(int(first)+i) or not Adapter._integer(row.get("species"),1,2) or not Adapter._integer(row.get("detail"),0,4294967295) or not Adapter._integer(row.get("life"),1,4) or not Adapter._integer(row.get("age"),0,4294967295) or not Adapter._integer(row.get("lod"),0,4) or not Adapter._integer(row.get("stage"),0,6):return bad
		if (row.species==1 and (row.detail!=0 or row.stage==0)) or (row.species!=1 and row.stage!=0):return bad
		if not row.get("name") is String or row.name.is_empty() or row.name.to_utf8_buffer().size()>80 or row.name.contains("\n") or row.name.contains("\r"):return bad
		if row.get("birth_day")!=null and not Adapter._integer(row.birth_day,0,int(r.day)):return bad
		if not row.get("parents") is Array or row.parents.size()!=2 or not row.get("guardians") is Array or row.guardians.size()>2:return bad
		for parent in row.parents:
			if not Adapter._uint64_string(parent,true) or int(parent)>int(r.records) or parent==row.id:return bad
		for guardian in row.guardians:
			if not Adapter._uint64_string(guardian) or int(guardian)>int(r.records) or guardian==row.id:return bad
	for e in r.events:
		if not e is Dictionary or not Adapter._uint64_string(e.get("actor")) or int(e.actor)>int(r.records) or not Adapter._uint64_string(e.get("peer"),true) or int(e.peer)>int(r.records) or not Adapter._integer(e.get("day"),0,int(r.day)) or int(e.get("kind",0)) not in [4,10,11] or not Adapter._integer(e.get("life"),0,4):return bad
		if (e.kind==11 and (e.peer!="0" or int(e.life) not in [2,3])) or (e.kind!=11 and (e.peer=="0" or e.life!=0)):return bad
	return r

# Public native personal barter and physical nonperishable gifts only.
var trade_queries:=0
func _trade_leg(leg:Variant)->bool:
	return leg is Array and leg.size()==3 and Adapter._integer(leg[0],0,1) and Adapter._integer(leg[1],1 if leg[0]==1 else 0,14 if leg[0]==1 else 5) and Adapter._integer(leg[2],1,100)

func _trade_row(row:Variant,kind:int,day:int)->bool:
	if not row is Dictionary or not Adapter._uint64_string(row.get("id")) or not Adapter._uint64_string(row.get("receiver")) or not Adapter._integer(row.get("posted"),0,day):return false
	if kind==0:
		if not Adapter._uint64_string(row.get("maker")) or row.maker==row.receiver or not _trade_leg(row.get("offered")) or not _trade_leg(row.get("requested")) or not Adapter._integer(row.get("status"),1,9) or not Adapter._integer(row.get("expires"),int(row.posted),4294967295):return false
		return row.get("resolved")==null if row.status==1 else Adapter._integer(row.get("resolved"),int(row.posted),day)
	if kind!=1 or not Adapter._uint64_string(row.get("actor")) or row.actor==row.receiver or not Adapter._uint64_string(row.get("source")) or not Adapter._uint64_string(row.get("destination")) or row.source==row.destination or not Adapter._integer(row.get("resource"),2,4) or not Adapter._integer(row.get("amount"),1,20) or not Adapter._integer(row.get("status"),1,7) or not Adapter._integer(row.get("consent"),1,6) or not Adapter._integer(row.get("route_steps"),1,4294967295) or not row.get("receiver_present") is bool:return false
	if row.status==2:return row.get("ended")==null and row.get("end_cell")==null and row.consent==1
	return Adapter._integer(row.get("ended"),int(row.posted),day) and row.get("end_cell") is Array and row.end_cell.size()==2 and Adapter._integer(row.end_cell[0],-CELL_LIMIT,CELL_LIMIT-1) and Adapter._integer(row.end_cell[1],-CELL_LIMIT,CELL_LIMIT-1)

func trade_status(actor:String="0",peer:String="0")->Dictionary:
	if not Adapter._uint64_string(actor,true) or not Adapter._uint64_string(peer,true) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid resident or pending day"}
	trade_queries+=1
	var r:=_request("trade_status %s %s"%[actor,peer])
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid native trade receipt"}
	if not _production_receipt(r):return bad
	for k in ["occupied","barter_count","cargo_count","autonomous_barter_accepted","demand_delivered"]:
		if not Adapter._integer(r.get(k),0,4294967295):return bad
	for k in ["auto_barter","auto_cargo","demand_cargo"]:
		if not r.get(k) is bool:return bad
	for k in ["credited","delivered"]:
		if not r.get(k) is Array or r[k].size()!=6:return bad
		for amount in r[k]:
			if not Adapter._uint64_string(amount,true):return bad
	for k in ["actor","peer"]:
		var e:Variant=r.get(k)
		if e==null:continue
		if not e is Dictionary or e.get("id")!=(actor if k=="actor" else peer) or not Adapter._integer(e.get("age"),18,4294967295) or not Adapter._integer(e.get("health"),0,100) or not Adapter._integer(e.get("x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(e.get("y"),-CELL_LIMIT,CELL_LIMIT-1) or not _native_counts(e.get("raw"),6) or not _native_counts(e.get("goods"),15):return bad
	for k in ["barter","cargo"]:
		if not r.get(k) is Array or r[k].size()!=mini(8,int(r[k+"_count"])):return bad
		for row in r[k]:
			if not _trade_row(row,0 if k=="barter" else 1,int(r.day)):return bad
	return r

func trade_lookup(kind:int,id:String)->Dictionary:
	if kind not in [0,1] or not Adapter._uint64_string(id) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid transaction record or pending day"}
	var r:=_request("trade_lookup %d %s"%[kind,id])
	if r.ok and (not _production_receipt(r) or r.get("kind")!=kind or not _trade_row(r.get("record"),kind,int(r.day)) or r.record.id!=id):return {"ok":false,"reason":"Invalid transaction receipt"}
	return r

func set_trade_policy(kind:int,enabled:bool)->Dictionary:
	if kind<0 or kind>2:return {"ok":false,"reason":"Invalid native trade policy"}
	var r:=_trade_write("trade_policy %d %d"%[kind,int(enabled)],kind,true)
	if r.ok and r.get("enabled")!=enabled:return {"ok":false,"reason":"Invalid policy receipt"}
	return r

func offer_barter(actor:String,peer:String,offered:Array,requested:Array)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(peer) or actor==peer or not _trade_leg(offered) or not _trade_leg(requested):return {"ok":false,"reason":"Invalid barter terms"}
	return _trade_write("barter_offer %s %s %d %d %d %d %d %d"%[actor,peer,int(offered[0]),int(offered[1]),int(offered[2]),int(requested[0]),int(requested[1]),int(requested[2])],0,false)

func offer_cargo(actor:String,peer:String,resource:int,amount:int)->Dictionary:
	if not Adapter._uint64_string(actor) or not Adapter._uint64_string(peer) or actor==peer or resource not in [2,3,4] or amount<1 or amount>20:return {"ok":false,"reason":"Invalid cargo terms"}
	return _trade_write("cargo_offer %s %s %d %d"%[actor,peer,resource,amount],1,false)

func cancel_trade(kind:int,actor:String,id:String)->Dictionary:
	if kind not in [0,1] or not Adapter._uint64_string(actor) or not Adapter._uint64_string(id):return {"ok":false,"reason":"Invalid trade cancellation"}
	return _trade_write("trade_cancel %d %s %s"%[kind,actor,id],kind,false)

func _trade_write(command:String,kind:int,policy:bool)->Dictionary:
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Wait for completed native day"}
	var r:=_request(command)
	if r.ok:
		if not _production_receipt(r) or r.get("kind")!=kind or (not policy and not Adapter._uint64_string(r.get("id"))):return {"ok":false,"reason":"Invalid native transaction acknowledgement"}
		refresh_state()
	return r

# Native generic farm plot; all actual planting/harvest work uses the existing
# native processing transaction APIs, never a second resource owner.
var farm_queries:=0
func farm_status(site:String)->Dictionary:
	if not Adapter._uint64_string(site) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid farm site or pending native day"}
	farm_queries+=1
	var r:=_request("farm_status "+site)
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid native farm receipt"}
	if not _production_receipt(r) or r.get("site")!=site or not _native_counts(r.get("raw"),6) or not _native_counts(r.get("goods"),15) or not r.get("soil_enabled") is bool:return bad
	for k in ["sown","failed","harvested","irrigated_total"]:
		if not Adapter._uint64_string(r.get(k),true):return bad
	var soil:Variant=r.get("soil")
	if not soil is Dictionary or not soil.get("supported") is bool or not soil.get("present") is bool:return bad
	for k in ["base","current"]:
		if not Adapter._integer(soil.get(k),0,100):return bad
	if int(soil.current)>int(soil.base):return bad
	for k in ["harvests","amendments"]:
		if not Adapter._integer(soil.get(k),0,4294967295):return bad
	for k in ["depleted","recovered","compost_recovered"]:
		if not Adapter._uint64_string(soil.get(k),true):return bad
	for k in ["last_harvest","fallow_anchor","last_amend_day"]:
		if soil.get(k)!=null and not Adapter._integer(soil[k],0,int(r.day)):return bad
	if soil.get("last_amender")!=null and not Adapter._uint64_string(soil.last_amender):return bad
	if soil.get("planted_fertility")!=null and not Adapter._integer(soil.planted_fertility,0,100):return bad
	var crop:Variant=r.get("crop")
	if crop!=null:
		if not crop is Dictionary or not Adapter._integer(crop.get("planted_day"),0,int(r.day)) or not Adapter._integer(crop.get("last_growth_day"),int(crop.planted_day),int(r.day)) or not Adapter._integer(crop.get("growth"),0,20) or not Adapter._integer(crop.get("yield"),0,18) or not crop.get("ripe") is bool:return bad
		for k in ["moisture","health","fertility"]:
			if not Adapter._integer(crop.get(k),0,100):return bad
		for k in ["irrigated","dry_days"]:
			if not Adapter._integer(crop.get(k),0,4294967295):return bad
		if crop.ripe!=(int(crop.growth)>=20 and int(crop.health)>0) or (not crop.ripe and int(crop["yield"])!=0):return bad
	if not r.get("recipes") is Array or r.recipes.size()!=4:return bad
	for i in 4:
		var row:Variant=r.recipes[i]
		if not row is Dictionary or int(row.get("id",-1))!=[12,13,14,6][i] or not Adapter._integer(row.get("labor"),1,1000000) or not Adapter._integer(row.get("skill"),0,100) or not row.get("tool") is bool or not _native_counts(row.get("raw"),6) or not _native_counts(row.get("input"),15) or not _native_counts(row.get("output"),15):return bad
	return r

func set_soil_care(enabled:bool)->Dictionary:
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Wait for completed native day"}
	var r:=_request("soil_policy %d"%int(enabled))
	if r.ok:
		if not _production_receipt(r) or r.get("enabled")!=enabled:return {"ok":false,"reason":"Invalid soil policy acknowledgement"}
		refresh_state()
	return r


## Read-only current queued local leg; not past travel or a new route search.
var planned_route_queries:=0
const MAX_PLANNED_ROUTE_CELLS:=96

static func _route_cell(raw:Variant)->Variant:
	if not raw is Array or raw.size()!=2 or not Adapter._integer(raw[0],-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(raw[1],-CELL_LIMIT,CELL_LIMIT-1):return null
	return Vector2i(int(raw[0]),int(raw[1]))

func planned_route(entity_id:String)->Dictionary:
	if not Adapter._uint64_string(entity_id) or entity_id=="0" or last_state.is_empty() or last_state.get("pending_days",1)>0:
		return {"ok":false,"reason":"Planned route waits for a completed native day"}
	planned_route_queries+=1
	var r:=_request("planned_route "+entity_id)
	if not r.ok:return r
	if r.get("schema")!=1 or r.get("id")!=entity_id or r.get("world_key")!=world_key or r.get("day")!=last_state.get("day") or not r.get("cells") is Array or r.cells.size()>MAX_PLANNED_ROUTE_CELLS or not r.has("destination"):
		return {"ok":false,"reason":"Stale or malformed native planned route"}
	var current:Variant=_route_cell(r.get("current"))
	var destination:Variant=_route_cell(r.destination) if r.destination!=null else null
	if current==null or (r.destination!=null and destination==null) or (r.cells.is_empty())!=(destination==null):
		return {"ok":false,"reason":"Invalid native planned route endpoints"}
	var cells:Array[Vector2i]=[]
	var previous:Vector2i=current
	for raw in r.cells:
		var cell:Variant=_route_cell(raw)
		if cell==null or absi(cell.x-previous.x)+absi(cell.y-previous.y)!=1 or not chunk_allowed(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0)):
			return {"ok":false,"reason":"Invalid native queued cell"}
		cells.append(cell);previous=cell
	if not chunk_allowed(floori(float(current.x)/32.0),floori(float(current.y)/32.0)) or (destination!=null and destination!=previous):
		return {"ok":false,"reason":"Native path does not match current local destination"}
	return {"ok":true,"kind":"native_planned_local_route","world_key":world_key,"day":int(r.day),"state_hash":str(last_state.hash),"id":entity_id,"current":current,"destination":destination,"cells":cells}

# Canonical real processing practice; separate workforce-district API is not
# imported into the authoritative canonical world.
var work_queries:=0
func work_status(actor:String="0")->Dictionary:
	if not Adapter._uint64_string(actor,true) or last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Invalid resident or pending native day"}
	work_queries+=1
	var r:=_request("work_status "+actor)
	if not r.ok:return r
	var bad:={"ok":false,"reason":"Invalid native work receipt"}
	if not _production_receipt(r) or not r.get("enabled") is bool or not Adapter._integer(r.get("profiles"),0,4294967295) or not Adapter._integer(r.get("threshold"),1,4294967295) or not r.get("domains") is Array or r.domains.size()!=17:return bad
	for d in r.domains:
		if not Adapter._integer(d,0,4):return bad
	for k in ["days","work","bonus"]:
		if not r.get(k) is Array or r[k].size()!=5:return bad
		for amount in r[k]:
			if not Adapter._uint64_string(amount,true):return bad
	var resident:Variant=r.get("resident")
	if resident!=null:
		if not resident is Dictionary or resident.get("id")!=actor or not Adapter._integer(resident.get("age"),18,4294967295) or not Adapter._integer(resident.get("health"),0,100) or not Adapter._integer(resident.get("fatigue"),0,100) or not Adapter._integer(resident.get("skill"),0,100) or not Adapter._integer(resident.get("x"),-CELL_LIMIT,CELL_LIMIT-1) or not Adapter._integer(resident.get("y"),-CELL_LIMIT,CELL_LIMIT-1):return bad
		var p:Variant=resident.get("practice")
		if p!=null:
			if not p is Dictionary or not Adapter._uint64_string(p.get("last_job")) or not Adapter._integer(p.get("last_day"),0,int(r.day)) or not Adapter._integer(p.get("last_domain"),0,4) or not Adapter._integer(p.get("last_units"),1,2) or not _native_counts(p.get("days"),5) or not _native_counts(p.get("work"),5):return bad
			for i in 5:
				if int(p.work[i])<int(p.days[i]) or int(p.work[i])>2*int(p.days[i]):return bad
	return r

func set_work_proficiency(enabled:bool)->Dictionary:
	if last_state.is_empty() or int(last_state.get("pending_days",1))>0:return {"ok":false,"reason":"Wait for completed native day"}
	var r:=_request("work_policy %d"%int(enabled))
	if r.ok:
		if not _production_receipt(r) or r.get("enabled")!=enabled:return {"ok":false,"reason":"Invalid work policy acknowledgement"}
		refresh_state()
	return r


## Ephemeral observation, never planned route history or native-time changes.
var movement_watch_queries:=0
var movement_trace_queries:=0
const MAX_COMMITTED_MOVEMENT_CELLS:=13

func observe_movement(entity_id:String)->Dictionary:
	if not Adapter._uint64_string(entity_id,true) or last_state.is_empty() or (entity_id!="0" and last_state.get("pending_days",1)>0):
		return {"ok":false,"reason":"Cannot arm actual movement observation mid-day"}
	movement_watch_queries+=1
	var r:=_request("movement_watch "+entity_id)
	if not r.ok:return r
	if r.get("schema")!=1 or r.get("world_key")!=world_key or r.get("id")!=entity_id:return {"ok":false,"reason":"Invalid movement observer receipt"}
	return r

func committed_movement(entity_id:String)->Dictionary:
	if not Adapter._uint64_string(entity_id) or entity_id=="0" or last_state.is_empty() or last_state.get("pending_days",1)>0:
		return {"ok":false,"reason":"Actual committed movement waits for completed native day"}
	movement_trace_queries+=1
	var r:=_request("movement_trace "+entity_id)
	if not r.ok:return r
	if r.get("schema")!=1 or r.get("world_key")!=world_key or r.get("id")!=entity_id or r.get("day")!=last_state.get("day") or not r.get("cells") is Array or r.cells.is_empty() or r.cells.size()>MAX_COMMITTED_MOVEMENT_CELLS:
		return {"ok":false,"reason":"Invalid/stale actual movement receipt"}
	var cells:Array[Vector2i]=[]
	for raw in r.cells:
		var cell:Variant=_route_cell(raw)
		if cell==null or not chunk_allowed(floori(float(cell.x)/32.0),floori(float(cell.y)/32.0)):
			return {"ok":false,"reason":"Actual movement cell outside native source"}
		if not cells.is_empty():
			var previous:Vector2i=cells.back()
			if absi(cell.x-previous.x)+absi(cell.y-previous.y)!=1:return {"ok":false,"reason":"Actual movement trace noncardinal"}
		cells.append(cell)
	return {"ok":true,"kind":"native_committed_movement","world_key":world_key,"day":int(r.day),"id":entity_id,"cells":cells}
