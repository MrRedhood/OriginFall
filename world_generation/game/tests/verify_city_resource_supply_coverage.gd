extends "res://game/tests/verify_construction.gd"
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const Botanical=preload("res://game/scripts/botanical_clipping.gd")
const Seeds=preload("res://game/scripts/wild_seed_sites.gd")
const Farms=preload("res://game/scripts/city_crop_farms.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Hunt=preload("res://game/scripts/citizen_hunting.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")

class SurfaceFixture:
	extends RefCounted
	const RADIUS_M:=892062058.076
	var world_seed:=333
	var shape:=16
	var roll:=.1
	var water:="none"
	var bank:=false
	var center:Array=[]
	func lattice(_r:int,_c:int,_a:int,_b:int)->float:return roll
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:
		return [lat+north/RADIUS_M,lon+east/RADIUS_M]
	func sample(lat:float,lon:float,_day:int)->Dictionary:
		var actual_water:="river" if bank and (lat!=center[0] or lon!=center[1]) else water
		return {"water":actual_water,"salinity":"fresh" if actual_water!="none" else "","water_depth_m":1.0,"landform_id":shape,"ocean":0,"freshwater_distance_m":8.0}

func has_kind(row:Dictionary,kind:String)->bool:
	return row.routes.any(func(r):return str(r.kind)==kind)

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	def_data=Industry.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FixtureWorld.new();var stock:=Production.new(catalog);var owner=make(w,stock,0,8)
	var model:=Supply.new(catalog)
	var context={"camp":true,"city_v2":true,"flora_revision":8}
	var source:=SurfaceFixture.new()
	var ix:=Loose.source_indices(source,0,0)
	source.center=Loose.source_point(source,ix[0],ix[1])
	var expected:Array[String]=[]
	for shape in [16,19,3,17]:
		source.shape=shape
		for roll in [.1,.3,.5,.7,.9]:
			source.roll=roll
			var d:=Loose.geographic_source(source,ix[0],ix[1])
			if not d.is_empty() and d.resource_id not in expected:expected.append(d.resource_id)
	source.shape=21;source.bank=true
	for roll in [.1,.3,.6,.9]:
		source.roll=roll
		var d:=Loose.geographic_source(source,ix[0],ix[1])
		if not d.is_empty() and d.resource_id not in expected:expected.append(d.resource_id)
	source.bank=false
	for water in ["river","freshwater lake"]:
		source.water=water
		var d:=Loose.geographic_source(source,ix[0],ix[1])
		if not d.is_empty() and d.resource_id not in expected:expected.append(d.resource_id)
	var legacy_expected:Array=Supply.SURFACE_IDS+["limestone"]+Loose.CALDERA_CHOICES
	check(expected.size()==legacy_expected.size() and legacy_expected.all(func(id):return id in expected),"All actual legacy geographic source branches covered by fixture")
	check(str(model.source_routes("limestone",8,false)[0].detail).contains("legacy karst") and model.source_routes("limestone",8,false,false).is_empty() and str(model.source_routes("limestone",8,true)[0].detail).contains("V2 finite"),"V2 finite margin and spherical karst provenance separated; old planar V1 has no limestone source")
	for id in expected:
		var row:=model.describe(id,owner,stock,context)
		check(row.nearby_discovery and row.can_search_nearby and row.available_units==0,"Real geographical source route, no stock grant "+id)
	for asset in Supply.LITTER_ASSETS:
		for id in Loose.plant_resource_ids(asset):
			check(model.describe(id,owner,stock,context).nearby_discovery,"Exact finite mature-plant litter route "+id)
	var data:Dictionary=Binding.for_revision(8)
	var plant_count:=0;var valid_lanes:=true
	for asset in data.profiles:
		for lane in data.profiles[asset].lanes:
			var id:String=data.profiles[asset].lanes[lane]
			var row:=model.describe(id,owner,stock,context)
			valid_lanes=valid_lanes and row.routes.any(func(r):return r.kind=="plant" and r.get("asset_id")==asset and r.get("lane")==lane)
			plant_count+=1
	check(valid_lanes and plant_count>50,"All validated natural plant lanes preserved: "+str(plant_count))
	for id in Seeds.stock_for_revision(8):
		var row:=model.describe(id,owner,stock,context)
		check(has_kind(row,"wild_seed") and not row.routes.any(func(r):return r.kind=="nearby" and "seed" in r.detail),"Wildcard seed search distinguished from targeted Nearby")
	check(not has_kind(model.describe("bread_wheat",owner,stock,{"flora_revision":0,"city_v2":false}),"wild_seed"),"No city wildcard seed route in old mode")
	for seed in Farms.CROPS:
		if not Farms.crop_supported_at_revision(seed,8):continue
		var crop:Dictionary=Farms.CROPS[seed]
		var id:=str(crop.get("output",seed))
		var row:=model.describe(id,owner,stock,context)
		check(row.routes.any(func(r):return r.kind=="farm" and r.get("input_id")==seed and r.get("field_kind")==crop.kind),"Actual farm output matches exact seed/field policy "+id)
	var new_context={"camp":true,"city_v2":true,"flora_revision":11}
	for asset in Botanical.PRODUCTS:
		var resource:String=Botanical.PRODUCTS[asset][0]
		check(not model.describe(resource,owner,stock,context).routes.any(func(r):return r.kind=="plant" and r.get("lane")=="loose") and model.describe(resource,owner,stock,new_context).routes.any(func(r):return r.kind=="plant" and r.get("lane")=="loose" and r.get("asset_id")==asset),"Revision10/11 exact selected clipping route "+resource)
	for seed in Farms.VEGETABLE_CROPS:
		var result:Dictionary=Farms.CROPS[seed]
		var output:=str(result.get("output",seed))
		check(not has_kind(model.describe(seed,owner,stock,context),"wild_seed") and has_kind(model.describe(seed,owner,stock,new_context),"wild_seed"),"New vegetable source belongs to rev11 only "+seed)
		check(model.describe(output,owner,stock,new_context).routes.any(func(r):return r.kind=="farm" and r.get("input_id")==seed),"New exact vegetable field source "+output)
	var specialty_context={"camp":true,"city_v2":true,"flora_revision":12}
	for seed in Farms.FIELD12_CROPS:
		var output:=str(Farms.CROPS[seed].get("output",seed))
		check(not has_kind(model.describe(seed,owner,stock,new_context),"wild_seed") and has_kind(model.describe(seed,owner,stock,specialty_context),"wild_seed"),"Revision12 exact finite crop propagule "+seed)
		check(model.describe(output,owner,stock,specialty_context).routes.any(func(r):return r.kind=="farm" and r.get("input_id")==seed),"Exact new specialty field source "+output)
	var orchard_context={"camp":true,"city_v2":true,"flora_revision":13}
	for asset in Orchards.SPECIES:
		var tree:Array=Orchards.SPECIES[asset]
		check(not has_kind(model.describe(tree[0],owner,stock,specialty_context),"wild_seed") and has_kind(model.describe(tree[0],owner,stock,orchard_context),"wild_seed"),"Revision13 exact orchard seed route "+tree[0])
		check(model.describe(tree[1],owner,stock,orchard_context).routes.any(func(r):return r.kind=="cultivation" and r.get("input_id")==tree[0] and r.get("asset_id")==asset),"Exact growing orchard fruit route "+tree[1])
	var orchard14_context={"camp":true,"city_v2":true,"flora_revision":14}
	for asset in Orchards.SPECIES14:
		var tree:Array=Orchards.SPECIES14[asset]
		check(not has_kind(model.describe(tree[0],owner,stock,orchard_context),"wild_seed") and has_kind(model.describe(tree[0],owner,stock,orchard14_context),"wild_seed"),"Revision14 finite orchard seed "+tree[0])
		check(model.describe(tree[1],owner,stock,orchard14_context).routes.any(func(r):return r.kind=="cultivation" and r.get("input_id")==tree[0] and r.get("asset_id")==asset),"Exact new perennial product route "+tree[1])
	var field15_context={"camp":true,"city_v2":true,"flora_revision":15}
	for seed in Farms.FIELD15_CROPS:
		var output:=str(Farms.CROPS[seed].get("output",seed))
		check(not has_kind(model.describe(seed,owner,stock,orchard14_context),"wild_seed") and has_kind(model.describe(seed,owner,stock,field15_context),"wild_seed"),"Revision15 exact finite field propagule "+seed)
		check(model.describe(output,owner,stock,field15_context).routes.any(func(r):return r.kind=="farm" and r.get("input_id")==seed),"Exact new field material source "+output)
	for asset in Hunt.BASIC:
		for id in Hunt.BASIC[asset]:check(has_kind(model.describe(id,owner,stock,context),"hunting"),"Finite hunting product route "+id)
	for asset in Hunt.SPECIAL:
		for id in Hunt.SPECIAL[asset]:check(has_kind(model.describe(id,owner,stock,context),"hunting"),"Specialized hunting product route "+id)
	check(model.describe("wild_bird_feather",owner,stock,context).nearby_discovery,"Shed bird feather is real nearby collection")
	check(has_kind(model.describe("plantain_leaf",owner,stock,context),"cultivation"),"Revision8 actual herb cultivation")
	check(not has_kind(model.describe("plantain_leaf",owner,stock,{"flora_revision":0,"city_v2":false}),"cultivation"),"No invented older-world cultivation")
	check(has_kind(model.describe("rainwater",owner,stock,context),"water_service"),"Actual rainwater basin route")
	check(not model.describe("rainwater",owner,stock,context).nearby_discovery,"Basin water is not direct nearby surface collection")
	check(model.describe("obsidian",owner,stock,context).nearby_discovery,"Actual V2 volcanic margin obsidian is discoverable")
	check(not model.describe("obsidian",owner,stock,{"flora_revision":8,"city_v2":false}).nearby_discovery,"No obsidian V2 surface mechanism inferred for older mode")
	var no_source:=model.describe("silicon_wafer",owner,stock,context)
	check(not no_source.nearby_discovery and no_source.routes.is_empty(),"Unsupported raw/advanced stock has no fabricated source")
	check(not model.describe("wild_apple",owner,stock,context).nearby_discovery and has_kind(model.describe("wild_apple",owner,stock,context),"plant"),"Apple must be collected on actual living plant, not Nearby")
	check(model.describe("oak_branch",owner,stock,context).available_known and model.describe("oak_branch",owner,stock,context).available_units==0,"Actual known zero")
	check(stock.credit_external("oak_branch",5,"fixture:owned-branch"),"Finite actual owned stock")
	check(model.describe("oak_branch",owner,stock,context).status=="available","Real funded stock status")
	check(stock.reserve_inputs({"oak_branch":3},"fixture:branch-escrow"),"Real reserved stock")
	check(model.describe("oak_branch",owner,stock,context).available_units==2,"Only unreserved stock displayed")
	var snap:=stock.snapshot()
	for i in 20:model.describe("oak_branch",owner,stock,context)
	check(stock.snapshot()==snap,"Repeated source inspections do not mutate stock")
	check(model.describe("oak_branch",owner,null,context).available_known==false,"No active ledger never pretends live stock")
	check(not model.describe("oak_branch",owner,null,context).can_search_nearby,"Reference-only guide cannot invoke a world transaction")
	check(model.describe("not_real_stock",owner,stock,context).is_empty(),"Unknown resource rejected")
	var fuel:=model.describe("dry_firewood",owner,stock,context)
	check(fuel.producers.any(func(q):return q.id=="shelter_dry_firewood_small" and q.connected),"Verified producer and real compatible station route")
	check(model.describe("dry_firewood",null,stock,context).producers.all(func(q):return not q.connected),"No construction owner no executable producer claim")
	var count:={"available":0,"conditional_route":0,"opening_supply_only":0,"recipe_reference_only":0,"reference_only":0}
	var all_valid:=true
	for id in catalog.resource_ids():
		var row:=model.describe(id,owner,stock,context)
		all_valid=all_valid and row.resource_id==id and count.has(row.status)
		if not all_valid:break
		count[row.status]+=1
	check(all_valid,"All canonical resource IDs get an honest availability status")
	var guide:=Guide.new()
	guide.asset_catalog=Profiles.new(catalog)
	guide.asset_catalog.construction_catalog=owner
	root.add_child(guide);guide.bind(catalog);guide.bind_workshop(owner,stock,func():return context)
	var saw:Array=[]
	guide.gathering_requested.connect(func(resource_id):saw.append(resource_id))
	check(guide.open_resource_reference("oak_branch") and guide.detail.text.contains("Available owned stock: 2") and guide.gather_button.get_parent().visible,"Actual resource UI shows net owned stock and supported Nearby button")
	guide.gather_button.pressed.emit()
	check(saw==["oak_branch"],"Actual supported Nearby action issues exact resource identity")
	check(stock.release_reservation("fixture:branch-escrow"),"Release actual UI fixture's escrow")
	guide.refresh_live_readiness()
	check(guide.detail.text.contains("Available owned stock: 5") and guide.selected_id=="oak_branch","Stock guide refreshes authoritative inventory without losing selected identity")
	check(guide.open_resource_reference("wild_apple") and guide.detail.text.contains("Inspect a living") and not guide.gather_button.get_parent().visible,"Living-plant source is explained, not falsely nearby")
	check(guide._asset_resource_picker.item_count>0 and guide._asset_resource_picker.get_selected_metadata().kind=="asset","Source asset navigation is available")
	guide._asset_resource_button.pressed.emit()
	check(guide.mode.selected==2 and str(guide.selected_id).begins_with("PLT-"),"Source route opens actual asset guide")
	check(guide.open_resource_reference("silicon_wafer") and not guide.gather_button.get_parent().visible,"Unsupported direct source hidden")
	guide.gather_button.pressed.emit()
	check(saw.size()==1,"Hidden unsupported direct gathering cannot emit")
	check(guide.open_resource_reference("dry_firewood"),"Open actual produced stock reference")
	var producer_index:=-1
	for i in guide._asset_resource_picker.item_count:
		var link:Dictionary=guide._asset_resource_picker.get_item_metadata(i)
		if link.get("id")=="shelter_dry_firewood_small":producer_index=i;break
	check(producer_index>=0,"Actual producer route present in resource guide")
	if producer_index>=0:
		guide._asset_resource_picker.select(producer_index);guide._asset_resource_button.pressed.emit()
		check(guide.mode.selected==1 and guide.selected_id=="shelter_dry_firewood_small","Exact selected producer opens validated recipe")
	check(stock.audit().valid,"UI inspection and navigation never mint or consume stock")
	guide.queue_free()
	print("CITY_RESOURCE_SUPPLY_QA checks=%d failures=%d routes=%s"%[tested,failed,str(count)])
	quit(1 if failed else 0)
