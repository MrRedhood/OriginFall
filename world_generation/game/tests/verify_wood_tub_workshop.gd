extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Exact existing manual recipe, authored exterior and paid Industrial alias.
## The controlled fixture uses actual session owners, elapsed era, named
## construction/work and full cross-owner replay; only explicit finite QA
## material/ration receipts use the existing narrow fixture exception.
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const ViewSource=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
func verify_role_geometry(id:String,role:String,lat:float,lon:float)->void:
	var source:=ViewSource.new()
	if not need(source.configure(w,s.construction),"Actual owner-backed geometry "+role):return
	var presenter:=Presenter.new();root.add_child(presenter)
	if not need(presenter.bind_source(source),"Exact source pack geometry "+role):presenter.queue_free();return
	w.set_anchor(lat,lon)
	var wanted:=WoodTub.ID+"_"+role
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		presenter.refresh(lat,lon,420)
		if presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted:break
		await process_frame
	var shown:Dictionary=presenter.view_snapshot().meshes.get(id,{})
	var projected:Array=source.render_snapshot(lat,lon,420,48).rows.filter(func(row):return row.id==id)
	check(shown.get("mesh")==wanted and projected.size()==1 and absf(float(shown.position[1])-float(projected[0].position[1])+float(WoodTub.SOURCE_MIN_Y[role]))<.002,"Actual projected source role and exact ground correction "+role)
	presenter.queue_free();await process_frame
