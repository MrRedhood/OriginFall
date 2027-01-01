extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Exact existing paid historical exterior, existing Neolithic linen recipe
## station mapping, real named work, compact physical UI, full save/reload.
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")
const Industry=preload("res://game/scripts/city_industry_catalog.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const BuildMenu=preload("res://game/ui/build_catalog.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Binding=preload("res://game/scripts/gather_binding_catalog.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Shops=preload("res://game/scripts/city_storage_catalog.gd")
const Starter=preload("res://game/scripts/city_starter_market.gd")
func frames(n:int=6)->void:
	for i in n:await process_frame
func physical(control:Control)->void:
	var tap:=Geo.point(control,control.size*.5)
	for down in [true,false]:
		var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.position=tap;ev.global_position=tap
		root.push_input(ev,false);await process_frame
	await frames()
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	root.size=Vector2i(640,320);await frames()
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 game owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var d:Dictionary=s.construction.definition(Tailor.ID);var raw_fingerprint:String=s.construction.catalog_fingerprint()
	check(Tailor.matches(d) and Exteriors.matches(d) and d.role=="exterior" and s.research.gates[Tailor.ID]==Tailor.GATE and s.research.gates[Tailor.STATION]==Tailor.GATE and Tailor.TECH in s.research.nodes[Tailor.GATE].grants,"Unchanged historical paid shell and exact canonical recipe research")
	check(Classifier.building(d,s.catalog,s.construction).effects==["manual_recipe"] and Classifier.executable_recipes(d,s.catalog,s.construction).size()==3,"Only exact existing manual linen recipes implemented")
	var forged_def:=d.duplicate(true);forged_def.role="processing";check(Classifier.building(forged_def,s.catalog,s.construction).status=="reference_only" and Classifier.executable_recipes(forged_def,s.catalog,s.construction).is_empty(),"Forged role cannot bypass exact historical definition guard")
	forged_def=d.duplicate(true);forged_def.site_depth_m+=1;check(Classifier.building(forged_def,s.catalog,s.construction).status=="reference_only" and Classifier.executable_recipes(d,s.catalog,null).is_empty(),"Altered footprint or absent actual owner cannot advertise manual production")
	var supply:=Supply.new(s.catalog);var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	for rid in Tailor.RECIPES:
		var recipe:Dictionary=s.catalog.recipe(rid)
		check(Tailor.accepts(recipe) and Industry.station(Tailor.ID)==Tailor.STATION and Industry.supports_recipe(Tailor.ID,rid) and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Exact existing payable recipe and complete acquisition chain "+rid)
		var forged:=recipe.duplicate(true);forged.inputs.linen_cloth+=1
		check(not Tailor.accepts(forged),"Changed original recipe rejected "+rid)
	check(not Industry.supports_recipe(Tailor.ID,"linen_cloth") and not Tailor.accepts(s.catalog.recipe("linen_cloth")),"No extra canonical weaving recipes")
	var p:=Profiles.new(s.catalog);p.construction_catalog=s.construction;p.bind_gameplay_scope(w,null,s.production)
	var info:Dictionary=p.inspect(Tailor.ID)
	check(info.gameplay_connection.kind=="build" and info.construction_requirements.role=="processing" and info.recipes.size()==3 and info.use==Tailor.NOTES,"Exact owner-backed guide, not exterior planning-only note")
	if Art.legacy_gallery_available():
		var tex:=Art.picture(Tailor.ID) as AtlasTexture;var target:=Art.exterior(Exteriors.cell(Tailor.ID)) as AtlasTexture
		check(tex!=null and target!=null and tex.region==target.region and tex.atlas.resource_path==target.atlas.resource_path,"Exact existing original gallery card")
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",1,"tailor-home") and s.production.credit_external("hazelnut",10000,"fixture:tailor:food") and s.production.credit_external("spring_water",10000,"fixture:tailor:water"),"Actual original founders and explicit finite QA inputs"):quit(1);return
	var container:=Control.new();root.add_child(container);container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk:=Desk.new();container.add_child(desk)
	if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual construction view and owner"):quit(1);return
	var browser:=BuildMenu.new();browser.configure(container,desk);desk.catalog=browser
	var previews:Array[String]=[];browser.preview_requested.connect(func(id):previews.append(id))
	browser.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
	if not Cobbler.enabled():check(browser.set_v1_mode(true),"Actual compact content settings")
	browser.open();await frames();check(not browser.entries.any(func(row):return row.id==Tailor.ID),"Starter hides locked Neolithic plan")
	browser.all_plans.set_pressed_no_signal(true);browser._refresh_access(true);browser.group="Craft";browser.search.text=Tailor.ID;browser._populate();await frames()
	if not need(browser.matches.map(func(row):return row.id)==[Tailor.ID],"Actual one original tailor card in Craft"):quit(1);return
	browser._select(0);await frames()
	check(browser.preview.disabled and browser.research_shortcut.visible and browser._shortcut_family==Tailor.GATE and browser.info.text.contains("10 × 8 tiles") and browser.info.text.contains("Manual linen tailoring") and browser.info.text.contains("No automatic clothing supply"),"Exact 640×320 locked card, existing gate and actual limited production")
	var home:=request("BLD-000001",750030,750030,8)
	if not need(not home.is_empty() and step_with_ecology(5) and paid(home) and s.current_era()=="Neolithic","Actual named-worker paid shelter and elapsed Neolithic age"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":30,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit existing earned-point fixture"):quit(1);return
	var pt:Array=w.from_global_meters(750090,750060)
	var before:=checkpoint();check(not s.command({"api":1,"action":"place","definition_id":Tailor.ID,"lat":pt[0],"lon":pt[1],"accept_conditional":true,"techs":[Tailor.TECH,"research."+Tailor.GATE],"era":"Neolithic"},day).ok and checkpoint()==before,"Client-supplied research can't bypass real gate")
	if not need(buy_gate(Tailor.GATE) and Tailor.TECH in s.current_techs() and seed_bill(Tailor.ID,1,"tailor-site"),"Actual ordered paid research and finite construction inputs"):quit(1);return
	browser.all_plans.set_pressed_no_signal(false);browser._refresh_access(true);await frames()
	check(browser.matches.map(func(row):return row.id)==[Tailor.ID] and not browser.preview.disabled and not browser.research_shortcut.visible,"Actual unlocked card eligible")
	before=checkpoint();browser._preview();check(previews==[Tailor.ID] and desk._current_def==Tailor.ID and checkpoint()==before,"Read-only exact site review")
	container.queue_free();await frames()
	var inst:=request(Tailor.ID,750090,750060,8)
	if not need(not inst.is_empty(),"Actual original paid 10×8 tailor plan"):quit(1);return
	check(not s.construction.recipe_quote(inst,Tailor.RECIPES[0],s.current_techs(),s.current_era(),1).ready,"Unfinished workshop can't produce")
	if not need(step_with_ecology(10) and paid(inst) and s.construction.is_operational(inst),"Actual completed 78 crew-hour original construction"):quit(1);return
	var site:Dictionary=s.construction.get_instance(inst)
	check(s.construction.workstations().any(func(row):return row.id==inst and row.definition_id==Tailor.STATION and row.visual_definition_id==Tailor.ID and row.recipe_ids==Tailor.RECIPES),"Real recipe dependency workflow points to original physical tailor and exact canonical station")
	# Old shell with no new job must survive save normalization unchanged,
	# but may not acquire new production rights without its original gate.
	var verified:=checkpoint();var old:=verified.duplicate(true)
	for row in old.construction.buildings:
		if row.id==inst:row.accepted_techs.erase("research."+Tailor.GATE)
	var loaded_old:Dictionary=s.load_snapshot(old)
	if not need(not loaded_old.is_empty(),"Old empty shell preserved"):quit(1);return
	e=loaded_old.ecology
	check(not s.construction.workstations().any(func(row):return row.id==inst) and not s.construction.recipe_quote(inst,Tailor.RECIPES[0],s.current_techs(),s.current_era(),1).ready,"Unproven historical shell inert")
	var loaded_verified:Dictionary=s.load_snapshot(verified)
	if not need(not loaded_verified.is_empty(),"Restore original researched site"):quit(1);return
	e=loaded_verified.ecology
	check(not s.construction.recipe_quote(inst,"linen_cloth",s.current_techs(),s.current_era(),1).ready and not s.construction.recipe_quote(inst,Tailor.RECIPES[0],[Tailor.TECH],s.current_era(),1).ready and not s.construction.recipe_quote(inst,Tailor.RECIPES[0],s.current_techs(),"Stone Age",1).ready,"Canonical weaving, omitted gate and pre-era all rejected")
	var first:=true;var actual_craftsmen:=0;var completed:=0
	for rid in Tailor.RECIPES:
		var recipe:Dictionary=s.catalog.recipe(rid);var output:String=recipe.outputs.keys()[0]
		var quote:Dictionary=s.construction.recipe_quote(inst,rid,s.current_techs(),s.current_era(),2)
		check(not quote.ready and int(quote.missing.get("linen_cloth",0))==int(recipe.inputs.linen_cloth) and int(quote.missing.get("flax_yarn",0))==int(recipe.inputs.flax_yarn),"Missing real cloth and yarn blocks actual recipe "+rid)
		for res in recipe.inputs:check(s.production.credit_external(res,int(recipe.inputs[res]),"fixture:tailor:"+rid+":"+res),"Explicit finite exact owned input "+res)
		var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
		var results:Array[Dictionary]=[]
		var dispatch:=func(action:Dictionary):
			var response:Dictionary=s.command(action,day);results.append(response);return response
		if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual recipe UI command ownership"):quit(1);return
		panel._switch_tab(2);panel.show();panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
		if not need(panel.select_building_instance(inst) and panel.select_recipe(rid) and panel._recipes.size()==3 and not panel._start.disabled,"Actual recipe selector offers exactly three recipes"):quit(1);return
		panel._recipe_workers.value=2;await frames();panel._tab_scroll.ensure_control_visible(panel._start);await frames()
		var bounds:=Rect2(Geo.point(panel._start,Vector2.ZERO),Geo.point(panel._start,panel._start.size)-Geo.point(panel._start,Vector2.ZERO))
		check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Actual physical reachable compact production button")
		await physical(panel._start)
		if not need(results.size()==1 and results[0].ok and results[0].has("job_id"),"One genuine physical player action reserves actual input and starts exact job "+rid):quit(1);return
		var jid:String=results[0].job_id
		check(s.production.job(jid).station_type==Tailor.STATION and s.production.job(jid).station_instance==inst and s.production.available(output)==0 and Tailor._amounts(s.production.reservation("production:"+jid).requirements,recipe.inputs),"Canonical recipe escrow, physical tailor and no instant output")
		panel.queue_free();await frames()
		if first:
			var active:=checkpoint();var resumed:Dictionary=s.load_snapshot(active)
			if not need(not resumed.is_empty(),"Full current active canonical job save restore"):quit(1);return
			e=resumed.ecology;check(checkpoint()==active,"Exact normalized active-job replay")
			var bad:=active.duplicate(true)
			for row in bad.construction.buildings:
				if row.id==inst:row.accepted_techs.erase("research."+Tailor.GATE)
			check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"New tailor job missing accepted paid research rejects whole save")
			bad=active.duplicate(true);bad.research.purchased[Tailor.GATE]=int(site.created_day)+1
			check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Late purchase cannot authorize historical work")
			first=false
		var start_day:=day
		for i in 8:
			if s.production.job(jid).status=="completed":break
			if not step_with_ecology(day+1):quit(1);return
		if not need(s.production.job(jid).status=="completed" and day>start_day and s.production.available(output)==1 and s.production.reservation("production:"+jid).status=="consumed" and s.production.audit().valid,"Actual named-work elapsed output exactly one owned garment "+rid):quit(1);return
		for citizen in s.careers.view().actual_shifts:
			var shift:Dictionary=s.careers.view().actual_shifts[citizen]
			if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
			actual_craftsmen+=1
			var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
			check(specialty.get("specialty_title")=="Tailor craftsman" and specialty.get("job_id")==jid and specialty.get("station_id")==inst and specialty.get("recipe_id")==rid,"Actual named existing craftsman displays exact tailoring role")
		completed+=1
	check(actual_craftsmen>0,"Actual named workers performed tailoring")
	var finished:=checkpoint();var restored:Dictionary=s.load_snapshot(finished)
	if not need(not restored.is_empty(),"Full completed tailoring history save replay"):quit(1);return
	e=restored.ecology;check(checkpoint()==finished and s.construction.catalog_fingerprint()==raw_fingerprint,"Full normalized replay, no prior construction catalog revision")
	var path:="res://game/building_assets/"+Tailor.PACK
	check(FileAccess.get_sha256(path)==Cobbler.PACK_SHA256,"Exact unchanged shared original pack")
	var glb:=load(path) as PackedScene
	if not need(glb!=null,"Original packed scene exists"):quit(1);return
	var model:=glb.instantiate()
	for role in Tailor.TRIANGLES:
		var n:=model.find_child(Tailor.ID+"_"+str(role),true,false) as MeshInstance3D
		check(n!=null and n.mesh.get_faces().size()/3==int(Tailor.TRIANGLES[role]),"Actual imported original mesh "+str(role))
		if n!=null:
			var box:=n.mesh.get_aabb();check(absf(box.position.y)<.001 and box.position.x>=-5.0 and box.end.x<=5.0 and box.position.z>=-4.0 and box.end.z<=4.0,"Original mesh within actual preserved 10×8 footprint")
	model.free()
	var source:=Source.new();var renderer:=Presenter.new();root.add_child(renderer)
	var approved:Dictionary={}
	for role in Starter.GEOMETRY:approved[Starter.VISUAL+"_"+role]=true
	if Cobbler.enabled():
		for role in Cobbler.TRIANGLES:approved[Cobbler.VISUAL+"_"+str(role)]=true
	for id in Shops.AUX_AUTHORED_TRIANGLES:
		for role in Shops.AUX_AUTHORED_TRIANGLES[id]:approved[id+"_"+str(role)]=true
	for role in Tailor.TRIANGLES:approved[Tailor.ID+"_"+str(role)]=true
	if not need(source.configure(w,s.construction) and renderer.bind_source(source) and renderer._allowed.get(Tailor.PACK,{})==approved,"Actual strict exact shared pack approval"):quit(1);return
	w.set_anchor(site.lat,site.lon)
	for pair in [[0.,"R0"],[150.,"R1"],[380.,"R2"]]:
		var cam:Array=w.geodesic(site.lat,site.lon,float(pair[0]),0.);var wanted:String=Tailor.ID+"_"+str(pair[1]);var timeout:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<timeout:
			renderer.refresh(cam[0],cam[1],420)
			if renderer.view_snapshot().meshes.get(inst,{}).get("mesh")==wanted:break
			await process_frame
		check(renderer.view_snapshot().meshes.get(inst,{}).get("mesh")==wanted,"Original actual tailor geometry at exact camera LOD "+str(pair[1]))
	check(renderer.preview_mesh(Tailor.ID)!=null and renderer.preview_mesh(Tailor.ID).get_faces().size()/3==212,"Real original placement preview mesh")
	renderer.queue_free();s.close_site_clearance();await frames()
	print("TAILOR_WORKSHOP_SESSION_QA checks=",checks," failures=",failures," completed=",completed," actual_craft_shifts=",actual_craftsmen," compact=",not Cobbler.enabled());quit(int(failures>0))
