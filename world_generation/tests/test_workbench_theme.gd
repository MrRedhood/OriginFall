extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Storage=preload("res://game/ui/menu_storage.gd")
const UI=preload("res://game/ui/workbench_theme.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_run")
func luminance(c:Color)->float:
	var linear:=c.srgb_to_linear()
	return .2126*linear.r+.7152*linear.g+.0722*linear.b
func contrast(a:Color,b:Color)->float:
	var x:=luminance(a);var y:=luminance(b)
	return (maxf(x,y)+.05)/(minf(x,y)+.05)
func physical_rect(control:Control)->Rect2:
	var t:=Geometry.window_from_local(control)
	return Rect2(t*Vector2.ZERO,t.basis_xform(control.size))
func button_layout(container:Control,viewport:Rect2)->void:
	var visible_buttons:Array[Control]=[]
	for child in container.get_children():
		if child is Button and child.visible:
			var r:=physical_rect(child)
			ck(viewport.encloses(r),"button beyond viewport: "+child.text+str(r))
			# Current full-screen mobile HUD deliberately uses 54px for
			# prominent top navigation. Keep other compact controls strict.
			# Identify actual primary navigation by its stable owner-backed
			# control name: city HUD icons intentionally have no text.
			if child.name in ["WorldHUDMap","WorldHUDMenu","WorldHUDStatus","WorldHUDNeeds"]:
				ck(r.size.y>=44 and r.size.y<=56,"primary mobile navigation touch target: "+child.text+str(r))
			else:ck(r.size.y>=24 and r.size.y<=48,"world button compact: "+child.text+str(r))
			for previous in visible_buttons:
				ck(not r.intersects(physical_rect(previous)),"world button overlap: "+child.text+" / "+previous.text+str(r)+str(physical_rect(previous)))
			visible_buttons.append(child)
func _run()->void:
	root.size=Vector2i(960,600);await process_frame
	var s:=Storage.new("user://theme_test_"+str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(s.base_dir))
	var c=Controller.instantiate();c.storage=s;root.add_child(c);await process_frame
	var menu=c.menu
	for surface in [true,false]:
		var t:=UI.create(surface)
		for kind in ["Button","OptionButton"]:
			for state in ["normal","hover","pressed","disabled"]:
				var box:=t.get_stylebox(state,kind) as StyleBoxFlat
				var ink:=t.get_color("font_disabled_color" if state=="disabled" else "font_color",kind)
				ck(contrast(ink,box.bg_color)>=4.5,"button text contrast "+kind+"/"+state)
			ck(t.get_stylebox("focus",kind).get_content_margin(SIDE_LEFT)>0,"focus ring")
		ck(contrast(UI.INK,UI.WORLD_PANEL)>=4.5,"panel text contrast")
		ck(contrast(UI.MUTED,UI.WORLD_PANEL)>=4.5,"muted text contrast")
		ck(contrast(UI.ACCENT,UI.WORLD_PANEL)>=4.5,"accent contrast")
		ck(contrast(UI.BG,UI.TEAL)>=4.5,"text selection contrast")
	for scale in [1.0,1.25,1.5]:
		menu.settings.menu_scale=scale;menu._apply_theme()
		for page in ["show_home","show_play","show_settings"]:
			menu.call(page);await process_frame;await process_frame
			ck(menu.theme.default_font_size==roundi(18*scale),"scaled menu typography")
			for control in menu.body.find_children("*","Control",true,false):
				if not control.visible:continue
				var r:=physical_rect(control)
				ck(r.position.x>=0 and r.end.x<=float(root.size.x)+1.0,"menu horizontal overflow "+str(scale)+" "+page+" "+str(control.name)+str(r))
				if control is Button:
					ck(r.size.y>=44,"menu touch target "+control.text)
		menu.show_home()
	menu.settings.menu_scale=1.0;menu._apply_theme();menu.show_play();await process_frame
	menu.seed_editor.text="20261227";menu.seed_editor.text_changed.emit(menu.seed_editor.text)
	menu.start_button.pressed.emit()
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		if c.world!=null and c.world.living.ready_for_life and c.world.workshop.ready and c.world.living.focus_job==null:break
		await create_timer(.05).timeout
	ck(c.world!=null and c.world.workshop.ready,"actual world ready")
	if c.world==null:quit(1);return
	var world=c.world
	world.living.game_speed=0.0
	var view:=Rect2(Vector2.ZERO,Vector2(960,600))
	ck(world.ui_root.theme.default_font_size==16,"compact world font separate from menu scale")
	button_layout(world.ui_root,view)
	for panel in [world.construction_panel,world.recipe_book,world.gather_panel,world.profile_panel,world.atlas_panel]:
		var box:StyleBoxFlat=panel.get_theme_stylebox("panel")
		var city:bool=panel in [world.construction_panel,world.recipe_book,world.profile_panel]
		ck(box.bg_color==(UI.CITY_PAPER if city else UI.WORLD_PANEL) and box.border_color==(UI.CITY_BORDER if city else UI.WORLD_BORDER),"central panel palette "+str(panel.name))
		ck(panel.get_theme_font_size("font_size","Button")==16,"world panel typography inherited")
		panel.show();await process_frame;await process_frame
		var r:=physical_rect(panel)
		ck(view.encloses(r),"world card within viewport "+str(panel.name)+str(r))
		panel.hide()
	ck(world.clock_picker.get_theme_color("font_color","OptionButton")==UI.CITY_INK,"actual world dropdown text")
	var popup:PopupMenu=world.clock_picker.get_popup()
	ck(popup.get_theme_color("font_color","PopupMenu")==UI.CITY_INK,"actual popup inherited palette")
	ck(popup.get_theme_stylebox("panel","PopupMenu").bg_color==UI.CITY_PAPER,"actual popup inherited surface")
	world.world_return.emit();await process_frame;await process_frame
	ck(c.world==null and menu.visible,"real return to theme menu")
	c.queue_free();await process_frame
	print("WORKBENCH_THEME checks=",checks," failures=",failures)
	quit(1 if failures else 0)
