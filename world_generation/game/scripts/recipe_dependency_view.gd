extends RefCounted
## Exact, read-only dependency projection of the existing recipe, profile
## and workshop owners. One selected node, not a recursive production plan.
const ThermalClothing=preload("res://game/scripts/city_thermal_clothing.gd")
const NaturalGathering=preload("res://game/scripts/natural_gathering.gd")
const LooseSource=preload("res://game/scripts/loose_sources.gd")
const AnimalEcology=preload("res://game/scripts/animal_ecology.gd")
const Water=preload("res://game/scripts/local_water_service.gd")
const RecipeStatus=preload("res://game/scripts/recipe_reference_status.gd")
const ALTERNATES_PAGE:=6
const SOURCE_LIMIT:=6
const QUOTE_LIMIT:=4
const MAX_INPUTS:=8
var catalog
var assets
var visuals
var authority
var production
var _source_index:Dictionary={}
var _indexed:=false

func bind(data,profiles,icons)->void:
	if catalog!=data:_source_index.clear();_indexed=false
	catalog=data;assets=profiles;visuals=icons

func bind_workshop(construction,stock)->void:
	authority=construction;production=stock

func _known(context:Dictionary)->bool:
	return catalog!=null and catalog.valid and authority!=null and production!=null and not context.is_empty() and authority.has_method("matches_view_production") and authority.matches_view_production(production) and bool(context.get("quota_boundary",true)) and not authority.pending_work() and not production.is_tick_pending()

# Cheap readiness edge check for an open chain while game time runs;
# only a changed owner/complete boundary/era triggers a copied projection.
func live_key(context:Dictionary)->Array:
	return [authority.get_instance_id() if is_instance_valid(authority) else 0,
		authority.view_binding_revision() if is_instance_valid(authority) else -1,
		_known(context),context.get("day",-1),str(context.get("era","")),context.get("techs",[]).duplicate()]

func _era_allowed(era:String,context:Dictionary)->bool:
	return not context.is_empty() and catalog.era_allows(str(context.get("era","")),era)

func exists(kind:String,id:String)->bool:
	if catalog==null or not catalog.valid or id.is_empty() or id.length()>160:return false
	match kind:
		"resource":return catalog.has_resource(id)
		"recipe":return not catalog.recipe(id).is_empty()
		"asset":return assets!=null and not assets.definition(id).is_empty()
	return false

func _add_source(resource_id:String,asset_id:String,lane:String)->void:
	if not catalog.has_resource(resource_id):return
	var rows:Array=_source_index.get(resource_id,[])
	var row:={ "asset":asset_id,"lane":lane }
	if row not in rows:rows.append(row)
	_source_index[resource_id]=rows

func _ensure_sources()->void:
	if _indexed or catalog==null or not catalog.valid:return
	_indexed=true
	# These are the same exact plant-stock lanes as the actual collection
	# owner; never scan thousands of profiles or infer names.
	var file:=FileAccess.open(NaturalGathering.PATH,FileAccess.READ)
	if file!=null and file.get_length()<=524288:
		var data:Variant=JSON.parse_string(file.get_as_text())
		if data is Dictionary and data.get("schema")==1 and data.get("profiles") is Dictionary and data.profiles.size()<=512:
			var keys:Array=data.profiles.keys();keys.sort()
			for asset_id in keys:
				var row:Variant=data.profiles[asset_id]
				if not row is Dictionary or not row.get("lanes") is Dictionary:continue
				for lane in ["wood","edible","seed"]:
					if row.lanes.get(lane) is String:_add_source(row.lanes[lane],str(asset_id),lane)
	# The only implemented loose-plant profile IDs, revalidated against
	# the actual owner mapping, not a guessed plant-species dictionary.
	for asset_id in ["PLT-000026","PLT-000055","PLT-000171","PLT-000163"]:
		for id in LooseSource.plant_resource_ids(asset_id):_add_source(id,asset_id,"loose plant")
	for asset_id in AnimalEcology.CARCASS_RESOURCES:
		_add_source(AnimalEcology.CARCASS_RESOURCES[asset_id],asset_id,"eligible carcass")
	_add_source("rainwater",Water.BASIN_TYPE,"rain catchment")

func _profile_link(asset_id:String,lane:String)->Dictionary:
	var profile:Dictionary=assets.definition(asset_id) if assets!=null else {}
	if profile.is_empty():return {"id":asset_id,"name":asset_id,"lane":lane,"available":false}
	return {"id":asset_id,"name":str(profile.get("name",asset_id)),"lane":lane,"available":true}

