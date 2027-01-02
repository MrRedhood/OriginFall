extends SceneTree
## Actual project scale, not the pixel-identical desktop fixture. Home
## keeps its physical target floor while the original menu navigation stays.
const Menu=preload("res://game/ui/main_menu.tscn")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
const ACTIONS=["ContinueButton","SettingsButton","PlayButton","ExitButton"]
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func frames()->void:
	for i in 8:await process_frame
func rect(c:Control)->Rect2:
	return Rect2(Geo.point(c,Vector2.ZERO),Geo.point(c,c.size)-Geo.point(c,Vector2.ZERO))
func tap(c:Control)->void:
	var point:=Geo.point(c,c.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false);await process_frame
	await frames()
func run()->void:
	var base:="user://home_touch_density_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var storage:=Storage.new(base)
	for text_scale in [1.0,1.25,1.5]:
		ck(storage.write_settings({"schema":2,"master_volume":.75,"menu_scale":text_scale,"graphics":{"schema":1,"profile":"balanced","fps_cap":60}}),"Actual reader accepts accessibility scale")
		var menu:Control=Menu.instantiate();menu.storage=storage;root.add_child(menu);await frames()
		for screen in [Vector2i(640,320),Vector2i(1600,720),Vector2i(640,320)]:
			root.size=screen;await frames()
			var bounds:=Rect2(Vector2.ZERO,Vector2(screen)).grow(.5)
			var prior:=Rect2()
			for name in ACTIONS:
				var b:Button=menu.find_child(name,true,false)
				var physical:=rect(b)
				var font_px:=b.get_theme_font_size("font_size")*Geo.screen_from_local(b).y.length()
				print("HOME_PHYSICAL ",screen," ",text_scale," ",name," ",physical," text_px=",font_px)
				ck(b.is_visible_in_tree() and bounds.encloses(physical),"Home action physically in safe bounds "+name)
				ck(physical.size.x>=47.5 and physical.size.y>=47.5,"48px physical touch floor "+name)
				ck(font_px>=11.95,"12px readable home text "+name)
				ck(not physical.intersects(prior),"Home buttons cannot overlap "+name)
				prior=physical
			await tap(menu.find_child("SettingsButton",true,false))
			ck(menu.page==menu.Page.SETTINGS,"Actual physical Settings from home")
			menu.show_home();await frames()
			await tap(menu.find_child("PlayButton",true,false))
			ck(menu.page==menu.Page.PLAY,"Actual physical New Game from home")
			menu.show_home();await frames()
		menu.queue_free();await frames()
	print("HOME_TOUCH_DENSITY_QA checks=",checks," failures=",failures)
	quit(int(failures>0))
