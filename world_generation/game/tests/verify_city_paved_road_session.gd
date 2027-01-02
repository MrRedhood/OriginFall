extends "res://game/tests/verify_city_sewer_connected_session.gd"
const PavedRoads=preload("res://game/scripts/city_paved_road_variants.gd")
const RouteOwner=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const RouteBrowser=preload("res://game/ui/build_catalog.gd")
const RouteDesk=preload("res://game/scripts/construction_panel.gd")
const RouteArt=preload("res://game/ui/colony_art.gd")
const ProfilesOwner=preload("res://game/scripts/asset_profiles.gd")
class RoadTerrain extends WaterAccessWorld:
	var flood:=false
	func sample(lat:float,lon:float,day:int=0)->Dictionary:
		var row:Dictionary=super.sample(lat,lon,day)
		if flood:row["water"]="river"
		return row
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=RoadTerrain.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners with declared flat terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var final_count:int=s.definitions.records.size()
	if not need(s.definitions.records.slice(final_count-2).map(func(d):return d.id)==PavedRoads.IDS and final_count-2 in s.definitions.compatible_prefix_counts,"Append-only pair, exact prior definition count preserved"):quit(1);return
	var old_defs:Dictionary=s.definitions.duplicate(true);old_defs.records.resize(final_count-2);old_defs.compatible_prefix_counts=old_defs.compatible_prefix_counts.filter(func(n):return n<final_count-2)
	var old_stock=preload("res://production_engine.gd").new(s.catalog)
	var old_owner=preload("res://game/scripts/building_construction.gd").new()
	if not need(old_owner.configure(w,old_stock,old_defs,0,2) and old_owner.catalog_fingerprint()!=s.construction.catalog_fingerprint(),"Exact older catalog owner still configures"):quit(1);return
	var old_ids:Dictionary=s.construction._predecessor_definition_ids(old_owner.catalog_fingerprint())
	if not need(old_ids.has("INF-000004") and old_ids.has("INF-000007") and not old_ids.has(PavedRoads.STONE) and not old_ids.has(PavedRoads.COBBLE),"Prior fingerprint keeps original visual shells, excludes new paid aliases"):quit(1);return
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",26,"paved-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water"),"Actual founders with finite fixture supplies"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Paid housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(90) and s.current_era()=="Medieval","Actual era milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research point acceleration"):quit(1);return
	var profile:=ProfilesOwner.new(s.catalog);profile.construction_catalog=s.construction;profile.bind_gameplay_scope(w,e,s.production)
	var frame:=Control.new();root.add_child(frame);frame.size=Vector2(800,400)
	var desk:=RouteDesk.new();frame.add_child(desk);desk.size=frame.size
	var site:Dictionary={"point":camp}
	var replies:Array=[]
	var dispatch:=func(action:Dictionary)->Dictionary:
		var result:Dictionary=s.command(action,day);replies.append(result);return result
	if not need(desk.bind(s.construction,s.production,func():return s.context(site.point[0],site.point[1]),dispatch),"Actual live route construction desk"):quit(1);return
	var browser:=RouteBrowser.new();browser.configure(frame,desk);desk.catalog=browser
	if not need(browser.set_v1_mode(true),"Actual V1 build card catalog"):quit(1);return
	browser.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
	browser.all_plans.set_pressed_no_signal(true);browser.open()
	for def_id in PavedRoads.IDS:
		browser.group="Roads";browser.search.text=PavedRoads.visual(def_id);browser._populate()
		var exact_index:int=browser.matches.map(func(row):return row.id).find(def_id)
		var original_index:int=browser.matches.map(func(row):return row.id).find(PavedRoads.visual(def_id))
		if not need(exact_index>=0 and original_index>=0,"Search original visual exposes exactly distinct paid and reference road rows "+def_id):quit(1);return
		browser._select(original_index);check(browser.preview.disabled and browser.preview.text=="View only","Original road design remains non-placeable "+def_id)
		browser._select(exact_index)
		check(browser.preview.disabled and browser.research_shortcut.visible and browser._shortcut_family==s.research.gates[def_id] and RouteArt.v1_picture(def_id)!=null,"New route card locked by real exact research and original art present "+def_id)
	for def_id in PavedRoads.IDS:
		var visual:=PavedRoads.visual(def_id)
		var d:Dictionary=s.construction.definition(def_id)
		if not need(d==PavedRoads.definition(def_id) and not RouteOwner.is_route(visual) and Play.building(s.construction.definition(visual),s.catalog,s.construction).status=="reference_only" and Play.building(d,s.catalog,s.construction).effects==["route_connectivity"],"Original reference preserved, exact new route owner "+visual):quit(1);return
		var original:Dictionary=profile.definition(visual)
		if not need(original.functional_blueprint_id==def_id and profile.definition(def_id).visual_asset_id==visual,"Explicit original-reference-to-paid-route link"):quit(1);return
		if not need(buy_gate(str(s.research.gates.get(def_id,""))) and seed_bill(def_id,1,"paved-"+def_id),"Actual research and finite material bills"):quit(1);return
	var a:=request("BLD-000001",750150,750112.5,2)
	var b:=request("BLD-000001",750151,750131.5,2)
	var placed:Array[String]=[]
	var points:Array=[w.from_global_meters(750150.5,750116),w.from_global_meters(750151,750124)]
	for i in PavedRoads.IDS.size():
		var def_id:String=PavedRoads.IDS[i];site.point=points[i]
		browser.group="Roads";browser.search.text=def_id;browser.all_plans.set_pressed_no_signal(false);browser.open()
		var index:int=browser.matches.map(func(row):return row.id).find(def_id)
		if not need(index>=0,"Research-unlocked exact route now shown in default Roads menu "+def_id):quit(1);return
		browser._select(index)
		if not need(not browser.preview.disabled and not browser.research_shortcut.visible,"Actually paid research unlocks preview "+def_id):quit(1);return
		browser._activate_card(index)
		if not need(desk._current_def==def_id and desk._review_mode and desk._review_card.current.definition_id==def_id and desk._review_card.plan_button.text=="Build","Actual direct route card enters exact site review "+def_id):quit(1);return
		if desk._condition.visible and not desk._condition.disabled:desk._condition.set_pressed(true);desk._sync_review_card()
		if not need(not desk._review_card.plan_button.disabled,"Exact reviewed site can submit paid route "+def_id):quit(1);return
		var previous_count:=replies.size()
		desk._review_card.plan_button.pressed.emit()
		if not need(replies.size()==previous_count+1 and replies[-1].ok and replies[-1].instance.definition_id==def_id,"Actual reviewed route button places exact construction "+def_id):quit(1);return
		var inst:String=replies[-1].instance.id;placed.append(inst)
		if not need(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},day).ok,"Real paid named work assignment "+def_id):quit(1);return
	var first:=placed[0];var second:=placed[1]
	frame.queue_free()
	if not need(not a.is_empty() and not b.is_empty() and not first.is_empty() and not second.is_empty(),"Two paid route segments and real endpoint sites"):quit(1);return
	if not need(s.construction.commute_graph({a:true,b:true})==null,"No unfinished route connectivity or travel benefit"):quit(1);return
	if not need(step_with_ecology(day+15) and paid(a) and paid(b) and paid(first) and paid(second),"Actual citizen work completed all exact stone bills"):quit(1);return
	var r1:Dictionary=s.construction.get_instance(first);var r2:Dictionary=s.construction.get_instance(second)
	if not need(r1.tiles.width==3 and r1.tiles.depth==4 and r2.tiles.width==6 and r2.tiles.depth==12 and s.construction.path_connectivity(first).operational_component_size==2,"Integer enclosing tiles and maintained connected routes"):quit(1);return
	var graph=s.construction.commute_graph({a:true,b:true})
	if not need(graph!=null,"Actual maintained frontage joins two endpoint sites"):quit(1);return
	var estimate:Dictionary=graph.estimate(a,b,18.0)
	if not need(not estimate.is_empty() and estimate.segments==2 and estimate.cost<13.0 and estimate.free_flow_cost==estimate.cost,"Actual lower commute cost over separate paved segments"):print(estimate);quit(1);return
	var speeds:Dictionary={}
	for vertex in graph.route_edges:
		for other in graph.route_edges[vertex]:
			var route:String=graph.route_edges[vertex][other]
			if not route.is_empty():speeds[route]=float(graph.speeds[vertex][other])
	if not need(speeds.get(first)==1.65 and speeds.get(second)==1.8,"Exact real graph edge speeds, no traffic claim"):print(speeds);quit(1);return
	for r in [r1,r2]:
		var samples:=RouteOwner.surface_samples(w,float(r.lat),float(r.lon),int(r.orientation_deg),day,float(r.height_m),str(r.definition_id))
		var mesh:=RouteOwner.mesh_from_samples(samples,str(r.definition_id))
		if not need(RouteOwner.valid_surface(samples,str(r.definition_id)) and mesh!=null,"Terrain-following runtime route mesh "+str(r.definition_id)):quit(1);return
	var before:=checkpoint()
	w.flood=true
	var q:Dictionary=s.construction.assess(PavedRoads.STONE,r1.lat,r1.lon,day,s.current_techs(),s.current_era())
	w.flood=false
	if not need(not q.ok and checkpoint()==before,"Submerged road site rejected without mutation"):quit(1);return
	var bad:Dictionary=before.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==first:row.definition_id=PavedRoads.visual(PavedRoads.STONE)
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==before,"Forged original exterior cannot replace paid operational route"):quit(1);return
	var loaded:Dictionary=s.load_snapshot(before)
	if not need(not loaded.is_empty(),"Current paid route save restores"):quit(1);return
	e=loaded.ecology
	if not need(checkpoint()==before and s.construction.commute_graph({a:true,b:true}).estimate(a,b,18.0)==estimate,"Exact persisted route costs and checkpoint"):quit(1);return
	if ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
		var dev:=FixtureSession.new()
		if not need(dev.configure(w) and dev.ensure_gathering(e),"Actual developer reader for compact paved-road save"):quit(1);return
		var admitted:Dictionary=dev.construction._predecessor_definition_ids(str(before.construction.catalog_fingerprint))
		if not need(admitted.size()==2368 and admitted.has(PavedRoads.STONE) and admitted.has(PavedRoads.COBBLE) and not admitted.has("BLD-930005"),"Exact reconstructed compact catalog includes both paved routes, excludes developer-only identity"):quit(1);return
		var migrated:Dictionary=dev.load_snapshot(before)
		if not need(not migrated.is_empty() and dev.construction.commute_graph({a:true,b:true}).estimate(a,b,18.0)==estimate,"Actual compact paid-road save loads in developer with identical graph"):quit(1);return
		dev.close_site_clearance()
		ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	print("CITY_PAVED_ROAD_SESSION_QA checks=",checks," failures=",failures," distinct_routes=2 distance=",estimate.distance_m," cost=",estimate.cost," previous_prefix=",final_count-2)
	quit(int(failures>0))
