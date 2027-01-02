extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const World=preload("res://planet_world.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Session=preload("res://game/scripts/independent_session.gd")
var checks:=0
var failures:=0
var timings:Dictionary={}
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _launch_new(menu,seed:int)->int:
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var input:LineEdit=menu.menu.find_child("WorldSeed",true,false)
	input.text=str(seed);input.text_changed.emit(input.text)
	var started:=Time.get_ticks_usec()
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	return Time.get_ticks_usec()-started
func _assert_unmaterialized(menu,label:String)->void:
	var w=menu.world
	ck(w!=null and w.worker!=null,label+" selected worker exists")
	ck(w.world.atlas.is_empty() and w.workshop==null and w.living.ecology==null and w.chunks.is_empty() and w.needed_cells.is_empty() and w.virtual_horizon==null and w.virtual_regions==null,label+" zero temporary geography, stock, life or chunks")
	ck(w.map.texture==null and not w.map.visible,label+" no false map texture")
	var before_target:Vector3=w.target
	var before_zoom:float=w.zoom
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_WHEEL_UP;event.pressed=true
	w._unhandled_input(event)
	ck(w.target==before_target and w.zoom==before_zoom and w.needed_cells.is_empty() and w.living.ecology==null,label+" actual camera input guarded")
	w._toggle_map()
	ck(not w.map_open and not w.map.visible,label+" world map cannot open before real geography")
func _wait_world(menu,seed:int,label:String)->bool:
	var t:=Time.get_ticks_usec()
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var w=menu.world
		if w!=null and w.worker==null and w.world.world_seed==seed and not w.world.atlas.is_empty() and w.workshop!=null and w.workshop.ready and w.living.ready_for_life and w.living.world==w.world and w.chunks.size()==25 and w.virtual_horizon!=null and w.virtual_horizon.resident.size()==36 and w.virtual_horizon.pending.is_empty() and w.decoration_queue.is_empty() and w.pack_requests.is_empty() and w.pack_failures.is_empty() and w.living.placed_animals>0:
			timings[label]=(Time.get_ticks_usec()-t)/1000.0
			return true
		await create_timer(.05).timeout
	timings[label]=-1
	return false
func _return_home(menu)->void:
	var w=menu.world
	if w!=null:
		w.menu_button.pressed.emit()
		await process_frame
		if w.leave_dialog.visible:w.leave_dialog.confirmed.emit()
		await process_frame;await process_frame
	ck(menu.world==null and menu.menu.visible,"actual world return to Home")
func _save(menu,seed:int)->void:
	var w=menu.world
	w.clock_picker.select(0);w.clock_picker.item_selected.emit(0)
	w._queue_world_save()
	var end:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<end and (w.workshop_save!="" or not FileAccess.file_exists(menu.storage.save_path(seed))):await create_timer(.1).timeout
	ck(FileAccess.file_exists(menu.storage.save_path(seed)) and w.workshop_save=="","actual combined save for exact seed")
	var worlds:Dictionary=menu.storage.list_worlds()
	ck(worlds.worlds.any(func(row):return row.seed==seed and row.metadata_valid),"actual saved-world metadata lists exact seed")
func _load_saved(menu,seed:int)->void:
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var load_button=menu.menu.find_child("LoadSeed_"+str(seed),true,false)
	ck(load_button is Button,"actual saved world UI entry")
	if load_button is Button:load_button.pressed.emit()
func _run()->void:
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	for seed in [20261227,1234567]:
		var label:="ref" if seed==20261227 else "random"
		timings[label+"_start_block_us"]=_launch_new(menu,seed)
		ck(await menu.await_world_instance(),"Actual async new world instance: "+label)
		if menu.world==null:quit(1);return
		_assert_unmaterialized(menu,label)
		ck(await _wait_world(menu,seed,label+"_ready_ms"),label+" actual chunks/life/workshop ready")
		if menu.world==null or menu.world.worker!=null or menu.world.workshop==null:quit(1);return
		var w=menu.world
		ck(w.world is Virtual and not w.world.reference_mode and w.world.side_length_m==Coordinates.PLAY_SIDE_M and w.world.virtual_contract()==Coordinates.PLAY_CONTRACT and w.world.atlas_hash()==Virtual.atlas_identity(seed,Coordinates.PLAY_SIDE_M),label+" exact new virtual geography, including same numeric reference seed")
		ck(w.virtual_horizon.requested.size()==36 and w.virtual_horizon.render_window_km==12 and w.virtual_horizon.resident.size()==36,label+" actual 12km coarse window plus 25 detail chunks")
		var expected_flora:int=World.FLORA_INDUSTRIAL_FIELDS
		ck(w.world.flora_revision()==expected_flora,label+" actual new-world selected explicit flora revision before life")
		ck(w.world.world_seed==seed and w.living.ecology.world==w.world,label+" selected world and ecology own same actual seed")
		ck(w.workshop.production.inventory_snapshot().is_empty(),label+" no free reference or fixture stock")
		if not await CampStart.place(self,menu.world):
			push_error("Start New must accept the campfire before gameplay");quit(1);return
		ck(w.map.texture!=null and w.map.texture.get_size()==Vector2(256,256) and w.living.ecology.entities.size()>0 and w.living.plants.plants.size()>0,label+" actual square map/entities and plants")
		var atlas_hash:String=w.world.atlas_hash()
		var env_hash:String=w.world.environment_hash()
		# Build exact virtual geography independently, proving async transfer
		# did not alter any seed content. Legacy sphere parity remains covered
		# by verify_prepared_world_map and real recovery UI fixtures.
		var expected=Virtual.new()
		var expected_ok:bool=expected.configure_virtual(seed,Coordinates.PLAY_SIDE_M,7,expected_flora)
		ck(expected_ok and expected.atlas_hash()==atlas_hash and expected.environment_hash()==env_hash,label+" deterministic virtual geography parity")
		var image_hash:=HashingContext.new()
		image_hash.start(HashingContext.HASH_SHA256);image_hash.update(expected.environment_map_image().get_data())
		ck(image_hash.finish().hex_encode()==w.prepared_map_sha256,label+" deterministic actual worker square texture parity")
		expected=null
		await _save(menu,seed)
		var saved:Dictionary=Session._read_verified_payload(menu.storage.save_path(seed))
		ck(saved.code=="payload" and saved.data.schema==Session.SUPPLEMENTAL_SCHEMA and World.saved_flora_revision(saved.data,seed)==expected_flora,label+" combined world schema and pinned flora metadata")
		if saved.code=="payload":
			ck(not Coordinates.to_meters(saved.data.view.virtual_position,Coordinates.PLAY_SIDE_M).is_empty() and saved.data.view.virtual_region_state.seed==str(seed) and saved.data.view.virtual_region_state.schema==3 and saved.data.view.virtual_region_state.region_count==Coordinates.PLAY_REGION_COUNT,label+" actual canonical world tuple and sparse regional checkpoint")
		await _return_home(menu)
		_load_saved(menu,seed)
		ck(await menu.await_world_instance(),"Actual async saved world instance: "+label)
		if menu.world==null:quit(1);return
		_assert_unmaterialized(menu,label+"_reload")
		ck(await _wait_world(menu,seed,label+"_reload_ready_ms"),label+" reload real chosen seed")
		if menu.world==null or menu.world.workshop==null:quit(1);return
		var reload=menu.world
		ck(reload.camp_picker==null,label+" reload skips the placement step")
		var end:=Time.get_ticks_msec()+30000
		while reload.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
		ck(reload.workshop.camp!=null and reload.workshop.camp.residents.size()==30,label+" restored settlement")
		ck(reload.world is Virtual and reload.world.side_length_m==Coordinates.PLAY_SIDE_M and reload.virtual_regions.region_count==Coordinates.PLAY_REGION_COUNT and reload.world.atlas_hash()==atlas_hash and reload.world.environment_hash()==env_hash,label+" restore preserves exact virtual seed geography")
		ck(reload.world.flora_revision()==expected_flora,label+" startup restore selects saved flora revision before life/geometry")
		ck(reload.living.message=="World restored" or reload.workshop.save_status.get("restore_generation")=="current",label+" actual combined saved world restored")
		await _return_home(menu)
	menu.queue_free();await process_frame;await process_frame
	print("ASYNC_WORLD_MENU checks=",checks," failed=",failures," timings=",JSON.stringify(timings))
	quit(1 if failures else 0)
