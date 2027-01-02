extends "res://game/tests/verify_construction.gd"
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
func frames()->void:
	for i in 8:await process_frame
func tap(control:Control)->void:
	var pos:=Geo.point(control,control.size*.5)
	for pressed in [true,false]:
		var ev:=InputEventScreenTouch.new();ev.position=pos;ev.pressed=pressed;ev.index=0
		root.push_input(ev,false);await process_frame
	await frames()
func physical(c:Control)->Rect2:
	return Rect2(Geo.point(c,Vector2.ZERO),Geo.point(c,c.size)-Geo.point(c,Vector2.ZERO))
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual unchanged production catalog")
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,12)
	var definition:Dictionary=owner.definition("BLD-000031")
	add_materials(stock,definition,"station-inspector")
	var placed:Dictionary=owner.place(definition.id,0.0,0.0,0,[],true,"Stone Age")
	check(placed.ok,"Exact real communal hearth placed")
	if not placed.ok:quit(1);return
	var site:String=placed.instance.id
	check(owner.set_crew(site,12).ok and advance(owner,10,100) and owner.is_operational(site),"Real finite materials and actual construction complete")
	if not owner.is_operational(site):quit(1);return
	var recipes:Array=Industry.recipes(definition.id,stock)
	var exact:=recipes.filter(func(row):return str(row.id)=="starter_hand_split_oak_log")
	check(recipes.size()>1 and exact.size()==1,"Actual multiple supported products")
	if exact.is_empty():quit(1);return
	var recipe:Dictionary=exact[0]
	for id in recipe.inputs:check(stock.credit_external(id,int(recipe.inputs[id]),"fixture:station-input:"+id),"Exact actual recipe supply")
	var desktop:=Control.new();root.add_child(desktop);desktop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelScript.new();desktop.add_child(panel)
	ctx={"lat":0.0,"lon":0.0,"day":10,"era":"Stone Age","camp":false,"techs":[recipe.tech],"quota_boundary":true}
	check(panel.bind(owner,stock,func():return ctx),"Real workshop authority")
	panel.enable_city_style()
	panel.configure_floating_placement(desktop,func():return Rect2(Vector2(desktop.size.x*.14,desktop.size.y*.18),Vector2(desktop.size.x*.54,desktop.size.y*.62)))
	panel.show();panel.select_building_instance(site);panel._switch_tab(2);panel.select_recipe(recipe.id);panel._recipe_workers.value=1
	var overview=panel._station_overview
	var before:Dictionary=stock.snapshot()
	var built:Dictionary=owner.snapshot()
	for resolution in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=resolution;await frames()
		var scale:=Geo.screen_from_local(desktop).y.length()
		panel.position=desktop.size*Vector2(.68,.08);panel.size=desktop.size*Vector2(.31,.84)
		panel.set_mobile_touch_style(48.0/scale,roundi(14.0/scale));await frames()
		if resolution.x==640:
			for n in [panel._content,panel._tab_scroll,panel._tab_pages[2],panel._review_tabs,overview,panel._recipe_label,panel._quota_panel,panel._job_detail,panel._recipe_picker,panel._recipe_workers,overview.flow]:
				print("MIN ",n.name," ",n.get_combined_minimum_size()," size ",n.size)
		check(overview.visible and overview.heading.text==definition.name and overview.flow.get_child_count()>=4 and overview.art.texture!=null,"Actual building artwork and exact recipe flow")
		check(overview.crew.text.contains("1 / "+str(int(recipe.max_workers))) and overview.activity.text.contains("No named workers"),"Honest worker request and no fabricated names "+overview.crew.text+" / "+overview.activity.text)
		panel._tab_scroll.ensure_control_visible(overview.choose);await frames()
		var button_rect:=physical(overview.choose)
		check(button_rect.size.y>=47.5 and panel._tab_scroll.get_global_rect().has_point(overview.choose.get_global_rect().get_center()),"Physical choose products target visible")
		await tap(overview.choose)
		var bounds:=Rect2(Vector2.ZERO,Vector2(resolution)).grow(1)
		check(overview.drawer.visible and bounds.encloses(physical(overview.drawer)) and not physical(overview.drawer).intersects(physical(panel)),"Separate product menu fits live map visible="+str(overview.drawer.visible)+" drawer="+str(physical(overview.drawer))+" panel="+str(physical(panel))+" choose="+str(button_rect))
		if overview.drawer.visible and overview.products.get_child_count()>0:
			var option:Button=overview.products.get_child(0)
			await tap(option)
			check(not overview.drawer.visible and panel._current_recipe==str(overview._options[overview._page*overview.PAGE_SIZE].id),"Physical product selection is exact and closes drawer")
		panel.select_recipe(recipe.id)
		check(stock.snapshot()==before and owner.snapshot()==built,"Browsing products neither starts production nor alters stocks")
	var started:Dictionary=owner.start_recipe(site,recipe.id,[recipe.tech],"Stone Age",1)
	check(started.ok,"Original paid recipe owner starts actual batch")
	if started.ok:
		panel.refresh()
		check(overview.statistics.text.contains("Running") and overview.statistics.text.contains("1 requested"),"Actual active batch status")
		check(prod_advance(stock,stock.clock+int(recipe.min_hours)+int(recipe.labor_hours)+1,100),"Actual batch completes")
		panel.refresh()
		check(overview.statistics.text.contains(": 1"),"One real recent completed batch reflected")
		check(stock.audit().valid,"Exact production stock conservation")
	panel.hide();await frames();check(not overview.drawer.visible,"Drawer hidden with inspector")
	desktop.queue_free();await frames()
	print("CITY_STATION_INSPECTOR_QA checks=",tested," failures=",failed);quit(int(failed>0))
