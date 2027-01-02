extends "res://game/tests/verify_opening_provision_policy.gd"
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Visual=preload("res://game/scripts/settler_view.gd")
func actual_site(w,s,day:int,side:int)->Array:
	var camp:Array=s.camp.point
	for radius in [26.0,36.0,48.0,64.0,80.0]:
		for i in 16:
			var theta:=TAU*float(i)/16
			var point:Array=w.geodesic(camp[0],camp[1],radius*cos(theta),radius*sin(theta))
			var q:Dictionary=s.construction.assess(Yard.STORAGE_YARD,point[0],point[1],day,s.current_techs(),s.current_era(),0,"standard",side,side)
			if q.ok:return point
	return []
func place(s,point:Array,side:int,day:int)->Dictionary:
	return s.command({"api":1,"action":"place","definition_id":Yard.STORAGE_YARD,"lat":point[0],"lon":point[1],"plot_width":side,"plot_depth":side,"accept_conditional":true},day)
func gather_pebbles(w,s,day:int,needed:int)->bool:
	# Same finite seeded loose-source discovery used by regional production.
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var seen:Dictionary={}
	for z in range(int(w.side_length_m*.533),int(w.side_length_m*.933),5000):
		for i in 5:
			var bank:float=(i+.5)*float(w.side_length_m)/5.0+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=w.from_global_meters(bank+dx,z)
				var ix:=Loose.source_indices(w,p[0],p[1])
				var d:=Loose.geographic_source(w,ix[0],ix[1])
				if d.get("resource_id")!="river_pebble" or seen.has(d.id):continue
				seen[d.id]=true
				s.gather_loose(d.id,d.lat,d.lon,day)
				if s.production.available("river_pebble")>=needed:return true
	return false
func pickup_units(assignments:Dictionary)->int:
	var total:=0
	for row in assignments.values():
		if row.get("storage_delivery",false):continue
		var held:=0
		for leg in row.get("routes",[]):
			if leg.source.size()!=2 or leg.units<=0:return -1
			held+=int(leg.units)
		if held>24:return -1
		total+=held
	return total
