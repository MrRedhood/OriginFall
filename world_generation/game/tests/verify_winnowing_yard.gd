extends "res://game/tests/verify_paid_kiln_sites.gd"
## Real original paid yard reservation and four old manually dispatched
## wheat-cleaning recipes. Actual finite wild grain is gathered through the
## normal seed/source owner. Straw remains exclusively a crop-harvest credit.
const Yard=preload("res://game/scripts/city_winnowing_yard.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")

func gather_mineral(w,s,id:String,witness:Array,need:int)->bool:
	for dz in range(-12,13):
		for dx in range(-12,13):
			var d:=Loose.geographic_source(w,int(witness[0])+dz,int(witness[1])+dx)
			if d.get("resource_id")!=id:continue
			for i in range(4):
				var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
				if not r.ok:break
				if s.production.available(id)>=need:return true
	return s.production.available(id)>=need

func gather_exact_wheat(w,s,id:String,day:int)->bool:
	# QA-only bounded deterministic probe of ordinary undisclosed wilderness
	# seed caches. Every successful receipt is still the exact real source
	# at the actual caller cell, not a targeted runtime spawn or stock grant.
	var receipts:=0
	for z in range(650000,1400000,100000):
		for x in range(100000,1400000,100000):
			var p:Array=w.from_global_meters(x,z);var macro:Dictionary=w.sample_base(p[0],p[1],180)
			if int(macro.biome) not in [2,4] or float(macro.temp)<0:continue
			for dz in range(-20,21):
				for dx in range(-20,21):
					var point:Array=w.from_global_meters(x+dx*32.0+16.0,z+dz*32.0+16.0)
					var source_id:String=Seeds.cell_id(w,point[0],point[1])
					var d:=Seeds.definition(w,source_id)
					if d.get("resource_id")!=id or not Seeds.accessible(w,point[0],point[1],day):continue
					var r:Dictionary=s.gather_loose(source_id,point[0],point[1],day)
					if r.ok:
						receipts+=1
						ck(r.resource_id==id and r.units>0 and s.loose.sites[source_id].remaining==0,"Actual finite whole-grain source exhausted")
					if s.production.available(id)>=10:
						print("WINNOWING_SOURCE ",id," stock=",s.production.available(id)," receipts=",receipts)
						return true
	return false

func day_to_budget(e,s,target:int,budget:int)->bool:
	while int(e.tick)/E.DAY_TICKS<target:
		var next_day:int=int(e.tick)/E.DAY_TICKS+1;var loops:=0
		while int(e.tick)/E.DAY_TICKS<next_day and loops<10000:e.advance_days(next_day,budget);loops+=1
		if loops>=10000:return false
		loops=0
		while not s.synchronized(next_day) and loops<10000:
			var result:Dictionary=s.advance(next_day,budget)
			if not result.ok:return false
			loops+=1
		if loops>=10000:return false
	return s.synchronized(target)

func collect_meshes(node:Node,out:Dictionary)->void:
	if node is MeshInstance3D and str(node.name).begins_with(Yard.ID+"_"):out[str(node.name)]=node.mesh
	for child in node.get_children():collect_meshes(child,out)

