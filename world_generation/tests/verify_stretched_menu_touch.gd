extends SceneTree
const Menu=preload("res://game/ui/main_menu.tscn")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var tests:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	tests+=1
	if not ok:
		failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=5)->void:
	for i in n:await process_frame
func click(c:Control)->void:
	var pt:=Geometry.point(c,c.size*0.5)
	# Window receives physical/embedder coordinates and applies actual Godot
	# input stretch before the GUI hit test. No pressed signal emission.
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	await frames()
func run()->void:
	Input.use_accumulated_input=false
	var menu:Control=Menu.instantiate()
	root.add_child(menu)
	for aspect in [Window.CONTENT_SCALE_ASPECT_KEEP,Window.CONTENT_SCALE_ASPECT_EXPAND]:
		root.content_scale_aspect=aspect
		for dimensions in [Vector2i(640,320),Vector2i(720,480),Vector2i(1600,720)]:
			root.size=dimensions
			menu.show_home();await frames()
			var play:Button=menu.find_child("PlayButton",true,false)
			var point:=Geometry.point(play,play.size*.5)
			ck(Rect2(Vector2.ZERO,Vector2(dimensions)).has_point(point),"physical center inside "+str(dimensions))
			ck(play.size.y*Geometry.window_from_local(play).y.length()>=43.8,"Play keeps 44px physical target "+str(dimensions))
			await click(play)
			ck(menu.page==menu.Page.PLAY,"actual physical Play hit "+str(dimensions)+" "+str(aspect))
			if menu.page!=menu.Page.PLAY:menu.show_play();await frames()
			var scroll:ScrollContainer=menu.scroll
			var p:=Geometry.point(scroll,scroll.size*Vector2(.5,.8))
			ck(Rect2(Vector2.ZERO,Vector2(dimensions)).has_point(p),"physical scroll point inside "+str(dimensions))
			var back:Button=menu.find_child("BackButton",true,false)
			await click(back)
			ck(menu.page==menu.Page.HOME,"physical Back hit "+str(dimensions))
			print("STRETCHED_MENU ",dimensions," ",aspect," Play=",point)
	print("STRETCHED_MENU_TOUCH: %d/%d checks passed"%[tests-failures,tests])
	quit(1 if failures else 0)
