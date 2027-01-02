extends "res://game/tests/verify_opening_provision_policy.gd"
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
const HUD=preload("res://game/scripts/world_hud_layout.gd")
func run()->void:
	var w:=V.new()
	ck(w.configure_virtual(SEED,Coords.SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,"mild"),"Actual current seeded world")
	var point:Array=Starts.point(w)
	ck(point.size()==2,"Actual suggested valid camp")
	if point.size()!=2:quit(1);return
	var s:=Session.new();var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent simulation")
	if not s.ready:quit(1);return
	# Same optional flag passed by the real player scene camp-confirm UI.
	s.set_site_async_generation(false)
	ck(s.found_camp(point[0],point[1],"normal",true) and s.construction.automatic_construction,"Player's fresh camp enables auto-construction")
	ck(s.construction.instance_count()==0,"No free constructed stockyard")
	var seen:=false
	for i in 32:
		if s.poll_site_clearance() and not s.construction.starter_yard_id.is_empty():seen=true;break
	ck(seen,"Ordinary terrain and vegetation checked starter stockyard auto-placement")
	if not seen:quit(1);return
	var yard:String=s.construction.starter_yard_id
	ck(s.construction.get_instance(yard).status=="planned" and s.construction.get_instance(yard).crew==1,"Ordinary starter material/labor plan requested")
	var tower:Dictionary={}
	for definition in s.construction.definitions():
		if definition.get("exterior_style")=="tower":tower=definition;break
	ck(not tower.is_empty() and s.construction._height_work_factor(tower)>s.construction._height_work_factor(s.construction.placement_definition(Yard.STORAGE_YARD,6,6)),"Exact existing tall procedural envelope increases hammer workload")
	var initial:Dictionary=s.construction.progress(yard)
	ck(initial.stage_action=="collect" and initial.material_total>0 and initial.material_done==0,"Actual collection phase with no initial material progress")
	ck(day_to(e,s,1),"Actual first named day")
	var collection:Dictionary=s.construction.progress(yard)
	ck(collection.material_done==collection.material_total and collection.material_total>0 and collection.labor_done==0 and collection.stage_action=="build","All required goods collected before hammer labor")
	var assignments:Dictionary=s.careers.construction_visual_assignments(1)
	ck(not assignments.is_empty() and assignments.values().all(func(a):return a.action=="collect" and a.site.size()==2 and a.source.size()==2),"Actual named collectors and source route")
	ck(s.production.audit().valid and s.survival.living_count()==30,"No duplicate goods or premature deaths")
	# Restore the material-delivered/hammer-pending stage, with exact day.
	var saved:=checkpoint(w,s,e)
	var forged:=saved.duplicate(true);forged.construction.buildings[0].delivered_units=100000
	ck(s.load_snapshot(forged).is_empty() and s.construction.progress(yard).material_done==collection.material_done,"Forged stage delivery beyond escrow rejected without owner mutation")
	forged=saved.duplicate(true);forged.construction.auto_project.starter_yard="BUILD-99999999"
	ck(s.load_snapshot(forged).is_empty() and s.construction.starter_yard_id==yard,"Forged starter crate identity rejected")
	var loaded:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.construction.automatic_construction and s.construction.starter_yard_id==yard,"Mid-stage save keeps true construction policy and site")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	ck(s.construction.progress(yard).material_done==collection.material_total,"Mid-stage save retains delivered units")
	ck(day_to(e,s,2),"Actual second hammer shift")
	ck(s.construction.is_operational(yard),"Normal paid starter yard finished")
	assignments=s.careers.construction_visual_assignments(2)
	ck(assignments.values().filter(func(a):return a.action=="build").size()>1,"Multiple genuine willing named idle laborers joined requested one")
	ck(s.production.audit().valid and s.survival.living_count()==30 and s.survival.total_food==60 and s.survival.total_water==60,"Ordinary ration stock remains consumable during building")
	var piles:Array=s.construction.starter_storage_groups()
	ck(not piles.is_empty() and piles.all(func(a):return a.units>0 and a.id==yard and a.resource in s.construction.STARTER_SUPPLY_IDS),"Grouped opening inventory reflects actual cache reservation lots")
	var total:int=0
	for a in piles:total+=int(a.units)
	ck(total>0 and s.construction.local_cache_view(yard,point[0],point[1],2).used==total,"Physical pile totals equal authoritative owned stock custody")
	var stock_custody:Dictionary=s.construction.storage_owned_stock_snapshot()
	var pile_totals:Dictionary={}
	for a in piles:pile_totals[a.resource]=int(a.units)
	ck(stock_custody==pile_totals and stock_custody.values().reduce(func(a,b):return a+int(b),0)==total,"Actual day2 Town stock custody equals exactly visible paid starter yard lots")

	# Build a second ordinary yard with materials actually held in the
	# existing yard. Find a suitable adjacent clear site using normal API.
	var next_site:Array=[]
	for radius in [24.0,36.0,48.0]:
		for angle in 12:
			var qpoint:Array=w.geodesic(point[0],point[1],radius*cos(TAU*angle/12),radius*sin(TAU*angle/12))
			var q:Dictionary=s.construction.assess(Yard.STORAGE_YARD,qpoint[0],qpoint[1],2,s.current_techs(),s.current_era(),0,"standard",4,4)
			if q.ok:next_site=qpoint;break
		if not next_site.is_empty():break
	ck(not next_site.is_empty(),"Second actual valid plot")
	if next_site.is_empty():quit(1);return
	var place:Dictionary=s.command({"api":1,"action":"place","definition_id":Yard.STORAGE_YARD,"lat":next_site[0],"lon":next_site[1],"plot_width":4,"plot_depth":4,"accept_conditional":true},2)
	ck(place.ok,"Normal player construction order")
	if not place.ok:quit(1);return
	var next_id:String=place.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":next_id,"workers":0},2).ok,"Player can deliberately pause the site")
	var needs:Dictionary=s.construction.settlement_needs_snapshot()
	ck(needs.get("ok",false) and needs.rows.any(func(row):return row.id==next_id and row.title=="Awaiting crew" and row.missing.is_empty()),"Real locally held construction materials are not falsely reported missing in crew decision")
	ck(s.command({"api":1,"action":"set_crew","instance_id":next_id,"workers":1},2).ok,"Real paused site accepts crew again")
	ck(day_to(e,s,3),"Actual third day delivery from settlement storage")
	ck(s.construction.progress(next_id).material_done==s.construction.progress(next_id).material_total and s.construction.progress(next_id).labor_done==0 and s.production.audit().valid,"Exact new stage escrow from finite owned supply before hammering")
	var after_storage:Dictionary=s.construction.storage_owned_stock_snapshot()
	var after_reserved:Dictionary=s.production.reserved_stock_snapshot()
	ck(after_storage.keys().all(func(resource):return int(after_storage[resource])<=int(after_reserved.get(resource,0))) and after_reserved.keys().any(func(resource):return int(after_reserved[resource])>int(after_storage.get(resource,0))),"Actual work escrow remains distinct from physical Town stock custody")

	var source_point:Array=[s.construction.get_instance(yard).lat,s.construction.get_instance(yard).lon]
	ck(s.careers.construction_visual_assignments(3).values().any(func(a):return not a.get("storage_delivery",false) and a.action=="collect" and a.get("source",[])==source_point),"Actual named delivery route originates from genuine prior owned storage")
	var cache_lots:Array=s.production.validation_reservation_ids_matching("cache:"+yard+":")
	ck(cache_lots.any(func(id):return s.production.reservation(id).status=="released"),"Actual prior dry inventory lot released from owned storage; no duplicate credit")
	ck(day_to(e,s,4) and s.construction.is_operational(next_id),"Actual second paid building completion")
	ck(s.production.audit().valid and s.survival.living_count()==30,"Conserved stock and survival")
	saved=checkpoint(w,s,e)
	loaded=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.production.audit().valid and s.construction.is_operational(next_id),"Completed stored and constructed city survives actual save/load")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	ck(day_to(e,s,12),"Actual subsequent ration days with separate provision crates")
	var ration_held:Dictionary={"hazelnut":0,"rainwater":0}
	for lot in s.construction.starter_storage_groups():
		if lot.resource in ration_held:ration_held[lot.resource]+=int(lot.units)
	ck(ration_held.hazelnut+ ration_held.rainwater>0 or s.construction.starter_stocked.has("rainwater"),"Actual opening ration crates admitted, not an unrelated supply grant")
	for resource in ration_held:
		var consumed:=0
		for day in range(1,13):
			var ration:Dictionary=s.production.reservation("survival:%s:%d"%[str(w.world_seed),day])
			consumed+=int(ration.get("requirements",{}).get(resource,0))
		ck(s.production.available(resource)+ration_held[resource]+consumed==Camp.opening_supplies("normal")[resource],"Exact finite opening crate conservation "+resource)
	ck(s.survival.living_count()==30 and s.survival.last_summary.food_missing==0 and s.survival.last_summary.water_missing==0 and s.production.audit().valid,"Stocked food and water accessible without starvation")
	ck(s.construction.starter_stocked.size()==s.construction.STARTER_SUPPLY_IDS.size(),"All opening supply categories moved or already used")
	ck(s.construction.accessible_starter_rations().get("hazelnut",0)==ration_held.hazelnut and s.construction.accessible_starter_rations().get("rainwater",0)==ration_held.rainwater,"Exact accessible ration subset of held inventory")
	await test_stock_hud(s)
	saved=checkpoint(w,s,e)
	loaded=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.production.audit().valid and s.survival.living_count()==30,"Reserved provision lots and ordinary ration history survive save/load")
	s.close_site_clearance()
	print("AUTOMATIC_CONSTRUCTION_QA checks=",checks," failures=",failures," starter_pile_units=",total)
	quit(1 if failures else 0)

