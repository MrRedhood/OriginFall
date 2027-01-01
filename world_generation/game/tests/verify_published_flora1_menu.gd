extends "res://game/tests/verify_async_world_menu.gd"
## Genuine old generated-world file must select legacy revision before any
## rendering/owner materialization, even though new games now use revision2.
const LEGACY_FIXTURE="res://tests/fixtures/flora_revision1_progressed.json"
const LEGACY_SHA="42346b222bc4ca9ab0afefe156467416fbfbda5c2edf43009808196817487623"
const SEED=1234567
func remove_file(path:String)->void:
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func wait_restore_ready(menu,expect_previous_offer:bool)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var w=menu.world
		if w!=null and w.worker==null and w.workshop!=null and w.workshop.ready and w.living.ready_for_life and w.living.focus_job==null and w.workshop_save=="" and not w.chunks.is_empty():
			var status:Dictionary=w.workshop.save_status
			if (expect_previous_offer and status.get("previous_available",false)) or (not expect_previous_offer and status.get("restore_generation")=="current"):return true
		await create_timer(.05).timeout
	return false
func _run()->void:
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	var path:String=menu.storage.save_path(SEED)
	for p in [path,path+".prev",path+".tmp",menu.storage.meta_path(SEED)]:remove_file(p)
	ck(FileAccess.get_sha256(LEGACY_FIXTURE)==LEGACY_SHA,"Genuine frozen pre-revision progressed save bytes")
	ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(LEGACY_FIXTURE),ProjectSettings.globalize_path(path))==OK,"Exact old file in actual save location")
	ck(menu.storage.list_worlds().worlds.any(func(row):return row.seed==SEED and not row.metadata_valid),"Old exact save found without a sidecar")
	_load_saved(menu,SEED)
	ck(await menu.await_world_instance(),"Actual asynchronously selected save scene instantiated")
	if menu.world==null:quit(1);return
	_assert_unmaterialized(menu,"old_flora")
	ck(await wait_restore_ready(menu,false),"Actual old generated world restores through menu")
	if menu.world==null or menu.world.workshop==null:quit(1);return
	var w=menu.world
	w.clock_picker.select(0);w.clock_picker.item_selected.emit(0)
	var end:=Time.get_ticks_msec()+30000
	while w.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
	ck(w.world.flora_revision()==World.FLORA_SUPPLEMENTAL and not w.world.reference_mode,"Old nonreference restore selects revision1 before any life")
	ck(w.workshop.save_status.get("restore_generation")=="current" and w.workshop.construction.current_day()==6 and w.workshop.production.available("oak_log")==220 and w.workshop.production.available("dandelion_leaf")==10 and w.workshop.production.job("BUILDJOB-00000001").status=="running","Actual historical populated stock and pending production restored")
	var supplemental:=false
	for rows in w.chunk_natural.values():
		for row in rows:
			if row.get("supplemental",false):supplemental=true
	ck(supplemental and w.living.ecology.snapshot().version==2,"Published supplemental rows and ecology schema remain present")
	await _save(menu,SEED)
	var committed:Dictionary=Session._read_verified_payload(path)
	ck(committed.code=="payload" and committed.data.schema==5 and int(committed.data.flora_revision)==1 and FileAccess.get_sha256(path+".prev")==LEGACY_SHA,"Old saved generation stays revision1/schema5, original committed bytes retained")
	await _return_home(menu)
	# Damage current generation. Startup must select revision1 from exact previous
	# metadata; the menu must not restore previous silently.
	var f=FileAccess.open(path,FileAccess.WRITE);f.store_string("corrupt-current");f.close()
	_load_saved(menu,SEED)
	ck(await menu.await_world_instance(),"Actual asynchronously selected save scene instantiated")
	if menu.world==null:quit(1);return
	_assert_unmaterialized(menu,"legacy_recovery")
	ck(await wait_restore_ready(menu,true),"Actual menu prepares legacy recovery world")
	if menu.world==null or menu.world.workshop==null:quit(1);return
	w=menu.world;w.clock_picker.select(0);w.clock_picker.item_selected.emit(0)
	end=Time.get_ticks_msec()+30000
	while w.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
	ck(w.world.flora_revision()==1 and w.workshop.save_status.get("previous_available",false) and w.recovery_dialog.visible,"Previous checksum-valid metadata selects revision1; actual explicit recovery prompt remains required")
	ck(w.workshop.production.inventory_snapshot().is_empty(),"Previous generation not automatically installed")
	w.recovery_dialog.confirmed.emit()
	end=Time.get_ticks_msec()+30000
	while w.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
	ck(w.workshop.save_status.get("restore_generation")=="previous" and w.workshop.production.available("oak_log")==220 and w.workshop.production.available("dandelion_leaf")==10 and w.world.flora_revision()==1,"User-selected previous old generation restored under exact revision")
	ck(FileAccess.get_file_as_string(path)=="corrupt-current","Damaged current remains untouched")
	await _return_home(menu)
	for p in [path,path+".prev",path+".tmp",menu.storage.meta_path(SEED)]:remove_file(p)
	menu.queue_free();await process_frame;await process_frame
	print("PUBLISHED_FLORA1_MENU_QA checks=",checks," failures=",failures," timings=",timings)
	quit(1 if failures else 0)