func _source_links(id:String)->Dictionary:
	_ensure_sources()
	var rows:Array=_source_index.get(id,[])
	var shown:Array[Dictionary]=[]
	for row in rows.slice(0,SOURCE_LIMIT):shown.append(_profile_link(row.asset,row.lane))
	# An exact art association is separate from any real harvest lane.
	var art:Dictionary={}
	if visuals!=null and visuals.has_method("resource_visual"):
		var a:String=str(visuals.resource_visual(id).get("asset_id",""))
		if not a.is_empty() and assets!=null:
			var profile:Dictionary=assets.definition(a)
			if str(profile.get("resource_id",""))==id or id in profile.get("visual_alias_resources",[]):
				art={"id":a,"name":str(profile.get("name",a))}
	return {"rows":shown,"total":rows.size(),"art":art}

func _station_rows(known:bool)->Dictionary:
	var by_id:Dictionary={}
	if not known:return by_id
	# One snapshot for this selected node, never a population-wide query
	# for every producer route. We keep only bounded quote candidate IDs.
	for row in authority.workstations():
		var keys:Array=[str(row.definition_id)]
		if row.has("recipe_ids"):
			keys=[]
			for recipe_id in row.recipe_ids:keys.append("recipe:"+str(recipe_id))
		for id in keys:
			var entry:Dictionary=by_id.get(id,{"count":0,"sample":[]})
			entry.count+=1
			if entry.sample.size()<QUOTE_LIMIT:entry.sample.append({"id":str(row.id),"name":str(row.name)})
			by_id[id]=entry
	return by_id

func _stations_for_recipe(recipe:Dictionary,stations:Dictionary)->Dictionary:
	var base:Dictionary=stations.get(recipe.workstation,{"count":0,"sample":[]})
	var specialized:Dictionary=stations.get("recipe:"+str(recipe.id),{"count":0,"sample":[]})
	return {"count":int(base.count)+int(specialized.count),"sample":(base.sample+specialized.sample).slice(0,QUOTE_LIMIT)}

func _construction_gate(id:String,context:Dictionary)->Dictionary:
	if authority==null:return {}
	var d:Dictionary=authority.definition(id)
	if d.is_empty():return {}
	var techs:Array[String]=[]
	var missing:Array[String]=[]
	for tech in d.get("techs",[]):
		var label:=str(catalog.technology(str(tech)).get("name",tech))
		techs.append(label)
		if not context.is_empty() and tech not in context.get("techs",[]):missing.append(label)
	var notes:Array[String]=[]
	if not context.is_empty():
		if not _era_allowed(str(d.era),context):notes.append("Workplace construction era: "+str(d.era))
		if not missing.is_empty():notes.append("Workplace construction knowledge: "+", ".join(missing))
	return {"era":str(d.era),"techs":techs,"notes":notes}

func _requirements(recipe:Dictionary,context:Dictionary,known:bool,stations:Dictionary)->Dictionary:
	var input_rows:Array[Dictionary]=[];var count:=0
	var keys:Array=recipe.inputs.keys();keys.sort()
	for id in keys:
		var need:=int(recipe.inputs[id]);var available:int=production.available(id) if known else -1
		if known and available<need:count+=1
		if input_rows.size()<MAX_INPUTS:
			input_rows.append({"id":id,"name":catalog.resource_name(id),"required":need,"available":available})
	var notes:Array[String]=[]
	if context.is_empty():notes.append("Live era / knowledge not available")
	else:
		if not _era_allowed(str(recipe.era),context):notes.append("Requires "+str(recipe.era))
		if recipe.tech not in context.get("techs",[]):notes.append("Knowledge: "+str(catalog.technology(recipe.tech).get("name",recipe.tech)))
	var station_name:=str(catalog.workstation(recipe.workstation).get("name",recipe.workstation))
	var station_status:=RecipeStatus.describe(recipe,authority)
	var construction_gate:=_construction_gate(str(recipe.workstation),context)
	var station:Dictionary=_stations_for_recipe(recipe,stations)
	if known and station.count==0:
		notes.append("No completed operational matching workplace")
		notes.append_array(construction_gate.get("notes",[]))
	elif not known:notes.append("Live stock and workplaces not available; reference only")
	if known and count>0:notes.append("1 ingredient type short" if count==1 else "%d ingredient types short"%count)
	if known and production.has_method("has_new_job_capacity") and not production.has_new_job_capacity():notes.append("Production job capacity reached")
	return {"inputs":input_rows,"input_total":keys.size(),"short_types":count if known else -1,"notes":notes,
		"station":str(recipe.workstation),"station_name":station_name,"station_count":int(station.count) if known else -1,"station_status":station_status,"known":known,"construction":construction_gate}