func test_stock_hud(s)->void:
	var ui:=Control.new();root.add_child(ui);ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var labels:Array=[]
	for i in 4:
		var item:=Label.new();ui.add_child(item);labels.append(item)
	var commands:Array=[];var actions:Array=[]
	for i in 8:
		var button:=Button.new();ui.add_child(button);commands.append(button)
	for i in 4:
		var button:=Button.new();ui.add_child(button);actions.append(button)
	var menu:=Button.new();ui.add_child(menu)
	var clock:=HBoxContainer.new();ui.add_child(clock);var picker:=OptionButton.new();clock.add_child(picker)
	var map:=TextureRect.new();ui.add_child(map);map.hide()
	var hud:=HUD.new();hud.configure(ui,labels[0],labels[1],labels[2],commands,actions,menu,clock,map,labels[3])
	hud.configure_stocks(func():return {})
	hud.configure_needs(func():return {},Callable())
	hud.enable_city_layout(func(_group):pass,func():return {"population":30,"temperature":20},s.production.inventory_snapshot,s.catalog,Callable(),s.production.reserved_stock_snapshot)
	hud.configure_city_accessible_rations(s.construction.accessible_starter_rations)
	hud.configure_city_storage_stock(s.construction.storage_owned_stock_snapshot)
	hud._refresh_city_stock_detail();await process_frame
	var free:Dictionary=hud._stock_groups.totals(s.production.inventory_snapshot())
	var accessible:Dictionary=hud._stock_groups.totals(s.construction.accessible_starter_rations())
	var stored:Dictionary=hud._stock_groups.totals(s.construction.storage_owned_stock_snapshot())
	ck(hud._city_stock_totals.keys().all(func(group):return int(hud._city_stock_totals[group])==int(free[group])+int(stored[group])),"Actual Town stock badges include all disjoint free and physical storage quantities, not ration subsets twice")
	ck(int(stored.Food)>=int(accessible.Food) and int(stored.Water)>=int(accessible.Water),"Accessible opening rations are subset of stored totals")
	hud._open_stock_inventory("Food")
	ck(hud._stock_detail.text.contains(str(free.Food)+" available abstract stock") and hud._stock_detail.text.contains(str(stored.Food)+" physically stored") and (int(accessible.Food)==0 or hud._stock_detail.text.contains("directly accessible opening rations")),"Actual detail separates immediately available, physical custody and opening ration subset")
	ck(hud._stock_metric.text==str(int(free.Food)+int(stored.Food)),"Actual category header agrees with Town stock")
	ui.queue_free();await process_frame
