extends "res://game/tests/verify_aux_supply_shops_session.gd"
## Exact existing wood-sorting sites; real categorized owned material lots.
## Fixture credits provide only finite explicit inputs, never production.
func _card(view,id:String,locked:bool)->bool:
	view.search.text=id;view._populate();await frames()
	var idx:int=view.matches.map(func(d):return d.id).find(id)
	if not need(idx>=0,"Actual exact wood sorting card "+id):return false
	view._select(idx);await frames()
	check(view.preview.disabled==locked and view.research_shortcut.visible==locked,"Exact research access and shortcut state "+id)
	if locked:check(view._shortcut_family==GATE,"Existing original research family")
	check(view.info.text.contains("13 × 11 tiles") and view.info.text.contains("Owned stock capacity · 500 units (100 per lot)") and view.info.text.contains("Material sorting") and view.info.text.contains("No log cutting"),"Actual paid footprint, capacity and scoped material sorting "+id)
	return true
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	root.size=Vector2i(640,320);await frames()
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual current V2 game owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",1,"supply-home") and s.production.credit_external("hazelnut",10000,"fixture:supply-shops:food") and s.production.credit_external("spring_water",10000,"fixture:supply-shops:water"),"Actual founders and explicit finite test inputs"):quit(1);return
	var fingerprint:String=s.construction.catalog_fingerprint();var supply:=SupplyCheck.new(s.catalog);var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	var profile:=ProfileGuide.new(s.catalog);profile.construction_catalog=s.construction;profile.bind_gameplay_scope(w,null,s.production)
	var control:=Control.new();root.add_child(control);control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk:=Desk.new();control.add_child(desk)
	if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual gameplay build authority"):quit(1);return
	var view:=Menu.new();view.configure(control,desk);desk.catalog=view
	var previewed:Array[String]=[];view.preview_requested.connect(func(id):previewed.append(id))
	view.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
	if not Cobbler.enabled():check(view.set_v1_mode(true),"Actual compact build roster")
	view.open();await frames()
	for id in Shops.WOOD_SORTING_IDS:
		var d:Dictionary=s.construction.definition(id)
		check(Exteriors.matches(d) and Shops.aux_matches(d) and d.role=="exterior" and d.capacity==0 and s.research.gates[id]==GATE and Classifier.building(d,s.catalog,s.construction).effects==["owned_storage"] and Classifier.executable_recipes(d,s.catalog,s.construction).is_empty(),"Original definition exactly unchanged, real storage capability only "+id)
		check(not view.entries.any(func(row):return row.id==id),"Current starter menu excludes locked shop")
		for res in Shops.aux_resources(id):check(supply.describe(res,s.construction,null,scope).source_chain_witness==true,"Exact existing acquisition witness "+res)
		for stage in d.stages:
			for res in stage.materials:check(supply.describe(res,s.construction,null,scope).source_chain_witness==true,"Existing stage material witness "+res)
		check(profile.inspect(id).construction_requirements.role=="storage" and profile.inspect(id).construction_requirements.capacity==500,"Actual guide exposes only finite custody "+id)
		var forged:=d.duplicate(true);forged.site_depth_m+=1
		check(not Shops.aux_matches(forged) and Classifier.building(forged,s.catalog,s.construction).status=="reference_only","Altered historical definition rejected "+id)
	view.all_plans.set_pressed_no_signal(true);view._refresh_access(true);view.group="Stores";view._populate();await frames()
	for id in Shops.WOOD_SORTING_IDS:
		if not await _card(view,id,true):quit(1);return
	var home:=request("BLD-000001",750030,750030,8)
	if not need(not home.is_empty() and step_with_ecology(5) and paid(home) and s.current_era()=="Neolithic","Actual named-worker completed early shelter and elapsed Neolithic era"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":30,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit existing point fixture only"):quit(1);return
	var invalid_point:Array=w.from_global_meters(750060,750060)
	var state:=checkpoint();check(not s.command({"api":1,"action":"place","definition_id":"BLD-000131","lat":invalid_point[0],"lon":invalid_point[1],"accept_conditional":true,"techs":["research."+GATE],"era":"Neolithic"},day).ok and checkpoint()==state,"Forged client research cannot bypass live ordered gate")
	if not need(buy_gate(GATE),"Actual ordered paid Neolithic industry family"):quit(1);return
	view.all_plans.set_pressed_no_signal(false);view._refresh_access(true);await frames()
	for id in Shops.WOOD_SORTING_IDS:
		if not await _card(view,id,false):quit(1);return
	var before_preview:=checkpoint()
	for id in Shops.WOOD_SORTING_IDS:
		# Art may use a staged gallery or procedural fallback. Catalog and owned
		# stock authority are checked independent of authored mesh availability.
		check(Art.picture(id)!=null,"Actual build-card image "+id)
	view._preview();check(previewed==["BLD-000458"] and desk._current_def=="BLD-000458" and checkpoint()==before_preview,"Read-only preview opens exact eligible supply site without state changes")
	control.queue_free();await frames()
	var ids:Dictionary={};var i:=0
	for id in Shops.WOOD_SORTING_IDS:
		if not need(seed_bill(id,1,"supply-shop-"+id),"Finite exact existing construction materials"):quit(1);return
		var inst:=request(id,750060+(i%4)*22,750060+floori(float(i)/4)*22,3)
		if not need(not inst.is_empty(),"Actual paid site placement "+id):quit(1);return
		ids[id]=inst;i+=1
		var site:Dictionary=s.construction.get_instance(inst)
		check(not s.construction.local_cache_view(inst,site.lat,site.lon,day).ready,"Unfinished building has no storage authority")
	if not need(step_with_ecology(35) and ids.values().all(func(inst):return s.construction.is_operational(inst) and paid(inst)),"Eight actual named-worker paid 130-hour yards completed"):quit(1);return
	# Exact pre-activation empty exterior may still load, but it cannot
	# grant custody rights absent the historical paid construction research.
	var active_shells:=checkpoint();var empty_shell:=active_shells.duplicate(true)
	for row in empty_shell.construction.buildings:
		if row.id==ids["BLD-000131"]:row.accepted_techs.erase("research."+GATE)
	var shell_restore:Dictionary=s.load_snapshot(empty_shell)
	if not need(not shell_restore.is_empty(),"Older empty shell preserved rather than deleted"):quit(1);return
	e=shell_restore.ecology
	var shell_site:Dictionary=s.construction.get_instance(ids["BLD-000131"])
	var shell_view:Dictionary=s.construction.local_cache_view(shell_site.id,shell_site.lat,shell_site.lon,day)
	check(not shell_view.ready and shell_view.reason.contains("Historical exterior only") and not s.command_local_cache({"api":1,"action":"cache_filter","instance_id":shell_site.id,"allowlist":["beech_log"]},shell_site.lat,shell_site.lon,day).ok,"Unproven existing exterior cannot use new stock custody or set filters")
	var verified_restore:Dictionary=s.load_snapshot(active_shells)
	if not need(not verified_restore.is_empty(),"Restore original verified shops and research"):quit(1);return
	e=verified_restore.ecology
	var lots:Dictionary={}
	var previous_stock:Dictionary={}
	for id in ids:
		var inst:String=ids[id];var site:Dictionary=s.construction.get_instance(inst);var res:String="beech_log" if id=="BLD-000131" else Shops.aux_resources(id)[0]
		previous_stock[id]=s.production.available(res)
		check(s.production.credit_external(res,10,"fixture:supply-shops:owned:"+res) and s.production.credit_external("acorn",2,"fixture:supply-shops:reject:"+id),"Explicit owned stock fixture "+res)
		var store:Dictionary=s.construction.local_cache_view(inst,site.lat,site.lon,day)
		check(store.ready and store.used==0 and store.capacity==500 and store.lot_limit==100 and not store.choices.any(func(x):return x.id=="acorn"),"No automatic stock, exact allowed capacity and rejection in choices "+id)
		var rejected:Dictionary={"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"acorn","units":1,"serial":store.next_serial}
		check(not s.command_local_cache(rejected,site.lat,site.lon,day).ok and not s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":res,"units":101,"serial":store.next_serial},site.lat,site.lon,day).ok,"Unrelated and over-lot stock rejected "+id)
		var far:Array=w.geodesic(site.lat,site.lon,400,0)
		check(not s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":res,"units":5,"serial":store.next_serial},far[0],far[1],day).ok,"Distant deposit denied "+id)
		var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
		var results:Array[Dictionary]=[]
		var dispatch:=func(action:Dictionary):
			var result:Dictionary=s.command_local_cache(action,site.lat,site.lon,day);results.append(result);return result
		if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual local stock UI dispatch ownership"):quit(1);return
		var lot:=await _physical_deposit(panel,inst,res,site.lat,site.lon,results)
		if not need(not lot.is_empty() and s.production.available(res)==int(previous_stock[id])+5 and s.production.reservation(lot).status=="reserved","Exact owned stock held, not created "+res):quit(1);return
		lots[id]=lot;panel.queue_free();await frames()
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Full cross-owner actual save restores eight paid yards and reserved stock lots"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved and s.construction.catalog_fingerprint()==fingerprint,"Exact normalized full save and original construction fingerprint preserved")
	var bad:=saved.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==ids["BLD-000131"]:row.accepted_techs.erase("research."+GATE)
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Missing exact historical paid research rejected atomically")
	for id in ids:
		var inst:String=ids[id];var site:Dictionary=s.construction.get_instance(inst);var res:String="beech_log" if id=="BLD-000131" else Shops.aux_resources(id)[0]
		var cmd:={"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":lots[id]}
		check(s.command_local_cache(cmd,site.lat,site.lon,day).ok and s.production.available(res)==int(previous_stock[id])+10 and not s.command_local_cache(cmd,site.lat,site.lon,day).ok,"Exact returned stock, no duplicate release "+res)
	check(s.production.audit().valid and not s.money.active(),"Actual single production ledger valid, no currency source")
	check(Art.category(s.construction.definition("BLD-000451"))=="Stores", "Original visual ID admitted under Stores grouping")
	s.close_site_clearance();await frames()
	print("WOOD_SORTING_YARDS_QA checks=",checks," failures=",failures," yards=",ids.size()," owned_stock_released=40 compact=",not Cobbler.enabled())
	quit(int(failures>0))
