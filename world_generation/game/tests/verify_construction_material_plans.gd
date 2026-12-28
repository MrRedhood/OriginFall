extends "res://game/tests/verify_early_workplaces.gd"
## Explicit two-design choices using true finite rock stock. Normal manual
## owner and actual preview/panel dispatch; no fixture credits or conversions.
const MaterialPlans=preload("res://game/scripts/construction_material_plans.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")
const CACHE="BLD-000021"
const WEAVE="BLD-000118"
func find_cobble(w,s,wanted:int)->Dictionary:
	var seen:Dictionary={};var visited:=0
	for index in range(w.environment.provinces.size()):
		var i:int=(index*997)%int(w.environment.provinces.size())
		if int(w.environment.provinces[i]) not in [3,9,12,20,27]:continue
		var ll:Array=w.center(Vector2i(i%World.WIDTH,i/World.WIDTH));visited+=1
		for z in range(-1,2):
			for x in range(-1,2):
				var q:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
				var ix:Array=s.loose._site_indices(q[0],q[1]);var row:Dictionary=s.loose._site_definition(ix[0],ix[1])
				if row.get("resource_id")!="cobble" or seen.has(row.id):continue
				seen[row.id]=true
				while s.production.available("cobble")<wanted:
					var receipt:Dictionary=s.gather_loose(row.id,row.lat,row.lon,s.construction.current_day())
					if not receipt.ok:print("COBBLE_RECEIPT_BLOCK ",receipt);break
					ck(receipt.resource_id=="cobble" and receipt.units>0,"Actual finite rocky cobble source only")
				if s.production.available("cobble")>=wanted:return row
		if visited>=1024:break
	print("COBBLE_SEARCH visited=",visited," candidates=",seen.size()," units=",s.production.available("cobble"))
	return {}
func bind_ui(preview,panel,w,s,e,site:Dictionary)->void:
	preview.world=w;preview.workshop=s;preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
	w.set_anchor(site.lat,site.lon);preview.target=Vector3.ZERO
	ck(panel.bind(s.construction,s.production,preview._workshop_context,preview._workshop_command),"Actual ordinary preview construction UI and read-only owner binding")
func choose(panel,definition:String,alternative:String="standard")->bool:
	ck(panel.select_building_definition(definition),"Actual blueprint selected "+definition)
	if alternative=="standard":return true
	for i in range(panel._material_picker.item_count):
		if str(panel._material_picker.get_item_metadata(i))==alternative:
			panel._material_picker.select(i);panel._material_picker.item_selected.emit(i)
			return panel._current_material_plan==alternative
	return false
func confirm(panel,s)->String:
	if not panel._condition.disabled:panel._condition.set_pressed_no_signal(true)
	var count:int=s.construction.instance_count(true)
	ck(not panel._place.disabled,"Actual reviewed blueprint can be planned")
	if panel._place.disabled:return ""
	panel._place.pressed.emit()
	ck(s.construction.instance_count(true)==count+1,"Actual existing UI command places exactly one record")
	return "BUILD-%08d"%(count+1) if s.construction.instance_count(true)==count+1 else ""
