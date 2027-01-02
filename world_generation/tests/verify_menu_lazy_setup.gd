extends SceneTree
## Unlike the full geography fixture, this script intentionally never
## preloads terrain/survey dependencies; cold Home must not do so either.
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Store=preload("res://game/ui/menu_storage.gd")
const PANEL="res://game/ui/world_setup_panel.gd"
const PREVIEW="res://game/scripts/world_setup_preview.gd"
const WORLD="res://game/scripts/virtual_world.gd"
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(n:int=4)->void:
	for i in n:await process_frame
func run()->void:
	root.size=Vector2i(640,320)
	var directory:="user://menu_lazy_setup_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
	var start:=Time.get_ticks_usec()
	var c=Controller.instantiate();c.storage=Store.new(directory);root.add_child(c)
	if "--destroy" in OS.get_cmdline_user_args():
		c.menu.show_play();c.menu.show_map_setup()
		await process_frame
		ck(c.menu._setup_request_started and c.world==null,"Actual cold script request began without world")
		c.free();await frames(6)
		print("MENU_LAZY_SETUP_DESTRUCTION_QA checks=",checks," failures=",failures)
		quit(1 if failures else 0);return
	await frames()
	ck(c.menu.visible and c.menu.find_child("PlayButton",true,false)!=null and c.world==null,"Home controls visible without world")
	ck(not ResourceLoader.has_cached(PANEL) and not ResourceLoader.has_cached(PREVIEW) and not ResourceLoader.has_cached(WORLD),"Home does not preload actual geographic survey graph")
	c.menu.show_play();await frames()
	ck(not ResourceLoader.has_cached(PREVIEW),"World selection and Quick Start remain lightweight")
	c.menu.seed_editor.text="202701020192";c.menu.seed_editor.text_changed.emit(c.menu.seed_editor.text)
	c.menu.difficulty_picker.select(2);c.menu.difficulty_picker.item_selected.emit(2)
	c.menu.climate_picker.select(2);c.menu.climate_picker.item_selected.emit(2)
	c.menu.show_map_setup()
	var launch:Button=c.menu.find_child("StartPreparedWorld",true,false)
	ck(c.menu.page==c.menu.Page.SETUP and launch!=null and launch.disabled and c.menu.find_child("WorldSetupPanel",true,false)==null and c.world==null,"Cold setup explicitly waits for actual module")
	c.menu.show_play()
	ck(c.menu.seed_editor.text=="202701020192" and c.menu.requested_difficulty()=="hard" and c.menu.requested_climate()=="harsh","Back cancels pending installation and preserves exact draft")
	await frames()
	ck(c.world==null and c.menu.page==c.menu.Page.PLAY and c.menu.find_child("WorldSetupPanel",true,false)==null and not ResourceLoader.has_cached(PREVIEW),"Canceled deferred setup does not secretly construct panel or load geography")
	c.menu.show_map_setup()
	var deadline:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline and c.menu.find_child("WorldSetupPanel",true,false)==null:
		await process_frame
	var setup=c.menu.find_child("WorldSetupPanel",true,false)
	ck(setup!=null and ResourceLoader.has_cached(PREVIEW) and ResourceLoader.has_cached(WORLD),"Actual survey code exists only after explicit setup action")
	if setup==null:c.free();quit(1);return
	ck(setup.seed_field.text=="202701020192" and setup.difficulty()=="hard" and setup.climate()=="harsh" and not setup.ready_to_launch() and c.menu.find_child("StartPreparedWorld",true,false).disabled,"Exact pending draft installed; no fabricated ready site")
	c.menu.show_play();await frames()
	ck(c.menu.page==c.menu.Page.PLAY and c.world==null and c.menu.seed_editor.text=="202701020192","Existing return-to-world-selection remains intact")
	if is_instance_valid(c.audio_director):await c.audio_director.drain_shutdown()
	c.queue_free();await frames()
	print("MENU_LAZY_SETUP_QA checks=",checks," failures=",failures," elapsed_usec=",Time.get_ticks_usec()-start)
	quit(1 if failures else 0)
