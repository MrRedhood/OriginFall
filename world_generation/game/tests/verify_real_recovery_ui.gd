extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
var checks:=0
var failures:=0
func check(v:bool,m:String)->void:
	checks+=1
	if not v:failures+=1;push_error(m)
func _initialize()->void:call_deferred("_run")
func _wait_world(c)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		if c.world!=null and c.world.living.ready_for_life and c.world.workshop.ready:return true
		await create_timer(.1).timeout
	return false
func _wait_save(w)->void:
	var end:=Time.get_ticks_msec()+35000
	while w.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
func _run()->void:
	# Isolated QA XDG directory only; never corrupt a user's actual save.
	var c=Controller.instantiate();root.add_child(c);await process_frame
	c._start_world(20261227,false)
	await c.await_world_instance()
	if not await CampStart.place(self,c.world):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	check(await _wait_world(c),"Actual world started")
	if c.world==null:quit(1);return
	var w=c.world
	w.workshop_save="save";await _wait_save(w)
	check(w.workshop.save_status.get("code")=="saved","First actual world save")
	w.workshop_save="save";await _wait_save(w)
	var path:String=c.storage.save_path(20261227)
	check(FileAccess.file_exists(path+".prev"),"Second actual save protects previous")
	var backup_hash:=FileAccess.get_sha256(path+".prev")
	c.world.world_return.emit();await process_frame;await process_frame
	var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string("truncated QA save");f.close()
	var bad_hash:=FileAccess.get_sha256(path)
	c._start_world(20261227,true)
	await c.await_world_instance()
	check(await _wait_world(c),"Actual world launch with damaged save")
	w=c.world;await _wait_save(w)
	check(w.recovery_dialog.visible and w.workshop.save_status.get("previous_available",false),"Explicit previous generation prompt")
	check(FileAccess.get_sha256(path)==bad_hash,"No silent current overwrite")
	w.recovery_dialog.confirmed.emit();await _wait_save(w)
	check(w.workshop.save_status.get("restore_generation")=="previous","Actual previous validated and restored")
	check(FileAccess.get_sha256(path)==bad_hash and FileAccess.get_sha256(path+".prev")==backup_hash,"Both generations remain preserved")
	w._queue_world_save()
	check(w.repair_dialog.visible,"Explicit save recovered confirmation")
	w.repair_dialog.confirmed.emit();await _wait_save(w)
	check(w.workshop.save_status.get("code")=="recovered_saved","Recovered world explicitly replaces current")
	check(FileAccess.file_exists(path+".corrupt."+bad_hash) and FileAccess.get_sha256(path+".corrupt."+bad_hash)==bad_hash,"Exact corrupt bytes quarantined")
	c.world.world_return.emit();await process_frame;await process_frame
	c.queue_free();await process_frame;await process_frame
	print("ACTUAL RECOVERY UI checks=",checks," failures=",failures)
	quit(1 if failures else 0)
