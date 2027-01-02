extends "res://game/tests/verify_city_communal_leisure_session.gd"
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const YardPanel=preload("res://game/scripts/construction_panel.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Pallets=preload("res://game/scripts/starter_supply_piles.gd")
const SourceView=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
func projected(source,point:Array,site_id:String)->Dictionary:
	# Large sloped yards may take two frames of bounded surface generation.
	for attempt in 4:
		var snap:Dictionary=source.render_snapshot(point[0],point[1],125.0,48)
		if not snap.get("ok",false):return {}
		for row in snap.rows:
			if row.id==site_id:return row
	return {}

func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 virtual world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology")
	var s:=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Real full session")
	if not s.ready:quit(1);return
	s.set_site_async_generation(false)
	var yard:=Plots.STORAGE_YARD
	ck(s.definitions.records.size()>=2361 and s.definitions.records[2360].id==yard and 2360 in s.definitions.compatible_prefix_counts,"Exact appended gameplay-only ID; original prefix retained")
	var camp:=_safe_camp(w)
	ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.survival.living_count()==30,"Actual starting camp with normal supplies")
	if camp.is_empty():quit(1);return
	ck(s.research.locked_building(yard).is_empty() and not s.research.gates.has(yard) and not s.money.active(),"Starter yard no research or currency needed")
	var site:Array=[]
	for radius in [25,35,45,55,65]:
		for i in 12:
			var angle:=i*TAU/12
			var point:Array=w.geodesic(camp[0],camp[1],radius*cos(angle),radius*sin(angle))
			var q:Dictionary=s.construction.assess(yard,point[0],point[1],0,s.current_techs(),s.current_era(),0,"standard",4,5)
			if q.get("ok",false) and q.get("result")!="prohibited" and q.get("clearance",{}).get("blockers",[]).is_empty():
				site=[q.get("lat",point[0]),q.get("lon",point[1])];break
		if not site.is_empty():break
	ck(not site.is_empty(),"Actual drained local yard site")
	if site.is_empty():quit(1);return
	root.size=Vector2i(640,320)
	var panel:=YardPanel.new();root.add_child(panel)
	var context:=func()->Dictionary:return s.context(float(site[0]),float(site[1]))
	var dispatch:=func(raw:Dictionary)->Dictionary:return s.command(raw,s.construction.current_day())
	ck(panel.bind(s.construction,s.production,context,dispatch),"Actual mobile construction panel")
	panel.show()
	await process_frame
	ck(Art.category(s.construction.definition(yard))=="Stores" and Art.v1_picture(yard)!=null,"Stores category and visual card")
	ck(panel.select_building_definition(yard) and panel.plot_drag_enabled(),"Starter yard selected with hold-drag blueprint")
	var pos:Array=w.global_meters(site[0],site[1])
	var a:Array=w.from_global_meters(float(pos[0])-1.9,float(pos[1])-2.4)
	var b:Array=w.from_global_meters(float(pos[0])+1.1,float(pos[1])+1.6)
	var old_stock:Dictionary=s.production.inventory_snapshot()
	ck(panel.begin_plot_drag(a) and panel.update_plot_drag(b),"Real UI drag handler")
	panel.finish_plot_drag(b)
	ck(panel._plot_width==4 and panel._plot_depth==5 and panel._review_total==Plots.definition(yard,4,5).stages[0].materials and s.production.inventory_snapshot()==old_stock,"Exact live quote and no spending during preview")
	panel.queue_free();await process_frame
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":yard,"lat":site[0],"lon":site[1],"plot_width":4,"plot_depth":5,"accept_conditional":true},0)
	ck(placed.ok,"Ordinary paid construction command "+str(placed.get("reason","")))
	if not placed.ok:quit(1);return
	var inst:String=placed.instance.id;var point:Array=[placed.instance.lat,placed.instance.lon]
	ck(not s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"oak_branch","units":1,"serial":1},point[0],point[1],0).ok,"No construction capacity granted")
	ck(s.construction.open_storage_groups(inst).is_empty(),"Unfinished yard has no visual goods")
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":4},0).ok,"Actual available named workers requested")
	var day:=0
	for n in range(1,4):
		day_to(e,s,n);day=n
		if s.construction.is_operational(inst):break
	ck(s.construction.is_operational(inst) and s.synchronized(day),"Ordinary named-work construction completed")
	var builders:=0
	for person in s.survival.living_residents():
		var career:Dictionary=s.careers.profile(str(person.entity_id))
		if int(career.get("work_history",{}).get("builder",{}).get("days",0))>0:builders+=1
	ck(builders>0,"Named actual builder history")
	var available:int=s.production.available("oak_branch")
	var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"oak_branch","units":10,"serial":1},point[0],point[1],day)
	ck(lot.ok and s.production.available("oak_branch")==available-10,"Actual normal owned stock custody")
	var v:Dictionary=s.construction.local_cache_view(inst,point[0],point[1],day)
	ck(v.ready and v.capacity==80 and v.used==10,"4×5 capacity exact")
	ck(s.construction.starter_yard_id.is_empty() and s.construction.open_storage_groups(inst)==[{"id":inst,"resource":"oak_branch","units":10}],"Actual non-starter yard projects its own exact held lot")
	var source:=SourceView.new();ck(source.configure(w,s.construction),"Actual read-only view bound to real world and custody")
	var row:=projected(source,point,inst)
	ck(row.get("storage_groups",[])==[{"resource":"oak_branch","units":10}],"Real visible projection has exactly one material")
	var presenter:=Presenter.new();root.add_child(presenter)
	var visible:=MeshInstance3D.new();presenter.add_child(visible)
	visible.mesh=Plots.mesh(yard,4,5,row.get("plot_surface",[]))
	presenter._refresh_yard_piles(visible,row)
	var pile:=visible.get_node_or_null("StarterSupplyPiles") as MeshInstance3D
	ck(pile!=null and pile.get_meta("pallet_layout",[]).size()==1 and pile.get_meta("pallet_layout")[0].stage==1,"Actual rendered partial branch pallet")
	if pile==null:quit(1);return
	var mesh_before:=pile.mesh
	var lot2:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"oak_branch","units":1,"serial":2},point[0],point[1],day)
	ck(lot2.ok,"Another real received lot of same resource")
	row=projected(source,point,inst);presenter._refresh_yard_piles(visible,row)
	ck(pile.mesh==mesh_before and pile.get_meta("groups")==[{"resource":"oak_branch","units":11}],"Actual same-stage mesh reused, exact held amount updated")
	var lot3:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"oak_branch","units":10,"serial":3},point[0],point[1],day)
	ck(lot3.ok,"Real third held lot crosses visual packing threshold")
	row=projected(source,point,inst);presenter._refresh_yard_piles(visible,row)
	ck(pile.mesh!=mesh_before and pile.get_meta("pallet_layout")[0].stage==2 and pile.get_meta("groups")==[{"resource":"oak_branch","units":21}],"Actual quantity drives next pallet geometry step")
	var stone_available:int=s.production.available("river_pebble")
	var stone:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":"river_pebble","units":4,"serial":4},point[0],point[1],day)
	ck(stone.ok and s.production.available("river_pebble")==stone_available-4,"Real stone ownership deposited separately")
	row=projected(source,point,inst);presenter._refresh_yard_piles(visible,row)
	ck(pile.get_meta("pallet_layout").size()==2 and pile.get_meta("pallet_layout")[0].kind=="bundle" and pile.get_meta("pallet_layout")[1].kind=="rock","Separate actual material stacks, never mixed")
	var outside:=row.duplicate(true);outside.distance_m=126.0;presenter._refresh_yard_piles(visible,outside)
	ck(visible.get_node_or_null("StarterSupplyPiles")==null,"Distant goods culled without changing their owner")
	ck(s.construction.local_cache_view(inst,point[0],point[1],day).used==25 and s.production.audit().valid,"Visual cull leaves 25 held units and ledger conserved")
	var saved:=_checkpoint(w,s,e)
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.production.audit().valid and s.construction.local_cache_view(inst,point[0],point[1],day).used==25,"Actual full checkpoint stored yard")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	ck(source.configure(w,s.construction),"Restored authority rebind for palette")
	row=projected(source,point,inst);presenter._refresh_yard_piles(visible,row)
	var restored_pile:=visible.get_node_or_null("StarterSupplyPiles") as MeshInstance3D
	ck(restored_pile!=null and restored_pile.get_meta("groups",[])==[{"resource":"oak_branch","units":21},{"resource":"river_pebble","units":4}],"Reload reproduces exact real held pallet groups")
	for held in [lot,lot2,lot3,stone]:
		ck(s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":held.receipt},point[0],point[1],day).ok,"Actual restored lot exact release")
	ck(s.production.available("oak_branch")==available and s.production.available("river_pebble")==stone_available,"Withdrawal returns only originally owned stock")
	row=projected(source,point,inst);presenter._refresh_yard_piles(visible,row)
	ck(visible.get_node_or_null("StarterSupplyPiles")==null and not row.has("storage_groups") and s.production.audit().valid,"Empty yard has no ghost piles after withdrawal")
	presenter.queue_free();await process_frame
	print("CITY_STORAGE_YARD_SESSION_QA checks=",checks," failures=",failures," named_builders=",builders)
	quit(1 if failures else 0)