func verify_real_appearance(w,s,inst:String)->bool:
	var path:="res://game/building_assets/"+Yard.PACK
	var raw:PackedScene=load(path)
	if not ck(raw!=null,"Actual staged original GLB imported"):return false
	var scene:=raw.instantiate();var meshes:Dictionary={};collect_meshes(scene,meshes)
	for role in Yard.GEOMETRY:
		var name:String=Yard.ID+"_"+str(role)
		if not ck(meshes.has(name),"Actual precise authored LOD node "+name):scene.free();return false
		var mesh:Mesh=meshes[name];var aabb:=mesh.get_aabb()
		ck(mesh.get_faces().size()/3==int(Yard.GEOMETRY[role][0]) and aabb.position.y>=-.001 and aabb.size.distance_to(Yard.MEASURED_BOUNDS_M)<=.005 and absf(aabb.position.x)<6.5 and absf(aabb.position.z)<5.5 and aabb.end.x<=6.5 and aabb.end.z<=5.5,"Actual imported triangle count and every bound contained in unchanged reserved yard: "+role)
	scene.free()
	var source:=Source.new()
	if not ck(source.configure(w,s.construction),"Actual view-only construction bridge"):return false
	var entry:Dictionary=source.visual_catalog().definitions.filter(func(r):return r.id==Yard.ID)[0]
	ck(entry.get("authored_winnowing_yard",false) and entry.pack_file==Yard.PACK and entry.mesh_roles==Yard.ROLES,"Original paid definition projects only the approved original actual art")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(source),"Actual strict presenter approval"):presenter.queue_free();return false
	ck(presenter._allowed[Yard.PACK].size()==3,"Only exact original 3 LOD nodes admitted; no new whole-catalog allocation")
	var site:Dictionary=s.construction.get_instance(inst)
	w.set_anchor(site.lat,site.lon)
	for pair in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var camera:Array=w.geodesic(site.lat,site.lon,float(pair[0]),0.0)
		var wanted:String=Yard.ID+"_"+str(pair[1]);var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(camera[0],camera[1],420)
			var snap:Dictionary=presenter.view_snapshot()
			if snap.meshes.has(inst) and snap.meshes[inst].mesh==wanted:break
			await process_frame
		var visible:Dictionary=presenter.view_snapshot().meshes
		ck(visible.has(inst) and visible[inst].mesh==wanted,"Actual authored rendered LOD "+str(pair[1]))
	ck(presenter.preview_mesh(Yard.ID)!=null and presenter.preview_mesh(Yard.ID).get_faces().size()/3==352,"Actual placement preview uses original R0")
	presenter.queue_free();await process_frame
	return true

