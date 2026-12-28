extends SceneTree
const Catalog=preload("res://production_catalog.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var catalog=Catalog.new()
	var guide=Guide.new()
	root.add_child(guide);var profiles=Profiles.new(catalog)
	guide.asset_catalog=profiles
	var bind_start:=Time.get_ticks_usec();guide.bind(catalog);var bind_us:=Time.get_ticks_usec()-bind_start
	ck(not guide.visible and guide._all_resources.is_empty() and guide._workflow._rows.is_empty() and not guide._workflow._built and guide._all_assets.is_empty(),"Hidden bound guide does not build any search rows")
	var previous_start:=Time.get_ticks_usec()
	# Equivalent actual previous eager traversal and sort, not synthetic time.
	var old_resources:Array[Dictionary]=[];var old_recipes:Array[Dictionary]=[]
	for id in catalog.resource_ids():
		var v:Dictionary=catalog.resource(id)
		old_resources.append({"id":id,"name":v.name,"search":("%s %s %s %s"%[id,v.name,v.get("category",""),v.get("era","")]).to_lower()})
	for r in catalog.list_recipes():old_recipes.append({"id":r.id,"name":r.name,"search":("%s %s %s %s"%[r.id,r.name,r.era,r.workstation]).to_lower()})
	old_resources.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	old_recipes.sort_custom(func(a,b):return a.name.to_lower()<b.name.to_lower() if a.name!=b.name else a.id<b.id)
	var eager_us:=Time.get_ticks_usec()-previous_start
	guide.open_guide()
	ck(guide.visible and guide._all_resources==old_resources and guide._workflow._rows.is_empty() and not guide._workflow._built and guide._all_assets.is_empty(),"Only opening resource mode creates exact old resource rows")
	ck(guide.list.item_count==50 and guide.page_label.text.contains(str(old_resources.size())),"Real bounded first page")
	ck(guide.find_reference("oak log")>0 and guide.select_reference("oak_log") and guide.detail.text.contains("Temperate"),"Actual resource description via lazy mode")
	ck(guide.find_reference("flatbread",true)>0 and guide._workflow._built,"Recipe mode creates its actual index only when requested")
	var actual_recipes:Array[Dictionary]=guide._workflow._rows
	var same:=actual_recipes.size()==old_recipes.size()
	var prior_terms_preserved:=same
	if same:
		for i in range(old_recipes.size()):
			same=same and actual_recipes[i].id==old_recipes[i].id and actual_recipes[i].name==old_recipes[i].name
			prior_terms_preserved=prior_terms_preserved and guide._workflow.matches(old_recipes[i].search,actual_recipes[i])
	ck(same,"All original sorted recipe IDs and names preserved exactly")
	ck(prior_terms_preserved,"Expanded material/intermediate search retains every previous recipe search term")
	ck(guide.open_asset_reference("FAU-000001") and guide.selected_id=="FAU-000001" and guide.detail.text.contains("Life cycle"),"Actual asset profile direct jump")
	ck(guide._all_assets.size()==profiles.reference_rows().size() and profiles.cache_count()<=3,"Existing bounded asset reference and rich cache")
	guide.hide();guide.open_guide();ck(guide.selected_id=="FAU-000001","Close and reopen preserve selected reference")
	guide.bind(catalog);guide.hide();guide.bind(catalog)
	ck(guide._all_resources.is_empty() and guide._workflow._rows.is_empty() and not guide._workflow._built and guide._all_assets.is_empty(),"Rebinding hidden guide clears stale mode indexes")
	guide.open_guide();ck(guide._all_assets.size()==profiles.reference_rows().size(),"Rebound mode repopulates as needed")
	ck(guide._all_resources.is_empty() and guide._workflow._rows.is_empty() and not guide._workflow._built,"Other modes remain deferred")
	print("LAZY_GUIDE checks=",checks," failures=",failures," old_eager_usec=",eager_us," hidden_bind_usec=",bind_us," resources=",old_resources.size()," recipes=",old_recipes.size())
	guide.queue_free();await process_frame;quit(1 if failures else 0)
