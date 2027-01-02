extends "res://game/tests/verify_new_game_difficulty.gd"
const Scenario=preload("res://game/scripts/virtual_world_environment.gd")
const CLIMATE_SEED:=-202701011005
func world_for(id:String):
	var w:=V.new()
	return w if w.configure_virtual(CLIMATE_SEED,C.SIDE_M,0,9,id) else null

func direct_profiles()->void:
	var normal=world_for("temperate")
	var mild=world_for("mild")
	var harsh=world_for("harsh")
	check(normal!=null and mild!=null and harsh!=null,"All exact climate options construct actual virtual worlds")
	if normal==null or mild==null or harsh==null:return
	var old=V.new()
	check(old.configure_virtual(CLIMATE_SEED,C.SIDE_M,0,9) and old.environment_hash()==normal.environment_hash(),"Default retains the historical environment identity")
	check(normal.atlas_hash()==mild.atlas_hash() and mild.atlas_hash()==harsh.atlas_hash(),"Climate preserves exact seeded geography identity")
	check(normal.environment_hash()!=mild.environment_hash() and mild.environment_hash()!=harsh.environment_hash() and harsh.environment_hash()!=normal.environment_hash(),"Recipe, crop and citizen save environment identity distinguishes scenarios")
	check(not V.new().configure_virtual(CLIMATE_SEED,C.SIDE_M,0,9,"invalid") and not V.new().configure_virtual(CLIMATE_SEED,C.LEGACY_SIDE_M,0,preload("res://planet_world.gd").FLORA_SEED_STOCK,"harsh"),"Unknown and unsupported legacy scenario reject")
	var legacy:=V.new()
	check(legacy.configure_virtual(CLIMATE_SEED,C.LEGACY_SIDE_M,0,preload("res://planet_world.gd").FLORA_SEED_STOCK) and legacy.climate_scenario()=="temperate","Actual historical 1,000 km restore climate remains Temperate")
	var colder:int=0;var freeze_harsh:int=0;var freeze_mild:int=0;var more_rain:int=0
	for z in [10000.0,9999.99,10000.01,400000.0,900000.0,1400000.0]:
		for x in [1000.0,9999.99,10000.01,350000.0,800000.0,1499000.0]:
			var p:Array=normal.from_global_meters(x,z)
			for day in [0,45,91,182,273,364,730]:
				var b:Dictionary=normal.sample(p[0],p[1],day)
				var m:Dictionary=mild.sample(p[0],p[1],day)
				var h:Dictionary=harsh.sample(p[0],p[1],day)
				check(b.height==m.height and b.height==h.height and b.water==m.water and b.water==h.water and b.biome==m.biome and b.biome==h.biome,"Same terrain, water and geology under all scenarios")
				check(b.climate.season_slot==m.climate.season_slot and m.climate.season_slot==h.climate.season_slot and b.climate.local_year_day==h.climate.local_year_day,"Same calendar and season timing")
				check(m.climate.temperature_c>=-55.0 and h.climate.temperature_c>=-55.0 and m.climate.temperature_c<=55.0 and h.climate.temperature_c<=55.0 and m.climate.precipitation_mm_day>=0 and h.climate.precipitation_mm_day>=0,"Finite bounded weather outputs")
				if day in [0,45,364,730] and h.temp<m.temp:colder+=1
				if h.climate.freeze:freeze_harsh+=1
				if m.climate.freeze:freeze_mild+=1
				if m.climate.precipitation_mm_day>h.climate.precipitation_mm_day:more_rain+=1
				check(same(m.climate,mild.sample(p[0],p[1],day).climate),"Same seed/day/scenario repeats exactly")
	check(colder>0 and freeze_harsh>freeze_mild and more_rain>0,"Harsh yields more freezes; mild rain improves moisture")
	var p:Array=normal.from_global_meters(800000.0,900000.0)
	var snapshot=mild.render_snapshot()
	check(snapshot.climate_scenario()=="mild" and same(snapshot.sample(p[0],p[1],0).climate,mild.sample(p[0],p[1],0).climate),"Worker snapshot uses the same scenario weather")
	print("CLIMATE_WITNESS winter_colder=",colder," freeze_harsh=",freeze_harsh," freeze_mild=",freeze_mild," wetter=",more_rain)