func run()->void:
	var args:=OS.get_cmdline_user_args();var emit:=args.find("--emit-yard-prior")
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual normal seeded V2 authority"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(Yard.ID);var fingerprint:String=s.construction.catalog_fingerprint();var catalog_digest:String=s.catalog.digest
	ck(Yard.matches(d) and d.role=="exterior" and d.site_width_m==13 and d.site_depth_m==11 and s.definitions.records.size()==(2364+2+int(preload("res://game/scripts/city_census_office.gd").enabled())+int(preload("res://game/scripts/city_grain_elevator.gd").enabled())+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled())) and 2362 in s.definitions.compatible_prefix_counts and 2360 in s.definitions.compatible_prefix_counts and s.research.gates[Yard.ID]==Yard.GATE,"Exact original historical paid definition, stable reservation, unchanged research")
	if emit<0:
		var effect:=Playability.building(d,s.catalog,s.construction)
		var sorted:Array=effect.recipe_ids.duplicate();sorted.sort()
		ck(effect.effects==["manual_recipe"] and sorted==Yard.RECIPES,"Exactly four previously authored manual wheat recipes")
		var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
		ck(profiles.connection_kind(Yard.ID)=="build" and profiles.definition(Yard.ID).use.contains("never here") and profiles.definition(Yard.ID).status.contains("unchanged 13 × 11"),"Actual build card and exact grain/straw scope")
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e),"Actual real opening and gathered settlement inputs"):quit(1);return
	if not ck(gather_mineral(w,s,"cobble",[43811962,87578895],30) and gather_mineral(w,s,"river_gravel",[43804466,87596256],30),"Actual finite 30+ cobble and river gravel"):quit(1);return
	var hearth:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not hearth.is_empty() and day_to(e,s,3) and s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id),"Elapsed actual paid starter hearth"):quit(1);return
	ck(not s.command({"api":1,"action":"research_unlock","research_id":Yard.GATE},3).ok,"Actual points gate")
	ck(s.research.restore({"schema":1,"earned":int(s.research.nodes[Yard.GATE].cost),"spent":0,"last_day":3,"purchased":{},"legacy":[]},3,s.camp.rank,s.research.starter),"Explicit validated old-schema QA research balance")
	if not ck(s.command({"api":1,"action":"research_unlock","research_id":Yard.GATE},3).ok and s.research.points()==0 and "food.mill" in s.current_techs(),"Actual original family bought and existing grain method owned"):quit(1);return
	var point:=find_site(w,s,Yard.ID,camp,3)
	if not ck(not point.is_empty(),"Actual original yard reservation terrain"):quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":Yard.ID,"lat":point[0],"lon":point[1],"accept_conditional":true},3)
	if not ck(placed.ok and s.command({"api":1,"action":"set_crew","instance_id":placed.instance.id,"workers":8},3).ok,"Ordinary paid yard blueprint and labor"):quit(1);return
	var inst:String=placed.instance.id
	ck(not s.construction.is_operational(inst),"Unfinished yard cannot operate")
	var day:=3
	for i in range(4,20):
		day=i
		if not ck(day_to(e,s,day),"Actual elapsed construction"):quit(1);return
		if s.construction.is_operational(inst):break
	if not ck(s.construction.is_operational(inst),"Original paid yard fully complete"):quit(1);return
	for i in d.stages.size():
		var stage:Dictionary=s.production.reservation("build:"+inst+":stage:"+str(i))
		ck(stage.status=="consumed" and d.stages[i].materials.keys().all(func(k):return int(stage.requirements.get(k,0))==int(d.stages[i].materials[k])),"All original paid materials consumed")
	var state:=checkpoint(w,s,e,camp)
	if emit>=0:
		ck(Playability.building(d,s.catalog,s.construction).status=="reference_only" and s.production.snapshot().jobs.is_empty(),"Prior executable paid reference yard has no operating job")
		var file:=FileAccess.open(args[emit+1],FileAccess.WRITE)
		if file==null:quit(1);return
		file.store_string(JSON.stringify(state,"",true,true));file.close()
		print("WINNOWING_PRIOR_QA checks=",checks," failures=",failures," day=",day," state_sha256=",JSON.stringify(state,"",true,true).sha256_text())
		s.close_site_clearance();quit(1 if failures else 0);return
	var raw:=FileAccess.get_file_as_string("res://tests/fixtures/winnowing_yard_pre_activation.json")
	ck(raw.sha256_text()=="5bbae84abeffb056480de9faad91a84caa81130c6b390687f62bab9a0cc3f31a","Pinned actual prior reference yard fixture")
	var prior:Dictionary=JSON.parse_string(raw)
	var loaded:=s.load_snapshot(prior)
	var migrated_prior:=prior.duplicate(true);migrated_prior.construction.catalog_fingerprint=s.construction.catalog_fingerprint();migrated_prior.production.catalog_digest=s.catalog.digest
	# The fresh demonstration above has its own live camera and placement
	# coordinate. Restore verifies the historical view and exact region ledger
	# and returns them separately from the persisted game owner.
	if not ck(not loaded.is_empty() and loaded.view==prior.view,"Actual pinned historical camera and regional ledger restored exactly"):quit(1);return
	var migrated_owner:Dictionary=s.snapshot(loaded.ecology);migrated_owner.view=loaded.view
	migrated_owner=JSON.parse_string(JSON.stringify(migrated_owner,"",true,true))
	if not ck(migrated_owner==migrated_prior and s.production.snapshot().jobs.is_empty(),"Prior paid reference structure exact migration, no invented job or stock"):quit(1);return
	# Operate the historical yard and its restored settlement, not the
	# newly demonstrated camp/instance locality.
	camp=s.camp.point.duplicate()
	var original_yards:Array=prior.construction.buildings.filter(func(row):return row.definition_id==Yard.ID)
	if not ck(original_yards.size()==1 and s.construction.get_instance(original_yards[0].id).definition_id==Yard.ID and s.construction.is_operational(original_yards[0].id),"Exactly one historical paid yard with original operational identity restored"):quit(1);return
	inst=original_yards[0].id
	e=loaded.ecology;day=int(prior.construction.day)
	var did_render:bool=await verify_real_appearance(w,s,inst)
	if not ck(did_render,"Actual real render binding verified"):quit(1);return
	ck(not s.construction.recipe_quote(inst,Yard.RECIPES[0],["food.mill"],"Neolithic",1).ready and not s.construction.recipe_quote(inst,"mill_bread_wheat_grain",s.current_techs(),"Neolithic",1).ready,"Original research required and no unrelated mill recipe")
	var straw:int=s.production.available("bread_wheat_straw")
	var actual_jobs:=0
	for recipe_id in Yard.RECIPES:
		var recipe:Dictionary=s.catalog.recipe(recipe_id);var raw_id:String=recipe.inputs.keys()[0]
		if not ck(gather_exact_wheat(w,s,raw_id,day),"Actual finite named whole-grain feedstock "+raw_id):quit(1);return
		var before:int=s.production.available(raw_id);var grain_before:int=s.production.available(raw_id+"_grain");var bran_before:int=s.production.available(raw_id+"_bran")
		ck(not s.construction.recipe_quote(inst,recipe_id,s.current_techs(),"Stone Age",1).ready,"Era cannot be skipped")
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":recipe_id,"workers":1},day)
		if not ck(job.ok and s.production.available(raw_id)==before-10 and s.production.available(raw_id+"_grain")==grain_before and s.production.available(raw_id+"_bran")==bran_before,"Real paid exact input escrow, no premature product"):quit(1);return
		var pending:=checkpoint(w,s,e,camp)
		if actual_jobs==0:
			var forged:=pending.duplicate(true);forged.research.purchased.erase(Yard.GATE);forged.research.spent=0
			ck(s.load_snapshot(forged).is_empty(),"Removing paid family history cannot authorize pending yard work")
			forged=pending.duplicate(true);forged.production.jobs[job.job_id].station_type="BLD-000311"
			ck(s.load_snapshot(forged).is_empty(),"Forged canonical station on pending yard work rejected")
		var reopened:=s.load_snapshot(pending)
		if not ck(not reopened.is_empty() and checkpoint(w,s,reopened.ecology,camp)==pending,"Exact actual pending job restore"):quit(1);return
		e=reopened.ecology;day+=1
		if not ck(day_to(e,s,day) and s.production.job(job.job_id).status=="completed","Actual elapsed named manual production"):quit(1);return
		if actual_jobs==0:
			var target:=checkpoint(w,s,e,camp);var replay:=s.load_snapshot(pending)
			if not ck(not replay.is_empty() and day_to_budget(replay.ecology,s,day,1) and checkpoint(w,s,replay.ecology,camp)==target,"First actual paid yard completion deterministic at work budgets 128 and 1"):quit(1);return
			e=replay.ecology
		actual_jobs+=1
		ck(s.production.available(raw_id+"_grain")==grain_before+8 and s.production.available(raw_id+"_bran")==bran_before+1 and s.production.available("bread_wheat_straw")==straw and s.production.audit().valid,"Exact conserved cleaned grain/bran only; no duplicate harvest straw")
	ck(s.production.snapshot().external.keys().all(func(id):return str(id).begins_with("camp:") or str(id).begins_with("gather:") or str(id).begins_with("loose:")),"No artificial stock receipt")
	var complete:=checkpoint(w,s,e,camp);var h:=JSON.stringify(complete,"",true,true).sha256_text();var restored:=s.load_snapshot(complete)
	ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==complete and s.construction.catalog_fingerprint()==fingerprint and s.catalog.digest==catalog_digest,"Exact current full save and unchanged original catalog fingerprints")
	print("WINNOWING_YARD_QA checks=",checks," failures=",failures," actual_jobs=",actual_jobs," cleaned=",8*actual_jobs," bran=",actual_jobs," additional_straw=0 day=",day," state_sha256=",h)
	s.close_site_clearance();quit(1 if failures else 0)
