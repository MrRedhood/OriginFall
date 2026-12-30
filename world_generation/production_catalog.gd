class_name OriginFallProductionCatalog
extends RefCounted
## Immutable view/index, independent of current stock authority.
const PATH:="res://data/production_catalog.json"
const COMPAT_PATH:="res://data/production_compatibility.json"
const COMPAT_SHA256:="816752de1e5e26dda081a01e54416d3994519b4207d21dda67c6c055130ac9b3"
const Compatibility=preload("res://production_compatibility.gd")
var _compatible:Dictionary={}
var _compatible_recipe_ranks:Dictionary={}
var _compatible_resource_ranks:Dictionary={}
var compatibility_errors:Array[String]=[]
var _data:Dictionary={}
var _recipes:Dictionary={}
var _outputs:Dictionary={}
var _inputs:Dictionary={}
var _stations:Dictionary={}
var valid:bool=false
var digest:String=""
var errors:Array[String]=[]
func _init(path:String=PATH)->void:
	var candidate=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not candidate is Dictionary:
		errors.append("Catalog is unreadable");return
	_data=candidate
	if candidate.get("schema")!=1 or candidate.get("ledger_unit")!="abstract_stock_unit" or candidate.get("clock_unit")!="game_hour":
		errors.append("Unsupported catalog contract");return
	for key in ["resources","workstations","technologies"]:
		if not candidate.get(key) is Dictionary:errors.append("Missing catalog map "+key);return
	if not candidate.get("eras") is Array or not candidate.get("recipes") is Array:return
	for r in candidate.recipes:
		if not r is Dictionary or not r.get("id") is String or _recipes.has(r.id):
			errors.append("Duplicate or malformed recipe");return
		if r.get("era") not in candidate.eras or not candidate.workstations.has(r.get("workstation")) or not candidate.technologies.has(r.get("tech")):
			errors.append("Invalid recipe requirements: "+r.id);return
		if not _quantities(r.get("inputs")) or not _quantities(r.get("outputs")):
			errors.append("Invalid resource reference or quantity: "+r.id);return
		var total_in:=0;var total_out:=0
		for id in r.inputs:
			if r.outputs.has(id):errors.append("Self-producing stock: "+r.id);return
			total_in+=int(r.inputs[id])
			if candidate.eras.find(candidate.resources[id].era)>candidate.eras.find(r.era):errors.append("Invalid input era");return
		for id in r.outputs:
			total_out+=int(r.outputs[id])
			if candidate.eras.find(candidate.resources[id].era)>candidate.eras.find(r.era):errors.append("Invalid output era");return
		if not _whole(r.get("loss_units"),0,1000000) or total_in-total_out!=int(r.loss_units):
			errors.append("Recipe does not conserve abstract stock: "+r.id);return
		if not _whole(r.get("min_hours"),1,100000) or not _whole(r.get("labor_hours"),1,100000) or not _whole(r.get("max_workers"),1,100):
			errors.append("Invalid work duration: "+r.id);return
		_recipes[r.id]=r.duplicate(true)
		if not _stations.has(r.workstation):_stations[r.workstation]=[]
		_stations[r.workstation].append(r.id)
		for ingredient in r.inputs:
			if not _inputs.has(ingredient):_inputs[ingredient]=[]
			_inputs[ingredient].append(r.id)
		for out in r.outputs:
			if not _outputs.has(out):_outputs[out]=[]
			_outputs[out].append(r.id)
	# DFS by recipe outputs; true cycles would require explicit recycling rules.
	var visiting:= {};var done:={}
	for out in _outputs:
		if _has_cycle(out,visiting,done):
			errors.append("Recipe dependency cycle at "+out);return
	digest=FileAccess.get_sha256(path);valid=true
	_load_compatibility()

func _whole(value:Variant,lo:int,hi:int)->bool:
	return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)==floorf(float(value)) and float(value)>=lo and float(value)<=hi

func _quantities(value:Variant)->bool:
	if not value is Dictionary or value.is_empty() or value.size()>128:return false
	for id in value:
		if not id is String or not _data.resources.has(id) or not _whole(value[id],1,1000000):return false
	return true

