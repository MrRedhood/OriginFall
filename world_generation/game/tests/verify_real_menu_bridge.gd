extends SceneTree
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
var checked:=0
var failed:=0
func check(ok:bool,label:String)->void:
	checked+=1
	if not ok:failed+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func _wait_world(controller)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		if controller.world!=null and controller.world.living!=null and controller.world.living.ready_for_life and controller.world.workshop.ready:return true
		await create_timer(.1).timeout
	return false
func _run()->void:
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	check(menu.menu.visible and menu.world==null,"Actual entry point begins at home")
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed_input:LineEdit=menu.menu.find_child("WorldSeed",true,false)
	seed_input.text="20261227";seed_input.text_changed.emit(seed_input.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	if not await CampStart.place(self,menu.world):
		push_error("Start New must accept the campfire before gameplay");quit(1);return
	check(await _wait_world(menu),"Actual Play / Start New launches seeded world")
	if menu.world==null:quit(1);return
	check(not menu.menu.visible and menu.world.menu_managed and not menu.world.new_button.visible,"World and menu separation")
	menu.world.workshop_save="save"
	var end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<end and menu.world.workshop_save!="":await create_timer(.1).timeout
	check(FileAccess.file_exists(menu.storage.save_path(20261227)),"Actual combined save")
	var list:Dictionary=menu.storage.list_worlds()
	check(list.worlds.size()==1 and list.worlds[0].seed==20261227 and list.worlds[0].metadata_valid,"Save success signal writes validated menu sidecar")
	menu.world.world_return.emit();await process_frame;await process_frame
	check(menu.world==null and menu.menu.visible,"Actual world returns to home")
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var load_button=menu.menu.find_child("LoadSeed_20261227",true,false)
	check(load_button!=null,"Actual saved world listed")
	if load_button!=null:load_button.pressed.emit()
	await menu.await_world_instance()
	check(await _wait_world(menu),"Load world launches exact seed")
	end=Time.get_ticks_msec()+25000
	while menu.world!=null and menu.world.workshop_save!="" and Time.get_ticks_msec()<end:await create_timer(.1).timeout
	check(menu.world!=null and menu.world.world.world_seed==20261227 and menu.world.living.message=="World restored","Actual combined state restored")
	if menu.world!=null:menu.world.world_return.emit()
	await process_frame;await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.storage.save_path(20261227)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.storage.meta_path(20261227)))
	menu.queue_free();await process_frame;await process_frame
	print("REAL MENU BRIDGE checks=",checked," failed=",failed)
	quit(1 if failed else 0)
