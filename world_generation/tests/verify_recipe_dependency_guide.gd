extends SceneTree
const Model=preload("res://game/scripts/recipe_dependency_view.gd")
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var anchor_height:=10.0
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var radius:=892062058.076
	func assess_site(_a:float,_b:float,_foot:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_a:float,_b:float,_day:int)->Dictionary:return {"height":10.0,"water":"none","soil_moisture":.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(a:float,b:float)->Array:return [b*radius,-a*radius]
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func frames(n:int=6)->void:
	for i in n:await process_frame
func click(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.pressed=down;e.button_index=MOUSE_BUTTON_LEFT
		root.push_input(e,false)
	await frames()
func touch_size(c:Control)->bool:
	var d:=Geometry.screen_from_local(c)
	return c.size.x*d.x.length()>=47.5 and c.size.y*d.y.length()>=47.5
func scroll_click(d:Node,b:Button)->void:
	d.scroll.ensure_control_visible(b);await frames()
	ck(touch_size(b),"48 physical px exact dependency action "+str(b.name))
	await click(b)
func owner_hash(a,b)->String:return JSON.stringify([a.snapshot(),b.snapshot()]).sha256_text()
func model_checks()->void:
	var catalog:=Catalog.new();var assets:=Profiles.new(catalog);var m:=Model.new()
	m.bind(catalog,assets,Visuals.new())
	var offline:=m.snapshot("recipe","split_oak_log",0,{})
	ck(offline.id=="split_oak_log" and offline.station=="BLD-000133" and offline.inputs[0].id=="oak_log" and offline.inputs[0].required==10 and offline.inputs[0].available==-1,"Canonical exact recipe with no fabricated live stock")
	ck(offline.outputs[0].id=="green_firewood" and offline.outputs[0].units==8 and offline.station_count==-1,"Canonical output and unavailable live workshop")
	var oak:=m.snapshot("resource","oak_log",0,{})
	ck(oak.sources.rows.any(func(r):return r.id=="PLT-000026" and r.lane=="wood" and r.available),"Exact owner-verified plant stock→profile link")
	ck(oak.sources.art.id=="EST-000001" and oak.available==-1,"Exact separate material appearance, no stock grant")
	var oak_profile:=m.snapshot("asset","PLT-000026",0,{})
	var canonical_profile:=assets.definition("PLT-000026")
	ck(oak_profile.find==canonical_profile.find and oak_profile.acquire==canonical_profile.acquire and oak_profile.uses==canonical_profile.use,"Actual asset where-to-find, use and acquisition text, not guessed source description")
	var clay:=m.snapshot("resource","alluvial_clay",0,{})
	ck(clay.sources.rows.is_empty() and clay.sources.art.id=="PRS-000121","Loose material has actual art reference but no invented species source")
	var rain:=m.snapshot("resource","rainwater",0,{})
	ck(rain.sources.rows.any(func(r):return r.id=="BLD-000032" and r.lane=="rain catchment"),"Exact existing catchment path, not manufactured water")
	var meat:=m.snapshot("resource","deer_meat",0,{})
	ck(meat.sources.rows.any(func(r):return r.id=="FAU-000030" and r.lane=="eligible carcass"),"Existing finite carcass source identity")
	var reed:=m.snapshot("resource","common_reed_fiber",0,{})
	ck(reed.sources.rows.any(func(r):return r.id=="PLT-000171" and r.lane=="loose plant"),"Actual shared reed loose-source identity")
	var all_seen:Dictionary={}
	var ref:=m.snapshot("resource","green_firewood",0,{})
	ck(ref.total==catalog.recipes_for_output("green_firewood").size() and ref.total>Model.ALTERNATES_PAGE,"Actual alternate producer total")
	for page in ref.pages:
		var data:=m.snapshot("resource","green_firewood",page,{})
		ck(data.producers.size()<=Model.ALTERNATES_PAGE,"Bounded producer page")
		for row in data.producers:
			var actual:=catalog.recipe(row.id)
			ck(not all_seen.has(row.id) and actual.outputs.has("green_firewood") and row.units==actual.outputs.green_firewood and row.station==actual.workstation and row.era==actual.era,"Unique actual producer route with exact station/output")
			all_seen[row.id]=true
	ck(all_seen.size()==ref.total,"No valid alternate route omitted")
	ck(assets.cache_count()<=3 and m.snapshot("resource","not_real",0,{}).is_empty(),"No arbitrary ID or unbounded profile shards")
	# Real canonical construction and production fixture, explicitly separate
	# from the actual independent world. Use exact existing transaction APIs.
	var stock:=Production.new(catalog);var construction:=Construction.new();var world:=FixtureWorld.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(construction.configure(world,stock,defs,0,2),"Explicit labelled fixture owner")
	for id in {"river_pebble":3,"oak_branch":4,"oak_log":30}:
		ck(stock.credit_external(id,{"river_pebble":3,"oak_branch":4,"oak_log":30}[id],"qa:guide-chain:"+id),"Fixture transaction "+id)
	var placement:=construction.place("BLD-000133",0,0,0,["wood.basic"],true,"Stone Age")
	ck(placement.ok,"Actual wood splitting yard placement")
	for day in range(1,16):
		construction.advance_budget(day,100)
		if construction.is_operational(placement.instance.id):break
	ck(construction.is_operational(placement.instance.id),"Real operational station")
	assets.construction_catalog=construction;m.bind_workshop(construction,stock)
	var context:={"era":"Stone Age","techs":["wood.basic"],"day":construction.current_day(),"lat":0.0,"lon":0.0}
	var before:=owner_hash(construction,stock)
	var live:=m.snapshot("recipe","split_oak_log",0,context)
	ck(live.known and live.station_count==1 and live.quotes.size()==1 and live.quotes[0].id==placement.instance.id and live.quotes[0].ready,"Actual one-worker owner quote and live matching station")
	ck(live.inputs[0].available==20 and live.short_types==0,"Exact available post-construction stock, not initial grant")
	ck(owner_hash(construction,stock)==before,"Read-only graph does not mutate either ledger")
	var late:=m.snapshot("recipe","river_water_treatment_stock",0,context)
	ck(late.notes.any(func(x):return str(x).contains("Industrial")) and late.notes.any(func(x):return str(x).contains("Knowledge")) and late.station_count==0,"Real era/knowledge/station lock on later recipe")
	ck(late.construction.era=="Industrial" and late.construction.techs.size()==3 and late.construction.notes.size()==2,"Actual workplace blueprint era and missing construction knowledge, not inferred from recipe tech")
	var catchment:=m.snapshot("asset","BLD-000032",0,context)
	ck(catchment.construction.era==construction.definition("BLD-000032").era and catchment.construction.era=="Stone Age","Current building recipe era explicitly distinguished from older catalog art era")
	var started:=construction.start_recipe(placement.instance.id,"split_oak_log",["wood.basic"],"Stone Age")
	ck(started.ok,"Fixture actual production reservation")
	live=m.snapshot("recipe","split_oak_log",0,context)
	ck(live.inputs[0].available==10 and not live.quotes[0].ready and live.quotes[0].reasons.has("Workstation occupied"),"Live available stock excludes reservation and true station busy quote")
	ck(construction.cancel_recipe(started.job_id).ok and stock.audit().valid,"Fixture cancellation conserves stock")
	live=m.snapshot("recipe","split_oak_log",0,context)
	ck(live.inputs[0].available==20 and live.quotes[0].ready,"Exact live quote changes after released resources")
	ck(not m.snapshot("recipe","split_oak_log",0,{}).known,"Missing context never fabricates readiness")
	var waiting:=context.duplicate();waiting.quota_boundary=false
	ck(not m.snapshot("recipe","split_oak_log",0,waiting).known and m.snapshot("recipe","split_oak_log",0,waiting).inputs[0].available==-1,"Unsettled real workshop/automatic quota boundary never reports live readiness")

func run()->void:
	model_checks()
	if failures:quit(1);return
	Input.use_accumulated_input=false
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size=Vector2i(640,320)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.enable_development_fixture_before_tree();scene.menu_managed=true;root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		if scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()):break
		await create_timer(.05).timeout
	ck(scene.workshop!=null and scene.workshop.ready and scene.living.ready_for_life,"Actual independent guide scene ready")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	var book=scene.recipe_book
	var owner=scene.workshop.construction
	var production=scene.workshop.production
	var original:=owner_hash(owner,production)
	for viewport in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=viewport;await frames(12)
		if not book.visible:await click(scene.hud_layout._actions[2])
		ck(book.visible and book.open_recipe_reference("split_oak_log"),"Actual guide exact stable recipe")
		await frames()
		ck(book.dependency_button.visible and not book.dependency_button.disabled and touch_size(book.dependency_button),"Real Chain control physical target")
		await click(book.dependency_button)
		var d=book.dependency
		ck(d.visible and not book.browser_scroll.visible and d.current().id=="split_oak_log","Actual tap opens exact chain, not a production action")
		ck(Rect2(Vector2.ZERO,scene.ui_root.size).grow(1).encloses(book.get_global_rect()),"Dependency card fully bounded "+str(viewport))
		ck(book.get_global_rect().size.x>scene.ui_root.size.x*.8 if viewport.x==640 else book.get_global_rect().size.x<=scene.ui_root.size.x*.6,"Responsive full-screen phone and compact ultrawide drawer")
		ck(d._view.inputs[0].available==0 and d.ingredient_links.size()==1,"Actual current empty inventory and exact ingredient card")
		ck(book.search.text.is_empty() and not d.heading.text.contains("split_oak_log") and not d.ingredient_links[0].tooltip_text.contains("oak_log") and d.ingredient_links[0].tooltip_text.contains(d._view.inputs[0].name),"Visible names, hidden exact internal link identities")
		await scroll_click(d,d.ingredient_links[0])
		ck(d.current().kind=="resource" and d.current().id=="oak_log" and d._view.available==0,"Actual ingredient tap navigates exact source resource")
		ck(d.source_links.size()>0 and touch_size(d.sources_tab) and touch_size(d.paths_tab),"Exact source profile and touch-sized resource tabs")
		var source_button:Button=null
		for b in d.source_links:
			if b.name=="ChainSource_PLT-000026":source_button=b
		ck(source_button!=null,"Verified oak plant profile link button")
		if source_button!=null:
			await scroll_click(d,source_button)
			ck(d.current().kind=="asset" and d.current().id=="PLT-000026","Actual exact plant profile, not fuzzy name substitution")
			await click(book.dependency_button)
			ck(d.current().id=="oak_log","Physical Back returns to ingredient")
		scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(d.visible and d.current().id=="split_oak_log" and book.visible,"Android Back navigates chain not entire guide")
		ck(d.station_link!=null,"Exact station profile available")
		if d.station_link!=null:
			await scroll_click(d,d.station_link)
			ck(d.current().id=="BLD-000133" and d.current().kind=="asset","Actual exact workplace definition")
			await click(book.dependency_button)
		var output:Button=d.body.find_child("ChainOutput_green_firewood",true,false)
		ck(output!=null,"Actual linked recipe output")
		if output==null:scene.queue_free();quit(1);return
		await scroll_click(d,output)
		ck(d.current().id=="green_firewood" and d.current().kind=="resource","Actual output resource link")
		await click(d.paths_tab)
		ck(d.producer_links.size()<=6 and d._view.total==scene.workshop.catalog.recipes_for_output("green_firewood").size(),"Exact alternate producers with bounded page")
		var first_ids:PackedStringArray=[]
		for row in d._view.producers:first_ids.append(row.id)
		ck(d.next_paths!=null and not d.next_paths.disabled,"Real alternative path pagination")
		await scroll_click(d,d.next_paths)
		ck(d._view.page==1 and d._view.producers.all(func(r):return r.id not in first_ids),"Physical next path page contains distinct producer IDs")
		var next_id:String=d._view.producers[0].id
		await scroll_click(d,d.producer_links[0])
		ck(d.current().id==next_id and d.current().kind=="recipe","Actual alternate producer opens exact recipe")
		await scroll_click(d,d.full_reference)
		ck(not d.visible and book.browser_scroll.visible and book.selected_id==next_id and book.mode.selected==1,"Open recipe returns to existing real workplace guide, no enqueue")
	ck(owner_hash(owner,production)==original and production.audit().valid,"All guide navigation and alternate graph views preserve stock/construction exactly")
	# Explicit isolated test stock demonstrates live owner update without
	# giving anything to a player's world or to the dependency view itself.
	ck(production.credit_external("oak_log",5,"fixture:guide-live-oak"),"Isolated QA stock fixture")
	book.open_recipe_reference("split_oak_log");await frames();await click(book.dependency_button)
	book.refresh_live_readiness()
	ck(book.dependency._view.inputs[0].available==5 and book.dependency._view.inputs[0].required==10,"Current committed stock now displayed exactly")
	# Bounded stack navigation and unwinding known identity rather than
	# building recursive plans. No invalid ID changes the current stack.
	var d=book.dependency
	ck(not d.navigate("resource","unobtainium_xyz") and d.current().id=="split_oak_log","Unverified resource rejected")
	for id in ["oak_log","green_firewood","sand","alluvial_clay","bamboo_culm","common_reed_fiber","river_pebble"]:
		if scene.workshop.catalog.has_resource(id):d.navigate("resource",id)
	var count:int=d.history.size()
	ck(count<=d.MAX_DEPTH,"Bounded dependency history")
	ck(d.navigate("recipe","split_oak_log") and d.history.size()==1,"Repeated exact node returns to existing stack entry, not recursion")
	await scroll_click(d,d.ingredient_links[0])
	ck(d.discovery_button!=null,"Actual nearby discovery action is separate")
	await scroll_click(d,d.discovery_button)
	deadline=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline and scene.pending_discovery:await create_timer(.05).timeout
	ck(scene.gather_panel.visible and scene.gather_panel.resource_filter.get_selected_metadata()=="oak_log","Existing real nearby exact stock discovery, no auto-collection")
	ck(production.available("oak_log")==5 and production.audit().valid,"Discovery navigation did not transfer stock")
	print("RECIPE_DEPENDENCY_GUIDE checks=",checks," failures=",failures," cache=",scene.profile_catalog.cache_count())
	scene.queue_free();await frames();quit(1 if failures else 0)
