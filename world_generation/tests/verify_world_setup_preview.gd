extends SceneTree
const Preview=preload("res://game/scripts/world_setup_preview.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Workshop=preload("res://game/scripts/independent_session.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Stub=preload("res://tests/setup_world_stub.tscn")
const Storage=preload("res://game/ui/menu_storage.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("run")
func wait_for(fn:Callable,max_ms:int=10000)->bool:
	var until:=Time.get_ticks_msec()+max_ms
	while Time.get_ticks_msec()<until:
		if fn.call():return true
		await process_frame
	return false
func click_at(at:Vector2)->void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=at;event.global_position=at;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
	for i in 4:await process_frame
func click_control(control:Control)->void:
	await click_at(Geometry.point(control,control.size*.5))
func verified(seed:int,climate:String,preference:String,region:int=-1)->Dictionary:
	var survey:=Preview.new().generate(seed,climate,preference,region)
	check(survey.ok,"Real legal "+preference+" on "+str(seed)+"/"+climate)
	if not survey.ok:return {}
	var world:=Virtual.new();check(world.configure_virtual(seed,Coordinates.PLAY_SIDE_M,7,Virtual.FLORA_INDUSTRIAL_FIELDS,climate),"Actual generated authority matches exact preview")
	var site:Dictionary=survey.site;var p:=Preview.resolve_site(world,site)
	check(not p.is_empty() and Camp.site(world,p[0],p[1]).is_empty(),"Exact chosen legal camp")
	check(Preview.valid_site_payload(site,seed,climate) and Coordinates.from_meters(site.x_m,site.z_m,Coordinates.PLAY_SIDE_M).region_id==site.region_id,"Exact canonical region and seed transfer")
	check(Preview.preference_matches(world.sample(p[0],p[1],0),preference),"Actual chosen biome/terrain, not cosmetic preference")
	check(is_equal_approx(float(survey.summary.temperature),float(world.sample(p[0],p[1],180).temp)),"Preview reports actual July start weather")
	check(survey.overview.get_width()==Preview.OVERVIEW_SIZE and survey.local.get_width()==Preview.LOCAL_SIZE,"Bounded actual map images")
	if region>=0:check(site.region_id==region,"Actual user-chosen region, never silent fallback")
	var altered:=site.duplicate(true);altered.region_id=(int(site.region_id)+1)%2500
	check(Preview.resolve_site(world,altered).is_empty(),"Forged region rejected")
	return survey
func run()->void:
	check(Preview.valid_seed("-9223372036854775808") and Preview.valid_seed("9223372036854775807") and not Preview.valid_seed("0") and not Preview.valid_seed("01") and not Preview.valid_seed(" 19"),"Full exact signed 64bit seed, no invalid forms")
	check(Preview.region_at(Vector2.ZERO)==0 and Preview.region_at(Vector2(.999,.999))==2499 and Preview.region_at(Vector2(1,1))==-1,"All 2,500 selectable regions and exclusive map edge")
	var t0:=Time.get_ticks_msec()
	var seed:=-20270102477
	for preference in Preview.PREFERENCES:verified(seed,"temperate",preference)
	var suggested:=verified(20270101,"mild","river")
	if suggested.is_empty():quit(1);return
	var same:=verified(20270101,"mild","river",suggested.site.region_id)
	check(same.ok,"Specific chosen region has same exact freshwater preference")
	var a:=Preview.new().generate(seed,"harsh","balanced");var b:=Preview.new().generate(seed,"harsh","balanced")
	check(a.ok and b.ok and a.site==b.site and a.overview.get_data()==b.overview.get_data() and a.local.get_data()==b.local.get_data(),"Same seed, climate and region reproduces exact map and camp suggestion")
	var cancelled:=Preview.new();cancelled.cancel()
	check(cancelled.generate(seed,"mild","balanced").get("cancelled",false),"Cancellation returns no preview or world")
	print("SETUP_SURVEYS_ELAPSED_MS ",Time.get_ticks_msec()-t0)
	# Actual compact scene UI + controller exact pre-ready field transfer.
	root.size=Vector2i(640,320)
	var base:="user://setup_preview_qa_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var store:=Storage.new(base)
	var c:=Controller.instantiate();c.storage=store;c.world_scene=Stub;root.add_child(c)
	await process_frame;c.menu.show_play();await process_frame;await process_frame
	var open_button:Button=c.menu.find_child("MapSetupButton",true,false)
	var quick:Button=c.menu.find_child("StartNewButton",true,false)
	check(open_button!=null and open_button.text=="Start New" and quick!=null and quick.text=="Quick start" and Geometry.screen_from_local(open_button).x.length()*open_button.size.x>=43.9 and Geometry.screen_from_local(open_button).y.length()*open_button.size.y>=43.9,"Actual primary Start New and explicit secondary Quick start")
	var scroll_rect:=Rect2(Geometry.point(c.menu.scroll,Vector2.ZERO),Geometry.point(c.menu.scroll,c.menu.scroll.size)-Geometry.point(c.menu.scroll,Vector2.ZERO))
	check(scroll_rect.has_point(Geometry.point(open_button,open_button.size*.5)),"Actual primary above fold on 640 × 320")
	if open_button==null:c.free();quit(1);return
	await click_control(open_button);await process_frame;await process_frame
	check(c.menu.page==c.menu.Page.SETUP and c.world==null,"Primary opens setup, never starts generic world before confirm")
	check(await wait_for(func():return c.menu.find_child("WorldSetupPanel",true,false)!=null),"Actual survey creator module loaded")
	var setup=c.menu.find_child("WorldSetupPanel",true,false)
	var launch:Button=c.menu.find_child("StartPreparedWorld",true,false)
	check(setup!=null and launch!=null and launch.disabled,"Actual dedicated setup page requires a verified preview")
	if setup==null:c.free();quit(1);return
	setup.seed_field.text="0";setup.seed_field.text_changed.emit(setup.seed_field.text)
	check(setup.generate_button.disabled and launch.disabled,"Invalid seed cannot generate or launch")
	setup.random_button.pressed.emit()
	check(Preview.valid_seed(setup.seed_field.text) and not setup.generate_button.disabled and launch.disabled,"Random generates an exact valid seed, not an automatic game")
	setup.seed_field.text=str(seed);setup.seed_field.text_changed.emit(setup.seed_field.text)
	setup.difficulty_picker.select(3);setup.difficulty_picker.item_selected.emit(3)
	setup.climate_picker.select(2);setup.climate_picker.item_selected.emit(2)
	setup.terrain_picker.select(2);setup.terrain_picker.item_selected.emit(2)
	check(setup.supplies_label.text.contains(Camp.difficulty_summary("extreme")) and setup.supplies_label.text.contains("Colder winters"),"Actual Extreme stock and harsh climate quoted")
	var back:Button=c.menu.find_child("BackButton",true,false)
	await click_control(back)
	check(c.menu.page==c.menu.Page.PLAY and c.menu.seed_editor.text==str(seed) and c.menu.requested_difficulty()=="extreme" and c.menu.requested_climate()=="harsh","Setup Back preserves draft seed, real difficulty and climate")
	c.menu.show_home();await process_frame
	var settings_button:Button=c.menu.find_child("SettingsButton",true,false)
	await click_control(settings_button)
	check(c.menu.page==c.menu.Page.SETTINGS and c.world==null,"Actual Settings reachable after leaving setup without starting a world")
	c.menu.show_play();await process_frame;await process_frame
	open_button=c.menu.find_child("MapSetupButton",true,false)
	await click_control(open_button);await process_frame
	check(await wait_for(func():return c.menu.find_child("WorldSetupPanel",true,false)!=null),"Reopened survey module is ready")
	setup=c.menu.find_child("WorldSetupPanel",true,false);launch=c.menu.find_child("StartPreparedWorld",true,false)
	check(setup!=null and launch.disabled,"Reopened setup still awaits an actual new preview")
	if setup==null:c.free();quit(1);return
	setup.seed_field.text=str(seed);setup.seed_field.text_changed.emit(setup.seed_field.text)
	setup.difficulty_picker.select(3);setup.difficulty_picker.item_selected.emit(3)
	setup.climate_picker.select(2);setup.climate_picker.item_selected.emit(2)
	setup.terrain_picker.select(2);setup.terrain_picker.item_selected.emit(2)

	check(Geometry.screen_from_local(setup.generate_button).y.length()*setup.generate_button.size.y>=43.9 and Geometry.screen_from_local(launch).y.length()*launch.size.y>=43.9,"Physical generate and launch targets")
	c.menu.scroll.ensure_control_visible(setup.generate_button);await process_frame;await process_frame
	await click_control(setup.generate_button)
	check(launch.disabled or setup.ready_to_launch(),"Worker cannot launch before actual result")
	check(await wait_for(func():return setup.ready_to_launch()),"Actual asynchronous preview completed")
	if not setup.ready_to_launch():c.free();quit(1);return
	var chosen:Dictionary=setup._result.site.duplicate(true)
	check(not launch.disabled and chosen.climate=="harsh" and chosen.terrain=="forest","Actual displayed chosen starting site and enabled launch")
	# Touch the actual global map coordinate corresponding to the selected
	# region centre (not a fake visual map coordinate).
	var region:int=chosen.region_id;var rx:=region%50;var rz:=floori(float(region)/50.0)
	var side:=minf(setup.overview.size.x,setup.overview.size.y)
	var corner:Vector2=(setup.overview.size-Vector2(side,side))*.5
	c.menu.scroll.ensure_control_visible(setup.overview);await process_frame;await process_frame
	var local_touch:=corner+Vector2((float(rx)+.5)/50.0,(float(rz)+.5)/50.0)*side
	await click_at(Geometry.point(setup.overview,local_touch))
	check(await wait_for(func():return setup.ready_to_launch()),"Actual map region touch resurvey completed")
	if not setup.ready_to_launch():c.free();quit(1);return
	chosen=setup._result.site.duplicate(true)
	check(chosen.region_id==region and setup._region==region,"Actual exact selected region transferred from physical map touch")
	await click_control(launch)
	check(await wait_for(func():return is_instance_valid(c.world)),"Actual controller opens requested test scene")
	if not is_instance_valid(c.world):c.free();quit(1);return
	check(c.world.entered_configured and c.world.requested_seed==seed and not c.world.restore_requested and c.world.entered_site==chosen and c.world.entered_difficulty=="extreme" and c.world.entered_climate=="harsh","Exact committed seed, site, climate and difficulty captured before _ready")
	var w:=Virtual.new();check(w.configure_virtual(seed,Coordinates.PLAY_SIDE_M,7,Virtual.FLORA_INDUSTRIAL_FIELDS,c.world.entered_climate),"Actual generated new world")
	var p:=Preview.resolve_site(w,c.world.entered_site)
	check(not p.is_empty() and Preview.preference_matches(w.sample(p[0],p[1],0),"forest"),"Actual approved forest site, exact world/region")
	var city:=Workshop.new();check(city.configure(w) and city.camp==null,"Preview never grants citizens or settlement stock")
	check(city.found_camp(p[0],p[1],c.world.entered_difficulty),"Actual camp confirmation using exact requested site")
	var stock:=Camp.opening_supplies("extreme")
	check(city.camp.residents.size()==30 and city.camp.residents.filter(func(r):return r.sex=="male").size()==10 and city.production.available("hazelnut")==stock.hazelnut and city.production.available("rainwater")==stock.rainwater and w.side_length_m==500000,"Actual 30 canonical survivors, finite Extreme food/water and unchanged world")
	c.world.world_return.emit();await process_frame
	c.menu.show_play();await process_frame
	# Restore path must never forward a previous selected preview.
	var file:=FileAccess.open(store.save_path(seed),FileAccess.WRITE);file.store_string("{}");file.close()
	c.menu._load_world(seed)
	check(await wait_for(func():return is_instance_valid(c.world)),"Actual restore request opened")
	if is_instance_valid(c.world):check(c.world.restore_requested and c.world.entered_site.is_empty(),"Restore never overrides saved camp with preview")
	c.free()
	print("WORLD_SETUP_PREVIEW_QA checks=",checks," failures=",failures," regions=2500 world_km=500 local_preview_km=12")
	quit(1 if failures else 0)
