extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Basket=preload("res://game/scripts/local_basket_storage.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var anchor_height:=10.0
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var radius:=892062058.076
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=4)->void:
	for i in n:await process_frame
func click(button:Control)->void:
	var point:=Geometry.point(button,button.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,false)
	await frames()
func deposit(c,id:String,serial:int,units:int,resource:String="hazelnut",lat:float=0.0,lon:float=0.0)->Dictionary:
	return c.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":serial},lat,lon,c.current_day())
func retrieve(c,id:String,lot:String,lat:float=0.0,lon:float=0.0)->Dictionary:
	return c.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot},lat,lon,c.current_day())
func owner_tests()->void:
	var w:=FixtureWorld.new();var cat:=Catalog.new();var p:=Production.new(cat);var c:=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(c.configure(w,p,defs,0,2),"Canonical construction configured")
	var stock:={"oak_branch":80,"river_pebble":20,"willow_twig":60,"common_reed_culm":40,"common_reed_fiber":10,"oak_leaf":20,"hazelnut":70,"rainwater":10}
	for id in stock:ck(p.credit_external(id,stock[id],"qa:"+id),"Fixture stock "+id)
	var a:="BUILD-00000001";var b:="BUILD-00000002"
	ck(c.place(Basket.TYPE_ID,0,0,0,["stone_tools"],true,"Stone Age").ok,"Plan exact basket")
	ck(c.place(Basket.TYPE_ID,0,50.0/w.radius,0,["stone_tools"],true,"Stone Age").ok,"Second independent basket")
	ck(not deposit(c,a,1,5).ok and p.available("hazelnut")==70,"Incomplete basket rejects transfer")
	for day in range(1,10):
		var r:=c.advance_calendar(day,1000)
		ck(r.ok and not r.pending,"Complete shared game calendar")
	ck(c.is_operational(a) and c.is_operational(b),"Real staged construction completed")
	ck(not deposit(c,a,1,5,"rainwater").ok,"No liquids in dry cache")
	ck(not deposit(c,a,1,5,"unknown").ok,"No invented resource IDs")
	ck(not deposit(c,a,1,5,"hazelnut",0,200.0/w.radius).ok,"No distant access")
	ck(not deposit(c,a,1,11).ok,"Lot size cap")
	var first:=deposit(c,a,1,10)
	ck(first.ok and p.available("hazelnut")==60 and p.audit().valid,"Exact inventory moved into storage escrow")
	ck(not deposit(c,a,1,10).ok and p.available("hazelnut")==60,"Replayed deposit does not debit twice")
	ck(deposit(c,a,2,10).ok and deposit(c,a,3,5).ok,"Fill exact 25 units")
	ck(not deposit(c,a,4,1).ok,"Reject overflow full cache")
	ck(deposit(c,b,4,7).ok and p.available("hazelnut")==38,"Two independent capacities")
	var va:=c.local_cache_view(a,0,0,c.current_day());var vb:=c.local_cache_view(b,0,0,c.current_day())
	ck(va.used==25 and va.lots.size()==3 and vb.used==7,"Exact local lots")
	var needs:=c.settlement_needs_snapshot()
	ck(needs.cache_count==2 and needs.cache_used==32 and needs.cache_full==1 and needs.rows[0].kind=="cache" and needs.rows[0].id==a,"Full cache exact Needs")
	ck(not retrieve(c,b,first.receipt).ok,"Cannot retrieve another cache's lot")
	ck(not retrieve(c,a,first.receipt,0,200.0/w.radius).ok,"No remote retrieve")
	ck(retrieve(c,a,first.receipt).ok and p.available("hazelnut")==48,"Release exact lot; no extra external credit")
	ck(not retrieve(c,a,first.receipt).ok and p.available("hazelnut")==48,"Idempotent release")
	ck(p.audit().valid and p.audit().reserved.hazelnut==22,"Full resource reconciliation")
	ck(not c.cancel(a).ok,"Completed storage cannot be silently cancelled")
	var saved:=p.snapshot();var built:=c.snapshot()
	var p2:=Production.new(cat);var c2:=Construction.new()
	ck(p2.restore(JSON.parse_string(JSON.stringify(saved))) and c2.configure(w,p2,defs,0,2) and c2.restore(JSON.parse_string(JSON.stringify(built))),"Real JSON restore of ledger-derived lots and sequence")
	ck(c2.local_cache_view(a,0,0,c2.current_day()).used==15 and c2.local_cache_view(b,0,0,c2.current_day()).used==7 and not deposit(c2,a,4,5).ok,"Restored sequence and local stock exact")
	ck(deposit(c2,a,5,5).ok and p2.available("hazelnut")==43,"Next serial after restore")
	ck(p2.reserve_inputs({"hazelnut":1},"cache:BUILD-99999999:6"),"Fixture orphan receipt injected")
	var bad:=Construction.new();ck(bad.configure(w,p2,defs,0,2) and not bad.restore(built),"Reject orphan storage receipt atomically")
	ck(p2.audit().valid,"Production alone conserves but orphan owner rejects")
	# New stock ledger with a consistent but over-capacity cache journal.
	var overflow:=Production.new(cat);ck(overflow.restore(saved),"Fixture copy for invalid cache capacity")
	ck(overflow.reserve_inputs({"hazelnut":10},"cache:"+a+":5") and overflow.reserve_inputs({"hazelnut":6},"cache:"+a+":6"),"Fixture active escrow beyond 25")
	var overflow_owner:=Construction.new()
	ck(overflow_owner.configure(w,overflow,defs,0,2) and not overflow_owner.restore(built),"Reject overfull local escrow even when total stock reconciles")
	var cap:=Production.new(cat);ck(cap.restore(saved),"Fixture copy for output capacity")
	var cap_owner:=Construction.new();ck(cap_owner.configure(w,cap,defs,0,2) and cap_owner.restore(built),"Restore live lots")
	ck(cap.credit_external("hazelnut",Production.MAX_STOCK-cap.available("hazelnut"),"qa:capacity"),"Global stock filled explicitly")
	var lot_id:String=cap_owner.local_cache_view(a,0,0,cap_owner.current_day()).lots[0].id
	ck(not retrieve(cap_owner,a,lot_id).ok and cap_owner.local_cache_view(a,0,0,cap_owner.current_day()).used==15 and cap.audit().valid,"Overflow retrieval rejects and retains exact lot")

	var legacy_p:=Production.new(cat);var legacy_c:=Construction.new()
	ck(legacy_c.configure(w,legacy_p,defs,0,2),"Legacy no caches fixture")
	ck(legacy_c.restore(legacy_c.snapshot()) and legacy_c.settlement_needs_snapshot().cache_count==0,"Empty predecessor ownership still accepted")
