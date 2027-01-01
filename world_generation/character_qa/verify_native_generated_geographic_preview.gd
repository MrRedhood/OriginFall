extends SceneTree
const Generated=preload("res://game/scripts/originai_generated_geographic_binding.gd")
const Fixed=preload("res://game/scripts/originai_local_geographic_binding.gd")
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Planet=preload("res://planet_world.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func wait_verifier(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		await process_frame;OS.delay_msec(4)
		if scene._geo_worker==null:return true
	ck(false,"actual seeded source worker timeout")
	return false
func enter_seeded(controller:Node)->Node:
	controller.menu.show_play();await process_frame
	var button:Button=controller.menu.find_child("SeededNativeSettlementButton",true,false)
	ck(button!=null and not button.disabled,"explicit seeded native mode available")
	if button==null:return null
	button.pressed.emit()
	if not await controller.await_world_instance() or controller.is_loading_world():return null
	return controller.world
func leave(scene:Node,controller:Node)->void:
	scene._request_exit();scene._leave_dialog.confirmed.emit();await process_frame;await process_frame
	ck(controller.world==null and controller.menu.visible,"seeded scene releases exclusive native authority")
func check_scene(scene:Node,seed:String)->void:
	ck(scene.geo_last_result.get("ok",false) and scene.session.is_local_terrain(),"actual seeded native candidate installed")
	if not scene.geo_last_result.get("ok",false):return
	var bind:RefCounted=scene.geographic_binding
	ck(bind.is_bound() and bind.metadata.planet_seed==seed and bind.metadata.native_seed_u64==Generated.native_seed_for(seed),"actual generated source identity matches native")
	ck(bind.metadata.mode=="seeded_local" and bind.metadata.selection_revision==1 and bind.metadata.sample_count==9216 and bind.allowed.size()==9,"bounded generated source identity revision")
	ck(scene.session.last_state.humans==5 and scene.session.last_state.day==0 and scene.rows.size()==5,"exact canonical five founders day zero")
	for id in range(1,6):
		var stats:Dictionary=scene.session.entity_stats(str(id))
		ck(stats.ok and stats.resources.rows.all(func(row):return int(row.native_amount)==0),"founders no invented resource inventory")
	for c in bind.allowed:
		var chunk:Dictionary=scene.session.chunk(c.x,c.y)
		ck(chunk.ok and int(chunk.terrain) in [1,2],"actual native dry class only")
	var home:Dictionary=scene.session.chunk(0,0)
	ck(home.ok and home.terrain==2 and home.capacity[2]=="10000","actual initial Forest native balancing capacity")
	var counter:int=scene.session.chunk_queries
	ck(not scene.session.chunk(2,0).ok and scene.session.chunk_queries==counter,"no native query outside generated patch")
	ck(not scene.focus_native_cell(Vector2i(64,0)),"camera cannot leave actual source")
	var anchor:Dictionary=bind.project(Vector2i.ZERO)
	var east:Dictionary=bind.project(Vector2i(1,0))
	var south:Dictionary=bind.project(Vector2i(0,1))
	ck(anchor.ok and east.ok and south.ok,"actual geodesic native centres")
	var math:=Planet.new()
	ck(absf(math.distance_m(anchor.latitude_radians,anchor.longitude_radians,east.latitude_radians,east.longitude_radians)-100.0)<0.1,"east adjacent centre actual 100 m")
	ck(absf(math.distance_m(anchor.latitude_radians,anchor.longitude_radians,south.latitude_radians,south.longitude_radians)-100.0)<0.1,"south adjacent centre actual 100 m")
	var back:Dictionary=bind.frame.cell_at_center(east.latitude_radians,east.longitude_radians)
	ck(back.ok and back.native_cell==Vector2i(1,0),"actual native/geodesic reverse cell")
	ck(not bind.project(Vector2i(-33,0)).ok,"no geographic projection outside approved mask")
	var state_hash:String=scene.session.last_state.hash
	ck(scene.open_regional_map(),"actual bounded seeded regional map opens")
	for i in 40:
		await process_frame
		if scene.regional_map.view_snapshot().pending==0:break
	var map:Dictionary=scene.regional_map.view_snapshot()
	ck(map.checked.size()==9 and map.cache==9,"actual nine classes on regional map")
	ck(not scene.regional_map.tap_tile(Vector2i(2,2)),"outside map tile remains unknown")
	scene.regional_map.close_map()
	ck(scene.session.refresh_state().hash==state_hash,"map presentation does not mutate authority")

func run()->void:
	ck(Session.local_terrain_available(),"actual ABI schema 1")
	for value in ["42891","-72931","1","-1","9223372036854775807","-9223372036854775808"]:ck(Generated.valid_seed(value),"canonical signed seed "+value)
	for value in ["0","","01","+1","-0"," 1","1 ","1e4","9223372036854775808","-9223372036854775809","../1"]:ck(not Generated.valid_seed(value),"reject malformed or overflowing seed "+value)
	ck(Generated.native_seed_for("42891")!=Generated.native_seed_for("-72931"),"native RNG seed domain distinct")
	ck(Generated.directory_for("42891")!=Generated.directory_for("-72931") and Generated.directory_for("../1").is_empty(),"canonical per-seed folders")
	for value in [{"water":"river","biome":2},{"water":"freshwater lake","biome":2},{"water":"saline lake","biome":14},{"water":"ocean","biome":2},{"water":"none","biome":6},{"water":"none","biome":11}]:ck(Generated._sample_code(value)==-1,"reject unsupported or water sample")
	var stop:=Generated.Cancellation.new();stop.cancel()
	ck(not Generated.generate("42891",stop).ok,"pre-cancelled source no generation")
	# Actual independently generated positive fixture; retain only digest after
	# inspecting real source. The UI worker must independently reproduce it.
	var probe_start:=Time.get_ticks_msec()
	var source:=Generated.generate("42891",Generated.Cancellation.new())
	var probe_ms:=Time.get_ticks_msec()-probe_start
	ck(source.ok,"actual positive sphere source generation")
	if not source.ok:print("POSITIVE_SOURCE_FAIL ",source);quit(1);return
	var positive_digest:String=source.digest
	var positive_meta:=Generated.generated_manifest(source)
	ck(not positive_meta.is_empty() and source.probes<=Generated.MAX_ATLAS_PROBES and source.candidates<=Generated.MAX_CANDIDATES,"actual bounded source manifest generation")
	var actual_planet:Planet=source.planet
	var receipt:Dictionary=source.receipt
	for row in receipt.chunks:
		ck(row.samples.size()==1024 and row.classification in ["Forest","Plains"],"actual full homogeneous native chunk sample")
		for code in row.samples:ck(Generated.dry_class(code)==row.classification,"actual dry classification equality")
	var forged:=source.duplicate(true)
	forged.receipt.chunks[0].samples[0]=16+2
	ck(Generated.generated_manifest(forged).is_empty(),"cannot pass mutated water receipt into binding")
	forged.clear()
	var ocean:Array[float]=[]
	for y in range(120,380,17):
		for x in range(0,1000,37):
			if actual_planet.field(Vector2i(x,y)).ocean>0:
				var p:=actual_planet.center(Vector2i(x,y))
				if actual_planet.sample(p[0],p[1],0).water=="ocean":ocean=p;break
		if not ocean.is_empty():break
	ck(not ocean.is_empty(),"actual generated sphere includes ocean")
	if not ocean.is_empty():
		ck(Generated._candidate(actual_planet,"42891",receipt.native_seed_u64,ocean,Generated.Cancellation.new()).is_empty(),"actual wet anchor cannot create seeded source")
	# Actual freshwater boundary, from existing feature geometry, not invented samples.
	var freshwater:=false
	for lake in actual_planet.features.lakes.slice(0,16):
		if not lake.freshwater or lake.radius_m<9000:continue
		var lo:=0.0;var hi:float=lake.radius_m*2.0
		for i in 28:
			var mid:=(lo+hi)*0.5;var p:=actual_planet.geodesic(lake.lat,lake.lon,mid,0.0)
			if actual_planet.features.lake_edge(actual_planet,p[0],p[1],lake)<1.0:lo=mid
			else:hi=mid
		var wet_point:=actual_planet.geodesic(lake.lat,lake.lon,lo-650.0,0.0)
		var dry_point:=actual_planet.geodesic(lake.lat,lake.lon,hi+650.0,0.0)
		if actual_planet.sample(wet_point[0],wet_point[1],0).water!="freshwater lake" or Generated._sample_code(actual_planet.sample(dry_point[0],dry_point[1],0))<0:continue
		freshwater=true
		ck(Generated._candidate(actual_planet,"42891",receipt.native_seed_u64,dry_point,Generated.Cancellation.new()).is_empty(),"actual freshwater shoreline rejects wet/mixed native source")
		break
	ck(freshwater,"actual freshwater shoreline found in bounded test")
	source.clear();receipt.clear();actual_planet=null
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	# Native option uses the same scrollable touch targets at different landscape sizes.
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	for size_value in [Vector2i(720,480),Vector2i(960,600),Vector2i(1600,720),Vector2i(2400,1080)]:
		root.size=size_value;controller.menu.show_play();await process_frame;await process_frame
		var menu_b:Button=controller.menu.find_child("SeededNativeSettlementButton",true,false)
		ck(menu_b!=null and not menu_b.disabled,"seeded native card at "+str(size_value))
		controller.menu.scroll.ensure_control_visible(menu_b);await process_frame;await process_frame
		ck(controller.menu.scroll.get_global_rect().has_point(menu_b.get_global_rect().get_center()),"seeded button reachable at "+str(size_value))
	var scene:=await enter_seeded(controller)
	ck(scene!=null and scene.name=="NativeGeneratedGeographicPreview" and scene.session.last_state.is_empty(),"new seeded scene no automatic native authority")
	if scene==null:quit(1);return
	scene._seed.text="01";scene._update_buttons()
	ck(scene._new_founders.disabled and scene._seed.editable,"invalid seed input disabled")
	scene._seed.text="42891";scene._update_buttons()
	ck(not scene._new_founders.disabled,"actual valid seed button")
	scene._new_founders.pressed.emit()
	ck(scene._geo_worker!=null and scene.session.last_state.is_empty() and not scene._seed.editable,"one bounded worker, no native world during source generation")
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(scene._cancel_geo and scene._source_cancel.stopped(),"Back cancels seeded source token")
	if not await wait_verifier(scene):quit(1);return
	ck(scene.session.last_state.is_empty() and scene._seed.editable,"cancel leaves editable seed and no authority")
	var started:=Time.get_ticks_msec()
	scene._new_founders.pressed.emit()
	if not await wait_verifier(scene):quit(1);return
	var positive_ms:=Time.get_ticks_msec()-started
	await check_scene(scene,"42891")
	if not scene.geo_last_result.get("ok",false):print("SCENE_SOURCE_FAIL ",scene.geo_last_result);controller.free();quit(1);return
	ck(scene.session.local_terrain_hash==positive_digest and scene.geographic_binding.metadata==positive_meta,"positive actual source reproducible across independent generations")
	ck(not scene._seed.editable and not scene.start_world("-72931").ok,"live native owner locks seed and refuses replacement")
	var path:=Generated.directory_for("42891")
	var partial:Dictionary=scene.session.step(1,1)
	ck(partial.ok and partial.pending_days>0,"actual pending native work")
	var saved:Dictionary=scene.save_world()
	ck(saved.ok and scene.geographic_binding.verify_directory(path) and saved.pending_days>0,"default seeded directory preserves exact native pending checkpoint")
	ck(not scene.save_world(ProjectSettings.globalize_path(Fixed.SAVE_ROOT)).ok and not scene.save_world(ProjectSettings.globalize_path(Fixed.SAVE_ROOT).path_join("wrong")).ok,"cannot save seeded world to fixed source directory or child")
	ck(not scene.save_world(ProjectSettings.globalize_path("user://native_canonical").path_join("wrong")).ok,"cannot seed under planar native root")
	var old_key:String=scene.session.world_key
	var manifest_path:=path.path_join(Fixed.META_FILE)
	var original:=FileAccess.get_file_as_string(manifest_path)
	var m:Dictionary=JSON.parse_string(original)
	m.planet_seed="-72931";m.native_seed_u64=Generated.native_seed_for("-72931")
	var f:=FileAccess.open(manifest_path,FileAccess.WRITE);f.store_string(JSON.stringify(m,"",true,true));f.close()
	ck(not scene.load_world().ok and scene.session.last_state.hash==saved.hash,"wrong seed sidecar rejected before generation")
	# Same seed, syntactically valid forged source identity must regenerate
	# and fail before candidate installation, not silently choose new source.
	m=JSON.parse_string(original);m.source_digest="0".repeat(64)
	f=FileAccess.open(manifest_path,FileAccess.WRITE);f.store_string(JSON.stringify(m,"",true,true));f.close()
	ck(scene.load_world().ok and scene._geo_worker!=null,"same-seed altered digest requires actual validation")
	if not await wait_verifier(scene):quit(1);return
	ck(not scene.geo_last_result.ok and scene.session.world_key==old_key and scene.session.last_state.hash==saved.hash,"actual regenerated source rejects forged digest, previous native owner intact")
	f=FileAccess.open(manifest_path,FileAccess.WRITE);f.store_string(original);f.close()
	started=Time.get_ticks_msec()
	ck(scene.load_world().ok and scene._geo_worker!=null,"load regenerates exact source")
	if not await wait_verifier(scene):quit(1);return
	var restore_ms:=Time.get_ticks_msec()-started
	ck(scene.geo_last_result.ok and scene.session.world_key!=old_key and scene.session.last_state.hash==saved.hash and scene.session.last_state.pending_days==saved.pending_days,"actual regenerated source restores native pending hash with fresh key")
	ck(scene.geographic_binding.metadata==positive_meta and not scene.time_controller.is_advancing(),"source frame and time remain paused on restore")
	var resumed:Dictionary=scene.advance_day(32)
	while resumed.ok and resumed.get("pending_days",0)>0:resumed=scene.advance_day(32)
	ck(resumed.ok and scene.session.last_state.day==1,"pending native day resumes exactly")
	await leave(scene,controller)
	scene=await enter_seeded(controller)
	if scene==null:ck(false,"second real seeded menu launch returned no scene");controller.free();quit(1);return
	scene._seed.text="-72931";scene._update_buttons()
	started=Time.get_ticks_msec()
	scene._new_founders.pressed.emit()
	if not await wait_verifier(scene):quit(1);return
	var negative_ms:=Time.get_ticks_msec()-started
	await check_scene(scene,"-72931")
	if not scene.geo_last_result.get("ok",false):print("NEGATIVE_SOURCE_FAIL ",scene.geo_last_result);controller.free();quit(1);return
	var negative_meta:Dictionary=scene.geographic_binding.metadata.duplicate(true)
	ck(negative_meta.source_digest!=positive_meta.source_digest and negative_meta.atlas_sha256!=positive_meta.atlas_sha256,"distinct signed seeds produce distinct actual atlas and source")
	ck(negative_meta.latitude_prad!=positive_meta.latitude_prad or negative_meta.longitude_prad!=positive_meta.longitude_prad,"distinct seed selects actual different anchor")
	ck(not scene.load_world(path).ok and scene.session.last_state.day==0,"cannot load other seeded owner into active scene")
	var negative_saved:Dictionary=scene.save_world()
	ck(negative_saved.ok and scene.geographic_binding.verify_directory(Generated.directory_for("-72931")),"negative signed seed separate immutable checkpoint")
	var neg_key:String=scene.session.world_key
	started=Time.get_ticks_msec()
	ck(scene.load_world().ok,"negative source restore regenerates actual sphere")
	if not await wait_verifier(scene):quit(1);return
	var negative_restore_ms:=Time.get_ticks_msec()-started
	ck(scene.geo_last_result.ok and scene.session.world_key!=neg_key and scene.session.last_state.hash==negative_saved.hash and scene.geographic_binding.metadata==negative_meta,"negative source exact native and geography replay")
	ck(FileAccess.get_file_as_string(manifest_path)==original,"negative checkpoint does not overwrite positive immutable identity")
	ck(not FileAccess.file_exists(ProjectSettings.globalize_path(Fixed.SAVE_ROOT).path_join(Fixed.META_FILE)),"fixed source untouched")
	await leave(scene,controller)
	ck(is_instance_valid(controller.audio_director) and controller.audio_director.audio_snapshot().music_playing,"Actual return-to-menu soundtrack active before app teardown")
	ck(await controller.audio_director.drain_shutdown(),"Actual native menu teardown drains detached audio-server decoder before controller disposal")
	ck(controller.audio_director.shutdown_drained() and not controller.audio_director.audio_snapshot().music_loaded and controller.audio_director.audio_snapshot().simultaneous==0,"No retained playable audio stream at native controller teardown")
	controller.free();await process_frame;await process_frame
	print("NATIVE_SEEDED_GEOGRAPHIC checks=",checks," failures=",failures," positive_digest=",positive_digest," negative_digest=",negative_meta.source_digest," host_ms=", [probe_ms,positive_ms,restore_ms,negative_ms,negative_restore_ms]," positive_anchor=", [positive_meta.latitude_prad,positive_meta.longitude_prad]," negative_anchor=", [negative_meta.latitude_prad,negative_meta.longitude_prad])
	quit(1 if failures else 0)
