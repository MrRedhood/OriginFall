extends "res://game/tests/verify_construction.gd"
const Preview=preload("res://planet_preview.gd")
var opened:=""
func row(c,id:String)->Dictionary:
	for r in c.project_supply_report().rows:
		if r.id==id:return r
	return {}

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new()
	check_footings()
	var stock=Production.new(catalog)
	var world=FixtureWorld.new()
	var c=make(world,stock)
	check(c.project_supply_report().rows.is_empty(),"No planned work")
	var one:Dictionary=c.place("BLD-000021",0,0,0,["stone_tools"],true,"Stone Age",0,"cobble_anchors")
	var two:Dictionary=c.place("BLD-000021",0.001,0,0,["stone_tools"],true)
	check(one.ok and two.ok,"Two real plans on dry terrain")
	if not one.ok or not two.ok:
		print(one,two);quit(1);return
	check(stock.credit_external("oak_branch",10,"test:shared"),"Fixture stock")
	var before:Dictionary=c.snapshot()
	var report:Dictionary=c.project_supply_report()
	check(report.projects==2 and row(c,"oak_branch").missing_now==6,"Common stock counted once")
	check(row(c,"river_pebble").missing_now==2 and row(c,"cobble").missing_now==3,"Independent material plans")
	check(row(c,"oak_leaf").missing_now==0 and row(c,"oak_leaf").missing_total==4,"Future stages separate")
	check(report.rows[0].id=="cobble" and report.rows[3].missing_now==0,"Immediate first, stable IDs")
	report.rows[0].missing_now=999
	check(row(c,"cobble").missing_now==3 and before==c.snapshot(),"No owner mutation")
	var panel=PanelScript.new();root.add_child(panel)
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age"}
	check(panel.bind(c,stock,func():return ctx),"Live panel binds")
	panel.supply_reference_requested.connect(func(id):opened=id)
	var preview=Preview.new()
	preview.construction_panel=panel
	preview.recipe_book=Preview.RecipeBook.new()
	preview.gather_panel=Preview.GatherPanel.new()
	preview.profile_panel=preload("res://game/scripts/asset_profile_panel.gd").new()
	for card in [preview.recipe_book,preview.gather_panel,preview.profile_panel]:
		root.add_child(card);card.hide()
	preview.recipe_book.bind(catalog)
	panel.supply_reference_requested.connect(preview._open_supply_reference)
	panel.show();panel._switch_tab(1)
	check(panel._supply_picker.item_count==7 and panel._supply_id=="cobble","All shortages inspectable")
	panel._supply_guide.pressed.emit()
	check(opened=="cobble" and stock.available("cobble")==0,"Guide for absent stock")
	check(preview.recipe_book.visible and preview.recipe_book.selected_id=="cobble" and not panel.visible,"World guide opens actual zero-stock resource")
	preview.recipe_book.hide();panel.show()
	opened=""
	check(stock.credit_external("cobble",3,"test:anchors"),"Anchor weights")
	panel._supply_guide.pressed.emit()
	check(opened=="" and panel._supply_id=="oak_branch","Stale touch never redirects")
	check(c.advance_budget(1,1).pending and not c.project_supply_report().ready,"Partial boundary withheld")
	check(advance(c,1,1),"Complete work boundary")
	check(not c.get_instance(one.instance.id).receipt.is_empty(),"Real first stage reserved")
	check(row(c,"oak_branch").total==8 and row(c,"oak_branch").available==2 and row(c,"oak_branch").missing_now==6,"Reserved inputs excluded from demand and supply")
	check(c.cancel(one.instance.id).ok and row(c,"oak_branch").is_empty() and row(c,"oak_leaf").missing_total==2,"Cancel releases stock and removes future need")
	for r in c.project_supply_report().rows:
		check(stock.credit_external(r.id,r.missing_total,"test:finish:"+r.id),"Supply "+r.id)
	check(c.project_supply_report().rows.is_empty(),"Fully funded")
	check(advance(c,8,4) and c.get_instance(two.instance.id).status=="complete","Construction finishes")
	check(c.request_repair(two.instance.id).ok and row(c,"willow_twig").missing_now==3,"Requested maintenance only")
	check(stock.audit().valid,"Ledger conserved")
	panel._reject_binding()
	check(not panel._supply_box.visible and panel._supply_id.is_empty(),"Disconnect clears selections")
	for card in [preview.recipe_book,preview.gather_panel,preview.profile_panel]:card.queue_free()
	preview.free()
	panel.queue_free()
	print("PROJECT_SUPPLIES_QA checks=",tested," failures=",failed)
	quit(int(failed>0))

func check_footings()->void:
	var counts:={"BLD-000001":8,"BLD-000004":5,"BLD-000116":4,"BLD-000132":6,"BLD-000133":4}
	for id in counts:
		var world=FixtureWorld.new()
		var stock=Production.new(catalog)
		var c=make(world,stock)
		var original:Dictionary=c.definition(id)
		var options:Array=c.construction_material_options(id)
		check(options.size()==2 and options[0].stages==original.stages,id+" original preserved")
		if options.size()!=2:continue
		var plan:Dictionary=options[1]
		var expected:Dictionary=original.stages[0].materials.duplicate()
		if expected.has("oak_log"):expected.oak_log=20
		expected.erase("river_pebble");expected.cobble=counts[id]
		check(plan.stages[0].materials==expected and plan.stages.slice(1)==original.stages.slice(1),id+" exact footing")
		check(not c.place(id,0,0,0,original.techs,true,"Stone Age",0,"cobble_anchors").ok,id+" wrong plan rejected")
		var placed:Dictionary=c.place(id,0,0,0,original.techs,true,"Stone Age",0,plan.id)
		check(placed.ok and row(c,"cobble").missing_now==counts[id],id+" real placement")
		if not placed.ok:continue
		var saved:Dictionary=c.snapshot()
		var restored=make(world,stock)
		check(restored.restore(saved) and row(restored,"cobble").missing_now==counts[id],id+" reload")
		for r in restored.project_supply_report().rows:
			check(stock.credit_external(r.id,r.missing_total,"test:footing:"+id+":"+r.id),"Fixture "+r.id)
		check(advance(restored,32,2) and restored.is_operational(placed.instance.id) and stock.available("cobble")==0 and stock.audit().valid,id+" complete and conserved")
