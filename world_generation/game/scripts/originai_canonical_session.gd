class_name OriginFallNativeCanonicalSession
extends RefCounted
## Owns exactly one exclusive OriginAIWorldV20 handle through the native bridge.
## No spherical planet, local ecology, production, construction or district clock.
const EXTENSION:="res://native/canonical/canonical.gdextension"
const Adapter=preload("res://game/scripts/originai_citizen_page_adapter.gd")
const ResourceView=preload("res://game/scripts/originai_resource_view.gd")
const VIEW_MIN:=-32
const VIEW_SIDE:=64
const MAX_BUDGET:=512
var _bridge: Object
var world_key:=""
var last_state: Dictionary={}
var error:=""

static func available()->bool:
	if not ClassDB.class_exists("OriginAICanonicalWorld"):
		if not FileAccess.file_exists(EXTENSION):return false
		GDExtensionManager.load_extension(EXTENSION)
	return ClassDB.class_exists("OriginAICanonicalWorld")

func _request_on(bridge: Object,text: String)->Dictionary:
	if bridge==null:return {"ok":false,"reason":"Native canonical extension unavailable"}
	var raw:Variant=JSON.parse_string(bridge.call("request",text))
	if not raw is Dictionary or not raw.get("ok") is bool:return {"ok":false,"reason":"Malformed native response"}
	return raw

func _request(text:String)->Dictionary:
	return _request_on(_bridge,text)

func _install(candidate:Object)->Dictionary:
	var state:=_request_on(candidate,"state")
	if not state.ok or state.get("scenario")!=0 or state.get("abi")!=20 or not state.get("world_key") is String:
		return {"ok":false,"reason":"Invalid native canonical state"}
	_bridge=candidate;world_key=state.world_key;last_state=state.duplicate(true)
	return state

func start(seed:String)->Dictionary:
	if _bridge!=null or not Adapter._uint64_string(seed,true):return {"ok":false,"reason":"Invalid seed or world already active"}
	if not available():return {"ok":false,"reason":"Native canonical extension not staged"}
	var candidate:Object=ClassDB.instantiate("OriginAICanonicalWorld")
	var result:=_request_on(candidate,"start "+seed)
	if not result.ok:return result
	if result.get("day")!=0 or result.get("humans")!=5 or result.get("records")!=5:return {"ok":false,"reason":"Unexpected canonical arrival"}
	return _install(candidate)

func refresh_state()->Dictionary:
	var s:=_request("state")
	if not s.ok or s.get("world_key")!=world_key:return {"ok":false,"reason":"Invalid world state"}
	last_state=s.duplicate(true);return s

func step(days:int,budget:int=32)->Dictionary:
	if days not in [0,1] or budget<1 or budget>MAX_BUDGET:return {"ok":false,"reason":"Invalid step"}
	var result:=_request("step %d %d"%[days,budget])
	if result.ok:
		var state:=refresh_state()
		if not state.ok:return state
		if state.day!=result.day or state.pending_days!=result.pending_days:return {"ok":false,"reason":"Native clock mismatch"}
	return result

func citizen_page(cursor:String="0")->Dictionary:
	if not Adapter._uint64_string(cursor,true):return {"ok":false,"reason":"Invalid cursor"}
	var raw:=_request("view %d %d %d %d %s"%[VIEW_MIN,VIEW_MIN,VIEW_SIDE,VIEW_SIDE,cursor])
	if not raw.ok:return raw
	if raw.get("world_key")!=world_key or raw.get("day")!=last_state.get("day") or not Adapter._uint64_string(raw.get("next"),true):
		return {"ok":false,"reason":"Stale native page"}
	var decoded:=Adapter.decode(raw)
	if decoded.ok:
		decoded["next"]=raw.next
		decoded["native_rows"]=raw.rows.duplicate(true)
	return decoded

func chunk(x:int,y:int)->Dictionary:
	# This slice exposes exactly the four authoritative 32x32-tile chunks.
	if x not in [-1,0] or y not in [-1,0]:return {"ok":false,"reason":"Outside visible native rectangle"}
	return _request("chunk %d %d"%[x,y])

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
	if not Adapter._uint64_string(entity_id) or cell.x<VIEW_MIN or cell.y<VIEW_MIN or cell.x>=VIEW_MIN+VIEW_SIDE or cell.y>=VIEW_MIN+VIEW_SIDE:
		return {"ok":false,"reason":"Outside native visible rectangle"}
	var result:=_request("offer %s %d %d"%[entity_id,cell.x,cell.y])
	if result.ok:refresh_state()
	return result

func save_checkpoint(directory:String)->Dictionary:
	if _bridge==null or not directory.is_absolute_path() or directory.contains("\n") or directory.contains("\r"):return {"ok":false,"reason":"Invalid checkpoint directory"}
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:return {"ok":false,"reason":"Cannot create native checkpoint directory"}
	return _request("save "+directory)

func load_checkpoint(directory:String)->Dictionary:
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
	if r.ok:refresh_state()
	return r

func supply_status(task:String)->Dictionary:
	if not Adapter._uint64_string(task):return {"ok":false,"reason":"Invalid native task"}
	return _request("supply_status "+task)
