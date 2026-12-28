extends SceneTree
const Menu=preload("res://game/ui/main_menu.tscn")
const Storage=preload("res://game/ui/menu_storage.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
var emitted:Array=[]
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=4)->void:
	for i in n:await process_frame
func box(c:Control)->Rect2:
	var first:=Geometry.point(c,Vector2.ZERO)
	return Rect2(first,Geometry.point(c,c.size)-first)
func touch_target(c:Control)->bool:
	var r:=box(c)
	return r.size.x>=43.9 and r.size.y>=43.9 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(r)
func full_caption(c:Button)->bool:
	var font:=c.get_theme_font("font")
	var width:=font.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,c.get_theme_font_size("font_size")).x
	var margins:=c.get_theme_stylebox("normal").get_minimum_size().x
	return c.size.x+1>=width+margins
func expose(m:Control,c:Control)->void:
	if m.scroll.is_ancestor_of(c):m.scroll.ensure_control_visible(c);await frames()
func tap(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5)
	for d in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=d;root.push_input(e,false)
	await frames()
func capture(name:String)->void:
	var dir:=OS.get_environment("ORIGINFALL_WORLD_SELECT_CAPTURE")
	if dir.is_empty():return
	var img:=root.get_texture().get_image()
	if img!=null:img.save_png(dir+"/"+name+"_%dx%d.png"%[root.size.x,root.size.y])
func run()->void:
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	Input.use_accumulated_input=false
	var base:="user://world_select_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var store:=Storage.new(base)
	for i in range(1,6):
		var f:=FileAccess.open(store.save_path(i),FileAccess.WRITE);f.store_string("{}");f.close();store.save_metadata(i,10+i)
	for scale in [1.0,1.5]:
		ck(store.write_settings({"schema":2,"master_volume":0.65,"menu_scale":scale,"graphics":{"schema":1,"profile":"balanced","fps_cap":60}}),"actual persisted preferences")
		var m:Control=Menu.instantiate();m.storage=store;root.add_child(m)
		m.start_requested.connect(func(seed:int,restore:bool):emitted.append([seed,restore]))
		m.native_requested.connect(func():emitted.append("canonical"))
		m.native_mapped_requested.connect(func():emitted.append("mapped"))
		m.native_seeded_requested.connect(func():emitted.append("seeded"))
		for dimensions in [Vector2i(640,320),Vector2i(960,600),Vector2i(1600,720)]:
			root.size=dimensions;m.show_home();await frames(8)
			var play:Button=m.find_child("PlayButton",true,false)
			ck(touch_target(play) and full_caption(play),"home Play full physical target "+str(dimensions)+"/"+str(scale))
			if scale==1.0:capture("home")
			await tap(play)
			ck(m.page==m.Page.PLAY,"physical Play actual world select")
			if m.page!=m.Page.PLAY:m.show_play();await frames()
			var jump:Button=m.find_child("WorldSavesJumpButton",true,false)
			var back:Button=m.find_child("BackButton",true,false)
			ck(touch_target(jump) and touch_target(back) and full_caption(jump) and full_caption(back),"fixed navigation physical touch targets")
			ck(jump.text=="Saves (5)","actual count from save metadata")
			ck(not box(jump).intersects(box(back)),"fixed nav not overlapping")
			var start:Button=m.find_child("StartNewButton",true,false)
			var seed:LineEdit=m.find_child("WorldSeed",true,false)
			var canonical:Button=m.find_child("NativeSettlementButton",true,false)
			var mapped:Button=m.find_child("MappedNativeSettlementButton",true,false)
			var seeded:Button=m.find_child("SeededNativeSettlementButton",true,false)
			ck(canonical.get_parent()!=mapped.get_parent() and mapped.get_parent()!=seeded.get_parent(),"four distinct truthful cards")
			ck(canonical.disabled!=ClassDB.class_exists("OriginAICanonicalWorld") and mapped.disabled!=Session.local_terrain_available() and seeded.disabled==mapped.disabled,"actual capability and schema gating")
			var before:=emitted.size()
			if scale==1.0:capture("modes_primary")
			seed.text="-478";seed.text_changed.emit(seed.text)
			await expose(m,start)
			ck(touch_target(start) and full_caption(start),"independent launch physical target")
			await tap(start)
			ck(emitted.size()==before+1 and emitted.back()==[-478,false],"actual exact independent launch only")
			for mode in [[canonical,"canonical"],[mapped,"mapped"],[seeded,"seeded"]]:
				var b:Button=mode[0]
				await expose(m,b)
				ck(touch_target(b) and full_caption(b),"mode physical target "+str(mode[1])+" "+str(dimensions)+"/"+str(scale))
				before=emitted.size()
				await tap(b)
				ck(emitted.size()==before+(0 if b.disabled else 1) and (b.disabled or emitted.back()==mode[1]),"actual mode-only route "+str(mode[1]))
			if scale==1.0:capture("modes_geographic")
			await tap(jump)
			ck(jump.button_pressed and jump.text=="Modes" and m.scroll.scroll_vertical>0,"saved-world jump actual scroll")
			ck(box(m.scroll).has_point(box(m._saved_heading).get_center()) and absf(box(m._saved_heading).position.y-box(m.scroll).position.y)<8,"saved list heading reached at top, not bottom of old cards")
			if scale==1.0:capture("saves")
			var load_button:Button=m.find_child("LoadSeed_3",true,false)
			await expose(m,load_button);before=emitted.size()
			ck(touch_target(load_button) and full_caption(load_button),"saved world physical target")
			await tap(load_button)
			ck(emitted.size()==before+1 and emitted.back()==[3,true],"actual load exact seed")
			await tap(jump)
			ck(not jump.button_pressed and m.scroll.scroll_vertical==0 and jump.text=="Saves (5)","physical return to world modes")
			await tap(back)
			ck(m.page==m.Page.HOME,"physical Back home")
			var preferences:Button=m.find_child("SettingsButton",true,false)
			await expose(m,preferences);await tap(preferences)
			ck(m.page==m.Page.SETTINGS,"actual settings navigation")
			if scale==1.0:capture("settings")
			var save:Button=m.find_child("SavePreferencesButton",true,false)
			ck(touch_target(save) and full_caption(save),"fixed settings save physical target")
			await tap(save)
			ck(m.status.text.begins_with("Preferences saved") and store.read_settings().master_volume==0.65,"settings saved with actual unchanged preference")
		m.queue_free();await frames()
	print("WORLD_SELECT_NAV checks=",checks," failures=",failures," launches=",emitted.size())
	quit(1 if failures else 0)