func _has_cycle(id:String,visiting:Dictionary,done:Dictionary)->bool:
	if visiting.has(id):return true
	if done.has(id):return false
	visiting[id]=true
	for rid in _outputs.get(id,[]):
		for ingredient in _recipes[rid].inputs:
			if _outputs.has(ingredient) and _has_cycle(ingredient,visiting,done):return true
	visiting.erase(id);done[id]=true
	return false

func has_resource(id:String)->bool:
	return valid and _data.resources.has(id)
func resource(id:String)->Dictionary:
	return _data.get("resources",{}).get(id,{}).duplicate(true) if valid else {}
func resource_name(id:String)->String:
	return str(_data.resources.get(id,{}).get("name",id)) if valid else id
func resource_count()->int:return _data.resources.size() if valid else 0
func resource_ids()->Array[String]:
	var ids:Array[String]=[]
	if valid:ids.assign(_data.resources.keys());ids.sort()
	return ids
func recipe(id:String)->Dictionary:
	return _recipes.get(id,{}).duplicate(true) if valid else {}
func recipes_for_output(id:String)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for key in _outputs.get(id,[]):
		if valid:out.append(_recipes[key].duplicate(true))
	return out
func list_recipes(era:String="",workstation:String="")->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not valid or (not era.is_empty() and era not in _data.eras):return out
	var ids:Array=_recipes.keys() if workstation.is_empty() else _stations.get(workstation,[])
	for id in ids:
		var r:Dictionary=_recipes[id]
		if era.is_empty() or era_allows(era,r.era):out.append(r.duplicate(true))
	return out
func era_allows(actual:String,required:String)->bool:
	return valid and actual in _data.eras and required in _data.eras and _data.eras.find(actual)>=_data.eras.find(required)
func workstation(id:String)->Dictionary:
	if valid and _data.workstations.has(id):return {"id":id,"name":_data.workstations[id],"source_document":_data.get("workstation_sources",{}).get(id,"docs/assets/asset_status.md")}
	return {}
func technology_ids()->Array[String]:
	var ids:Array[String]=[]
	if valid:ids.assign(_data.technologies.keys());ids.sort()
	return ids
func technology(id:String)->Dictionary:
	if valid and _data.technologies.has(id):return {"id":id,"name":_data.technologies[id]}
	return {}
func dependency_report()->Dictionary:
	return _data.get("dependency_report",{}).duplicate(true) if valid else {}

func recipes_using(id:String)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if valid:
		for key in _inputs.get(id,[]):out.append(_recipes[key].duplicate(true))
	return out

## Pinned compact history, one entry per introduction cohort. A mutated newer
## definition rejects its introducing ancestor and all dependent later versions.
func _load_compatibility()->void:
	var file=FileAccess.open(COMPAT_PATH,FileAccess.READ)
	if file==null:
		compatibility_errors.append("Historical compatibility manifest unavailable");return
	var length:=file.get_length()
	if length<=0 or length>Compatibility.MAX_BYTES:
		file.close();compatibility_errors.append("Historical compatibility manifest oversized or empty");return
	var bytes:=file.get_buffer(length);file.close()
	var raw:=bytes.get_string_from_utf8()
	if bytes.size()!=length or raw.to_utf8_buffer()!=bytes:
		compatibility_errors.append("Historical compatibility manifest encoding invalid");return
	var history:=Compatibility.decode(raw,COMPAT_SHA256,_data,_recipes)
	compatibility_errors.assign(history.errors)
	_compatible=history.approved
	_compatible_recipe_ranks=history.recipe_ranks
	_compatible_resource_ranks=history.resource_ranks

func accepts_save_digest(value:String)->bool:
	return valid and (value==digest or _compatible.has(value))

func save_recipe_allowed(saved_digest:String,recipe_id:String)->bool:
	return accepts_save_digest(saved_digest) and _recipes.has(recipe_id) and (saved_digest==digest or (_compatible_recipe_ranks.has(recipe_id) and _compatible_recipe_ranks[recipe_id]<=_compatible[saved_digest]))

## New resources cannot appear in the state of a save that predates them,
## including stock credited externally or held in a non-recipe reservation.
func save_resource_allowed(saved_digest:String,resource_id:String)->bool:
	return accepts_save_digest(saved_digest) and has_resource(resource_id) and (saved_digest==digest or (_compatible_resource_ranks.has(resource_id) and _compatible_resource_ranks[resource_id]<=_compatible[saved_digest]))