func run()->void:
	var w:=V.new()
	ck(w.configure_virtual(SEED,Coords.SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,"mild"),"Actual seeded tile world")
	var point:Array=Starts.point(w)
	var s:=Session.new();var e:=Ecology.new()
	ck(point.size()==2 and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual new world and ledger")
	if not s.ready:quit(1);return
	s.set_site_async_generation(false)
	ck(s.found_camp(point[0],point[1],"normal",true),"Real player policy")
	for i in 32:
		if s.poll_site_clearance() and not s.construction.starter_yard_id.is_empty():break
	var starter:String=s.construction.starter_yard_id
	ck(not starter.is_empty() and day_to(e,s,2) and s.construction.is_operational(starter),"Actual paid opening yard finished")
	if starter.is_empty():quit(1);return
	var large_site:=actual_site(w,s,2,20)
	ck(not large_site.is_empty(),"Actual legal large building site")
	if large_site.is_empty():quit(1);return
	var placed:=place(s,large_site,20,2)
	ck(placed.ok,"Actual ordinary placed stage requiring scarce pebbles")
	if not placed.ok:quit(1);return
	var id:String=placed.instance.id
	ck(day_to(e,s,3),"Real material carrying day before full stage supply")
	var progress:Dictionary=s.construction.progress(id)
	ck(progress.material_done>0 and progress.material_done<progress.material_total and progress.stage_action=="collect" and progress.labor_done==0,"Available materials delivered despite missing inputs; zero hammer labor")
	var record:Dictionary=s.construction.get_instance(id)
	ck(record.delivery_rows.size()==1 and record.receipt=="" and record.delivered_units==progress.material_done,"Partial delivery retains true stage-in-progress state")
	var part:String=s.construction._delivery_receipt(id,0,1)
	var aggregate:String=s.construction._stage_receipt(id,0)
	var receipt:Dictionary=s.production.reservation(part)
	ck(receipt.status=="reserved" and receipt.requirements==record.delivery_rows[0].requirements and s.production.reservation(aggregate).is_empty(),"Exact partial material receipt; aggregate not forged")
	var forecast:Dictionary=s.construction.material_queue_forecast(id,3)
	ck(forecast.ok and forecast.held==receipt.requirements and s.construction._material_units(forecast.requirements)==progress.material_total-progress.material_done,"Review needs excludes already delivered partial material escrow")
	var supply:Dictionary=s.construction.project_supply_report()
	ck(supply.ready and supply.rows.all(func(row):return row.total==int(forecast.requirements.get(row.id,0))),"Procurement lists only outstanding stage quantities")
	var routes:Dictionary=s.careers.construction_visual_assignments(3)
	ck(pickup_units(routes)==progress.material_done,"Actual named carrier source legs conserve delivery units within 24 per shift")
	ck(routes.values().any(func(a):return a.get("routes",[]).any(func(leg):return leg.site_id==starter)),"Actual route proves specific prior paid storage source")
	# Consume actual owner source rows through the live view's exact-source
	# grouping, not artificial visual stock. Same-source resource rows may
	# group but cannot gain quantities or lose paid store provenance.
	var view:=Visual.new()
	var projected_units:=0;var groups_ok:=true
	for assignment in routes.values():
		var legs:Array=assignment.get("routes",[])
		if legs.is_empty() or assignment.get("storage_delivery",false):continue
		var grouped:Variant=view._work_pickup_groups(w,legs)
		if grouped==null:groups_ok=false;break
		var actual_by_site:Dictionary={};var projected_by_site:Dictionary={}
		for leg in legs:
			var key:=[leg.site_id,leg.source,leg.resource]
			actual_by_site[key]=int(actual_by_site.get(key,0))+int(leg.units)
		for group in grouped:
			projected_units+=int(group.units)
			for code in group.resources:
				var key:=[group.site_id,group.source,code]
				projected_by_site[key]=int(projected_by_site.get(key,0))+int(group.resources[code])
		if actual_by_site!=projected_by_site:groups_ok=false;break
	view.free()
	ck(groups_ok and projected_units==progress.material_done,"Actual partial delivery receipts feed exact grouped material visual sources/quantities")
	var before:Dictionary=s.production.snapshot()
	ck(not s.production.merge_construction_deliveries(aggregate,[part,part],receipt.requirements) and same(before,s.production.snapshot()),"Duplicate consolidation atomically refused")
	ck(not s.production.cancel_construction_deliveries(aggregate,[part,part]) and same(before,s.production.snapshot()),"Duplicate cancellation atomically refused")
	var saved:=checkpoint(w,s,e)
	var forged:=saved.duplicate(true)
	for row in forged.construction.buildings:
		if row.id==id:row.delivery_rows[0].sources[0].units+=1
	ck(s.load_snapshot(forged).is_empty() and same(before,s.production.snapshot()),"Forged route quantity rejected without stock mutation")
	var loaded:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and same(before,s.production.snapshot()) and s.construction.progress(id).material_done==progress.material_done,"Actual partial-stage save/load exact")
	if loaded.is_empty():quit(1);return
	e=loaded.ecology
	var prior_available:Dictionary=s.production.inventory_snapshot()
	ck(s.command({"api":1,"action":"cancel","instance_id":id},3).ok and s.production.reservation(part).status=="released" and s.construction.get_instance(id).status=="cancelled","Actual partial stage cancellation returns held stock once")
	for resource in receipt.requirements:ck(s.production.available(resource)==int(prior_available.get(resource,0))+int(receipt.requirements[resource]),"Exact partial cancellation return "+resource)
	ck(s.production.audit().valid and not s.command({"api":1,"action":"cancel","instance_id":id},3).ok,"Conserved stock and duplicate cancellation refused")
	# A smaller stage requires only a few additional pebbles. It must carry
	# today's available stock, then resume this SAME site on actual gathering.
	var side:=11
	var site:=actual_site(w,s,3,side)
	if site.is_empty():quit(1);return
	placed=place(s,site,side,3)
	ck(placed.ok,"Actual replacement ordinary plan")
	if not placed.ok:quit(1);return
	id=placed.instance.id
	ck(day_to(e,s,4),"Second partial day")
	record=s.construction.get_instance(id);progress=s.construction.progress(id)
	ck(progress.material_done>0 and progress.material_done<progress.material_total and record.receipt.is_empty(),"New stage accepts only actual available portion")
	var outstanding:Dictionary=s.construction._partial_remaining(record,s.construction._stage_materials(record,s.construction._record_definition(record),0))
	ck(outstanding.get("river_pebble",0)>0,"Exact identifiable shortage remains")
	ck(gather_pebbles(w,s,4,int(outstanding.get("river_pebble",0))),"Genuine finite loose-source pebble acquisition completes missing input")
	ck(day_to(e,s,5),"Actual subsequent delivery day")
	progress=s.construction.progress(id);record=s.construction.get_instance(id)
	ck(progress.material_done==progress.material_total and progress.labor_done==0 and progress.stage_action=="build" and record.delivery_rows.size()>=2,"Complete real stage delivery across separate days before hammering")
	aggregate=s.construction._stage_receipt(id,0)
	ck(s.production.reservation(aggregate).status=="reserved" and s.production.reservation(aggregate).requirements==Yard.definition(Yard.STORAGE_YARD,side,side).stages[0].materials,"Canonical precise aggregate receipt formed once")
	for row in record.delivery_rows:ck(s.production.reservation(s.construction._delivery_receipt(id,int(row.stage),int(row.serial))).status=="released","Partial lot consolidated without duplicate stock")
	ck(day_to(e,s,6) and s.construction.is_operational(id) and s.production.reservation(aggregate).status=="consumed","Real later hammer shift completes same construction")
	ck(s.production.audit().valid and s.survival.living_count()==30,"Exact full inventory conservation + citizens survive")
	saved=checkpoint(w,s,e)
	loaded=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not loaded.is_empty() and s.construction.is_operational(id) and s.production.audit().valid,"Completed, cancelled and merged material history exact save/load")
	s.close_site_clearance()
	print("PARTIAL_CONSTRUCTION_DELIVERY_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
