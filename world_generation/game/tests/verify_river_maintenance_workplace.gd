extends "res://game/tests/verify_early_workplaces.gd"
## Existing exact exterior, finite local bank-source evidence, 519 replay,
## and actual construction/maintenance dependencies. No extraction grant.
const River=preload("res://game/scripts/river_workplace_catalog.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Regional=preload("res://game/tests/verify_regional_flora_revision3.gd")
const Raw=preload("res://game/tests/verify_raw_stock_flora_revision6.gd")
const STONE_ROW=58708305
const STONE_COL=136577543
const STONE_ID="SITE:1234567:58708305:136577543:river_pebble"
func collect_pebbles(w,s,wanted:int)->void:
	var seen:Dictionary={};var visited:=0
	for river in w.features.rivers:
		for cell in river.path:
			var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH));visited+=1
			for z in range(-2,3):
				for x in range(-2,3):
					var p:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
					var ix:Array=s.loose._site_indices(p[0],p[1]);var d:Dictionary=s.loose._site_definition(ix[0],ix[1])
					if d.get("resource_id")!="river_pebble" or seen.has(d.id):continue
					seen[d.id]=true
					while s.production.available("river_pebble")<wanted:
						var receipt:Dictionary=s.gather_loose(d.id,d.lat,d.lon,s.construction.current_day())
						if not receipt.ok:break
						ck(receipt.units>0 and receipt.resource_id=="river_pebble","Actual finite bank source")
					if s.production.available("river_pebble")>=wanted:return
			if visited>=12000:return
func build(w,e,s,anchor:Dictionary,definition:String,days:int)->String:
	var d:int=s.construction.current_day()
	var site:=workplace_site(w,s,e,anchor,definition,d)
	ck(not site.is_empty(),"Actual valid cleared placement "+definition)
	if site.is_empty():return ""
	var id:=place(s,definition,site,2)
	if id.is_empty():return ""
	ck(not s.construction.is_operational(id),"New building does not produce before stages")
	day_to(e,s,d+days)
	ck(s.construction.is_operational(id),"Actual completed stages "+definition)
	return id if s.construction.is_operational(id) else ""
