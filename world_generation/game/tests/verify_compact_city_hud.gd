extends SceneTree
const HUD=preload("res://game/scripts/world_hud_layout.gd")
const Catalog=preload("res://production_catalog.gd")
const Benchmark=preload("res://game/scripts/virtual_benchmark_overlay.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const RuntimeProbe=preload("res://game/scripts/preview_runtime_probe.gd")
const Browser=preload("res://game/ui/build_catalog.gd")
var checks=0
var fails=0
var clicks:Array=[]
var hud
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:fails+=1;push_error(msg)
func frames(n:int=8)->void:
	for i in n:await process_frame
func _initialize()->void:call_deferred("run")
func rect(c:Control)->Rect2:
	return Rect2(Geometry.point(c,Vector2.ZERO),Geometry.point(c,c.size)-Geometry.point(c,Vector2.ZERO))
func press(c:Control)->void:
	var p:=Geometry.point(c,c.size*.5)
	for down in [true,false]:
		var ev:=InputEventMouseButton.new();ev.position=p;ev.global_position=p;ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down
		root.push_input(ev,false)
		await process_frame
	await frames()
func run()->void:
	root.content_scale_size=Vector2i(960,600)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_factor=.75
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var ui:=Control.new();root.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var labels=[]
	for i in 4:
		var l:=Label.new();ui.add_child(l);labels.append(l)
	var commands=[];var actions=[]
	for i in 8:
		var b:=Button.new();b.text="Action";ui.add_child(b);commands.append(b);b.pressed.connect(func():clicks.append(i))
	for i in 4:
		var b:=Button.new();b.text="Build";ui.add_child(b);actions.append(b);b.pressed.connect(func():clicks.append(i+10))
	var m:=Button.new();ui.add_child(m);m.pressed.connect(func():clicks.append("return"))
	var clock:=HBoxContainer.new();ui.add_child(clock);var picker:=OptionButton.new();clock.add_child(picker)
	var map:=TextureRect.new();ui.add_child(map);map.hide()
	hud=HUD.new();hud.configure(ui,labels[0],labels[1],labels[2],commands,actions,m,clock,map,labels[3])
	# Match the actual independent virtual setup before enabling the city HUD.
	hud._decorate(hud._map_button,"World map","Map","map","WorldHUDMap");hud._map_button.text="World map"
	var needs_state:Dictionary={"ok":false}
	hud.configure_needs(func():return needs_state,Callable())
	hud.configure_stocks(func():return {"oak_branch":54,"maple_log":18,"rainwater":14})
	var browser:=Browser.new();browser.hide();browser.build_toggle=actions[0];ui.add_child(browser)
	var catalog=Catalog.new();ck(catalog.valid,"real catalog valid")
	hud.enable_city_layout(func(group):clicks.append(group),func():return {"population":30,"temperature":23,"research_points":0},func():return {"oak_branch":54,"maple_log":18,"rainwater":14},catalog)
	var journal_state:Dictionary={"day":15,"entries":[{"day":15,"text":"Thirty citizens settled"}]}
	hud.configure_city_journal(func():return journal_state,Callable())
	hud.configure_city_research(func(_cat,_offset,_limit,_query,_branch,_status):return {},Callable())
	hud.configure_city_finance(func():return {})
	hud.configure_time(func():return {"day":15,"speed":1.0})
	hud.configure_virtual_benchmark(func():clicks.append("benchmark"))
	hud.configure_city_workforce(func():return {})
	ck(not is_instance_valid(hud._planning_button),"No district planning control in default HUD")
	hud._refresh_city_stock_detail()
	var bench=Benchmark.new();root.add_child(bench)
	for screen in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=screen;await frames(12)
		var bounds:=Rect2(Vector2.ZERO,Vector2(screen)).grow(1.5)
		for c in [hud._map_button,hud._status_button,hud._needs_button,hud._city_menu_toggle,hud._pause_button,hud._speed_picker,hud._city_stats,hud._city_stock_scroll,hud._city_dock_scroll,hud._journal_button,bench._toggle]:
			ck(bounds.encloses(rect(c)),"physical bounds "+str(screen)+" "+c.name+" "+str(rect(c)))
		for c in [hud._map_button,hud._status_button,hud._needs_button,hud._city_menu_toggle,hud._pause_button,hud._speed_picker,hud._journal_button,bench._toggle]:
			ck(rect(c).size.x>=47.5 and rect(c).size.y>=47.5,"48px tap "+str(screen)+" "+c.name+" "+str(rect(c)))
		ck(hud._map_button.text.is_empty() and hud._map_button.icon==hud._icon("map") and hud._map_button.icon!=null and hud._map_button.icon_alignment==HORIZONTAL_ALIGNMENT_CENTER and hud._map_button.get_meta("city_icon_only",false) and hud._map_button.get_meta("world_action","")=="World map" and hud._map_button.get_meta("full_caption","")=="World map" and hud._map_button.get_meta("short_caption","")=="Map" and hud._map_button.tooltip_text=="World map","Exact icon-only map; unchanged action, accessible caption and tooltip")
		ck(not bench._panel.visible,"benchmark closed")
		ck(not hud._menu.visible and hud._city_menu_toggle.visible,"City menu no longer exits on a single accidental tap")
		ck(hud._header.mouse_filter==Control.MOUSE_FILTER_IGNORE and hud._dock.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Invisible decorative frame cannot intercept map gestures")
		ck(bounds.encloses(rect(hud._city_date)) and not rect(hud._city_date).intersects(rect(hud._speed_picker)) and not rect(hud._city_date).intersects(rect(hud._city_stats)),"Date badge separate from clock and stats")
		ck(hud._city_date_text.text.contains("Year") and hud._city_stat_values[2]!="Preparing settlement","Date and season use actual civil calendar")
		if screen.x>=1400:ck(absf(rect(hud._city_stats).get_center().x-float(screen.x)*.5)<12.0,"City stats centered on wide playable view")
		needs_state.merge({"ok":true,"day":15,"attention":3,"projects":3,"production":0,"repair_needs":0,"matches":0,"rows":[]},true)
		hud._refresh_needs();await frames()
		ck(hud._city_needs_badge.visible and hud._city_needs_value.text=="3" and hud._needs_button.text=="Needs 3" and "3 tasks" in hud._needs_button.tooltip_text,"Real needs attention kept as visible badge and accessible caption")
		ck(rect(hud._needs_button).encloses(rect(hud._city_needs_badge)) and hud._city_needs_badge.mouse_filter==Control.MOUSE_FILTER_IGNORE and hud._city_needs_icon.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Needs badge inside touch target and ignores pointer")
		await press(hud._needs_button);ck(hud._needs_dialog.visible,"Needs badge still opens the real queue")
		hud.close_details_if_open()
		needs_state.attention=0;hud._refresh_needs()
		ck(not hud._city_needs_badge.visible,"Resolved needs clears attention indicator")
		ck(hud._city_dock_row.get_child(1)==hud._research_button and hud._city_dock_row.get_child(2)==hud._city_categories[0],"Research and Homes stay on first category page")
		await press(hud._city_menu_toggle)
		ck(hud._city_menu_panel.visible and bounds.encloses(rect(hud._city_menu_panel)) and not "return" in clicks,"Physical hamburger opens bounded action grid without leaving")
		for tile in hud._city_menu_tiles.values():
			if not tile.visible:continue
			ck(bounds.encloses(rect(tile)) and rect(tile).size.x>=47.5 and rect(tile).size.y>=47.5,"Visible grid tile safely reachable: "+tile.text)
		await press(hud._city_menu_tiles["City details"])
		ck(hud._details.visible and not hud._city_menu_panel.visible,"Physical city-details tile uses actual Status dialog")
		ck(not hud._detail_text.text.contains("chunks") and not hud._detail_text.text.contains("seed"),"Ordinary City details omit developer debug text")
		ck(hud._virtual_benchmark_button.visible,"Optional Performance opener available")
		await press(hud._virtual_benchmark_button)
		ck(not hud._details.visible and "benchmark" in clicks,"Explicit performance opener closes modal and invokes callback")
		await press(hud._city_menu_toggle);await press(hud._city_menu_tiles["Main menu"])
		ck(not hud._city_menu_panel.visible and "return" in clicks,"Main-menu tile preserves legacy leave callback")
		clicks.erase("return")
		ck(not rect(hud._city_stats).intersects(rect(hud._map_button)),"stats no map overlap")
		ck(not rect(hud._city_stats).intersects(rect(hud._speed_picker)),"stats no speed overlap")
		ck(not rect(hud._city_stock_scroll).intersects(rect(hud._journal_button)),"stock/event separate")
		ck(not rect(hud._city_stock_scroll).intersects(rect(hud._city_dock_scroll)),"stock/dock separate")
		ck(hud._city_stat_chips.size()==3,"three separate status chips")
		for i in hud._city_stat_chips.size():
			var chip:Dictionary=hud._city_stat_chips[i]
			ck(chip.panel.visible and bounds.encloses(rect(chip.panel)),"visible status chip in physical bounds")
			if i>0:ck(not rect(chip.panel).intersects(rect(hud._city_stat_chips[i-1].panel)),"separate status chips")
		ck(hud._city_stat_chips[0].label.text==hud._city_stat_values[0] and hud._city_stat_chips[0].label.text=="30 Citizens" and hud._city_stat_chips[1].label.text==hud._city_stat_values[1] and hud._city_stat_chips[1].label.text=="23°C","Visible population and temperature chips preserve exact live values")
		var timber:Button=hud._stock_group_buttons["Timber"]
		var badge:Dictionary=hud._stock_badges["Timber"]
		ck(badge.count.text=="72" and rect(badge.body).size.y<rect(timber).size.y,"slim badge shows actual stock with larger touch target")
		ck(badge.body.mouse_filter==Control.MOUSE_FILTER_IGNORE and badge.icon.mouse_filter==Control.MOUSE_FILTER_IGNORE,"badge cannot intercept stock touch")
		journal_state.entries[0].text="Thirty citizens settled (BLD-000001)"
		hud._refresh_journal()
		ck(not hud._journal_button.text.contains("BLD-000001") and journal_state.entries[0].text.contains("BLD-000001"),"HUD cleans display text only; owner identity unchanged")
		journal_state["pending"]={"name":"Test choice"}
		hud._refresh_journal()
		ck((hud._journal_button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color==HUD.MAROON and "Test choice" in hud._journal_button.text,"urgent decision retains actual name and maroon")
		journal_state.erase("pending")
		hud._refresh_journal()
		ck((hud._journal_button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color==HUD.CITY_SEA,"ordinary journal is teal")
		ck(timber.text=="Timber\n72","exact live amount")
		if screen.x==640:
			ck(hud._compact_stock_mode and hud._compact_stock_summary.visible and not hud._stock_wide_column.visible,"Compact summary replaces oversized rail but retains real categories")
			ck(rect(hud._inventory_button).size.x>=47.5 and rect(hud._inventory_button).size.y>=47.5 and rect(hud._city_stock_scroll).encloses(rect(hud._inventory_button)),"Inventory is a real non-overflowing 48px action")
			for group in hud._compact_stock_labels:
				var label:Label=hud._compact_stock_labels[group]
				var cell:Control=hud._compact_stock_cells[group]
				ck(rect(hud._city_stock_scroll).encloses(rect(cell)) and cell.is_visible_in_tree() and cell.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Every read-only resource summary visible without scrolling: "+group)
				ck(label.text==group+" "+str(hud._city_stock_totals[group]) and label.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Exact owner-derived group total "+group)
				var measured:=label.get_theme_font("font").get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
				ck(measured<=label.size.x+1.0,"Compact visible summary number fits without clipping "+group)

			await press(hud._inventory_button)
			ck(hud._stock_categories_dialog.visible and not hud._stock_dialog.visible,"Actual Inventory opens category chooser")
			for group in hud._stock_group_buttons.values():
				var r:=rect(group)
				ck(group.is_visible_in_tree() and bounds.encloses(r) and r.size.x>=47.5 and r.size.y>=47.5,"Every category now has a genuine bounded 48px chooser target")
		else:ck(not hud._compact_stock_mode and hud._stock_wide_column.visible and not hud._compact_stock_summary.visible,"Wide category rail preserved")
		await press(timber);ck(hud._stock_dialog.visible and not hud._stock_categories_dialog.visible,"real category inventory opens");hud.close_details_if_open()
		if hud._dock_next.visible:
			var prior:int=hud._city_dock_scroll.scroll_horizontal
			await press(hud._dock_next);ck(hud._city_dock_scroll.scroll_horizontal>prior,"actual next arrow")
			var nav:=RuntimeProbe.catalog_navigation(browser,hud,"build")
			ck(not nav.is_empty() and nav.action=="previous" and nav.point==Geometry.center(hud._dock_prev),"Closed build browser probe identifies real previous arrow, not clipped Build")
			await press(hud._dock_prev);ck(hud._city_dock_scroll.scroll_horizontal==prior,"actual previous arrow")
			nav=RuntimeProbe.catalog_navigation(browser,hud,"build")
			ck(not nav.is_empty() and nav.action=="build" and nav.point==Geometry.center(actions[0]),"Fresh closed browser probe identifies real visible Build target")
			var n:int=clicks.size()
			await press(actions[0]);ck(clicks.size()==n+1,"Physical returned Build target still invokes its real action")
		hud._city_dock_scroll.ensure_control_visible(hud._city_categories[0]);await frames()
		var home:Button=hud._city_categories[0]
		var circular:=home.get_theme_stylebox("normal") as StyleBoxFlat
		ck(circular.corner_radius_top_left>=floori(home.size.y*.45) and rect(home).size.y>=47.5,"circular category surface preserves 48px hitbox")
		await press(home);ck("Homes" in clicks,"actual category handler")
		print("HUD ",screen," top=",rect(hud._city_stats)," clock=",rect(clock)," dock=",rect(hud._city_dock_scroll)," rail=",rect(hud._city_stock_scroll)," event=",rect(hud._journal_button)," stats toggle=",rect(bench._toggle)," arrows=",hud._dock_next.visible," dock required=",hud._city_dock_row.get_combined_minimum_size())
		await frames()
	print("COMPACT_CITY_HUD_QA checks=",checks," failures=",fails)
	quit(1 if fails else 0)
