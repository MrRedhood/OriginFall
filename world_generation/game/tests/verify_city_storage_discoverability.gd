extends "res://game/tests/verify_city_life_history_panel.gd"
const ActualCampStart=preload("res://tests/fixtures/confirm_camp.gd")
const StoreArt=preload("res://game/ui/colony_art.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const CivicStores=preload("res://game/scripts/city_civic_variant_catalog.gd")
const SpecialStores=preload("res://game/scripts/city_specialized_storage.gd")
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
const Market=preload("res://game/scripts/city_starter_market.gd")
const CARD_SEED:int=-2026123198

func exact_atlas(id:String,source_id:String)->bool:
	var cell:=Exteriors.cell(source_id)
	if cell<0:return false
	var texture:Texture2D=StoreArt.v1_picture(id)
	if not texture is AtlasTexture or texture.atlas==null:return false
	var page:int=cell/64
	var expected:=Rect2((cell%64)%8*128,((cell%64)/8)*128,128,128)
	return texture.region==expected and texture.atlas.resource_path.ends_with("exteriors_%02d.webp"%page)

func type_search(search:LineEdit,word:String)->void:
	search.text=""
	await click_physical(search)
	check(search.has_focus(),"Real physical search input focused")
	for n in word.length():
		var input:=InputEventKey.new()
		input.pressed=true;input.unicode=word.unicode_at(n);input.keycode=word.to_upper().unicode_at(n)
		root.push_input(input,false)
		await process_frame
	await frames()
	check(search.text==word,"Actual keyboard entered "+word)

func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_factor=.75
	root.size=Vector2i(960,600)
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(CARD_SEED)
	if controller.storage.save_exists(CARD_SEED):printerr("Existing QA seed; refusing overwrite");quit(1);return
	controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	if scene==null:quit(1);return
	var ready:=await wait_for(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.living.focus_job==null and scene.living.requested.is_empty() and not controller.is_loading_world(),150000)
	check(ready,"Actual menu-launched city and safe camp")
	if not ready:controller.queue_free();await process_frame;quit(1);return
	check(await ActualCampStart.place(self,scene),"Actual physical camp confirmation after loading curtain")
	await frames()
	check(scene.workshop.camp!=null and scene.workshop.synchronized(0),"Actual ordinary starting world")
	if scene.workshop.camp==null:quit(1);return
	scene.living.game_speed=0
	var owner=scene.workshop.construction
	var stock_before:Dictionary=scene.workshop.production.snapshot()
	var build_before:Dictionary=owner.snapshot()
	var audited:=0
	for d in owner.definitions():
		var id:String=d.id
		if not (Stores.has(id) or CivicStores.is_storage(id) or SpecialStores.has(id)) or Exteriors.cell(id)<0:continue
		check(exact_atlas(id,id),"Existing exact authored storage card "+id)
		audited+=1
	check(audited>=20 and exact_atlas(Stores.ID,Stores.ID) and exact_atlas("BLD-000022","BLD-000022"),"Actual warehouse/pit and specialized storage existing atlas source cells")
	check(exact_atlas(Stores.CELLAR,Stores.CELLAR) and exact_atlas(Market.ID,Market.VISUAL),"Cellar and market exact recorded authored source cards")
	for id in ["BLD-000021","BLD-000023","BLD-000024","BLD-000027"]:
		var texture:Texture2D=StoreArt.v1_picture(id)
		check(texture is AtlasTexture and texture.atlas.resource_path.contains("v1_build_cards_"),"Original core storage compact verified source atlas "+id)
	check(StoreArt.v1_picture(Yard.STORAGE_YARD)!=null and not StoreArt.v1_picture(Yard.STORAGE_YARD) is AtlasTexture,"New gameplay yard uses truthful procedural symbol, not fabricated authored card")
	var hud=scene.hud_layout;var browser=scene.build_catalog
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(15)
		var tab:Button=hud._city_categories[2]
		hud._city_dock_scroll.ensure_control_visible(tab);await frames()
		await click_physical(tab)
		check(browser.visible and browser.group=="Stores","Actual Stores category with touch")
		check(browser.matches.any(func(d):return d.id==Yard.STORAGE_YARD) and browser.matches.any(func(d):return d.id==Market.ID) and not browser.matches.any(func(d):return d.id==Stores.ID),"Starter menu shows yard/market and hides locked Classical warehouse")
		await type_search(browser.search,"stockpile")
		check(browser.matches.any(func(d):return d.id==Yard.STORAGE_YARD),"Stockpile synonym finds actual starter yard")
		await type_search(browser.search,"marketplace")
		check(browser.matches.any(func(d):return d.id==Market.ID),"Marketplace synonym finds actual starter market")
		browser._select(browser.matches.map(func(d):return d.id).find(Market.ID))
		check(browser.info.text.contains("Only non-ration materials") and browser.info.text.contains("automatic outgoing routes"),"Market card explains exact outgoing protection")
		await type_search(browser.search,"warehouse")
		check(browser.matches.any(func(d):return d.id==Yard.STORAGE_YARD) and not browser.matches.any(func(d):return d.id==Stores.ID),"Warehouse search offers explicit early alternative without unlocking real warehouse")
		var yard_index:int=browser.matches.map(func(d):return d.id).find(Yard.STORAGE_YARD)
		browser._select(yard_index)
		check(browser.info.text.contains("Early open stockpile") and browser.info.text.contains("warehouse requires its own research") and browser.info.text.contains("paid carrier") and not browser.info.text.contains("No automatic cargo delivery"),"Real early alternative card describes actual conditional cargo, not stale or fake automation")
		await click_physical(browser.all_plans)
		check(browser.all_plans.button_pressed and browser.matches.any(func(d):return d.id==Stores.ID) and browser.locked.has(Stores.ID),"All plans exposes real later warehouse with actual research lock")
		var warehouse_index:int=browser.matches.map(func(d):return d.id).find(Stores.ID)
		browser._select(warehouse_index)
		check(browser.info.text.contains("Locked") and (browser.info.text.contains("5,000") or browser.info.text.contains("5000")) and browser.info.text.contains("Local cargo within 160 m") and browser.info.text.contains("No regional freight"),"Actual warehouse capacity and local-only locked details")
		if browser.all_plans.button_pressed:await click_physical(browser.all_plans)
		browser.hide();await frames()
	check(scene.workshop.production.snapshot()==stock_before and owner.snapshot()==build_before,"Browsing and research-locked search never alters stock or buildings")
	controller.queue_free();await process_frame
	print("CITY_STORAGE_DISCOVERABILITY_QA checks=%d failures=%d indexed_storage_cards=%d"%[checks,failures,audited])
	quit(1 if failures else 0)
