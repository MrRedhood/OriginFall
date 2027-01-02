extends RefCounted
## Complete identity crosswalk; presentation only. The actual construction,
## production, ecosystem and citizen owners retain all mutation authority.
## No guide entry grants an asset, stock, a spawn, or an unlock.
const Playability=preload("res://game/scripts/city_playability.gd")
const PATH:="res://game/data/asset_connections.json"
const MAX_BYTES:=512000
const MAX_IDS:=20000
const Nonbuilding=preload("res://game/scripts/city_nonbuilding_assets.gd")
const HaulCatalog=preload("res://game/scripts/city_haul_catalog.gd")
const Crops=preload("res://game/scripts/city_crop_farms.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const KINDS:={"build":"Build blueprint","living":"Living / cultivation","stock":"Inventory-linked","reference":"Reference only","transport":"Working carriers"}
var _rows:Dictionary={}
var _loaded:=false
var _expected:=0
var _buildings:Dictionary={}
var _reference_buildings:Dictionary={}
var _fauna:Dictionary={}
var _spawn:Dictionary={}
var _fauna_bound:=false
var _crop:Dictionary={}
var _orchard:Dictionary={}
var _world
var _owner
var _ecology
var _production
var _catalog
var _counts_cache:Dictionary={}
var _world_signature:Array=[]

func bind(owner,catalog,world=null,ecology=null,production=null)->void:
	_catalog=catalog;_production=production
	if owner!=_owner:
		_counts_cache.clear()
		_owner=owner;_buildings.clear();_reference_buildings.clear()
		if owner!=null and owner.has_method("definitions"):
			for row in owner.definitions():
				var evidence:=Playability.building(row,catalog,owner)
				if owner.has_method("tile_placement_enabled") and owner.tile_placement_enabled() and evidence.status==Playability.REFERENCE:_reference_buildings[str(row.id)]=evidence.reason
				else:_buildings[str(row.id)]=str(row.role)
	var signature:Array=[world.virtual_contract(),world.flora_revision(),world.fauna_revision() if world.has_method("fauna_revision") else -1] if world!=null and world.has_method("virtual_contract") and world.has_method("flora_revision") else []
	var scope_changed:bool=world!=_world or signature!=_world_signature
	if scope_changed:
		_counts_cache.clear();_world=world;_world_signature=signature
		_orchard=Orchards.for_revision(int(world.flora_revision())) if world!=null and world.has_method("flora_revision") else {}
	if ecology!=_ecology or scope_changed:
		_counts_cache.clear()
		_ecology=ecology;_fauna.clear();_spawn.clear();_fauna_bound=false
		if ecology!=null and ecology.has_method("v1_fauna_policy"):
			var policy:Dictionary=ecology.v1_fauna_policy()
			_fauna_bound=bool(policy.get("restricted",false))
			for id in policy.get("model_ids",[]):_fauna[str(id)]=true
			for id in policy.get("spawn_ids",[]):_spawn[str(id)]=true
	if _crop.is_empty():
		for resource in Crops.CROPS:
			var id:String=str(Crops.CROP_ASSETS.get(resource,""))
			if not id.is_empty():_crop[id]=str(resource)

func load_index(reference_rows:Array)->bool:
	if _loaded:return not _rows.is_empty()
	_loaded=true
	var file:=FileAccess.open(PATH,FileAccess.READ)
	if file==null or file.get_length()<=0 or file.get_length()>MAX_BYTES:return false
	var raw:Variant=JSON.parse_string(file.get_as_text())
	if not raw is Dictionary or raw.get("schema")!=1 or not raw.get("rows") is Dictionary:return false
	_expected=reference_rows.size()
	if _expected<=0 or _expected>MAX_IDS or raw.rows.size()!=_expected or int(raw.get("primary_count",0))+int(raw.get("age_variant_count",0))!=_expected:return false
	var checked:Dictionary={}
	for entry in reference_rows:
		var id:String=str(entry[0]);var row:Variant=raw.rows.get(id)
		if checked.has(id) or not row is Array or row.size()!=3 or not row[0] is Array or row[0].size()>32 or not (row[1] is int or row[1] is float) or float(row[1])!=floorf(float(row[1])) or int(row[1])< -1 or int(row[1])>15 or row[2] not in ["","fauna_spawn","fauna_life","citizen","natural_visual","vehicle_visual"]:return false
		var exact:Array[String]=[]
		for resource in row[0]:
			if not resource is String or resource.is_empty() or resource in exact:return false
			if _catalog!=null and _catalog.valid and not _catalog.has_resource(resource):return false
			exact.append(resource)
		checked[id]=[exact,int(row[1]),str(row[2])]
	_rows=checked
	_counts_cache.clear()
	return true

func _virtual()->bool:
	return _world!=null and _world.has_method("virtual_contract") and _world.virtual_contract() in ["originfall.virtual_square.v1","originfall.virtual_square.v2","originfall.virtual_square.v3"]

func kind(id:String)->String:
	if _buildings.has(id):return "build"
	if _reference_buildings.has(id):return "reference"
	if id in HaulCatalog.VEHICLES and _buildings.has(HaulCatalog.LOADING) and _virtual():return "transport"
	var row:Array=_rows.get(id,[])
	if row.is_empty():return "reference"
	var core:String=row[2]
	if _virtual():
		if _fauna_bound:
			if _fauna.has(id):return "living"
		elif core in ["fauna_spawn","fauna_life"]:return "living"
		if core=="citizen":return "living"
		if core=="natural_visual" and int(row[1])>=0 and int(row[1])<=int(_world.flora_revision()):return "living"
		if _orchard.has(id) and _world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and int(_world.flora_revision())>=Orchards.REVISION:return "living"
		if _crop.has(id) and _world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and Crops.crop_supported_at_revision(str(_crop[id]),int(_world.flora_revision())):return "living"
	if not row[0].is_empty():return "stock"
	return "reference"

func counts()->Dictionary:
	if not _counts_cache.is_empty():return _counts_cache.duplicate()
	var out:Dictionary={"build":0,"living":0,"stock":0,"reference":0,"transport":0}
	for id in _rows:out[kind(str(id))]+=1
	_counts_cache=out
	return out.duplicate()

func details(id:String,profile:Dictionary)->Dictionary:
	var status:=kind(id)
	var row:Array=_rows.get(id,[[],-1,""])
	var exact:Array=row[0].duplicate()
	var reason:=""
	var detail:Dictionary={"kind":status,"label":KINDS[status],"resource_ids":exact}
	match status:
		"build":
			reason="Actual %s blueprint in this world; construction requires the shown research, terrain, owned materials and citizen labor; OriginCoin is for trade only."%str(_buildings[id]).replace("_"," ")
		"living":
			if _world!=null and _orchard.has(id):
				var spec:Array=_orchard[id]
				reason="Exact perennial orchard asset. Owned propagation stock, basic agriculture, suitable climate and years of growth required; harvest once per eligible year."
				if str(spec[0]) not in exact:exact.append(str(spec[0]))
				if str(spec[1]) not in exact:exact.append(str(spec[1]))
				detail["orchard_resource_id"]=str(spec[0])
			elif _crop.has(id):
				var crop:String=_crop[id]
				reason="Exact crop-field visual linked to the real seasonal cultivation owner. Owned propagation stock, suitable land, labor and growing time are required."
				if crop not in exact:exact.append(crop)
				detail["crop_resource_id"]=crop
			elif _spawn.has(id) or row[2]=="fauna_spawn":
				reason="Eligible animal model in the active roster. Actual seed, habitat and lifecycle determine local presence."
			elif _fauna.has(id) or row[2]=="fauna_life":
				reason="Eligible lifecycle representation; actual living identity and age determine use, not a new animal or stock grant."
			elif row[2]=="citizen":
				reason="Mobile citizen appearance eligible for an actual matching species, sex and age. This is not a citizen identity or spawn command."
			else:
				reason="Eligible procedural plant representation for the current flora revision; actual habitat, climate and finite growth determine presence and harvest."
		"transport":
			reason="Actual paid and staffed local cargo carrier. Assemble at an operating loading depot; transport reserves an owned lot, takes travel work, and never grants stock."
		"stock":
			reason="Exact canonical inventory identity. Use actual stock or recipe navigation; source availability, prerequisites and ownership still apply."
		_:
			reason="Registered visual and profile, but no verified current-world placement, entity or stock authority for this exact ID."
			if _reference_buildings.has(id):reason=str(_reference_buildings[id])
			elif row[2]=="vehicle_visual":reason="Verified mobile transport art, but no authoritative vehicle travel or cargo mechanism for this ID."
			elif id.begins_with("CIT-"):reason="Registered citizen appearance outside the currently admitted mobile citizen roster. No citizen or species is created."
			elif id.begins_with("FAU-") or id.begins_with("PAN-") or id.begins_with("JUV-"):reason="Registered animal/lifecycle reference outside the active current-world mobile fauna roster."
	if Nonbuilding.handles(id) and not profile.is_empty() and _catalog!=null and _catalog.valid:
		var links:Dictionary=Nonbuilding.coverage(id,profile,_catalog,_owner)
		if not links.is_empty():
			if status=="stock" or (status=="reference" and not _reference_buildings.has(id)):reason=str(links.reason) if not (status=="reference" and row[2]=="vehicle_visual") else reason
			detail["producer_ids"]=links.get("supported_recipe_ids",[])
			detail["consumer_ids"]=links.get("supported_consumer_ids",[])
			detail["owned_stock"]=Nonbuilding.owned_rows(id,profile,_catalog,_production)
	detail["reason"]=reason
	detail["resource_ids"]=exact
	return detail
