extends "res://game/tests/verify_construction.gd"
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Compaction=preload("res://game/tests/city_stock_icon_compaction_fixture.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const SPEC:="res://game/data/city_prepared_dishes.json"

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Exact current production catalog")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var w:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(w,stock,0,8)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner;profiles.bind_gameplay_scope(w,null,stock)
	var visuals:=Visuals.new();var compact:Dictionary=Compaction.references()
	var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(SPEC if FileAccess.file_exists(SPEC) else "res://tests/fixtures/city_prepared_dishes.json"))
	check(spec.visuals.size()==28,"Exact reviewed dish cohort, no extra art aliases")
	check(visuals.index.packs.size()==28,"28 active exact icon packs after compaction")
	var used_rects:Dictionary={}
	for rid in spec.visuals:
		var id:String=spec.visuals[rid]
		var p:Dictionary=profiles.inspect(id)
		check(p.resource_id==rid and p.name==catalog.resource_name(rid) and p.gameplay_connection.kind=="stock","Exact distinct dish stock profile "+id)
		var recipes:Array=catalog.recipes_for_output(rid)
		check(recipes.size()==1 and p.staged_recipe_links==[recipes[0].id] and p.recipes.size()==1,"Exact producer linked to original dish "+id)
		check(p.get("visual_alias_resources",[]).is_empty(),"No generic stock alias "+id)
		var icon:=visuals.resource_icon(rid)
		var artwork:=visuals.asset_icon(id)
		check(icon is AtlasTexture and artwork is AtlasTexture and icon.get_size()==Vector2(128,128) and artwork.get_size()==Vector2(128,128),"Actual imported original-cell stock and visual icon "+id)
		if icon is AtlasTexture and artwork is AtlasTexture:
			check(icon.region==artwork.region and not used_rects.has(compact[id].pack+str(icon.region)) and visuals.resource_visual(rid).pack==compact[id].pack and icon.region==compact[id].rect,"Unique exact same derivative atlas region "+id)
			used_rects[compact[id].pack+str(icon.region)]=true
	check(used_rects.size()==28 and visuals.order.size()<=2,"All 28 cells distinct with bounded existing icon cache")
	var absent:Dictionary=profiles.inspect("PFD-000001")
	check(not absent.has("resource_id") and absent.recipes.is_empty() and absent.gameplay_connection.kind=="reference","Unimplemented chole bhature remains reference without made-up stock")
	var dish:="dish_plain_dosa";var asset:="PFD-000027"
	var guide:=Guide.new(visuals);guide.asset_catalog=profiles;root.add_child(guide);guide.bind(catalog)
	guide.bind_workshop(owner,stock,func():return {"camp":true,"day":owner.current_day(),"era":"Bronze Age","techs":["food.hearth"],"city_v2":true,"flora_revision":9})
	check(guide.open_asset_reference(asset) and guide.icon.visible and guide._asset_resource_picker.get_selected_metadata()==dish,"Actual PFD asset card icon and stock link")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==0 and guide.selected_id==dish and guide.icon.visible and guide.detail.text.contains("Available owned stock: 0"),"Stock profile reflects live zero, not free food")
	var d:Dictionary=owner.definition("BLD-000031")
	add_materials(stock,d,"pfd-hearth",12)
	var placed:Dictionary=owner.place(d.id,0,80.0/w.radius,0,d.techs,false,"Bronze Age")
	check(placed.ok,"Actual compatible hearth construction")
	if placed.ok:
		check(owner.set_crew(placed.instance.id,5).ok,"Real construction crew")
		for day in range(1,15):
			check(advance(owner,day,128,true),"Completed authoritative calendar")
			if owner.is_operational(placed.instance.id):break
		check(owner.is_operational(placed.instance.id),"Real operational cooking site")
		var recipe:Dictionary=catalog.recipe("prepare_dish_plain_dosa")
		for input in recipe.inputs:check(stock.credit_external(input,int(recipe.inputs[input]),"fixture:pfd:"+input),"Finite exact ingredient "+input)
		var job:Dictionary=owner.start_recipe(placed.instance.id,recipe.id,["food.hearth"],"Bronze Age",2)
		check(job.ok and stock.available(dish)==0,"Real queued dish job without instant food")
		if job.ok:
			check(advance(owner,owner.current_day()+3,128,true),"Elapsed preparation labor actually completes")
			guide.refresh_live_readiness()
			check(stock.available(dish)==5 and guide.detail.text.contains("Available owned stock: 5"),"Completed dish recipe reflected in exact live stock card")
			check(guide.open_asset_reference(asset) and guide.icon.visible and guide.detail.text.contains("Plain dosa") and guide.detail.text.contains("5"),"Original asset inspection linked to actual owned output")
			check(stock.reserve_inputs({dish:2},"fixture:pfd:reserved"),"Reserve real prepared food")
			check(guide.open_resource_reference(dish) and guide.detail.text.contains("Available owned stock: 3"),"Food stock guide excludes escrow")
			check(stock.audit().valid,"No art/profile/recipe UI creates duplicate material")
	guide.queue_free()
	print("CITY_PFD_VISUAL_LINKS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
