extends "res://game/tests/verify_construction.gd"
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Compaction=preload("res://game/tests/city_stock_icon_compaction_fixture.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const DISH_SPEC:="res://game/data/city_prepared_dishes_rev11.json"
const APPAREL_SPEC:="res://game/data/city_apparel_stock.json"

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Exact latest production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var world:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(world,stock,0,8)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner;profiles.bind_gameplay_scope(world,null,stock)
	var visuals:=Visuals.new();var compact:Dictionary=Compaction.references()
	var dish:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DISH_SPEC))
	var clothing:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(APPAREL_SPEC))
	check(dish.visuals.size()==29 and clothing.visuals.size()==30,"Exact two reviewed 29/30 cohorts")
	check(visuals.index.packs.size()==28,"28 active exact packs under unchanged 32-pack budget")
	var regions:Dictionary={}
	for spec in [dish,clothing]:
		for rid in spec.visuals:
			var aid:String=spec.visuals[rid]
			var category:="Textile products" if aid.begins_with("WEA-") else "Food products"
			var expected_pack:String=compact[aid].pack
			var profile:Dictionary=profiles.inspect(aid)
			check(profile.resource_id==rid and profile.name==catalog.resource_name(rid) and profile.gameplay_connection.kind=="stock","Exact distinct real stock profile "+aid)
			check(catalog.resource(rid).category==category and profile.get("visual_alias_resources",[]).is_empty(),"No generic or cross-category stock alias "+aid)
			var recipes:Array=catalog.recipes_for_output(rid)
			if aid=="WEA-000109":
				var producers:Dictionary={}
				for recipe in recipes:producers[str(recipe.id)]=str(recipe.workstation)
				check(rid=="apparel_scraped_fur_winter_cloak" and recipes.size()==2 and producers=={"prepare_apparel_scraped_fur_winter_cloak":"BLD-000095","early_craft_rabbit_pelt_cloak":"BLD-000096"} and profile.staged_recipe_links==["prepare_apparel_scraped_fur_winter_cloak"] and profile.recipes==profiles.recipe_lines(rid) and profile.recipes.size()==2,"Exact historical staged cloak and two live producers "+aid)
			else:
				check(recipes.size()==1 and profile.staged_recipe_links==[recipes[0].id] and profile.recipes.size()==1,"Exact named recipe link "+aid)
			if category=="Textile products":check(profile.use.contains("No equipping") and profile.use.contains("protective"),"Explicit stock-only garment effect boundary "+aid)
			var item:Texture2D=visuals.resource_icon(rid);var appearance:Texture2D=visuals.asset_icon(aid)
			check(item is AtlasTexture and appearance is AtlasTexture and item.get_size()==Vector2(128,128) and appearance.get_size()==Vector2(128,128),"Actual imported 128px authored cell "+aid)
			if item is AtlasTexture and appearance is AtlasTexture:
				var key:=expected_pack+str(item.region)
				check(item.region==appearance.region and not regions.has(key) and visuals.resource_visual(rid).pack==expected_pack and item.region==compact[aid].rect,"Unique exact asset and stock atlas region "+aid)
				regions[key]=true
	check(regions.size()==59,"59 unique exact icon regions")
	check(visuals.resource_icon("dish_plain_dosa")!=null and visuals.order.size()<=2,"First dish atlas still works; existing two-atlas LRU bounded")
	var absent:Dictionary=profiles.inspect("WEA-000013")
	check(not absent.has("resource_id") and absent.gameplay_connection.kind=="reference","Unsupported steel-toe protective item remains reference")
	var garment:="apparel_cotton_tunic";var garment_asset:="WEA-000052"
	var guide:=Guide.new(visuals);guide.asset_catalog=profiles;root.add_child(guide);guide.bind(catalog)
	guide.bind_workshop(owner,stock,func():return {"camp":true,"day":owner.current_day(),"era":"Neolithic","techs":["fiber.weave"],"city_v2":true,"flora_revision":11})
	check(guide.open_asset_reference(garment_asset) and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()==garment,"Actual authored garment card opens exact stock link")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==0 and guide.selected_id==garment and guide.icon.visible and guide.detail.text.contains("Available owned stock: 0"),"Real stock zero, no free garment or fabricated equip")
	var d:Dictionary=owner.definition("BLD-000423")
	add_materials(stock,d,"rev11-cotton-hall",12)
	var placed:Dictionary=owner.place(d.id,0,80.0/world.radius,0,d.techs,false,"Neolithic")
	check(placed.ok,"Real compatible cotton weaving hall construction")
	if placed.ok:
		check(owner.set_crew(placed.instance.id,6).ok,"Actual construction labor")
		for day in range(1,21):
			check(advance(owner,day,128,true),"Authoritative construction calendar")
			if owner.is_operational(placed.instance.id):break
		check(owner.is_operational(placed.instance.id),"Real operational workshop")
		var recipe:Dictionary=catalog.recipe("prepare_apparel_cotton_tunic")
		for material in recipe.inputs:check(stock.credit_external(material,int(recipe.inputs[material]),"fixture:rev11:"+material),"Actual exact material "+material)
		var job:Dictionary=owner.start_recipe(placed.instance.id,recipe.id,["fiber.weave"],"Neolithic",2)
		check(job.ok and stock.available(garment)==0,"Paid actual garment recipe, no instant stock")
		if job.ok:
			check(advance(owner,owner.current_day()+2,128,true),"Actual garment work completed")
			guide.refresh_live_readiness()
			check(stock.available(garment)==1 and guide.detail.text.contains("Available owned stock: 1"),"Exact finished garment output reflected in live guide")
			check(stock.reserve_inputs({garment:1},"fixture:rev11:reserved"),"Actual owned garment escrow")
			check(guide.open_resource_reference(garment) and guide.detail.text.contains("Available owned stock: 0"),"Reserved garment excluded from available stock")
	check(stock.audit().valid,"No stock created by art inspection")
	check(guide.open_asset_reference("PFD-000002") and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()=="dish_rajma_chawal","Second exact named prepared-food card links stock with verified icon")
	guide.queue_free()
	print("CITY_REV11_STOCK_VISUAL_LINKS_QA checks=%d failures=%d"%( [tested,failed] ));quit(1 if failed else 0)