func _recipe_node(id:String,context:Dictionary,known:bool,stations:Dictionary)->Dictionary:
	var recipe:Dictionary=catalog.recipe(id)
	var result:=_requirements(recipe,context,known,stations)
	var quotes:Array[Dictionary]=[]
	if known:
		var station:Dictionary=_stations_for_recipe(recipe,stations)
		for instance in station.sample:
			var q:Dictionary=authority.recipe_quote(instance.id,id,context.get("techs",[]),str(context.get("era","")),1)
			var reasons:Array=q.get("reasons",[]).duplicate()
			var capacity:bool=not production.has_method("has_new_job_capacity") or production.has_new_job_capacity()
			if not capacity:reasons.append("Production job capacity reached")
			quotes.append({"id":instance.id,"name":instance.name,"ready":bool(q.get("ready",false)) and capacity,"reasons":reasons})
	var outputs:Array[Dictionary]=[]
	var keys:Array=recipe.outputs.keys();keys.sort()
	for material in keys.slice(0,MAX_INPUTS):
		outputs.append({"id":material,"name":catalog.resource_name(material),"units":int(recipe.outputs[material])})
	result.merge({"kind":"recipe","id":id,"name":str(recipe.name),"era":str(recipe.era),"tech":str(catalog.technology(recipe.tech).get("name",recipe.tech)),
		"hours":int(recipe.min_hours),"labor":int(recipe.labor_hours),"outputs":outputs,"output_total":keys.size(),"quotes":quotes,
		"station_profile":exists("asset",str(recipe.workstation))},true)
	return result

func _resource_node(id:String,page:int,context:Dictionary,known:bool,stations:Dictionary)->Dictionary:
	var meta:Dictionary=catalog.resource(id)
	var recipes:Array=catalog.recipes_for_output(id)
	# Deterministic prerequisite-first then exact stable ID ordering.
	# A known recipe path is not a guarantee of stock or capacity.
	recipes.sort_custom(func(a,b):
		var enabled_a:bool=_era_allowed(a.era,context) and a.tech in context.get("techs",[])
		var enabled_b:bool=_era_allowed(b.era,context) and b.tech in context.get("techs",[])
		if enabled_a!=enabled_b:return enabled_a
		if a.era!=b.era:return catalog.era_allows(b.era,a.era)
		return str(a.id)<str(b.id))
	var pages:=maxi(1,ceili(float(recipes.size())/ALTERNATES_PAGE));page=clampi(page,0,pages-1)
	var producers:Array[Dictionary]=[]
	for r in recipes.slice(page*ALTERNATES_PAGE,(page+1)*ALTERNATES_PAGE):
		var requirements:=_requirements(r,context,known,stations)
		producers.append({"id":str(r.id),"name":str(r.name),"era":str(r.era),"units":int(r.outputs[id]),
			"station":str(r.workstation),"station_name":requirements.station_name,"station_count":requirements.station_count,
			"notes":requirements.notes,"station_status":requirements.station_status})
	var thermal_use:=ThermalClothing.use_text(id,authority)
	return {"kind":"resource","id":id,"name":str(meta.name),"era":str(meta.get("era","")),"category":str(meta.get("category","")),
		"source":str(meta.get("source","")),"acquisition":str(meta.get("acquisition","")),"uses":thermal_use if not thermal_use.is_empty() else str(meta.get("uses","")),
		"available":int(production.available(id)) if known else -1,"source_era_allowed":_era_allowed(str(meta.get("era","")),context),
		"era_known":not context.is_empty(),"sources":_source_links(id),"producers":producers,"total":recipes.size(),"page":page,"pages":pages}

func snapshot(kind:String,id:String,page:int,context:Dictionary)->Dictionary:
	if not exists(kind,id):return {}
	if kind=="asset":
		var profile:Dictionary=assets.definition(id)
		return {"kind":"asset","id":id,"name":str(profile.get("name",id)),"description":str(profile.get("description","")),
			"acquire":str(profile.get("acquire","")),"find":str(profile.get("find","")),"uses":str(profile.get("use","")),"era":str(profile.get("era","")),"construction":_construction_gate(id,context)}
	var known:=_known(context)
	var stations:=_station_rows(known)
	return _recipe_node(id,context,known,stations) if kind=="recipe" else _resource_node(id,page,context,known,stations)