func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 owners and deterministic QA terrain"):quit(1);return
	var d:Dictionary=s.construction.definition(WoodTub.ID)
	var old:Dictionary=s.construction.definition(WoodTub.VISUAL)
	check(WoodTub.matches(d) and d.era=="Industrial" and s.research.gates[WoodTub.ID]==WoodTub.GATE and s.research.nodes[WoodTub.GATE].rank==7 and WoodTub.TECH in s.research.nodes[WoodTub.GATE].grants,"Exact existing Industrial research gate and technology")
	check(Exteriors.matches(old) and Playability.building(old,s.catalog,s.construction).status=="reference_only","Historical exact old plan remains reference")
	check(Playability.building(d,s.catalog,s.construction).effects==["manual_recipe"] and Playability.executable_recipes(d,s.catalog,s.construction)==[WoodTub.RECIPE],"Only exact existing paid manual tool capability")
	var prior:Dictionary=s.definitions.duplicate(true)
	var original_tier:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")

	var prefix:=2371
	prior.records.resize(prefix);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<prefix)
	var prior_sha:=JSON.stringify(prior).sha256_text()
	check(s.definitions.records[prefix].id==WoodTub.ID and s.construction._predecessor_definition_ids(prior_sha).size()==prefix,"Exact append-only current-tier previous prefix")
	print("WOOD_TUB_WORKSHOP_PRIOR ",prior_sha)
	var path:="res://game/building_assets/"+WoodTub.PACK
	check(FileAccess.get_sha256(path)==WoodTub.PACK_SHA256 and FileAccess.get_file_as_bytes(path).size()==WoodTub.PACK_BYTES,"Exact existing shared source pack bytes")
	var packed:=load(path) as PackedScene
	if not need(packed!=null,"Actual imported source"):quit(1);return
	var model:=packed.instantiate()
	for role in WoodTub.TRIANGLES:
		var n:=model.find_child(WoodTub.VISUAL+"_"+str(role),true,false) as MeshInstance3D
		check(n!=null and n.mesh.get_faces().size()/3==int(WoodTub.TRIANGLES[role]),"Actual imported original "+role)
		if n!=null:
			var b:=n.mesh.get_aabb()
			check(absf(b.position.y-float(WoodTub.SOURCE_MIN_Y[role]))<.001 and b.position.x>=-4.5 and b.end.x<=4.5 and b.position.z>=-3 and b.end.z<=3,"Actual grounded model fully contained by 9×6 site "+role)
	model.free()
	check(s.construction.tile_footprint(WoodTub.ID,0)==Vector2i(9,6) and s.construction.tile_footprint(WoodTub.ID,90)==Vector2i(6,9),"Exact cardinal tile rotation")
	var pic:=Art.picture(WoodTub.ID) as AtlasTexture;var original:=Art.exterior(Exteriors.cell(WoodTub.VISUAL)) as AtlasTexture
	if Art.legacy_gallery_available():check(pic!=null and original!=null and Exteriors.cell(WoodTub.VISUAL)==509 and pic.region==original.region and pic.atlas.resource_path==original.atlas.resource_path,"Exact original gallery card, no generic proxy")
	var recipe:Dictionary=s.catalog.recipe(WoodTub.RECIPE)
	check(WoodTub.accepts(recipe) and recipe.workstation==WoodTub.STATION and Industry.station(WoodTub.ID)==WoodTub.STATION and Industry.recipe_ids(WoodTub.ID)==[WoodTub.RECIPE] and Industry.recipes(WoodTub.ID,s.catalog).size()==1,"Canonical recipe ID/owner unchanged; exact allowlist")
	var forged_recipe:=recipe.duplicate(true);forged_recipe.inputs.rawhide_cord=4
	check(not WoodTub.accepts(forged_recipe) and not Industry.supports_recipe(WoodTub.ID,"prepare_civilian_stock_flax_breaking_tool"),"Altered input or separate woodworking recipe not accepted")
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"tub-homes") and s.production.credit_external("hazelnut",30000,"fixture:tub:food") and s.production.credit_external("spring_water",30000,"fixture:tub:water"),"Finite labeled QA inputs; actual original founders"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not home.is_empty(),"Actual paid shelter "+str(i)):quit(1);return
		homes.append(home)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual named-worker paid homes and early era"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited QA point acceleration only"):quit(1);return
	check(not buy_gate(WoodTub.GATE),"Earlier era cannot buy exact Industrial family")
	if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0,"Actual elapsed Industrial milestone and surviving citizens"):quit(1);return
	var point:Array=w.from_global_meters(750150,750100)
	var raw:={"api":1,"action":"place","definition_id":WoodTub.ID,"lat":point[0],"lon":point[1],"accept_conditional":true,"techs":["research."+WoodTub.GATE,WoodTub.TECH],"era":"Industrial"}
	var pre:=checkpoint()
	check(not s.command(raw,day).ok and checkpoint()==pre,"Forged client research cannot bypass actual family")
	check(Playability.building(old,s.catalog,s.construction).status=="reference_only" and Playability.executable_recipes(old,s.catalog,s.construction).is_empty() and checkpoint()==pre,"Historical original reference has no production authority")
	if not need(buy_gate(WoodTub.GATE) and WoodTub.TECH in s.current_techs() and seed_bill(WoodTub.ID,1,"tub-shell"),"Actual ordered Industrial research and explicit finite construction stock fixture"):quit(1);return
	var id:=request(WoodTub.ID,750150,750100,8)
	if not need(not id.is_empty(),"Actual paid Industrial workshop plan"):quit(1);return
	check(not s.construction.recipe_quote(id,WoodTub.RECIPE,s.current_techs(),s.current_era(),2).ready,"Incomplete workshop cannot manufacture")
	await verify_role_geometry(id,"frame",point[0],point[1])
	if not need(step_with_ecology(147) and paid(id) and s.construction.is_operational(id),"Actual named 120-hour paid workshop stages"):quit(1);return
	var site:Dictionary=s.construction.get_instance(id)
	check(site.created_day==140 and "research."+WoodTub.GATE in site.accepted_techs and site.construction_era=="Industrial","Exact historical Industrial placement and research token")
	for res in recipe.inputs:
		if res=="rawhide_cord":continue
		check(s.production.credit_external(res,int(recipe.inputs[res]),"fixture:tub:recipe:"+res),"Explicit finite canonical input "+res)
	var quote:Dictionary=s.construction.recipe_quote(id,WoodTub.RECIPE,s.current_techs(),"Industrial",2)
	check(not quote.ready and int(quote.missing.get("rawhide_cord",0))==3,"Missing exact rawhide cord blocks work")
	check(s.production.credit_external("rawhide_cord",3,"fixture:tub:finite-cord"),"Exact finite cord provision")
	check(not s.construction.recipe_quote(id,WoodTub.RECIPE,s.current_techs(),"Classical",2).ready and not s.construction.recipe_quote(id,WoodTub.RECIPE,[WoodTub.TECH],"Industrial",2).ready and not s.construction.recipe_quote(id,"prepare_civilian_stock_flax_breaking_tool",s.current_techs(),"Industrial",2).ready,"Reject Classical, omitted family, and unrelated canonical station recipe")
	var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var results:Array[Dictionary]=[]
	var dispatch:=func(action:Dictionary):
		var result:Dictionary=s.command(action,day);results.append(result);return result
	if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual project panel and command owner"):quit(1);return
	panel._switch_tab(2);panel.show()
	panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
	if not need(panel.select_building_instance(id) and panel.select_recipe(WoodTub.RECIPE) and panel._recipes.size()==1 and not panel._start.disabled,"Actual workflow offers exactly one recipe"):quit(1);return
	panel._recipe_workers.value=2
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(panel._start)
	for i in 6:await process_frame
	var bounds:=Rect2(Geo.point(panel._start,Vector2.ZERO),Geo.point(panel._start,panel._start.size)-Geo.point(panel._start,Vector2.ZERO))
	print("WOOD_TUB_WORKSHOP_TOUCH ",bounds)
	check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Actual 640×320 reachable 48px production button")
	var tap:=bounds.get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
		root.push_input(event,false);await process_frame
	for i in 6:await process_frame
	if not need(results.size()==1 and results[0].ok and results[0].has("job_id"),"Physical click dispatches exactly one actual paid production job"):quit(1);return
	var jid:String=results[0].job_id
	check(s.production.job(jid).station_type==WoodTub.STATION and s.production.job(jid).station_instance==id and s.production.available("civilian_stock_wooden_wash_tub")==0 and WoodTub._exact_amounts(s.production.reservation("production:"+jid).requirements,recipe.inputs),"Canonical recipe station and exact new physical instance, finite escrow and no instant stock")
	panel.queue_free();await process_frame
	var active:=checkpoint();var restored:Dictionary=s.load_snapshot(active)
	if not need(not restored.is_empty(),"Actual full active job and construction readback"):quit(1);return
	e=restored.ecology
	check(checkpoint()==active,"Exact active stock/job/settlement/research replay")
	var bad:=active.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==id:row.accepted_techs.erase("research."+WoodTub.GATE)
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Missing required accepted research rejects entire save atomically")
	bad=active.duplicate(true);bad.research.purchased[WoodTub.GATE]=141
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Postdated Industrial family rejects entire save atomically")
	bad=active.duplicate(true);bad.construction.catalog_fingerprint=prior_sha
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Previous exact catalogue prefix cannot impersonate new alias")
	var start_day:=day
	for i in 8:
		if s.production.job(jid).status=="completed":break
		if not step_with_ecology(day+1):quit(1);return
	if not need(s.production.job(jid).status=="completed" and day>start_day and s.production.available("civilian_stock_wooden_wash_tub")==1 and s.production.reservation("production:"+jid).status=="consumed" and s.production.audit().valid,"Actual elapsed named craft labor and one owned tub only"):quit(1);return
	check(s.production.available("civilian_stock_flax_breaking_tool")==0 and s.production.available("rawhide_cord")==0,"No extra output or input creation")
	var actual_craftsmen:=0
	for citizen in s.careers.view().actual_shifts:
		var shift:Dictionary=s.careers.view().actual_shifts[citizen]
		if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
		actual_craftsmen+=1
		var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
		check(specialty.get("specialty_title")=="Wooden container craftsman" and specialty.get("job_id")==jid and specialty.get("station_id")==id and specialty.get("recipe_id")==WoodTub.RECIPE,"Named existing craftsman displays exact physical WoodTub specialty, job and recipe")
	check(actual_craftsmen>0,"Actual named craftsmen, not a new career authority, completed the tub job")
	var finished:=checkpoint();restored=s.load_snapshot(finished)
	if not need(not restored.is_empty(),"Actual completed paid job full replay"):quit(1);return
	e=restored.ecology;check(checkpoint()==finished,"Exact final normalized source state")
	var source:=ViewSource.new();check(source.configure(w,s.construction),"Actual local visual projection")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not need(presenter.bind_source(source) and presenter._allowed[WoodTub.PACK].size()==20 and WoodTub.TRIANGLES.keys().all(func(r):return presenter._allowed[WoodTub.PACK].has(WoodTub.VISUAL+"_"+r)) and not presenter._allowed[WoodTub.PACK].has(WoodTub.VISUAL+"_ruined"),"Exact existing pack admitted with only original five additional nodes"):quit(1);return
	w.set_anchor(site.lat,site.lon)
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(site.lat,site.lon,float(lod[0]),0);var wanted:=WoodTub.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted:break
			await process_frame
		check(presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted,"Original actual authored in-world "+str(lod))
		var shown:Dictionary=presenter.view_snapshot().meshes.get(id,{})
		var projected:Array=source.render_snapshot(cam[0],cam[1],420,48).rows.filter(func(row):return row.id==id)
		check(not shown.is_empty() and projected.size()==1 and absf(float(shown.position[1])-float(projected[0].position[1])+float(WoodTub.SOURCE_MIN_Y[str(lod[1])]))<.002,"Exact original mesh ground correction "+str(lod))
	presenter.queue_free();await process_frame
	# Only the visual test uses a controlled low-condition copy. No free
	# repairs/materials, no new damage event and no gameplay assumption.
	var weathered:=finished.duplicate(true)
	for row in weathered.construction.buildings:
		if row.id==id:row.condition=2999
	var weathered_load:Dictionary=s.load_snapshot(weathered)
	if not need(not weathered_load.is_empty(),"Explicit visual-condition fixture of historical paid building"):quit(1);return
	e=weathered_load.ecology
	check(not s.construction.is_operational(id),"Weathered fixture cannot manufacture")
	await verify_role_geometry(id,"damaged",site.lat,site.lon)
	restored=s.load_snapshot(finished)
	if not need(not restored.is_empty(),"Restore untouched real completed production state"):quit(1);return
	e=restored.ecology
	check(checkpoint()==finished,"Visual-only fixture leaves no gameplay change")
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	check(profiles.related_blueprint_id(WoodTub.VISUAL,s.construction)==WoodTub.ID and profiles.inspect(WoodTub.VISUAL).gameplay_connection.kind=="reference","Original guide remains reference, separate exact related paid alias")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:=Session.new()
	check(compact.configure(w) and compact.definitions.records.size()==2366 and compact.construction.definition(WoodTub.ID).is_empty() and not Industry.supports_recipe(WoodTub.ID,WoodTub.RECIPE) and profiles.related_blueprint_id(WoodTub.VISUAL,s.construction).is_empty(),"Compact V1 exact sequence excludes developer tub alias and stale link")
	ProjectSettings.set_setting("application/config/v1_content_tier","unknown")
	check(not WoodTub.enabled() and not WoodTub.accepts(recipe) and profiles.related_blueprint_id(WoodTub.VISUAL,s.construction).is_empty(),"Unknown content tier denies exact alias")
	ProjectSettings.set_setting("application/config/v1_content_tier",original_tier)
	print("WOOD_TUB_WORKSHOP_QA checks=",checks," failures=",failures," day=",day," residents=",s.living_population()," tubs=",s.production.available("civilian_stock_wooden_wash_tub")," hash=",JSON.stringify(finished,"",true,true).sha256_text())
	s.close_site_clearance();compact.close_site_clearance();await process_frame;quit(int(failures>0))
