extends SceneTree
const Menu=preload("res://game/ui/main_menu.tscn")
const Storage=preload("res://game/ui/menu_storage.gd")
var checks:=0
var fail:=0
var launches:Array=[]
var native_launches:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:fail+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func rect_contains(outer:Rect2,inner:Rect2)->bool:
	return outer.encloses(inner) or (outer.grow(1.0).encloses(inner))
func click(c:Control,changed:Callable)->void:
	var point:=c.get_global_rect().get_center()
	var touch:=InputEventScreenTouch.new();touch.index=0;touch.position=point;touch.pressed=true
	Input.parse_input_event(touch);touch=InputEventScreenTouch.new();touch.index=0;touch.position=point;touch.pressed=false
	Input.parse_input_event(touch)
	await frames()
	if changed.call():return
	# Headless Android-emulated mouse dispatch path, not synthetic signal.
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT;event.position=point;event.global_position=point;event.pressed=pressed
		Input.parse_input_event(event)
	await frames()
func button(menu:Control,name:String)->Button:
	return menu.find_child(name,true,false) as Button
func center_visible(menu:Control,c:Control)->bool:
	var pos:=c.get_global_rect().get_center()
	if not Rect2(Vector2.ZERO,menu.size).has_point(pos):return false
	if menu.scroll.is_ancestor_of(c):return menu.scroll.get_global_rect().has_point(pos)
	return true
func expose(menu:Control,c:Control)->void:
	menu.scroll.ensure_control_visible(c)
	await frames()