func run()->void:
	direct_profiles()
	root.size=Vector2i(640,320)
	var controller:=Menu.instantiate();root.add_child(controller)
	await process_frame;controller.menu.show_play();await process_frame;await process_frame
	var choose:OptionButton=controller.menu.find_child("WorldClimate",true,false)
	check(choose!=null and choose.item_count==3 and controller.menu.requested_climate()=="temperate","Actual compact default climate selector")
	if choose==null:controller.queue_free();await process_frame;quit(1);return
	controller.menu.scroll.ensure_control_visible(choose)
	await process_frame;await process_frame
	check(Geometry.screen_from_local(choose).y.length()*choose.size.y>=43.9 and choose.get_popup().get_theme_constant("v_separation")*Geometry.screen_from_local(choose).y.length()>=43.9,"Touch-safe climate selector and popup")
	choose.select(2);choose.item_selected.emit(2)
	check(controller.menu.requested_climate()=="harsh" and controller.menu.opening_hint.text.contains("Colder winters"),"Player sees weather consequence before launch")
	controller.menu.seed_editor.text=str(CLIMATE_SEED)
	if controller.storage.save_exists(CLIMATE_SEED):check(false,"Dedicated QA seed already exists");controller.queue_free();await process_frame;quit(1);return
	controller.menu.start_button.pressed.emit()
	await controller.await_world_instance()
	var scene=controller.world
	check(scene!=null and scene.requested_climate=="harsh","Menu passes committed choice into real world")
	if scene==null:controller.queue_free();await process_frame;quit(1);return
	check(await wait_for(func():return scene.worker==null and scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled,90000),"Actual harsh-scenario world and dry camp available")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:controller.queue_free();await process_frame;quit(1);return
	check(scene.world.climate_scenario()=="harsh" and scene.world.side_length_m==C.PLAY_SIDE_M and scene.render_window_km==12,"World scenario preserves geometry/window bounds")
	scene._place_camp()
	check(scene.workshop.camp!=null,"Actual selected camp starts in scenario")
	if scene.workshop.camp!=null:
		check_opening(scene.workshop,"normal")
		var view:Dictionary=opening_view(scene.world,scene.workshop.camp.point)
		var data:Dictionary=scene.workshop.snapshot(scene.living.ecology);data.view=view
		check(data.get("climate_scenario")=="harsh","Nondefault climate serialized in checked payload")
		var path:="user://originfall_world_%s.json"%CLIMATE_SEED
		check(scene.workshop.save(scene.living.ecology,path,view),"Checked real scenario save")
		# Actual startup worker reopens the scenario from the verified payload
		# before ecology/crops/citizens are materialized.
		var prepared=scene._prepare_initial_world(CLIMATE_SEED,true)
		check(prepared is Dictionary and prepared.has("world") and prepared.world.climate_scenario()=="harsh","Restore startup knows exact saved scenario")
		var peer:=Workshop.new()
		check(peer.configure(scene.world) and not peer.restore_file(path).is_empty(),"Genuine owning restore keeps original scenario")
		var tampered:Dictionary=data.duplicate(true);tampered.climate_scenario="mild"
		check(peer.load_snapshot(tampered).is_empty(),"Forged scenario rejects")
		tampered=data.duplicate(true);tampered.erase("climate_scenario")
		check(peer.load_snapshot(tampered).is_empty(),"Missing nondefault scenario rejects")
		peer.close_site_clearance()
		var wrong:=Workshop.new()
		check(wrong.configure(world_for("temperate")) and wrong.load_snapshot(data).is_empty(),"Cannot restore harsh save in historical temperate owner")
		wrong.close_site_clearance()
	controller.queue_free();await process_frame
	print("CLIMATE_SCENARIO_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
