extends "res://game/tests/verify_construction.gd"
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Compaction=preload("res://game/tests/city_stock_icon_compaction_fixture.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const FOOD="res://game/data/city_food_stock_rev12.json"
const ORDINARY="res://game/data/city_ordinary_stock.json"
const PALLET_PACK="advanced_civilian_stock_034_041_icons.png"

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Exact current production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,8)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner;profiles.bind_gameplay_scope(world,null,stock)
	var visuals:=Visuals.new();var compact:Dictionary=Compaction.references()
	var food:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(FOOD));var ordinary:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ORDINARY))
	check(food.visuals.size()==32 and ordinary.visuals.size()==12 and food.unpictured==["rice_flour"],"Exact pictured cohorts, no rice flour fabrication")
	check(visuals.index.packs.size()==28,"28 active packs, exact source compaction")
	var cells:Dictionary={}
	for spec in [food,ordinary]:
		for rid in spec.visuals:
			var aid:String=spec.visuals[rid]
			var profile:Dictionary=profiles.inspect(aid)
			check(profile.resource_id==rid and profile.gameplay_connection.kind=="stock","Exact distinct stock profile "+aid)
			var expected_name:String=str(profile.source_name) if aid.begins_with("PFS-") else str(profile.name)
			check(expected_name==catalog.resource_name(rid) and profile.get("visual_alias_resources",[]).is_empty(),"Exact authored semantic identity; no generic aliases "+aid)
			var recipes:Array=catalog.recipes_for_output(rid)
			if aid=="PFD-000293":
				var expected:Array=["prepare_dish_fufu","foodlane2_cook_cleaned_cassava_root","foodlane2_cook_basket_packed_cassava"]
				check(rid=="dish_fufu" and recipes.map(func(q):return q.id)==expected and profile.staged_recipe_links==expected and profile.recipes==profiles.recipe_lines(rid) and profile.recipes.size()==3,"Exact original Fufu and two paid cassava-chain producers, same one stock identity")
				for i in recipes.size():
					var q:Dictionary=recipes[i]
					check(q.workstation=="BLD-000031" and q.outputs=={"dish_fufu":5.0 if i==0 else 7.0} and q.inputs.has(["cassava_root","cleaned_cassava_root","basket_packed_cassava"][i]) and q.era==("Industrial" if i==2 else "Neolithic"),"Exact Fufu producer station/ingredient/era "+str(q.id))
			else:check(recipes.size()==1 and recipes[0].id in profile.staged_recipe_links and profile.recipes.size()==1,"Actual exact producer "+aid)
			if aid.begins_with("FOD-") or aid.begins_with("APE-"):
				check(profile.use.contains("No operating") or profile.use.contains("No carrying"),"No fabricated equipment/cargo capability "+aid)
			var item:=visuals.resource_icon(rid);var artwork:=visuals.asset_icon(aid)
			check(item is AtlasTexture and artwork is AtlasTexture and item.get_size()==Vector2(128,128) and artwork.get_size()==Vector2(128,128),"Actual imported authored stock and visual icon "+aid)
			if item is AtlasTexture and artwork is AtlasTexture:
				var expected_pack:String=PALLET_PACK if aid=="APE-000034" else compact[aid].pack
				check(item.region==artwork.region and visuals.resource_visual(rid).pack==expected_pack and (aid=="APE-000034" or item.region==compact[aid].rect),"Exact same icon region with correct derivative/reused original "+aid)
				if aid!="APE-000034":
					check(not cells.has(expected_pack+str(item.region)),"Unique new copied source cell "+aid)
					cells[expected_pack+str(item.region)]=true
	check(cells.size()==43 and visuals.order.size()<=2,"43 exact derivative cells, one reused old cell, bounded cache")
	check(visuals.asset_icon("PFD-000027")!=null and visuals.order.size()<=2,"Previously staged dish atlas preserved")
	check(visuals.resource_icon("rice_flour")==null,"Ingredient intermediate never falsely pictured as wheat flour")
	var noodle:Dictionary=profiles.inspect("PFS-000069")
	check(noodle.use.contains("ingredient stock only") and noodle.staged_recipe_links.has("prepare_wheat_dry_noodles") and noodle.staged_recipe_links.has("prepare_dish_northeastern_thukpa"),"Fresh noodle ingredient distinct from ready food and all exact consumer links")
	var unbuilt:Dictionary=profiles.inspect("FOD-000109")
	check(not unbuilt.has("resource_id") and unbuilt.gameplay_connection.kind=="reference","Unimplemented cast-iron cooking pan remains reference")
	var id:="FOD-000012";var rid:="civilian_stock_clay_griddle"
	var guide:=Guide.new(visuals);guide.asset_catalog=profiles;root.add_child(guide);guide.bind(catalog)
	guide.bind_workshop(owner,stock,func():return {"camp":true,"day":owner.current_day(),"era":"Neolithic","techs":["ceramic.basic"],"city_v2":true,"flora_revision":12})
	check(guide.open_asset_reference(id) and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()==rid,"Actual cookware asset card opens stock link")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==0 and guide.selected_id==rid and guide.icon.visible and guide.detail.text.contains("Available owned stock: 0"),"Exact live zero cookware stock, no free tools")
	var d:Dictionary=owner.definition("BLD-000040")
	add_materials(stock,d,"rev12-kiln",12)
	var placed:Dictionary=owner.place(d.id,0,80.0/world.radius,0,d.techs,false,"Neolithic")
	check(placed.ok,"Actual compatible pottery kiln placement")
	if placed.ok:
		check(owner.set_crew(placed.instance.id,6).ok,"Actual kiln construction labor")
		for day in range(1,21):
			check(advance(owner,day,128,true),"Completed actual construction calendar")
			if owner.is_operational(placed.instance.id):break
		check(owner.is_operational(placed.instance.id),"Actual operating kiln")
		var recipe:Dictionary=catalog.recipe("prepare_civilian_stock_clay_griddle")
		for id_input in recipe.inputs:check(stock.credit_external(id_input,int(recipe.inputs[id_input]),"fixture:rev12:"+id_input),"Exact finite material "+id_input)
		var job:Dictionary=owner.start_recipe(placed.instance.id,recipe.id,["ceramic.basic"],"Neolithic",2)
		check(job.ok and stock.available(rid)==0,"Actual paid craft, no instantaneous prop stock")
		if job.ok:
			check(advance(owner,owner.current_day()+2,128,true),"Elapsed workshop craft completes")
			guide.refresh_live_readiness()
			check(stock.available(rid)==1 and guide.detail.text.contains("Available owned stock: 1"),"Actual finished stock reflected in cookware guide")
			check(stock.reserve_inputs({rid:1},"fixture:rev12:reserved"),"Reserve owned exact prop")
			check(guide.open_resource_reference(rid) and guide.detail.text.contains("Available owned stock: 0"),"Reserved object excluded from available inventory")
	check(guide.open_asset_reference("APE-000034") and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()=="civilian_stock_wooden_freight_pallet_stack","Existing pallet icon reused for new exact stock card")
	check(guide.open_asset_reference("PFD-000293") and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()=="dish_fufu","Exact new Fufu art links prepared dish stock")
	check(stock.audit().valid,"Actual production and UI preserve stock ledger")
	guide.queue_free()
	print("CITY_REV12_STOCK_VISUAL_LINKS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
