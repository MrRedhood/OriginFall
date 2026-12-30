extends RefCounted
## A read-only projection from the actual catalog and workshop authority. It
## cannot enqueue jobs, create stock, unlock knowledge or promise NPC labor.
var catalog
var _rows:Array[Dictionary]=[]
var _stations:Dictionary={}
var _eras:Dictionary={}
var _built:=false

func bind(data)->void:
	catalog=data;_rows.clear();_stations.clear();_eras.clear();_built=false

func _ensure()->void:
	if _built or catalog==null or not catalog.valid:return
	_built=true
	for recipe in catalog.list_recipes():
		var station:String=str(catalog.workstation(recipe.workstation).get("name",recipe.workstation))
		var tech:String=str(catalog.technology(recipe.tech).get("name",recipe.tech))
		var tokens:Array[String]=[recipe.id,recipe.name,recipe.era,recipe.workstation,station,recipe.tech,tech]
		for material in recipe.inputs.keys()+recipe.outputs.keys():
			tokens.append(str(material));tokens.append(catalog.resource_name(material))
		_rows.append({"id":recipe.id,"name":recipe.name,"era":recipe.era,"station":recipe.workstation,"station_name":station,"search":" ".join(tokens).to_lower()})
		_stations[recipe.workstation]=station;_eras[recipe.era]=true
	_rows.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)

func stations()->Array[Dictionary]:
	_ensure()
	var result:Array[Dictionary]=[]
	for id in _stations:result.append({"id":id,"name":_stations[id]})
	result.sort_custom(func(a,b):return a.name<b.name if a.name!=b.name else a.id<b.id)
	return result

func eras()->Array:
	_ensure()
	var result:=_eras.keys();result.sort_custom(func(a,b):return catalog.era_allows(b,a) and a!=b)
	return result

func matches(needle:String,row:Dictionary)->bool:
	for part in needle.strip_edges().to_lower().split(" ",false):
		if not str(row.search).contains(part):return false
	return true

func search(needle:String,era:String="",station:String="")->Array[Dictionary]:
	_ensure()
	var result:Array[Dictionary]=[]
	for row in _rows:
		if (era.is_empty() or row.era==era) and (station.is_empty() or row.station==station) and matches(needle.left(160),row):result.append(row.duplicate())
	return result

func readiness(recipe_id:String,authority,production,context:Dictionary)->Dictionary:
	if catalog==null or not catalog.valid:return {}
	var recipe:Dictionary=catalog.recipe(recipe_id)
	if recipe.is_empty():return {}
	var stock:Dictionary={};var shortages:Dictionary={};var reasons:Array[String]=[]
	if authority==null or production==null or context.is_empty() or not authority.has_method("matches_view_production") or not authority.matches_view_production(production):return {"known":false,"stock":stock,"shortages":shortages,"reasons":["Live workshop unavailable"],"instances":[]}
	for id in recipe.inputs:
		var available:int=production.available(id);var needed:int=int(recipe.inputs[id])
		stock[id]={"available":available,"required":needed}
		if available<needed:shortages[id]=needed-available
	if not catalog.era_allows(str(context.get("era","")),recipe.era):reasons.append("Requires "+str(recipe.era))
	if recipe.tech not in context.get("techs",[]):reasons.append("Knowledge not unlocked: "+str(catalog.technology(recipe.tech).get("name",recipe.tech)))
	var options:Array[Dictionary]=[]
	for row in authority.workstations():
		if row.definition_id!=recipe.workstation or (row.has("recipe_ids") and recipe_id not in row.recipe_ids):continue
		var quote:Dictionary=authority.recipe_quote(row.id,recipe_id,context.get("techs",[]),str(context.get("era","")),1)
		options.append({"id":str(row.id),"name":str(row.name),"ready":bool(quote.ready),"reasons":quote.get("reasons",[]).duplicate()})
	options.sort_custom(func(a,b):return a.id<b.id)
	if options.is_empty():reasons.append("No completed operational matching workplace")
	return {"known":true,"stock":stock,"shortages":shortages,"reasons":reasons,"instances":options}
