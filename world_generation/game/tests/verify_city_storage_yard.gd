extends "res://game/tests/verify_construction_tiles.gd"
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
func deposit(owner,id:String,rid:String,n:int,point:Array,serial:int)->Dictionary:
	return owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":rid,"units":n,"serial":serial},point[0],point[1],owner.current_day())
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual stock catalog")
	var old:=Plots.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	def_data=Plots.expand_storage_yard(old)
	check(def_data.records.slice(0,old.records.size())==old.records and def_data.compatible_prefix_counts.back()==old.records.size(),"Exact prior prefix")
	var world:=TileWorld.new();var p=Production.new(catalog);var c=make(world,p,0,2)
	var yard:=Plots.STORAGE_YARD
	var small:=Plots.definition(yard,2,2);var bigger:=Plots.definition(yard,10,12)
	check(small.capacity==16 and bigger.capacity==480 and Plots.definition(yard,50,50).capacity==10000,"Exact bounded area capacity")
	check(bigger.stages[0].materials.oak_branch>small.stages[0].materials.oak_branch and bigger.stages[0].materials.river_pebble>small.stages[0].materials.river_pebble and bigger.stages[0].labor_hours>small.stages[0].labor_hours,"Real material and labor scaling")
	var a:Array=world.from_global_meters(750000.2,750000.3)
	var b:Array=world.from_global_meters(750009.2,750011.8)
	var drag:Dictionary=c.tile_drag(a,b,yard)
	check(drag.width==10 and drag.depth==12,"Actual integer drag")
	check(c.tile_drag(a,a,yard).width==2 and c.tile_drag(a,world.from_global_meters(750500,750500),yard).width==50,"Drag min and max respected")
	var geo:Array=[drag.lat,drag.lon]
	check(not c.assess(yard,geo[0],geo[1],0,[],"Stone Age",0,"standard",51,2).ok,"Oversized invalid")
	world.submerged=true
	check(not c.assess(yard,geo[0],geo[1],0,[],"Stone Age",0,"standard",10,12).ok,"No underwater plot")
	world.submerged=false
	var pre=c.place(yard,geo[0],geo[1],0,[],false,"Stone Age",0,"standard",10,12)
	check(pre.ok and pre.instance.tiles.width==10 and pre.instance.tiles.depth==12,"Actual starter construction blueprint")
	if not pre.ok:printerr(pre);quit(1);return
	var id:String=pre.instance.id
	check(not c.is_operational(id) and not deposit(c,id,"oak_branch",1,geo,1).ok,"No custody before work completed")
	check(not c.place(yard,geo[0],geo[1],0,[],false,"Stone Age",0,"standard",2,2).ok,"No overlapping plots")
	check(c.set_crew(id,2).ok and advance(c,1,64,true) and not c.is_operational(id),"Unfunded work cannot build free yard")
	add_materials(p,bigger,"yard")
	check(advance(c,12,64,true) and c.is_operational(id),"Actual paid bounded work completed")
	var receipt:Dictionary=p.reservation("build:"+id+":stage:0")
	check(receipt.status=="consumed" and receipt.requirements==bigger.stages[0].materials,"Exact scaled cost consumed once")
	check(p.credit_external("oak_branch",480,"test:yard:stock") and p.credit_external("deer_meat",1,"test:yard:fresh"),"Owned stock only")
	var n:int=p.available("oak_branch")
	check(not deposit(c,id,"deer_meat",1,geo,1).ok,"Fresh food rejected")
	var lot:Dictionary=deposit(c,id,"oak_branch",480,geo,1)
	check(lot.ok and p.available("oak_branch")==n-480,"Hold exact units once")
	var local:Dictionary=c.local_cache_view(id,geo[0],geo[1],12)
	check(local.ready and local.capacity==480 and local.used==480 and local.lot_limit==480 and local.choices.is_empty(),"Full dynamic capacity from real record")
	check(not deposit(c,id,"oak_branch",1,geo,2).ok,"Overfill rejected")
	check(c.settlement_needs_snapshot().get("cache_full",0)==1 or c.settlement_needs_snapshot().get("rows",[]).any(func(row):return row.get("stage","").begins_with("480/480")),"Actual full capacity report")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(c.snapshot()))
	var stock:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()))
	var p2=Production.new(catalog);check(p2.restore(stock),"Actual stock restore")
	var restored=make(world,p2)
	check(restored.restore(saved),"Dynamic sized full lot restore")
	check(JSON.stringify(restored.snapshot())==JSON.stringify(c.snapshot()),"Exact building restore")
	var tampered:=saved.duplicate(true);tampered.buildings[0].plot_width=9
	check(not restored.restore(tampered),"Forged geometry rejected")
	check(restored.local_cache_view(id,geo[0],geo[1],12).used==480,"Rejected tamper preserves state")
	# Verify exact reserve release, no duplicate or newly minted units.
	var ret:Dictionary=restored.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot.receipt},geo[0],geo[1],12)
	check(ret.ok and p2.available("oak_branch")==n and p2.reservation(lot.receipt).status=="released","Retrieve original lot")
	check(not restored.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot.receipt},geo[0],geo[1],12).ok,"No duplicate release")
	# Advanced durable goods are admitted only after actual stock ownership.
	# This paid yard and its real ledger use the same reservation/restore path.
	for rid in Storage.OPEN_YARD_DURABLE:
		check(not p2.resource(rid).is_empty(),"Exact canonical outdoor admissible resource "+rid)
	for rid in ["oak_plank","fired_brick","copper_ingot","cork_sheet_stock","steel_rebar"]:
		check(not deposit(restored,id,rid,20,geo,2).ok,"No unowned advanced stock minted "+rid)
		check(p2.credit_external(rid,20,"test:yard:acquired:"+rid),"Existing canonical fixture acquisition for "+rid)
	var advanced_lots:=[]
	var rid_index:=0
	for rid in ["oak_plank","fired_brick","copper_ingot","cork_sheet_stock","steel_rebar"]:
		rid_index+=1
		var advanced:=deposit(restored,id,rid,20,geo,1+rid_index)
		check(advanced.ok and p2.available(rid)==0,"Actual 20 units in outdoor custody "+rid)
		if advanced.ok:advanced_lots.append(advanced.receipt)
	check(restored.local_cache_view(id,geo[0],geo[1],12).used==100 and restored.open_storage_groups(id).size()==5,"Five genuine independent material groups")
	for banned in ["deer_meat","crude_oil","quicklime","concrete_mix","lead_ingot","titanium_sponge"]:
		check(p2.credit_external(banned,1,"test:yard:rejected:"+banned),"Own rejected stock "+banned)
		var before:=p2.available(banned)
		check(not deposit(restored,id,banned,1,geo,7).ok and p2.available(banned)==before,"Incompatible outdoor deposit rejected without stock loss "+banned)
	var adv_saved:Dictionary=JSON.parse_string(JSON.stringify(restored.snapshot()))
	var adv_stock:Dictionary=JSON.parse_string(JSON.stringify(p2.snapshot()))
	var p3=Production.new(catalog);check(p3.restore(adv_stock),"Advanced stock ledger restored")
	var advanced_clone=make(world,p3);check(advanced_clone.restore(adv_saved),"Actual advanced custody restores")
	check(advanced_clone.open_storage_groups(id)==restored.open_storage_groups(id),"Exact five advanced groups survive restoration")
	for token in advanced_lots:
		check(advanced_clone.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":token},geo[0],geo[1],12).ok,"Retrieve restored advanced stock")
	for rid in ["oak_plank","fired_brick","copper_ingot","cork_sheet_stock","steel_rebar"]:
		check(p3.available(rid)==20,"Exact advanced stock returned "+rid)
	check(advanced_clone.open_storage_groups(id).is_empty() and p3.audit().valid,"No advanced ghost stock or fabricated material")
	check(Classifier.building(small,catalog,c).effects.has("owned_storage"),"Playable compiler recognizes exact owner")
	var profile=Profiles.new(catalog);profile.construction_catalog=c
	check(profile.definition(yard).name=="Open dry storage yard","Gameplay-only profile")
	var mesh:=Plots.mesh(yard,50,50)
	check(mesh!=null and mesh.get_aabb().size.x<=50.01 and mesh.get_aabb().size.z<=50.01 and mesh.surface_get_array_len(0)<1000,"Bounded procedural model")
	# Old fixed-cache saves still restore with exact 25-unit capacity, no rewrite.
	def_data=old;var legacy_stock=Production.new(catalog);var legacy=make(world,legacy_stock)
	var fixed:Dictionary=legacy.definition("BLD-000021")
	add_materials(legacy_stock,fixed,"fixed")
	var placed:Dictionary=legacy.place(fixed.id,geo[0],geo[1],0,fixed.techs,true)
	check(placed.ok and legacy.set_crew(placed.instance.id,2).ok and advance(legacy,10,64,true) and legacy.is_operational(placed.instance.id),"Legacy fixed cache complete")
	var legacy_data:=legacy.snapshot();def_data=Plots.expand_storage_yard(old)
	var legacy_clone=make(world,legacy_stock)
	check(legacy_clone.restore(JSON.parse_string(JSON.stringify(legacy_data))),"Exact old prefix save restores")
	check(legacy_clone.local_cache_view(placed.instance.id,geo[0],geo[1],10).capacity==25 and not legacy_clone.get_instance(placed.instance.id).has("plot_width"),"Old basket capacity unchanged")
	print("CITY_STORAGE_YARD_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
