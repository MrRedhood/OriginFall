class_name OriginFallProductionCatalog
extends RefCounted
## Immutable view/index, independent of current stock authority.
const PATH:="res://data/production_catalog.json"
const COMPAT_PATH:="res://data/production_compatibility.json"
const COMPAT_SHA256:="988369cec1d8642b34118821598e40830bacf54b8948c04187fc2ac03ebc32ef"
const RECIPE_FIELDS=["id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"]
var _compatible:Dictionary={}
var _compatible_resources:Dictionary={}
const MAX_COMPAT_ANCESTORS:=8
const MAX_COMPAT_BYTES:=524288
const MAX_COMPAT_RESOURCE_IDS:=10000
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

## Only pinned, independently generated historical compatibility manifests can
## admit a previous digest. A changed current recipe invalidates that ancestor.
func _semantic(r:Dictionary)->Dictionary:
	var result:Dictionary={}
	for field in RECIPE_FIELDS:
		if field in ["inputs","outputs"]:
			var q:Dictionary={}
			for id in r[field]:q[id]=int(r[field][id])
			result[field]=q
		elif field in ["loss_units","min_hours","labor_hours","max_workers"]:result[field]=int(r[field])
		else:result[field]=r[field]
	return result

func _load_compatibility()->void:
	var file=FileAccess.open(COMPAT_PATH,FileAccess.READ)
	if file==null or file.get_length()>MAX_COMPAT_BYTES:
		compatibility_errors.append("Historical compatibility manifest unavailable or oversized");return
	file.close()
	if FileAccess.get_sha256(COMPAT_PATH)!=COMPAT_SHA256:
		compatibility_errors.append("Historical compatibility manifest fingerprint failed");return
	var manifest=JSON.parse_string(FileAccess.get_file_as_string(COMPAT_PATH))
	if not manifest is Dictionary or manifest.get("schema")!=1 or manifest.get("kind")!="verified_additive_ancestors" or not manifest.get("ancestors") is Array or manifest.ancestors.size()>MAX_COMPAT_ANCESTORS or not manifest.get("resource_sets") is Dictionary or manifest.resource_sets.size()>MAX_COMPAT_ANCESTORS:
		compatibility_errors.append("Historical compatibility manifest contract failed");return
	# Shared exact resource-ID sets avoid repeating thousands of IDs for
	# every ancestor. Each old subset is re-hashed from current definitions;
	# added IDs are allowed, changed/removed historical metadata is not.
	var valid_resource_sets:Dictionary={}
	for key in manifest.resource_sets:
		var ids:Variant=manifest.resource_sets[key]
		if not key is String or key.length()!=64 or not ids is Array or ids.is_empty() or ids.size()>MAX_COMPAT_RESOURCE_IDS:
			compatibility_errors.append("Historical resource set invalid");continue
		var membership:Dictionary={};var subset:Dictionary={};var previous:=""
		var valid_set:=true
		for id in ids:
			if not id is String or id.is_empty() or id.length()>160 or id<=previous or not _data.resources.has(id):
				valid_set=false;break
			previous=id;membership[id]=true;subset[id]=_data.resources[id]
		if not valid_set or JSON.stringify(subset,"",true,true).sha256_text()!=key:
			compatibility_errors.append("Historical resource definitions changed: "+key);continue
		valid_resource_sets[key]=membership
	for a in manifest.ancestors:
		if not a is Dictionary or not a.get("digest") is String or not a.get("recipe_fingerprints") is Dictionary or a.recipe_fingerprints.size()!=a.get("recipe_count") or a.recipe_fingerprints.size()>10000:
			compatibility_errors.append("Historical ancestor record invalid");continue
		var set_id:Variant=a.get("resource_digest")
		var membership:Dictionary=valid_resource_sets.get(set_id,{})
		var unchanged:bool=not membership.is_empty() and a.get("resource_count")==membership.size() and a.get("source_digest")==_data.get("source_sha256") and a.get("schema")==_data.schema and a.get("ledger_unit")==_data.ledger_unit and a.get("clock_unit")==_data.clock_unit and a.get("eras")==_data.eras
		for field in ["workstations","workstation_sources","technologies"]:
			if not a.get(field) is Dictionary or not _data.get(field) is Dictionary:
				unchanged=false;break
			for key in a[field]:
				if _data[field].get(key)!=a[field][key]:
					unchanged=false;break
		for rid in a.recipe_fingerprints:
			if not _recipes.has(rid) or JSON.stringify(_semantic(_recipes[rid]),"",true,true).sha256_text()!=a.recipe_fingerprints[rid]:
				unchanged=false;break
		if unchanged:
			_compatible[a.digest]=a.recipe_fingerprints.duplicate(true)
			_compatible_resources[a.digest]=membership
		else:compatibility_errors.append("Historical catalog semantics changed: "+a.digest)

func accepts_save_digest(value:String)->bool:
	return valid and (value==digest or _compatible.has(value))

func save_recipe_allowed(saved_digest:String,recipe_id:String)->bool:
	return accepts_save_digest(saved_digest) and _recipes.has(recipe_id) and (saved_digest==digest or _compatible[saved_digest].has(recipe_id))

## New resources cannot appear in the state of a save that predates them,
## including stock credited externally or held in a non-recipe reservation.
func save_resource_allowed(saved_digest:String,resource_id:String)->bool:
	return accepts_save_digest(saved_digest) and has_resource(resource_id) and (saved_digest==digest or _compatible_resources.get(saved_digest,{}).has(resource_id))
