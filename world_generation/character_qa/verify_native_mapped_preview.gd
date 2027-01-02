extends SceneTree
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func wait_verifier(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(4)
		if scene._geo_worker==null:return true
	ck(false,"actual sphere verifier timeout")
	return false
func settle_terrain(scene:Node)->void:
	for i in range(40):
		await process_frame
		if scene.terrain_stream.pending.is_empty() and not scene._camera_view_dirty:break

func run()->void:
	ck(Session.local_terrain_available(),"actual new native source ABI available")
	var receipt:=Binding.approved()
	ck(receipt.ok and receipt.digest==Binding.SOURCE_DIGEST and receipt.allowed.size()==9,"approved exact receipt matches native digest")
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();await process_frame
	var normal:Button=controller.menu.find_child("NativeSettlementButton",true,false)
	var mapped:Button=controller.menu.find_child("MappedNativeSettlementButton",true,false)
	ck(normal!=null and not normal.disabled and mapped!=null and not mapped.disabled,"normal and explicit mapped modes both available")
	mapped.pressed.emit()
	var loaded:bool=await controller.await_world_instance()
	var scene:Node=controller.world
	ck(loaded and not controller.is_loading_world() and scene.name=="NativeMappedPreview" and scene.session.last_state.is_empty(),"separate mapped preview, no native world started automatically")
	if scene==null:quit(1);return
	scene._new_founders.pressed.emit()
	scene.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(scene._geo_worker!=null and scene._cancel_geo,"Back requests cancel of source worker, not world installation")
	if not await wait_verifier(scene):quit(1);return
	ck(scene.session.last_state.is_empty() and not scene._geo_overlay.visible,"cancelled actual worker leaves no native candidate")
	var started_ms:=Time.get_ticks_msec()
	scene._new_founders.pressed.emit()
	ck(scene._geo_worker!=null and scene.session.last_state.is_empty() and scene._geo_overlay.visible,"actual sphere validation before native creation")
	if not await wait_verifier(scene):quit(1);return
	var validation_ms:=Time.get_ticks_msec()-started_ms
	ck(scene.geo_last_result.get("ok",false) and scene.session.is_local_terrain() and scene.session.local_terrain_hash==Binding.SOURCE_DIGEST,"actual native mode installed only after verified source")
	if not scene.geo_last_result.get("ok",false):print("MAPPED_FAIL ",scene.geo_last_result);scene.queue_free();await process_frame;quit(1);return
	ck(scene.session.last_state.day==0 and scene.session.last_state.humans==5 and scene.rows.size()==5,"actual five founders without synthetic population")
	ck(scene.geographic_binding.is_bound() and scene.geographic_binding.frame.descriptor().native_world_key==scene.session.world_key and scene.geographic_binding.metadata.sample_count==9216,"actual geographic frame bound to exclusive native session")
	for i in range(1,6):
		var s:Dictionary=scene.session.entity_stats(str(i))
		ck(s.ok and s.resources.rows.all(func(row):return int(row.native_amount)==0),"actual empty founder inventory")
	var native:Dictionary=scene.session.chunk(0,0)
	ck(native.ok and native.terrain==2 and native.travel_cost==2 and native.capacity[2]=="10000","actual native Forest balancing class, no spherical stock values")
	var state_hash:String=scene.session.last_state.hash
	var counter:int=scene.session.chunk_queries
	ck(not scene.session.chunk(2,0).ok and scene.session.chunk_queries==counter,"outside mapped source never calls native chunk")
	ck(not scene.focus_native_cell(Vector2i(64,0)) and scene.focus_native_cell(Vector2i(63,63)),"camera restricted to approved frame")
	await settle_terrain(scene)
	ck(scene.terrain_nodes.size()<=9 and scene.terrain_stream.failed_queries==0,"terrain streamed only known local chunks")
	for c in scene.terrain_nodes:ck(scene.session.chunk_allowed(c.x,c.y),"actual scoped terrain node")
	ck(scene.open_regional_map(),"explicit bounded local map")
	for i in 40:
		await process_frame
		if scene.regional_map.view_snapshot().pending==0:break
	var map:Dictionary=scene.regional_map.view_snapshot()
	ck(map.checked.size()==9 and map.cache==9 and map.side==5,"nine mapped classes, unqueried context border")
	ck(not scene.regional_map.tap_tile(Vector2i(2,2)),"unknown outside frame not focusable")
	scene.regional_map.close_map()
	ck(scene.session.refresh_state().hash==state_hash,"mapped camera and regional map do not change native hash")
	ck(scene.focus_native_cell(Vector2i.ZERO,true),"return native founders")
	await settle_terrain(scene)
	ck(scene.select_citizen("1"),"real Om selected")
	var offer:Dictionary=scene.suggest_selected(Vector2i(-3,0))
	ck(offer.ok and offer.reply==1,"actual Om accepts mapped neighboring chunk")
	var progress:Dictionary=scene.advance_day(32)
	while progress.ok and progress.get("pending_days",0)>0:progress=scene.advance_day(32)
	ck(progress.ok and scene.session.last_state.day==1,"actual native owner advances one day")
	var om:Dictionary=scene.session.entity_stats("1")
	var cell:=Vector2i(int(om.cell_x),int(om.cell_y))
	ck(cell==Vector2i(-3,0),"actual voluntary movement traversed mapped boundary")
	var point:Dictionary=scene.geographic_binding.project(cell)
	var back:Dictionary=scene.geographic_binding.frame.cell_at_center(point.latitude_radians,point.longitude_radians)
	ck(point.ok and back.ok and back.native_cell==cell,"actual native cell geodesic projection inverse")
	var path:=ProjectSettings.globalize_path("user://mapped_local_qa")
	var pending:Dictionary=scene.session.step(1,1)
	ck(pending.ok and pending.pending_days>0,"actual incomplete native day before mapped save")
	var saved:Dictionary=scene.save_world(path)
	ck(saved.ok and scene.geographic_binding.verify_directory(path) and saved.hash==scene.session.last_state.hash,"source identity sidecar and exact native checkpoint")
	var plain:=Session.new()
	ck(not plain.load_checkpoint(path.path_join("native")).ok and plain.last_state.is_empty(),"ordinary native mode refuses mapped checkpoint")
	ck(not scene.session.save_checkpoint(path.path_join("wrong")).ok and not scene.session._request("save "+path.path_join("wrong")).ok,"ordinary native save method and raw bridge cannot export mapped world")
	ck(not scene.session.load_checkpoint(path.path_join("native")).ok,"mapped session cannot switch to ordinary load mode")
	var wrong:=Session.new()
	ck(not wrong.load_local_checkpoint(path.path_join("native"),"0".repeat(64),receipt.allowed).ok,"native checkpoint rejects wrong source digest")
	var manifest_path:=path.path_join(Binding.META_FILE)
	var original:=FileAccess.get_file_as_string(manifest_path)
	var f:=FileAccess.open(manifest_path,FileAccess.WRITE);f.store_string("{}");f.close()
	var rejected:Dictionary=scene.load_world(path)
	ck(not rejected.ok and scene._geo_worker==null and scene.session.last_state.hash==saved.hash,"mismatched identity refused before native reload")
	f=FileAccess.open(manifest_path,FileAccess.WRITE);f.store_string(original);f.close()
	var old_key:String=scene.session.world_key
	var scheduled:Dictionary=scene.load_world(path)
	ck(scheduled.ok and scene._geo_worker!=null,"restore independently regenerates actual sphere")
	if not await wait_verifier(scene):quit(1);return
	ck(scene.geo_last_result.ok and scene.session.last_state.hash==saved.hash and scene.session.world_key!=old_key,"exact native saved state restored with fresh runtime key")
	ck(scene.geographic_binding.frame.descriptor().native_world_key==scene.session.world_key and scene.geographic_binding.verify_directory(path),"restored runtime frame and immutable source identity match")
	ck(scene.session.last_state.pending_days==saved.pending_days and saved.pending_days>0 and not scene.time_controller.is_advancing(),"native pending work restored paused without skipping time")
	var resumed:Dictionary=scene.advance_day(32)
	while resumed.ok and resumed.get("pending_days",0)>0:resumed=scene.advance_day(32)
	ck(resumed.ok and scene.session.last_state.day==2,"actual pending native work completed")
	# Back to menu then existing planar scene remains separate and works.
	scene._request_exit();scene._leave_dialog.custom_action.emit("save_leave");await process_frame;await process_frame
	ck(FileAccess.file_exists(ProjectSettings.globalize_path(Binding.SAVE_ROOT).path_join(Binding.META_FILE)) and not FileAccess.file_exists(ProjectSettings.globalize_path("user://native_canonical").path_join(Binding.META_FILE)),"Save & leave writes only dedicated mapped checkpoint")
	ck(controller.world==null and controller.menu.visible,"mapped scene safely releases owner")
	controller.menu.show_play();await process_frame
	controller.menu.find_child("NativeSettlementButton",true,false).pressed.emit()
	var planar_loaded:bool=await controller.await_world_instance()
	var planar:Node=controller.world
	ck(planar_loaded and not controller.is_loading_world() and planar.start_world("20261227").ok and not planar.session.is_local_terrain(),"ordinary procedural native mode unchanged")
	if not planar_loaded:controller.free();quit(1);return
	ck(planar.session.chunk(0,0).terrain==1,"ordinary native origin Plains remains")
	ck(not planar.session.load_local_checkpoint(path.path_join("native"),receipt.digest,receipt.allowed).ok,"ordinary active session cannot switch to mapped mode")
	planar._request_exit()
	ck(planar._leave_dialog.visible,"Actual planar menu return confirmation")
	planar._leave_dialog.confirmed.emit()
	await process_frame;await process_frame
	ck(controller.world==null and controller.menu.visible and not is_instance_valid(planar),"Actual planar scene retired before controller teardown")
	ck(await controller.audio_director.drain_shutdown(),"Actual mapped fixture releases detached audio decoder")
	ck(controller.audio_director.shutdown_drained() and controller.audio_director.audio_snapshot().simultaneous==0,"No retained playable audio owner")
	controller.free();await process_frame;await process_frame
	print("NATIVE_MAPPED_PREVIEW checks=",checks," failures=",failures," initial_verify_ms=",validation_ms," cell=",cell)
	quit(1 if failures else 0)
