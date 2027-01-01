extends RefCounted
## Independent city reference, crosswalk from verified visual profiles to
## canonical stock identities. An asset is NEVER a spawned item, player
## ownership grant, vehicle instance, wearable equipment slot or job.
## Resolve only the selected profile; no eager model, profile or texture loads.
const GROUPS:=["APE","ENG","EST","FOD","HUT","INF","LGT","PFD","PFS","PMC","PRS","PST","PTE","PVT","TRN","VEH","WEA","WTR"]
const ManualWorkshops=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const MAX_RESOURCES:=32
const MAX_RECIPES:=2000

static func handles(asset_id:String)->bool:
	return asset_id.length()<=40 and asset_id.get_slice("-",0) in GROUPS

static func resource_ids(asset_id:String,profile:Dictionary,catalog)->Array[String]:
	var out:Array[String]=[]
	if not handles(asset_id) or profile.is_empty() or catalog==null or not catalog.valid:return out
	# Only canonical profile mapping and explicitly checked shared-appearance
	# aliases authorize association. Do not infer from names, filenames,
	# icon atlases or visual similarity (e.g. a generic copper ingot icon).
	var exact:Variant=profile.get("resource_id","")
	if exact is String and not exact.is_empty() and catalog.has_resource(exact):out.append(exact)
	var aliases:Variant=profile.get("visual_alias_resources",[])
	if aliases is Array and aliases.size()<MAX_RESOURCES:
		for id in aliases:
			if id is String and catalog.has_resource(id) and id not in out:out.append(id)
	return out

static func _site_support(recipe:Dictionary,construction)->bool:
	if construction==null:return false
	var rid:=str(recipe.get("id",""))
	var station:=str(recipe.get("workstation",""))
	if station.is_empty() or rid.is_empty():return false
	var exact:Dictionary=construction.definition(station)
	if not exact.is_empty() and exact.get("role")!="exterior" and Industry.supports_recipe(station,rid):
		var status:=Reference.describe(recipe,construction)
		if status.is_empty() or status.begins_with("Conditional sealed extraction ") or status.begins_with("Conditional local water service:") or status.begins_with("Conditional exact paid manual metal stock:") or status.begins_with("Conditional paid kiln service:") or status.begins_with("Conditional commissioned power:"):return true
	# Some authored canonical shells remain blocked, while a separate paid
	# exact manual site may actually execute the same stock recipe. Resolve
	# the live definition, not an inferred producer from the recipe name.
	for id in ManualWorkshops.ids():
		if ManualWorkshops.station(id)!=station or not ManualWorkshops.accepts(id,recipe):continue
		if ManualWorkshops.matches(construction.definition(id)):return true
	# A verified specialized building can only admit an explicitly allowed
	# canonical recipe. Other models sharing its visual art cannot craft.
	for asset in Industry.IDS+Industry.RecipeVariants.IDS+Industry.Masonry.IDS:
		if Industry.station(asset)!=station or not Industry.supports_recipe(asset,rid):continue
		var d:Dictionary=construction.definition(asset)
		if not d.is_empty() and d.get("recipe_station")==station and rid in d.get("recipe_ids",[]) and d.get("operation_blockers",[]).is_empty():return true
	return false

static func _add_unique(ids:Array[String],id:String)->void:
	if not id.is_empty() and ids.size()<MAX_RECIPES and id not in ids:ids.append(id)

static func coverage(asset_id:String,profile:Dictionary,catalog,construction=null)->Dictionary:
	if not handles(asset_id) or profile.is_empty():return {}
	var resources:=resource_ids(asset_id,profile,catalog)
	var known_producers:Array[String]=[]
	var supported_producers:Array[String]=[]
	var consumers:Array[String]=[]
	var supported_consumers:Array[String]=[]
	for id in resources:
		for q in catalog.recipes_for_output(id):
			_add_unique(known_producers,str(q.id))
			if _site_support(q,construction):_add_unique(supported_producers,str(q.id))
		for q in catalog.recipes_using(id):
			_add_unique(consumers,str(q.id))
			if _site_support(q,construction):_add_unique(supported_consumers,str(q.id))
	for rows in [known_producers,supported_producers,consumers,supported_consumers]:rows.sort()
	var status:="stock_ledger_linked" if not resources.is_empty() else "catalog_only"
	var reason:="Exact canonical resource stock identity. Ownership is read from the current independent-world ledger; sources, prerequisites and stock availability still apply." if not resources.is_empty() else "Visual/design reference only; no corresponding independent-world ownership, placement or operation has been verified for this ID."
	var group:=asset_id.get_slice("-",0)
	if resources.is_empty() and group in ["VEH","PVT","PTE"]:reason="Transport visual/design reference only; no vehicle entity, cargo capacity, driving, simulated travel or vehicle production has been verified for this ID."
	elif resources.is_empty() and group=="WEA":reason="Apparel visual/design reference only; no individual wardrobe, equipping operation, warmth or armor effect has been verified for this ID."
	elif resources.is_empty() and group in ["INF","ENG","WTR","LGT","HUT"]:reason="Utility/infrastructure visual reference only; no authorized placement, operating service, network or transport throughput has been verified for this exact ID."
	elif resources.is_empty() and group in ["PMC","FOD","PST","APE"]:reason="Equipment/prop visual reference only; no authorized production station, worker equipment slot or operational effect has been verified for this exact ID."
	return {"asset_id":asset_id,"status":status,"resource_ids":resources,"catalog_producer_ids":known_producers,"supported_recipe_ids":supported_producers,"catalog_consumer_ids":consumers,"supported_consumer_ids":supported_consumers,"reason":reason,"source":"Canonical exact asset-profile resource IDs and explicit visual aliases; actual production catalog and optional construction definitions. No name-based match."}

static func owned_rows(asset_id:String,profile:Dictionary,catalog,production)->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if production==null or catalog==null or not catalog.valid or not production.catalog.valid or production.catalog.digest!=catalog.digest or production.is_tick_pending():return out
	for id in resource_ids(asset_id,profile,catalog):
		var resource:Dictionary=catalog.resource(id)
		out.append({"resource_id":id,"name":str(resource.get("name",id)),"available_units":production.available(id),"scope":"Independent-world available stock; reserved quantities excluded. This visual does not confer ownership."})
	return out
