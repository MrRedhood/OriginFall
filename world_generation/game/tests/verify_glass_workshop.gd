extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Exact existing manual recipe, authored exterior and paid Industrial alias.
## The controlled fixture uses actual session owners, elapsed era, named
## construction/work and full cross-owner replay; only explicit finite QA
## material/ration receipts use the existing narrow fixture exception.
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const OriginalGlassManual=preload("res://game/scripts/city_manual_workshop_variants.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const ViewSource=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
func run()->void:
	root.size=Vector2i(640,320)
	for i in 6:await process_frame
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 owners and deterministic QA terrain"):quit(1);return
	var d:Dictionary=s.construction.definition(Glass.ID)
	var old:Dictionary=s.construction.definition(Glass.VISUAL)
	check(Glass.matches(d) and d.era=="Industrial" and s.research.gates[Glass.ID]==Glass.GATE and s.research.nodes[Glass.GATE].rank==7 and Glass.TECH in s.research.nodes[Glass.GATE].grants,"Exact existing Industrial research gate and technology")
	check(old.era=="Classical" and old.site_width_m==10 and old.site_depth_m==8 and s.research.gates[Glass.VISUAL]=="family_5_industry" and OriginalGlassManual.matches(old) and OriginalGlassManual.recipe_ids(Glass.VISUAL)==[Glass.RECIPE] and OriginalGlassManual.accepts(Glass.VISUAL,s.catalog.recipe(Glass.RECIPE)) and Playability.building(old,s.catalog,s.construction).effects==["manual_recipe"] and s.catalog.recipe(Glass.RECIPE).era=="Industrial" and s.catalog.recipe(Glass.RECIPE).tech==Glass.TECH,"Original smaller Classical furnace now has its own paid manual pane capability with unchanged later recipe technology, distinct from commissioned Industrial alias")
	check(Playability.building(d,s.catalog,s.construction).effects==["manual_recipe"] and Playability.executable_recipes(d,s.catalog,s.construction)==[Glass.RECIPE],"Only exact existing paid manual pane capability")
	var prior:Dictionary=s.definitions.duplicate(true)
	var original_tier:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	var compact_tier:bool=original_tier=="v1"
	var prefix:=2365 if compact_tier else 2367
	prior.records.resize(prefix);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<prefix)
	var prior_sha:=JSON.stringify(prior).sha256_text()
	check(s.definitions.records[prefix].id==Glass.ID and s.construction._predecessor_definition_ids(prior_sha).size()==prefix,"Exact append-only current-tier previous prefix")
	print("GLASS_WORKSHOP_PRIOR ",prior_sha)
	var path:="res://game/building_assets/"+Glass.PACK
	check(FileAccess.get_sha256(path)==Glass.PACK_SHA256 and FileAccess.get_file_as_bytes(path).size()==Glass.PACK_BYTES,"Exact existing shared source pack bytes")
	var packed:=load(path) as PackedScene
	if not need(packed!=null,"Actual imported source"):quit(1);return
	var model:=packed.instantiate()
	for role in Glass.TRIANGLES:
		var n:=model.find_child(Glass.VISUAL+"_"+str(role),true,false) as MeshInstance3D
		check(n!=null and n.mesh.get_faces().size()/3==int(Glass.TRIANGLES[role]),"Actual imported original "+role)
		if n!=null:
			var b:=n.mesh.get_aabb()
			check(absf(b.position.y)<.001 and b.size.distance_to(Vector3(10.05,5.886,7.65))<.01 and b.position.x>=-6 and b.end.x<=6 and b.position.z>=-4.5 and b.end.z<=4.5,"Actual grounded model fully contained by 12×9 site "+role)
	model.free()
	check(s.construction.tile_footprint(Glass.ID,0)==Vector2i(12,9) and s.construction.tile_footprint(Glass.ID,90)==Vector2i(9,12),"Exact cardinal tile rotation")
	var pic:=Art.picture(Glass.ID) as AtlasTexture;var original:=Art.exterior(Exteriors.cell(Glass.VISUAL)) as AtlasTexture
	if Art.legacy_gallery_available():check(pic!=null and original!=null and pic.region==original.region and pic.atlas.resource_path==original.atlas.resource_path,"Exact original gallery card, no generic proxy")
	var recipe:Dictionary=s.catalog.recipe(Glass.RECIPE)
	check(Glass.accepts(recipe) and recipe.workstation==Glass.STATION and Industry.station(Glass.ID)==Glass.STATION and Industry.recipe_ids(Glass.ID)==[Glass.RECIPE] and Industry.recipes(Glass.ID,s.catalog).size()==1,"Canonical recipe ID/owner unchanged; exact allowlist")
	var forged_recipe:=recipe.duplicate(true);forged_recipe.inputs.charcoal-=1
	check(not Glass.accepts(forged_recipe) and not Industry.supports_recipe(Glass.ID,"civilian_kiln_potash_flux"),"Altered fuel or separate flux recipe not accepted")
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"glass-homes") and s.production.credit_external("hazelnut",30000,"fixture:glass:food") and s.production.credit_external("spring_water",30000,"fixture:glass:water"),"Finite labeled QA inputs; actual original founders"):quit(1);return
	var homes:Array=[]
	for i in 24:
		var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
		if not need(not home.is_empty(),"Actual paid shelter "+str(i)):quit(1);return
		homes.append(home)
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual named-worker paid homes and early era"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited QA point acceleration only"):quit(1);return
	check(not buy_gate(Glass.GATE),"Earlier era cannot buy exact Industrial family")
	if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0,"Actual elapsed Industrial milestone and surviving citizens"):quit(1);return
	var point:Array=w.from_global_meters(750150,750100)
	var raw:={"api":1,"action":"place","definition_id":Glass.ID,"lat":point[0],"lon":point[1],"accept_conditional":true,"techs":["research."+Glass.GATE,Glass.TECH],"era":"Industrial"}
	var pre:=checkpoint()
	check(not s.command(raw,day).ok and checkpoint()==pre,"Forged client research cannot bypass actual family")
	raw.definition_id=Glass.VISUAL
	check(not s.command(raw,day).ok and checkpoint()==pre,"Historical original reference cannot be placed")
	if not need(buy_gate(Glass.GATE) and Glass.TECH in s.current_techs() and seed_bill(Glass.ID,1,"glass-shell"),"Actual ordered Industrial research and explicit finite construction stock fixture"):quit(1);return
	var id:=request(Glass.ID,750150,750100,8)
	if not need(not id.is_empty(),"Actual paid Industrial workshop plan"):quit(1);return
	check(not s.construction.recipe_quote(id,Glass.RECIPE,s.current_techs(),s.current_era(),2).ready,"Incomplete workshop cannot manufacture")
	if not need(step_with_ecology(148) and paid(id) and s.construction.is_operational(id),"Actual named 144-hour paid workshop stages"):quit(1);return
	var site:Dictionary=s.construction.get_instance(id)
	check(site.created_day==140 and "research."+Glass.GATE in site.accepted_techs and site.construction_era=="Industrial","Exact historical Industrial placement and research token")
	for res in recipe.inputs:
		if res=="charcoal":continue
		check(s.production.credit_external(res,int(recipe.inputs[res]),"fixture:glass:recipe:"+res),"Explicit finite canonical input "+res)
	var quote:Dictionary=s.construction.recipe_quote(id,Glass.RECIPE,s.current_techs(),"Industrial",2)
	check(not quote.ready and int(quote.missing.get("charcoal",0))==3,"Missing original fuel blocks work")
	check(s.production.credit_external("charcoal",3,"fixture:glass:finite-fuel"),"Exact finite fuel provision")
	check(not s.construction.recipe_quote(id,Glass.RECIPE,s.current_techs(),"Classical",2).ready and not s.construction.recipe_quote(id,Glass.RECIPE,[Glass.TECH],"Industrial",2).ready and not s.construction.recipe_quote(id,"civilian_kiln_potash_flux",s.current_techs(),"Industrial",2).ready,"Reject Classical, omitted family, and unrelated canonical station recipe")
	var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
	var results:Array[Dictionary]=[]
	var dispatch:=func(action:Dictionary):
		var result:Dictionary=s.command(action,day);results.append(result);return result
	if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual project panel and command owner"):quit(1);return
	panel._switch_tab(2);panel.show()
	panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
	if not need(panel.select_building_instance(id) and panel.select_recipe(Glass.RECIPE) and panel._recipes.size()==1 and not panel._start.disabled,"Actual workflow offers exactly one recipe"):quit(1);return
	panel._recipe_workers.value=2
	for i in 6:await process_frame
	panel._tab_scroll.ensure_control_visible(panel._start)
	for i in 6:await process_frame
	var bounds:=Rect2(Geo.point(panel._start,Vector2.ZERO),Geo.point(panel._start,panel._start.size)-Geo.point(panel._start,Vector2.ZERO))
	print("GLASS_WORKSHOP_TOUCH ",bounds)
	check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Actual 640×320 reachable 48px production button")
	var tap:=bounds.get_center()
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=tap;event.global_position=tap
		root.push_input(event,false);await process_frame
	for i in 6:await process_frame
	if not need(results.size()==1 and results[0].ok and results[0].has("job_id"),"Physical click dispatches exactly one actual paid production job"):quit(1);return
	var jid:String=results[0].job_id
	check(s.production.job(jid).station_type==Glass.STATION and s.production.job(jid).station_instance==id and s.production.available("glass_pane")==0 and Glass._exact_amounts(s.production.reservation("production:"+jid).requirements,recipe.inputs),"Canonical recipe station and exact new physical instance, finite escrow and no instant stock")
	panel.queue_free();await process_frame
	var active:=checkpoint();var restored:Dictionary=s.load_snapshot(active)
	if not need(not restored.is_empty(),"Actual full active job and construction readback"):quit(1);return
	e=restored.ecology
	check(checkpoint()==active,"Exact active stock/job/settlement/research replay")
	if compact_tier:
		ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
		var dev:=FixtureSession.new()
		if not need(dev.configure(w) and dev.ensure_gathering(e),"Actual developer reader for paid compact glass"):quit(1);return
		var old_owner=s;var old_e=e;var migrated:Dictionary=dev.load_snapshot(active)
		if not need(not migrated.is_empty(),"Actual V1 active funded glass job restores in developer"):quit(1);return
		s=dev;e=migrated.ecology
		var current:=checkpoint();current.construction.catalog_fingerprint=active.construction.catalog_fingerprint
		check(current==active and s.production.job(jid).station_instance==id,"Exact active funding/job/worker state after cross-tier migration")
		var admitted:Dictionary=s.construction._predecessor_definition_ids(active.construction.catalog_fingerprint)
		check(admitted.size()==2368 and admitted.has("BLD-920002") and admitted.has("BLD-920003") and admitted.has(Glass.ID) and not admitted.has("BLD-930005") and not admitted.has("BLD-930009"),"Exact compact alternate excludes developer-only IDs")
		var forged:=active.duplicate(true)
		for row in forged.construction.buildings:
			if row.id==id:row.definition_id="BLD-930006"
		check(s.load_snapshot(forged).is_empty(),"Developer-only plan cannot borrow exact compact fingerprint")
		s=old_owner;e=old_e;dev.close_site_clearance()
		ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var bad:=active.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==id:row.accepted_techs.erase("research."+Glass.GATE)
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Missing required accepted research rejects entire save atomically")
	bad=active.duplicate(true);bad.research.purchased[Glass.GATE]=141
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Postdated Industrial family rejects entire save atomically")
	bad=active.duplicate(true);bad.construction.catalog_fingerprint=prior_sha
	check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Previous exact catalogue prefix cannot impersonate new alias")
	var start_day:=day
	for i in 8:
		if s.production.job(jid).status=="completed":break
		if not step_with_ecology(day+1):quit(1);return
	if not need(s.production.job(jid).status=="completed" and day>start_day and s.production.available("glass_pane")==4 and s.production.reservation("production:"+jid).status=="consumed" and s.production.audit().valid,"Actual elapsed named craft labor and four owned panes only"):quit(1);return
	check(s.production.available("float_glass")==0 and s.production.available("wood_ash_potash")==0 and s.production.available("charcoal")==0,"No extra output or fuel creation")
	var actual_craftsmen:=0
	for citizen in s.careers.view().actual_shifts:
		var shift:Dictionary=s.careers.view().actual_shifts[citizen]
		if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
		actual_craftsmen+=1
		var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
		check(specialty.get("specialty_title")=="Glass workshop craftsman" and specialty.get("job_id")==jid and specialty.get("station_id")==id and specialty.get("recipe_id")==Glass.RECIPE,"Named existing craftsman displays exact physical Glass specialty, job and recipe")
	check(actual_craftsmen>0,"Actual named craftsmen—not a new career authority—completed the pane job")
	var finished:=checkpoint();restored=s.load_snapshot(finished)
	if not need(not restored.is_empty(),"Actual completed paid job full replay"):quit(1);return
	e=restored.ecology;check(checkpoint()==finished,"Exact final normalized source state")
	var source:=ViewSource.new();check(source.configure(w,s.construction),"Actual local visual projection")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not need(presenter.bind_source(source) and Glass.TRIANGLES.keys().all(func(r):return presenter._allowed[Glass.PACK].has(Glass.VISUAL+"_"+r)),"Exact existing pack admitted with only original three additional nodes"):quit(1);return
	w.set_anchor(site.lat,site.lon)
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(site.lat,site.lon,float(lod[0]),0);var wanted:=Glass.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted:break
			await process_frame
		check(presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted,"Original actual authored in-world "+str(lod))
	presenter.queue_free();await process_frame
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	var original_profile:Dictionary=profiles.inspect(Glass.VISUAL)
	check(profiles.related_blueprint_id(Glass.VISUAL,s.construction).is_empty() and original_profile.gameplay_connection.kind=="build" and not original_profile.get("construction_reference_only",false) and not original_profile.has("related_blueprint_id"),"Original guide now points to its own genuine paid workshop, no false redirect to commissioned glass alias")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:=Session.new()
	check(compact.configure(w) and Glass.matches(compact.construction.definition(Glass.ID)) and Industry.recipe_ids(Glass.ID)==[Glass.RECIPE] and OriginalGlassManual.matches(compact.construction.definition(Glass.VISUAL)) and Playability.building(compact.construction.definition(Glass.VISUAL),compact.catalog,compact.construction).effects==["manual_recipe"] and profiles.related_blueprint_id(Glass.VISUAL,compact.construction).is_empty(),"Compact admits distinct original and commissioned actual paid sites with same exact canonical recipe and no redirect")
	ProjectSettings.set_setting("application/config/v1_content_tier","unknown")
	check(not Glass.enabled() and Industry.recipe_ids(Glass.ID).is_empty() and profiles.related_blueprint_id(Glass.VISUAL,s.construction).is_empty(),"Unknown content tier denies exact alias")
	ProjectSettings.set_setting("application/config/v1_content_tier",original_tier)
	print("GLASS_WORKSHOP_QA checks=",checks," failures=",failures," day=",day," residents=",s.living_population()," panes=",s.production.available("glass_pane")," hash=",JSON.stringify(finished,"",true,true).sha256_text())
	s.close_site_clearance();compact.close_site_clearance();await process_frame;quit(int(failures>0))