func write_small(path:String,content:String)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(content);f.close()
func run()->void:
	Input.use_accumulated_input=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor=1.0 # Explicit pixel-identical fixture, independent of default UI density.
	var base:="user://premium_menu_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var store:=Storage.new(base)
	write_small(store.save_path(51),"{}");store.save_metadata(51,12)
	write_small(store.previous_save_path(-52),"nonempty previous candidate")
	for text_scale in [1.0,1.25,1.5]:
		ck(store.write_settings({"schema":2,"master_volume":0.75,"menu_scale":text_scale,"graphics":{"schema":1,"profile":"balanced","fps_cap":60}}),"fixture preferences")
		var menu:Control=Menu.instantiate();menu.storage=store;root.add_child(menu)
		menu.start_requested.connect(func(seed:int,restore:bool):launches.append([seed,restore]))
		menu.native_requested.connect(func():native_launches+=1)
		for size_value in [Vector2i(720,480),Vector2i(960,600),Vector2i(1280,720),Vector2i(1600,720),Vector2i(2400,1080)]:
			root.size=size_value;menu.show_home();await frames()
			var title:=str(size_value)+" @ "+str(text_scale)
			var play:=button(menu,"PlayButton")
			var setting:=button(menu,"SettingsButton")
			var exit_b:=button(menu,"ExitButton")
			ck(center_visible(menu,play),"Play above fold "+title)
			ck(play.size.y>=60 and setting.size.y>=60 and exit_b.size.y>=60,"touch size "+title)
			ck(not play.get_global_rect().intersects(setting.get_global_rect()),"home actions do not overlap "+title)
			ck(center_visible(menu,setting) and button(menu,"ContinueButton").size.y>=60 and not button(menu,"ContinueButton").disabled,"Actual new home buttons and latest save accessible "+title)
			ck(menu._home_actions.get_index()==0 and center_visible(menu,button(menu,"ContinueButton")),"Actual left menu stack retains Continue above fold "+title)
			var resume_before:=launches.size()
			var latest_seed:int=int(store.list_worlds().worlds[0].seed)
			await click(button(menu,"ContinueButton"),func():return launches.size()>resume_before)
			ck(launches.size()==resume_before+1 and launches.back()==[latest_seed,true],"Physical Continue restores exact latest save "+title)
			await click(play,func():return menu.page==menu.Page.PLAY)
			ck(menu.page==menu.Page.PLAY,"actual Play touch "+title)
			if menu.page!=menu.Page.PLAY:menu.show_play();await frames()
			var seed:LineEdit=menu.seed_editor
			var start:=button(menu,"StartNewButton")
			var native:=button(menu,"NativeSettlementButton")
			var back:=button(menu,"BackButton")
			ck(center_visible(menu,back) and rect_contains(Rect2(Vector2.ZERO,menu.size),menu._nav.get_global_rect()),"fixed back visible "+title)
			ck(seed.size.y>=60 and start.size.y>=60 and native.size.y>=60,"seed and modes touch-sized "+title)
			if text_scale==1.0:
				ck(center_visible(menu,seed) and center_visible(menu,start),"seed/start available to existing Android coordinate probe "+title)
				if size_value.x>=960:ck(center_visible(menu,native),"native launch available to Android coordinate probe "+title)
			ck(native.disabled!=ClassDB.class_exists("OriginAICanonicalWorld"),"native availability actual class "+title)
			var before:=launches.size()
			seed.text="0";seed.text_changed.emit(seed.text);ck(start.disabled,"invalid exact seed disabled "+title)
			seed.text="-9223372036854775808";seed.text_changed.emit(seed.text)
			ck(not start.disabled,"minimum exact seed accepted "+title)
			seed.text="51";seed.text_changed.emit(seed.text)
			await expose(menu,start);await click(start,func():return menu.status.text.contains("already has"))
			ck(launches.size()==before and menu.status.text.contains("already has"),"existing seed not overwritten "+title)
			ck(center_visible(menu,menu.status),"sticky seed feedback "+title)
			seed.text="-173";seed.text_changed.emit(seed.text)
			await expose(menu,start);await click(start,func():return launches.size()>before)
			ck(launches.size()==before+1 and launches.back()==[-173,false],"actual Start New exact seed "+title)
			if not native.disabled:
				var native_before:=native_launches
				await expose(menu,native);await click(native,func():return native_launches>native_before)
				ck(native_launches==native_before+1 and launches.size()==before+1,"separate native mode touch "+title)
			var load:=button(menu,"LoadSeed_-52")
			await expose(menu,load);await click(load,func():return launches.size()>before+1)
			ck(launches.size()==before+2 and launches.back()==[-52,true],"previous-generation exact load signal "+title)
			ck(center_visible(menu,back),"back remains visible after long scrolling "+title)
			await click(back,func():return menu.page==menu.Page.HOME)
			ck(menu.page==menu.Page.HOME,"actual Back from worlds "+title)
			var settings_button:=button(menu,"SettingsButton")
			await expose(menu,settings_button);await click(settings_button,func():return menu.page==menu.Page.SETTINGS)
			ck(menu.page==menu.Page.SETTINGS,"actual Settings touch "+title)
			if menu.page!=menu.Page.SETTINGS:menu.show_settings();await frames()
			for audio_name in ["MasterVolume","MusicVolume","SfxVolume","MasterMute","MusicMute","SfxMute"]:
				var audio_control:=menu.find_child(audio_name,true,false) as Control
				ck(audio_control!=null,"Actual audio setting "+audio_name+" "+title)
				if audio_control!=null:
					ck(audio_control.size.y>=60,"Audio touch control "+audio_name+" "+title)
			var mute_toggle:=menu.find_child("MusicMute",true,false) as CheckButton
			if mute_toggle!=null:
				await expose(menu,mute_toggle)
				var was_muted:=mute_toggle.button_pressed
				await click(mute_toggle,func():return mute_toggle.button_pressed!=was_muted)
				ck(mute_toggle.button_pressed!=was_muted and bool(menu.pending_settings.music_muted)==mute_toggle.button_pressed,"Actual physical music mute touch "+title)
			var save:=button(menu,"SavePreferencesButton")
			menu.scroll.scroll_vertical=100000;await frames()
			ck(center_visible(menu,save) and save.size.y>=60,"sticky touch save at end of page "+title)
			ck(rect_contains(Rect2(Vector2.ZERO,menu.size),menu._footer.get_global_rect()),"footer within actual viewport "+title)
			var speed_before:=Engine.time_scale
			await click(save,func():return menu.status.text.begins_with("Preferences saved"))
			ck(menu.status.text.begins_with("Preferences saved") and Engine.time_scale==speed_before,"actual save preserves simulation clock "+title)
			var settings_back:=button(menu,"BackButton")
			await click(settings_back,func():return menu.page==menu.Page.HOME)
			ck(menu.page==menu.Page.HOME,"Back from settings "+title)
		menu.queue_free();await frames()
	print("PREMIUM MOBILE MENU checks=",checks," failures=",fail," native_requests=",native_launches," independent_requests=",launches.size())
	quit(1 if fail else 0)