func ready(scene)->bool:
	return scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.living._at_boundary() and scene.workshop.site_clearance!=null
func wait_boundary(scene,day:int=0)->bool:
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		if ready(scene) and scene.workshop.construction.current_day()>=day and scene.living.calendar_target<=0:return true
		await create_timer(.05).timeout
	return false
func run()->void:
	owner_tests()
	print("BASKET OWNER checks=",checks," failures=",failures)
	if failures or "--owner-only" in OS.get_cmdline_user_args():quit(1 if failures else 0);return
	Input.use_accumulated_input=false
	root.size=Vector2i(960,600)
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.enable_development_fixture_before_tree();scene.set_requested_world(0,false)
	root.add_child(scene)
	ck(await wait_boundary(scene),"Actual preview boundary")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(await wait_boundary(scene),"Actual paused boundary")
	var c=scene.workshop.construction
	var w=scene.world
	var base_day:int=c.current_day()
	var site:Array=[]
	for x in range(-6,7):
		for z in range(-6,7):
			var ll:Array=w.geodesic(w.anchor_lat,w.anchor_lon,float(x*12),float(z*12))
			var q:Dictionary=c.assess(Basket.TYPE_ID,ll[0],ll[1],base_day,Session.TECHS,Session.ERA)
			var deadline:=Time.get_ticks_msec()+3000
			while q.get("reason")=="site_clearance_unavailable" and Time.get_ticks_msec()<deadline:
				await create_timer(.03).timeout
				q=c.assess(Basket.TYPE_ID,ll[0],ll[1],base_day,Session.TECHS,Session.ERA)
			if q.ok:site=ll;break
		if not site.is_empty():break
	ck(not site.is_empty(),"Actual seed terrain/vegetation allows basket")
	if site.is_empty():scene.queue_free();quit(1);return
	var req:Dictionary={}
	for stage in c.definition(Basket.TYPE_ID).stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	req["hazelnut"]=35
	for id in req:ck(scene.workshop.production.credit_external(id,req[id],"fixture:"+id),"Explicit development stock "+id)
	var placed:Dictionary=scene.workshop.command({"api":1,"action":"place","definition_id":Basket.TYPE_ID,"lat":site[0],"lon":site[1],"accept_conditional":true},base_day)
	ck(placed.ok,"Actual versioned placement")
	if not placed.ok:scene.queue_free();quit(1);return
	var id:String=placed.instance.id
	ck(scene.workshop.command({"api":1,"action":"set_crew","instance_id":id,"workers":2},base_day).ok,"Actual crew allocation")
	scene.living.request_days(3)
	ck(await wait_boundary(scene,base_day+3),"Real calendar construction")
	ck(c.is_operational(id),"Actual cache complete")
	scene._jump(site[0],site[1])
	ck(await wait_boundary(scene),"Actual camera reaches completed cache")
	var panel=scene.construction_panel
	panel.refresh();panel.show()
	ck(panel.focus_queue_item("cache",id),"Actual cache Projects navigation")
	await frames(8)
	var ui=panel._basket_panel
	ck(ui.visible and ui._view.ready and ui._view.used==0,"Actual local empty cache shown")
	for size_value in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size_value;await frames(8)
		panel._tab_scroll.ensure_control_visible(ui.deposit);await frames(5)
		var rect:Rect2=Rect2(Geometry.point(ui.deposit,Vector2.ZERO),Geometry.point(ui.deposit,ui.deposit.size)-Geometry.point(ui.deposit,Vector2.ZERO))
		ck(rect.size.y>=44 and rect.position.x>=0 and rect.end.x<=root.size.x+1,"Touch-sized bounded deposit button")
		ui.amount.value=5
		var before:int=scene.workshop.production.available("hazelnut")
		await click(ui.deposit)
		ck(scene.workshop.production.available("hazelnut")==before-5 and ui._view.used>=5,"Actual physical deposit click")
		panel._tab_scroll.ensure_control_visible(ui.retrieve);await frames(5)
		if OS.get_environment("BASKET_CAPTURE")!="":
			var capture:=root.get_texture().get_image()
			if capture!=null:capture.save_png(OS.get_environment("BASKET_CAPTURE")+"/cache_%dx%d.png"%[root.size.x,root.size.y])
		await click(ui.retrieve)
		ck(scene.workshop.production.available("hazelnut")==before and ui._view.used==0,"Actual physical retrieve click")
	# Persist nonempty lots, prove production external credit count unchanged.
	var accepted:Dictionary=scene._workshop_command({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":"hazelnut","units":10,"serial":ui._view.next_serial})
	ck(accepted.ok,"Actual versioned local transfer")
	var saved:Dictionary=scene.workshop.snapshot(scene.living.ecology)
	var hash_before:=JSON.stringify(saved.production).sha256_text()
	var restored:Dictionary=scene.workshop.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty(),"Whole session JSON save migration with real storage")
	if not restored.is_empty():
		ck(scene.workshop.construction.local_cache_view(id,site[0],site[1],base_day+3).used==10,"Persistent exact local lot")
		ck(scene.workshop.production.available("hazelnut")==25 and scene.workshop.production.audit().valid,"No stock duplication after reload")
		var bad:=saved.duplicate(true)
		var key:String=accepted.receipt
		bad.production.reservations[key].status="consumed"
		ck(scene.workshop.load_snapshot(bad).is_empty(),"Corrupt consumed cache lot rejects")
		ck(scene.workshop.production.available("hazelnut")==25,"Failed restore atomic")
	print("LOCAL BASKET QA checks=",checks," failures=",failures," production_hash=",hash_before)
	scene.queue_free();await frames();quit(1 if failures else 0)
