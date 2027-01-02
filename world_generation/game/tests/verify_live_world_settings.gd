extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func frames(count:int=4)->void:
	for i in count:await process_frame
func click(control:Control)->void:
	var p:=Geometry.point(control,control.size*.5)
	var move:=InputEventMouseMotion.new();move.position=p;move.global_position=p;root.push_input(move,false)
	if str(control.name) in ["BackButton","SavePreferencesButton"]:print("POINTER EVIDENCE ",control.name," p=",p," root=",root.size," hovered=",root.gui_get_hovered_control()," visible=",control.is_visible_in_tree()," rect=",control.size)
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.position=p;event.global_position=p;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
		root.push_input(event,false)
	await frames()
class StubWorld extends Node:
	signal world_return
	signal world_settings_requested
	var selected_speed:=3.0
	var held:=false
	var graphics:Dictionary={}
	var seed:=0
	func set_requested_world(id:int,_restore:bool)->void:seed=id
	func begin_world_settings()->bool:
		held=true;return true
	func end_world_settings()->void:held=false
	func set_graphics_preferences(value:Dictionary)->void:graphics=value.duplicate(true)
func run()->void:
	root.size=Vector2i(640,320) if "--compact" in OS.get_cmdline_user_args() else Vector2i(960,540)
	var c=Controller.instantiate()
	if "--stub" in OS.get_cmdline_user_args():
		var w:=StubWorld.new();var packed:=PackedScene.new();packed.pack(w);w.free();c.world_scene=packed
		root.add_child(c);await frames()
		c._start_world(20270102,false);await frames()
		var actual=c.world
		ck(actual!=null and actual.seed==20270102,"Injected controller uses correct world")
		if actual==null:quit(1);return
		actual.world_settings_requested.emit();await frames()
		ck(c.menu.visible and actual.held and actual.selected_speed==3.0,"Controller reuses in-game settings with same selected speed")
		ck(c.menu._world_settings and not c.menu._scenic_display._active,"No menu scene activated during game")
		var original:float=float(c.menu.settings.master_volume)
		c.menu.find_child("MasterVolume",true,false).value=0.2
		ck(float(c.menu.settings.master_volume)==original,"Unsaved preference remains pending")
		# Use paired real-style wheel events; unpaired synthetic presses can
		# retain GUI button capture and are not an actual pointer gesture.
		for down in [true,false]:
			var wheel:=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_UP;wheel.pressed=down;wheel.position=Vector2(root.size.x-20,20);root.push_input(wheel,false)
		await frames()
		await click(c.menu.find_child("BackButton",true,false))
		ck(not c.menu.visible and not actual.held and c.world==actual and float(c.menu.settings.master_volume)==original,"Physical Back discards, resumes same owner")
		actual.world_settings_requested.emit();await frames()
		c.menu.find_child("MasterVolume",true,false).value=0.3
		var quality=c.menu.find_child("GraphicsPreferences",true,false)
		quality._profile_selected(0)
		await click(c.menu.find_child("SavePreferencesButton",true,false))
		ck(is_equal_approx(float(c.storage.read_settings().master_volume),0.3) and actual.graphics.profile==Profiles.PROFILE_ORDER[0],"Physical Save persists audio and sends graphics to active world")
		ck(c.menu.visible and actual.held and c.audio_director.audio_snapshot().mode=="game","Saving preserves overlay and gameplay soundtrack")
		c.menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(not c.menu.visible and not actual.held and actual.selected_speed==3.0,"Android Back resumes original speed")
		actual.world_return.emit();await frames()
		ck(c.menu.visible and c.world==null and c.menu.page==c.menu.Page.HOME and c.audio_director.audio_snapshot().mode=="menu","Normal return still displays main menu")
	else:
		root.add_child(c);await frames()
		c.menu.settings.graphics={"schema":1,"profile":"low","fps_cap":35}
		c.menu.find_child("PlayButton",true,false).pressed.emit()
		var seed:LineEdit=c.menu.find_child("WorldSeed",true,false)
		seed.text="20261227";seed.text_changed.emit(seed.text)
		c.menu.find_child("StartNewButton",true,false).pressed.emit()
		ck(await c.await_world_instance(),"Actual world launched")
		if c.world==null:quit(1);return
		var w=c.world
		ck(await CampStart.place(self,w),"Actual world camp confirmed")
		var deadline:=Time.get_ticks_msec()+120000
		while Time.get_ticks_msec()<deadline and (c.is_loading_world() or w._startup_calendar_held or not w.living.ready_for_life or w.workshop==null or not w.workshop.ready):await create_timer(.05).timeout
		ck(not c.is_loading_world() and w.workshop.ready and w.workshop.living_population()==30,"Actual ready settlement and 30 citizens")
		w.living.game_speed=3.0
		var hud=w.hud_layout
		await click(hud._city_menu_toggle)
		ck(hud._city_menu_panel.visible and hud._city_menu_tiles["Settings"].is_visible_in_tree(),"Settings tile in actual hamburger")
		await click(hud._city_menu_tiles["Settings"])
		ck(c.menu.visible and c.menu._world_settings and w._world_settings_open and c.world==w and not w.ui_root.visible,"Actual tile opens shared settings over same world")
		ck(w.living.game_speed==3.0 and w.living.effective_speed()==0.0 and not w.is_processing_input() and not w.is_processing_unhandled_input(),"Actual clock hold preserves selected speed and blocks raw input")
		var state:String=JSON.stringify(w.workshop.production.snapshot(),"",true,true).sha256_text()
		var tick:int=w.living.ecology.tick
		var credit:float=w.living.city_calendar_credit
		var previous:float=float(c.menu.settings.master_volume)
		var pos:Vector3=w.target
		var zoom:float=w.zoom
		c.menu.find_child("MasterVolume",true,false).value=0.25
		await create_timer(.4).timeout
		ck(w.living.ecology.tick==tick and w.living.city_calendar_credit==credit and JSON.stringify(w.workshop.production.snapshot(),"",true,true).sha256_text()==state,"No calendar or stock mutation while settings open")
		for down in [true,false]:
			var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_WHEEL_UP;event.pressed=down;event.position=Vector2(940,20);root.push_input(event,false)
		await frames()
		ck(w.target==pos and w.zoom==zoom,"Settings absorbs camera input")
		ck(c.audio_director.audio_snapshot().mode=="game" and not c.menu._scenic_display._active,"Gameplay audio remains; no cinematic scene")
		await click(c.menu.find_child("BackButton",true,false))
		print("BACK EVIDENCE ",[c.menu.visible,w.ui_root.visible,w.living.effective_speed(),w.is_processing_unhandled_input(),c.menu.settings.master_volume,previous,w._settings_input_flags])
		ck(not c.menu.visible and w.ui_root.visible and w.living.effective_speed()==3.0 and w.is_processing_unhandled_input() and float(c.menu.settings.master_volume)==previous,"Back resumes speed and discards draft")
		await click(hud._city_menu_toggle);await click(hud._city_menu_tiles["Settings"])
		c.menu.find_child("MasterVolume",true,false).value=0.35
		var quality=c.menu.find_child("GraphicsPreferences",true,false);quality._fps_selected(2)
		await click(c.menu.find_child("SavePreferencesButton",true,false))
		print("SAVE EVIDENCE ",[c.storage.read_settings().master_volume,w.graphics_requested,Engine.max_fps,c.menu.pending_settings,c.menu.status.text])
		ck(is_equal_approx(float(c.storage.read_settings().master_volume),.35) and int(w.graphics_requested.fps_cap)==Profiles.FPS_CAPS[2] and Engine.max_fps==Profiles.FPS_CAPS[2],"Actual Save updates live graphics and persists audio")
		ck(w._world_settings_open and w.living.effective_speed()==0.0,"Save stays in overlay")
		c.menu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);w.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);await frames()
		ck(not c.menu.visible and c.world==w and not w.leave_dialog.visible and w.living.effective_speed()==3.0,"Android Back closes only settings, never exits game")
		w.living.game_speed=0.0
		await click(hud._city_menu_toggle);await click(hud._city_menu_tiles["Settings"])
		await click(c.menu.find_child("BackButton",true,false))
		ck(w.living.effective_speed()==0.0,"Previously paused speed remains paused")
		w.world_return.emit();await frames()
		ck(c.world==null and c.menu.visible and c.audio_director.audio_snapshot().mode=="menu","Normal main menu and soundtrack remain reachable")
	if is_instance_valid(c.audio_director):await c.audio_director.drain_shutdown()
	c.free();await frames()
	print("LIVE_WORLD_SETTINGS_QA checks=",checks," failures=",failures," stub=","--stub" in OS.get_cmdline_user_args())
	quit(1 if failures else 0)