func run()->void:
	var w=World.new();ck(w.new_world(1234567,8),"Actual current signed generated world")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual ordinary ecology")
	var old=Session.new();ck(old.configure(w,Catalog.new("res://tests/fixtures/production_catalog_519.json")),"Exact historical 519 catalog owner")
	var raw_defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var previous:Dictionary=Early.expand(Paths.expand_road(Paths.expand(preload("res://game/scripts/campus_catalog.gd").expand(raw_defs))))
	var with_river:Dictionary=River.expand(previous)
	var civic=preload("res://game/scripts/civic_catalog.gd")
	ck(previous.records.size()==114 and with_river.records.size()==115 and previous.records==with_river.records.slice(0,114) and with_river.records[114].id==River.ID,"River workplace preserves all 114 earlier identities")
	ck(old.definitions.records.size()==118 and old.definitions.records.slice(0,115)==with_river.records and old.definitions.records.slice(115)==civic.data().records,"Three civic records follow the complete river catalog")
	var old_hash:String
	old.definitions=previous
	ck(old.construction.configure(w,old.production,previous,0,2),"Exact historical 114 building owner")
	old_hash=old.construction.catalog_fingerprint()
	old.water_service=Water.new(w,old.production,old.construction);old.construction.set_utility_service(old.water_service);old.cultivation=Cult.new(w,old.production,old.construction,old.water_service);old.quotas=Quota.new(old.construction,old.production,Session.TECHS,Session.ERA)
	ck(old.ensure_gathering(e),"Actual historical geography and gathering")
	old.set_site_async_generation(false)
	ck(old.production.inventory_snapshot().is_empty(),"No free starting stock")
	var genuine:Dictionary=old.loose._site_definition(STONE_ROW,STONE_COL)
	ck(genuine.id==STONE_ID and genuine==Loose.geographic_source(w,STONE_ROW,STONE_COL),"New pure geographic helper exactly preserves authoritative source identity")
	var source:Dictionary=Loose.nearby_river_pebble(w,genuine.lat,genuine.lon)
	ck(not source.is_empty() and source.id==STONE_ID and source.capacity==genuine.capacity,"Actual source evidence has no duplicated resource or extraction")
	harvest_bank(w,old);collect_pebbles(w,old,85)
	ck(old.production.available("river_pebble")>=85 and old.production.available("river_gravel")==0,"Actual finite structural stone; no initial gravel credited")
	var oak:=collect_region(w,e,old,26,"oak_branch",22)
	if oak.is_empty():quit(1);return
	ck(old.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok,"Actual structural timber")
	collect_region(w,e,old,55,"willow_twig",4)
	collect_region(w,e,old,55,"willow_branch",8)
	collect_region(w,e,old,171,"common_reed",95)
	ck(old.production.available("oak_branch")>=22 and old.production.available("willow_twig")>=4 and old.production.available("willow_branch")>=8 and old.production.available("common_reed")>=95,"Actual finite repair and construction inputs")
	for loc in Regional.LOCATIONS[1234567]:
		if loc[0]!="PLT-000029":continue
		var tree:=plant_at(w,loc[1],loc[2],loc[0])
		ck(not tree.is_empty() and old.gather_plant(e,tree,"wood",tree.lat,tree.lon).ok and old.production.available("chestnut_log")>=10,"Actual exact regional timber for preceding route")
	for loc in Raw.RAW_LOCS[1234567]:
		if loc[0]!="PLT-000009":continue
		var fruit:=plant_at(w,loc[1],loc[2],loc[0])
		ck(not fruit.is_empty() and old.gather_plant(e,fruit,"edible",fruit.lat,fruit.lon).ok and old.production.available("sloe")>=6,"Actual exact regional forage")
	if failures>0:quit(1);return
	var hearth:=build(w,e,old,oak,"BLD-000031",3)
	if hearth.is_empty():quit(1);return
	for i in range(3):
		if execute(e,old,hearth,"reed_fiber_from_whole_reed",1).is_empty():quit(1);return
	for i in range(4):
		if execute(e,old,hearth,"reed_thatch_from_reed",1).is_empty():quit(1);return
	if execute(e,old,hearth,"sort_whole_reed_culms",1).is_empty():quit(1);return
	var camp:=build(w,e,old,old.construction.get_instance(hearth),"BLD-000121",6)
	if camp.is_empty():quit(1);return
	var d:int=old.construction.current_day()
	var pending:Dictionary=old.command({"api":1,"action":"start_recipe","instance_id":camp,"recipe_id":"wood_camp_split_chestnut_log","workers":1},d)
	ck(pending.ok and old.production.available("green_firewood")==0,"Actual new 519 route pending, no free output")
	var saved:="user://river_prior519.json";var prior_inventory:=JSON.stringify(old.production.inventory_snapshot(),"",true,true)
	ck(old.save(e,saved),"Genuine prior 519/114 complete checkpoint")
	var s=Session.new();ck(s.configure(w) and s.construction.catalog_fingerprint()!=old_hash,"Actual 522/118 owner")
	var restored:Dictionary=s.restore_file(saved)
	ck(not restored.is_empty() and s.production.job(pending.job_id).status=="running" and JSON.stringify(s.production.inventory_snapshot(),"",true,true)==prior_inventory,"Exact historical 519/114 pending state restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology;old.close_site_clearance();s.set_site_async_generation(false)
	day_to(e,s,d+1)
	ck(s.production.available("green_firewood")==6,"Earlier actual fuel receipt settled once")
	var dryer:=build(w,e,s,s.construction.get_instance(camp),"BLD-000132",12)
	if dryer.is_empty():quit(1);return
	# A nearby true source is mandatory. An arbitrary far woodland cannot
	# gain a special river station simply by having pebbles in global stock.
	d=s.construction.current_day()
	var remote:Dictionary=s.construction.assess(River.ID,oak.lat,oak.lon,d,Session.TECHS,Session.ERA)
	ck(not remote.ok and remote.blockers.any(func(x):return str(x).contains("finite river pebble source")),"Actual inland false site rejected")
	var site:=workplace_site(w,s,e,genuine,River.ID,d)
	ck(not site.is_empty(),"Actual dry bank site near canonical finite pebble source")
	if site.is_empty():quit(1);return
	var proof:Dictionary=Loose.nearby_river_pebble(w,site.lat,site.lon,d)
	ck(not proof.is_empty() and w.distance_m(site.lat,site.lon,proof.lat,proof.lon)<=96.0 and Loose.dry_pebble_route(w,site.lat,site.lon,proof,d) and proof==s.loose._site_definition(int(proof.id.get_slice(":",2)),int(proof.id.get_slice(":",3))),"Actual source within bounded placement reach and exact legacy owner lookup")
	var timing:Array[float]=[]
	for i in range(20):
		var started:=Time.get_ticks_usec()
		var seen:=Loose.nearby_river_pebble(w,site.lat,site.lon,d)
		timing.append(float(Time.get_ticks_usec()-started)/1000.0)
		ck(seen==proof,"Read-only repeated placement-source query exact")
	timing.sort()
	print("RIVER_SITE_QUERY host_ms median=",timing[10]," p95=",timing[18]," max=",timing[-1])
	var before_stock:int=s.production.available("river_gravel")
	var river:=place(s,River.ID,site,2)
	ck(not river.is_empty() and not s.construction.is_operational(river) and s.production.available("river_gravel")==before_stock,"Staged river building no stock grant")
	ck(not s.command({"api":1,"action":"start_recipe","instance_id":river,"recipe_id":"river_station_grade_pebbles","workers":1},d).ok,"Incomplete station cannot manufacture")
	day_to(e,s,d+7)
	ck(s.construction.is_operational(river) and s.production.available("river_gravel")==0,"Completed physical station alone yields no gravel")
	var guide=Guide.new();root.add_child(guide);guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(site.lat,site.lon));await process_frame
	for pair in [["river_station_grade_pebbles",river],["wood_camp_sort_willow_maintenance",camp],["shelter_dry_firewood_small",dryer]]:
		var rid:String=pair[0];var instance:String=pair[1]
		ck(guide.find_reference(rid,true)==1 and guide.select_reference(rid) and guide.station_choices.get_selected_metadata()==instance,"Actual station/route guide "+rid)
		ck(not s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":rid,"workers":1},s.construction.current_day()).ok,"Wrong physical station rejected "+rid)
	var first_day:int=s.construction.current_day()
	var pebble_before:int=s.production.available("river_pebble")
	var j:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":river,"recipe_id":"river_station_grade_pebbles","workers":1},first_day)
	ck(j.ok and s.production.available("river_pebble")==pebble_before-12 and s.production.available("river_gravel")==0,"Only exact finite owned pebbles reserved")
	var partial:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	restored=s.load_snapshot(partial)
	ck(not restored.is_empty() and s.production.available("river_pebble")==pebble_before-12 and s.production.job(j.job_id).status=="running","New river recipe escrow restored and distinct station identity")
	if restored.is_empty():quit(1);return
	e=restored.ecology;guide.bind_workshop(s.construction,s.production,func():return s.context(site.lat,site.lon))
	day_to(e,s,first_day+1)
	ck(s.production.available("river_gravel")==10 and s.production.job(j.job_id).status=="completed","One actual new gravel receipt")
	if execute(e,s,river,"river_station_grade_pebbles",1).is_empty():quit(1);return
	if execute(e,s,camp,"wood_camp_sort_willow_maintenance",1).is_empty():quit(1);return
	if execute(e,s,dryer,"shelter_dry_firewood_small",1).is_empty():quit(1);return
	ck(s.production.available("river_gravel")==20 and s.production.available("willow_twig")>=6 and s.production.available("dry_firewood")==3 and s.production.available("green_firewood")==1,"Exact new maintenance outputs")
	if execute(e,s,hearth,"camp_dry_sloe",2).is_empty():quit(1);return
	ck(s.production.available("dry_firewood")==2 and s.production.available("camp_dried_wild_forage")==3,"Actual smaller fuel batch used in already-authorized household recipe")
	var path:=build(w,e,s,s.construction.get_instance(river),Paths.ID,3)
	if path.is_empty():quit(1);return
	ck(s.production.available("river_gravel")==8 and s.construction.is_operational(path),"Actual footpath consumes exactly twelve produced gravel units")
	d=s.construction.current_day()
	day_to(e,s,d+1)
	var repair:Dictionary=s.command({"api":1,"action":"repair","instance_id":path},d+1)
	ck(repair.ok,"Actual worn footpath eligible for maintenance")
	if not repair.ok:print(repair);quit(1);return
	day_to(e,s,d+2)
	ck(s.construction.is_operational(path) and s.production.available("river_gravel")==6 and s.construction.get_instance(path).condition==10000,"Actual scheduled footpath repair consumes two exact produced gravel")
	d=s.construction.current_day()
	var twig_before:int=s.production.available("willow_twig")
	repair=s.command({"api":1,"action":"repair","instance_id":river},d)
	ck(repair.ok,"Actual worn river station eligible for upkeep")
	day_to(e,s,d+1)
	ck(s.construction.get_instance(river).condition==10000 and s.production.available("willow_twig")==twig_before-2,"New dedicated willow sorting supports real station upkeep")
	# Exact original authored model and ordinary individual rendering.
	var pack:=load("res://game/building_assets/"+River.PACK) as PackedScene
	ck(pack!=null and FileAccess.get_sha256("res://game/building_assets/"+River.PACK)==River.PACK_SHA,"Exact existing source pack")
	if pack==null:quit(1);return
	var node:=pack.instantiate();var meshes:Dictionary={};mesh_map(node,meshes);node.free()
	for role in River.ROLES.values():
		var name:=str(River.ID)+"-"+str(role)
		ck(meshes.has(name) and meshes[name].get_surface_count()>0,"Verified exact exterior mesh role "+name)
	var presenter=Presenter.new();root.add_child(presenter);ck(presenter.bind(w,s.construction),"Actual presenter includes approved new exterior")
	var loc:Dictionary=s.construction.get_instance(river);w.set_anchor(loc.lat,loc.lon);var shown:Dictionary={}
	for i in range(250):
		presenter.refresh(loc.lat,loc.lon,200);await create_timer(.01).timeout;shown=presenter.view_snapshot()
		if shown.meshes.has(river):break
	ck(shown.meshes.has(river) and str(shown.meshes[river].mesh).begins_with(River.ID+"_"),"Actual individual station exterior rendered")
	var profiles=Profiles.new(s.catalog);profiles.construction_catalog=s.construction
	# Preserve all original exact routes and independently require the three
	# newly integrated species-specific manure drying recipes. Comparing
	# actual formatted lines, not just a mutable total, catches unrelated
	# aliases or loss of an original station product.
	ck(profiles.inspect(River.ID).find.contains("96m") and exact_tap_station(s,profiles,River.ID,["river_station_grade_pebbles"]) and exact_tap_station(s,profiles,"BLD-000121",["wood_camp_bundle_oak_branch","wood_camp_bundle_willow_branch","wood_camp_bundle_willow_twig","wood_camp_split_chestnut_log","wood_camp_split_stone_pine_log","wood_camp_split_jackfruit_tree_log","wood_camp_sort_willow_maintenance"]) and exact_tap_station(s,profiles,"BLD-000132",["dry_firewood","dry_cattle_manure","dry_sheep_manure","dry_goat_manure","shelter_dry_firewood_small","foodlane4_dry_chicken_manure","foodlane4_dry_duck_manure","foodlane4_dry_turkey_manure"]),"Actual tap profiles show every original and exact new species-qualified station route")
	var final:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(final).is_empty() and peer.production.snapshot()==s.production.snapshot() and s.production.audit().valid,"Exact complete world and maintenance receipts restored")
	var forged:Dictionary=final.duplicate(true)
	for b in forged.construction.buildings:
		if b.id==river:
			b.lat=oak.lat;b.lon=oak.lon;b.height_m=w.sample(b.lat,b.lon,int(b.created_day)).height
	ck(peer.load_snapshot(forged).is_empty(),"Forged station relocation outside pebble margin rejected")
	var external:Dictionary=s.production.snapshot().external
	for id in external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"Every external source from actual geography")
	print("RIVER_MAINTENANCE_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," buildings=",s.construction.list_instances(true).size()," source=",proof.id," stock=",s.production.inventory_snapshot()," external_receipts=",external.size())
	peer.close_site_clearance();s.close_site_clearance();guide.queue_free();presenter.queue_free();await process_frame;quit(1 if failures else 0)

func exact_tap_station(s,profiles,station:String,ids:Array)->bool:
	var expected:Array[String]=[]
	for id in ids:
		var recipe:Dictionary=s.catalog.recipe(id)
		if recipe.is_empty() or recipe.workstation!=station:return false
		var inputs:PackedStringArray=[];var outputs:PackedStringArray=[]
		for resource in recipe.inputs:inputs.append(s.catalog.resource_name(resource)+" × "+str(int(recipe.inputs[resource])))
		for resource in recipe.outputs:outputs.append(s.catalog.resource_name(resource)+" × "+str(int(recipe.outputs[resource])))
		expected.append(str(recipe.name)+" • "+", ".join(inputs)+" → "+", ".join(outputs)+" | "+str(int(recipe.min_hours))+" game hours minimum; "+str(recipe.era)+"; "+str(recipe.tech))
	var display:Array=profiles.inspect(station).recipes.duplicate()
	var bound:Array=[]
	for recipe in s.catalog.list_recipes("",station):bound.append(recipe.id)
	expected.sort();display.sort();bound.sort();ids=ids.duplicate();ids.sort()
	if display!=expected or bound!=ids:
		printerr("RIVER_TAP_ROUTE station=",station," expected=",ids," bound=",bound," expected_lines=",expected," actual_lines=",display)
		return false
	return true
