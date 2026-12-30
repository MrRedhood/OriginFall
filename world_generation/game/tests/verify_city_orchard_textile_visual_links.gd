extends "res://game/tests/verify_construction.gd"
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const ORCHARD="res://game/data/city_orchard_processing.json"
const TEXTILE="res://game/data/city_textile_prop_stock.json"
const PACK="city_orchard_textile_stock_001.png"
const BRAN=["bread_wheat_bran","durum_wheat_bran","einkorn_wheat_bran","emmer_wheat_bran","spelt_wheat_bran"]

func linked(id:String)->Array:
	var r:Array=[]
	for recipe in catalog.list_recipes():
		if recipe.inputs.has(id) or recipe.outputs.has(id):r.append(recipe.id)
	return r

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,8)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner;profiles.bind_gameplay_scope(world,null,stock)
	var visuals:=Visuals.new()
	var o:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ORCHARD));var t:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(TEXTILE))
	check(o.visuals.size()==4 and t.visuals.size()==6,"Exact ten authored production stock visuals")
	check(visuals.index.packs.has(PACK) and visuals.index.packs.size()==28,"28 active icon packs within unchanged hard budget")
	var ids:Array=["PFS-000064"]
	ids.append_array(o.visuals.values());ids.append_array(t.visuals.values());ids.sort()
	for spec in [o,t]:
		for rid in spec.visuals:
			var aid:String=spec.visuals[rid];var p:Dictionary=profiles.inspect(aid)
			check(p.resource_id==rid and p.name==catalog.resource_name(rid) and p.gameplay_connection.kind=="stock","Exact canonical inventory link "+aid)
			check(p.staged_recipe_links==linked(rid) and catalog.recipes_for_output(rid).size()>=1,"All actual exact recipe connections "+aid)
			if aid.begins_with("PMC-"):check(p.use.contains("No operating") and p.use.contains("productivity"),"No machinery operation/productivity fabricated "+aid)
			var icon:=visuals.asset_icon(aid);var stock_icon:=visuals.resource_icon(rid)
			var i:int=ids.find(aid);var rect:=Rect2((i%8)*128,floori(float(i)/8.0)*128,128,128)
			check(icon is AtlasTexture and stock_icon is AtlasTexture and icon.region==rect and stock_icon.region==rect and visuals.resource_visual(rid).pack==PACK,"Actual previously verified exact copied icon "+aid)
	var bran:Dictionary=profiles.inspect("PFS-000064")
	check(not bran.has("resource_id") and bran.visual_alias_resources==BRAN and bran.linked_resources.size()==5 and bran.gameplay_connection.kind=="stock","Generic wheat-bran appearance only, five real stock identities")
	var i:int=ids.find("PFS-000064");var rect:=Rect2((i%8)*128,floori(float(i)/8.0)*128,128,128)
	for rid in BRAN:
		check(catalog.has_resource(rid) and catalog.recipes_for_output(rid).size()>=1 and bran.staged_alias_recipe_links[rid]==linked(rid),"Distinct actual wheat-bran producer "+rid)
		var icon:=visuals.resource_icon(rid)
		check(icon is AtlasTexture and icon.region==rect and visuals.resource_visual(rid).pack==PACK and visuals.resource_visual(rid).asset_id=="PFS-000064","Explicit shared appearance region "+rid)
	check(not catalog.has_resource("wheat_bran") and stock.credit_external(BRAN[0],3,"fixture:distinct-bran") and stock.available(BRAN[0])==3 and stock.available(BRAN[1])==0,"Appearance alias cannot manufacture or merge generic stock")
	check(stock.reserve_inputs({BRAN[0]:2},"fixture:reserve-bran") and stock.available(BRAN[0])==1 and stock.available(BRAN[1])==0,"Escrow does not transfer wheat cultivar ownership")
	var cocoa:Dictionary=profiles.inspect("PFS-000025")
	check(cocoa.resource_id=="cocoa_bean" and cocoa.visual_alias_resources==["cacao_bean"] and cocoa.linked_resources.size()==2 and cocoa.staged_alias_recipe_links["cacao_bean"]==linked("cacao_bean"),"Explicit raw cocoa/cacao same appearance, separate gameplay sources")
	check(visuals.resource_visual("cacao_bean")==visuals.resource_visual("cocoa_bean") and visuals.resource_icon("cacao_bean")!=null and visuals.asset_icon("PFS-000025")!=null,"Reuse exact old cocoa appearance without extra atlas")
	check(stock.credit_external("cacao_bean",2,"fixture:distinct-cacao") and stock.available("cacao_bean")==2 and stock.available("cocoa_bean")==0,"Distinct cocoa/cacao stock ownership")
	check(visuals.asset_icon("PFD-000027")!=null and visuals.order.size()<=2,"Previous compacted source art retained under existing cache cap")
	var guide:=Guide.new(visuals);guide.asset_catalog=profiles;root.add_child(guide);guide.bind(catalog)
	guide.bind_workshop(owner,stock,func():return {"camp":true,"day":owner.current_day(),"era":"Industrial","techs":["wood.beams"],"city_v2":true,"flora_revision":15})
	var aid:="PMC-000187";var rid:="civilian_stock_primitive_weaving_frame"
	check(guide.open_asset_reference(aid) and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()==rid,"Actual historical textile prop opens stock guide")
	guide._asset_resource_button.pressed.emit()
	check(guide.selected_id==rid and guide.detail.text.contains("Available owned stock: 0"),"No free weaving frames")
	var d:Dictionary=owner.definition("BLD-000158");add_materials(stock,d,"textile-prop-workshop",12)
	var placed:Dictionary=owner.place(d.id,0,80.0/world.radius,0,d.techs,false,"Industrial")
	check(placed.ok,"Actual timber frame workshop placement")
	if placed.ok:
		check(owner.set_crew(placed.instance.id,8).ok,"Actual named construction worker allocation")
		for day in range(1,41):
			check(advance(owner,day,128,true),"Actual elapsed construction")
			if owner.is_operational(placed.instance.id):break
		check(owner.is_operational(placed.instance.id),"Actual operational timber workshop")
		var recipe:Dictionary=catalog.recipe("prepare_civilian_stock_primitive_weaving_frame")
		for material in recipe.inputs:check(stock.credit_external(material,int(recipe.inputs[material]),"fixture:loom:"+material),"Finite owned materials "+material)
		var job:Dictionary=owner.start_recipe(placed.instance.id,recipe.id,["wood.beams"],"Industrial",2)
		check(job.ok and stock.available(rid)==0,"Actual paid prop craft not immediate")
		if job.ok:
			check(advance(owner,owner.current_day()+2,128,true),"Actual elapsed craft")
			guide.refresh_live_readiness()
			check(stock.available(rid)==1 and guide.detail.text.contains("Available owned stock: 1"),"Actual finished craft inventory reflected in guide")
	check(stock.audit().valid,"Stock accounting conserved across independent appearance aliases and crafted item")
	guide.queue_free()
	print("CITY_ORCHARD_TEXTILE_VISUAL_LINKS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
