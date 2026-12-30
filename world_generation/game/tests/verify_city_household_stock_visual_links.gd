extends "res://game/tests/verify_construction.gd"
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Compaction=preload("res://game/tests/city_stock_icon_compaction_fixture.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const SPEC="res://game/data/city_household_stock.json"

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual current production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,8)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner;profiles.bind_gameplay_scope(world,null,stock)
	var visuals:=Visuals.new();var compact:Dictionary=Compaction.references()
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SPEC))
	check(spec.visuals.size()==11 and spec.recipes.size()==11,"Exact reviewed stock cohort")
	check(visuals.index.packs.has("city_stock_compact_001.png") and visuals.index.packs.size()==28,"Compact exact icon atlas inside pack cap")
	var cells:Dictionary={}
	for rid in spec.visuals:
		var aid:String=spec.visuals[rid]
		var p:Dictionary=profiles.inspect(aid)
		check(p.resource_id==rid and p.gameplay_connection.kind=="stock","Actual exact stock connection "+aid)
		check(p.name==catalog.resource_name(rid) and p.get("visual_alias_resources",[]).is_empty(),"Distinct exact art and identity "+aid)
		check(p.use.contains("No operating sanitation") and p.use.contains("tool effect"),"No equipment, water or protective capability claimed "+aid)
		var recipes:Array=catalog.recipes_for_output(rid)
		check(recipes.size()==1 and p.staged_recipe_links==[recipes[0].id],"Single actual producer "+aid)
		var item:=visuals.resource_icon(rid);var art:=visuals.asset_icon(aid)
		check(item is AtlasTexture and art is AtlasTexture and item.get_size()==Vector2(128,128),"Actual imported stock and asset icon "+aid)
		if item is AtlasTexture and art is AtlasTexture:
			check(item.region==art.region and visuals.resource_visual(rid).pack==compact[aid].pack and item.region==compact[aid].rect and not cells.has(compact[aid].pack+str(item.region)),"Exact unique copied region "+aid)
			cells[compact[aid].pack+str(item.region)]=true
	check(cells.size()==11 and visuals.order.size()<=2,"Eleven exact copied cells and bounded icon cache")
	for ref_id in ["HUT-000108","WEA-000119","WEA-000122","WEA-000158"]:
		var ref:Dictionary=profiles.inspect(ref_id)
		check(not ref.has("resource_id") and ref.gameplay_connection.kind=="reference","Omitted ambiguous asset remains honestly reference-only "+ref_id)
	check(visuals.asset_icon("FOD-000012")!=null and visuals.asset_icon("PFD-000293")!=null and visuals.order.size()<=2,"Previous authored stock atlases preserved")
	var guide:=Guide.new(visuals);guide.asset_catalog=profiles;root.add_child(guide);guide.bind(catalog)
	guide.bind_workshop(owner,stock,func():return {"camp":true,"day":owner.current_day(),"era":"Neolithic","techs":["ceramic.basic"],"city_v2":true,"flora_revision":13})
	var aid:="HUT-000037";var rid:="civilian_stock_clay_water_jar"
	check(guide.open_asset_reference(aid) and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()==rid,"Household asset opens exact stock card")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==0 and guide.selected_id==rid and guide.icon.visible and guide.detail.text.contains("Available owned stock: 0"),"No free clay jars or fake supply")
	var d:Dictionary=owner.definition("BLD-000040");add_materials(stock,d,"household-kiln",12)
	var placed:Dictionary=owner.place(d.id,0,80.0/world.radius,0,d.techs,false,"Neolithic")
	check(placed.ok,"Actual pottery kiln placement")
	if placed.ok:
		check(owner.set_crew(placed.instance.id,6).ok,"Actual construction labor")
		for day in range(1,21):
			check(advance(owner,day,128,true),"Actual elapsed construction")
			if owner.is_operational(placed.instance.id):break
		check(owner.is_operational(placed.instance.id),"Actual operational pottery kiln")
		var recipe:Dictionary=catalog.recipe("prepare_civilian_stock_clay_water_jar")
		for input in recipe.inputs:check(stock.credit_external(input,int(recipe.inputs[input]),"fixture:household:"+input),"Finite owned recipe input "+input)
		var job:Dictionary=owner.start_recipe(placed.instance.id,recipe.id,["ceramic.basic"],"Neolithic",2)
		check(job.ok and stock.available(rid)==0,"Paid craft not instantaneous")
		if job.ok:
			check(advance(owner,owner.current_day()+2,128,true),"Elapsed material craft")
			guide.refresh_live_readiness()
			check(stock.available(rid)==1 and guide.detail.text.contains("Available owned stock: 1"),"Exact completed owned jar stock in live guide")
			check(stock.reserve_inputs({rid:1},"fixture:household:reserved"),"Actual reserve exact jar")
			check(guide.open_resource_reference(rid) and guide.detail.text.contains("Available owned stock: 0"),"Reserved jar not displayed as available")
	check(guide.open_asset_reference("WEA-000069") and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()=="civilian_stock_backpack_and_shoulder_straps","Actual backpack card without capacity effect")
	check(stock.audit().valid,"Stock transactions conserved")
	guide.queue_free()
	print("CITY_HOUSEHOLD_STOCK_VISUAL_LINKS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