func run()->void:
	var w=World.new();ck(w.new_world(1234567,8),"Actual generated independent planet")
	var e=Ecology.new();var s=Session.new()
	ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual zero-stock ordinary owner")
	s.set_site_async_generation(false)
	var fingerprint:String=s.construction.catalog_fingerprint()
	var defs_count:int=s.construction.definitions().size()
	var cache_opts:Array=s.construction.construction_material_options(CACHE)
	var weave_opts:Array=s.construction.construction_material_options(WEAVE)
	ck(cache_opts.size()==2 and weave_opts.size()==2 and s.construction.construction_material_options("BLD-000031").size()==1,"Only the two approved existing early blueprints expose choices")
	ck(cache_opts[0].stages[0].materials.river_pebble==2 and cache_opts[1].stages[0].materials.cobble==3 and not cache_opts[1].stages[0].materials.has("river_pebble"),"Explicit different original and alternative cache material requirements")
	ck(weave_opts[0].stages[0].materials.river_pebble==4 and weave_opts[1].stages[0].materials.cobble==5,"Explicit different original and alternative foundation")
	ck(cache_opts[0].stages[1]==cache_opts[1].stages[1] and weave_opts[0].stages.slice(1)==weave_opts[1].stages.slice(1),"Original labor and remaining authored stages unchanged")
	var mutated:Dictionary=cache_opts[1].duplicate(true);mutated.stages[0].materials.cobble=1
	ck(s.construction.construction_material_plan(CACHE,"cobble_anchors").stages[0].materials.cobble==3,"Read-only plan copy cannot mutate authority")
	var oak:=collect_region(w,e,s,26,"oak_branch",30)
	if oak.is_empty():quit(1);return
	collect_region(w,e,s,26,"oak_leaf",2)
	collect_region(w,e,s,55,"willow_twig",8)
	collect_region(w,e,s,171,"common_reed_culm",4)
	collect_region(w,e,s,171,"common_reed_fiber",2)
	ck(s.production.available("oak_branch")>=30 and s.production.available("oak_leaf")>=2 and s.production.available("willow_twig")>=8 and s.production.available("common_reed_culm")>=4 and s.production.available("common_reed_fiber")>=2,"Actual finite local construction stocks")
	ck(s.production.available("river_pebble")==0 and s.production.available("cobble")==0,"Neither foundation material is given or substituted")
	var site:=workplace_site(w,s,e,oak,CACHE,0)
	ck(not site.is_empty(),"Actual valid first clear cache site")
	if failures>0 or site.is_empty():quit(1);return
	var preview=Preview.new();preview.living=Living.new();preview.add_child(preview.living)
	var panel=BuildPanel.new();root.add_child(panel);panel.show();await process_frame
	bind_ui(preview,panel,w,s,e,site)
	ck(choose(panel,CACHE) and panel._material_picker.item_count==2 and panel._material_row.visible,"Actual original and alternative picker exposed for supported blueprint")
	ck(panel._site_label.text.contains("River pebble 2 / 0 avail.") and panel._current_material_plan=="standard","Original selected quote explicitly missing river pebbles")
	var standard:=confirm(panel,s)
	if standard.is_empty():quit(1);return
	var standard_save:Dictionary=s.snapshot(e)
	ck(standard_save.construction.schema_version==Work.SAVE_SCHEMA and not standard_save.construction.has("material_plan_policy") and not standard_save.construction.buildings[0].has("material_plan"),"Standard project keeps exact existing construction schema3 and record shape")
	var file:="user://material_plan_actual.json"
	ck(s.save(e,file),"Original-format real disk save")
	var restored:Dictionary=s.restore_file(file)
	ck(not restored.is_empty() and s.construction.get_instance(standard)==standard_save.construction.buildings[0],"Exact standard project restored unchanged")
	if restored.is_empty():quit(1);return
	e=restored.ecology;ck(s.command({"api":1,"action":"cancel","instance_id":standard},0).ok,"Cancel unstarted original project without debit")
	bind_ui(preview,panel,w,s,e,site)
	ck(choose(panel,"BLD-000031") and not panel._material_row.visible,"Unsupported hearth has no replacement control")
	ck(not s.construction.assess("BLD-000031",site.lat,site.lon,0,Session.TECHS,Session.ERA,0,"cobble_anchors").ok,"Arbitrary hearth substitution prohibited")
	ck(not s.construction.assess(CACHE,site.lat,site.lon,0,Session.TECHS,Session.ERA,0,"").ok and not s.construction.assess(CACHE,site.lat,site.lon,0,Session.TECHS,Session.ERA,0,"limestone").ok,"Blank/unknown material choices rejected explicitly")
	ck(choose(panel,CACHE,"cobble_anchors"),"Player explicitly chooses local cobble anchors")
	ck(panel._site_label.text.contains("Cobble 3 / 0 avail.") and not panel._site_label.text.contains("River pebble 2") and panel._review_assessment.shortage.has("cobble") and not panel._review_assessment.shortage.has("river_pebble"),"Actual reviewed alternative exact shortage, no hidden original demand")
	# Test a stale reviewed choice, not a real UI option event: the reviewed
	# ticket must reject an unreviewed in-memory plan change without placing.
	var stale_count:int=s.construction.instance_count(true)
	panel._current_material_plan=MaterialPlans.STANDARD
	if not panel._condition.disabled:panel._condition.set_pressed_no_signal(true)
	panel._place.pressed.emit()
	ck(s.construction.instance_count(true)==stale_count and panel._last_message.contains("Review"),"Stale material review cannot place a different blueprint plan")
	ck(choose(panel,CACHE,"cobble_anchors"),"Explicitly review chosen alternative again")
	var alt:=confirm(panel,s)
	if alt.is_empty():quit(1);return
	ck(s.construction.get_instance(alt).material_plan=="cobble_anchors" and s.construction.progress(alt).material_plan_name=="Local cobble anchors" and s.construction.progress(alt).stage_materials.cobble==3,"Actual immutable selected cache plan and explicit current stage")
	ck(not s.command({"api":1,"action":"change_material_plan","instance_id":alt,"material_plan":"standard"},0).ok,"No post-placement plan mutation command")
	var branch_before:int=s.production.available("oak_branch")
	day_to(e,s,1)
	ck(s.construction.get_instance(alt).receipt=="" and s.construction.get_instance(alt).stage_labor==0 and s.production.available("oak_branch")==branch_before,"Insufficient exact alternate material does not debit other stock or progress")
	var needs:Dictionary=s.construction.settlement_needs_snapshot()
	var row:Dictionary={}
	for q in needs.rows:
		if q.id==alt:row=q
	ck(not row.is_empty() and row.missing.size()==1 and row.missing[0].id=="cobble" and row.missing[0].units==3,"Actual management shortages show selected material, not default")
	var stone:=find_cobble(w,s,10)
	ck(not stone.is_empty() and s.production.available("cobble")>=10 and s.production.available("river_pebble")==0,"Actually collected cobble at genuine finite rocky site")
	if stone.is_empty():quit(1);return
	var cobble_before:int=s.production.available("cobble")
	day_to(e,s,2)
	var record:Dictionary=s.construction.get_instance(alt);var escrow:Dictionary=s.production.reservation(record.receipt)
	ck(record.stage_labor==8 and escrow.status=="reserved" and escrow.requirements=={"oak_branch":8,"cobble":3} and s.production.available("cobble")==cobble_before-3 and s.production.available("river_pebble")==0,"Actual partial stage reserves exact alternative, not river stock")
	var mid:Dictionary=s.snapshot(e)
	ck(mid.construction.schema_version==Work.MATERIAL_PLAN_SAVE_SCHEMA and mid.construction.material_plan_policy==MaterialPlans.POLICY,"New explicit nested schema4 only when alternative exists")
	ck(s.save(e,file),"Actual partial alternative escrow save")
	restored=s.restore_file(file)
	ck(not restored.is_empty() and s.construction.get_instance(alt)==record and s.production.reservation(record.receipt)==escrow,"Exact chosen stage and consumed/reserved distinction restored")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	var snapshot:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var bad:Dictionary=snapshot.duplicate(true);bad.construction.schema_version=Work.SAVE_SCHEMA;bad.construction.erase("material_plan_policy")
	ck(s.load_snapshot(bad).is_empty(),"Forged legacy downgrade rejected")
	bad=snapshot.duplicate(true);bad.construction.material_plan_policy="forged"
	ck(s.load_snapshot(bad).is_empty(),"Forged alternative policy rejected")
	bad=snapshot.duplicate(true);bad.construction.buildings[1].material_plan="standard"
	ck(s.load_snapshot(bad).is_empty(),"Forged selected replacement cannot evade exact escrow")
	bad=snapshot.duplicate(true);bad.construction.buildings[1].material_plan="cobble_foundation"
	ck(s.load_snapshot(bad).is_empty(),"Different blueprint plan rejected")
	ck(s.production.available("cobble")==cobble_before-3 and s.construction.get_instance(alt)==record,"Failed restores leave current owner untouched")
	ck(s.command({"api":1,"action":"cancel","instance_id":alt},2).ok and s.production.available("cobble")==cobble_before and s.production.available("oak_branch")==branch_before and s.production.reservation(record.receipt).status=="released","Cancel exact partial alternative releases only chosen inputs once")
	ck(not s.command({"api":1,"action":"cancel","instance_id":alt},2).ok and s.production.available("cobble")==cobble_before,"No repeated refund")
	bind_ui(preview,panel,w,s,e,site);ck(choose(panel,CACHE,"cobble_anchors"),"Choose same explicit alternative for a new project")
	var built_cache:=confirm(panel,s)
	if built_cache.is_empty():quit(1);return
	ck(s.command({"api":1,"action":"set_crew","instance_id":built_cache,"workers":2},2).ok,"Actual ordinary construction crew allocation")
	day_to(e,s,5)
	ck(s.construction.is_operational(built_cache) and s.production.available("cobble")==cobble_before-3 and s.production.available("river_pebble")==0 and s.construction.get_instance(built_cache).definition_id==CACHE,"Actual same cache completed from cobble design, no river stock or art substitution")
	var cache_receipt:Dictionary=s.production.reservation("build:"+built_cache+":stage:0")
	ck(cache_receipt.status=="consumed" and cache_receipt.requirements=={"oak_branch":8,"cobble":3},"Immutable exact chosen foundation consumption")
	# Build the ordinary hearth for the weaving hut roof: real pebbles are
	# collected later, never granted or implicitly substituted into the cache.
	harvest_bank_at_day(w,s)
	ck(s.production.available("river_pebble")>=15 and s.production.available("alluvial_clay")>=3,"Actual later ordinary hearth materials")
	var anchor:Dictionary=workplace_site(w,s,e,oak,"BLD-000031",5)
	if anchor.is_empty():quit(1);return
	var hearth:=place(s,"BLD-000031",anchor,2)
	day_to(e,s,8)
	ck(s.construction.is_operational(hearth),"Actual ordinary standard hearth completed")
	collect_region(w,e,s,171,"common_reed",50)
	for rid in ["reed_fiber_from_whole_reed","reed_fiber_from_whole_reed","reed_thatch_from_reed","reed_thatch_from_reed"]:
		if execute(e,s,hearth,rid,1).is_empty():quit(1);return
	var d:int=s.construction.current_day()
	var weave_site:=workplace_site(w,s,e,oak,WEAVE,d)
	if weave_site.is_empty():quit(1);return
	bind_ui(preview,panel,w,s,e,weave_site)
	ck(choose(panel,WEAVE,"cobble_foundation") and panel._review_context.material_plan=="cobble_foundation" and panel._site_label.text.contains("Cobble 5"),"Second actual blueprint selected exact material plan and reviewed")
	var river_before:int=s.production.available("river_pebble")
	var before_weave:int=s.production.available("cobble")
	var hut:=confirm(panel,s)
	if hut.is_empty():quit(1);return
	ck(s.command({"api":1,"action":"set_crew","instance_id":hut,"workers":2},d).ok,"Ordinary same workmanship and crew")
	day_to(e,s,d+1)
	var h:Dictionary=s.construction.get_instance(hut)
	ck(h.stage_labor==16 and s.production.reservation(h.receipt).requirements=={"cobble":5} and s.production.available("cobble")==before_weave-5 and s.production.available("river_pebble")==river_before,"Second actual partial stage exact distinct alternative quantities")
	ck(s.save(e,file),"Actual mixed standard and two alternative plans saved")
	restored=s.restore_file(file)
	ck(not restored.is_empty() and s.construction.get_instance(hut)==h,"Exact second alternative pending restore")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	day_to(e,s,d+10)
	ck(s.construction.is_operational(hut) and s.production.available("cobble")==before_weave-5 and s.production.available("river_pebble")==river_before and s.production.audit().valid,"Actual completed weaving hut uses same original function and no silent default input")
	collect_region(w,e,s,171,"common_reed",12)
	if execute(e,s,hut,"basket_hut_sort_whole_reed",1).is_empty():quit(1);return
	ck(s.construction.catalog_fingerprint()==fingerprint and s.construction.definitions().size()==defs_count and s.construction.get_instance(hut).definition_id==WEAVE,"No new building IDs, art aliases or catalog definition mutation")
	var final:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var forged_completed:Dictionary=final.duplicate(true)
	for record_copy in forged_completed.construction.buildings:
		if record_copy.id==built_cache:record_copy.erase("material_plan")
	ck(s.load_snapshot(forged_completed).is_empty() and s.production.available("cobble")==before_weave-5,"Consumed alternative stage cannot masquerade as standard even while another alternative record remains")
	var peer=Session.new();ck(peer.configure(w) and not peer.load_snapshot(final).is_empty() and s.production.snapshot()==peer.production.snapshot() and s.construction.snapshot()==peer.construction.snapshot(),"Exact full mixed-design persistence and conserved owner")
	var external:Dictionary=s.production.snapshot().external
	for id in external:ck(str(id).begins_with("gather:") or str(id).begins_with("loose:"),"Actual source receipt, no synthetic stock")
	print("MATERIAL_PLANS_QA checks=",checks," failures=",failures," day=",s.construction.current_day()," actual_cobble_source=",stone.id," final_cobble=",s.production.available("cobble")," final_pebbles=",s.production.available("river_pebble")," buildings=",s.construction.instance_count(true)," external_receipts=",external.size())
	peer.close_site_clearance();s.close_site_clearance();panel.queue_free();preview.free();await process_frame;quit(1 if failures else 0)
func harvest_bank_at_day(w,s)->void:
	var seen:Dictionary={}
	for river in w.features.rivers:
		for cell in river.path:
			var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
			for z in range(-2,3):
				for x in range(-2,3):
					var p:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
					var ix:Array=s.loose._site_indices(p[0],p[1]);var row:Dictionary=s.loose._site_definition(ix[0],ix[1])
					var id:String=row.get("resource_id","")
					var wanted:int=15 if id=="river_pebble" else 3 if id=="alluvial_clay" else 0
					if wanted==0 or seen.has(row.id):continue
					seen[row.id]=true
					while s.production.available(id)<wanted:
						var receipt:Dictionary=s.gather_loose(row.id,row.lat,row.lon,s.construction.current_day())
						if not receipt.ok:break
						ck(receipt.resource_id==id and receipt.units>0,"Actual later finite "+id)
					if s.production.available("river_pebble")>=15 and s.production.available("alluvial_clay")>=3:return
