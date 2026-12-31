extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const R=892062058.0763855
class FixtureWorld:
	extends RefCounted
	var world_seed:=42
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=12.0
	var local_slope:=0.0
	var wet_edge:=false
	var moisture:=0.35
	func geodesic(a:float,b:float,x:float,north:float)->Array:return [a+north/R,b+x/R]
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*R
	func local_xy(a:float,b:float)->Array:return [(b-anchor_lon)*R,-(a-anchor_lat)*R]
	func sample(a:float,b:float,_day:int)->Dictionary:
		return {"height":12.0+a*R*local_slope,"water":"river" if wet_edge and a*R>5 else "none","water_height":12.0,"soil_moisture":moisture,"soil_type":"loam","landform":"plain","freshwater_distance_m":60.0,"biome":4,"hazards":[],"surface_color":Color("#64794d"),"climate":{}}
	func assess_site(_a:float,_b:float,_width:float,_day:int)->Dictionary:return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":60.0,"landform":"plain","hazards":[]}
var checks:=0
var failures:=0
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func frames(n:int=4)->void:
	for i in n:await process_frame
func req(a:Array,b:Array,ori:int=0,id:String=Routes.ID)->Dictionary:
	return {"start":a,"end":b,"orientation_deg":ori,"definition_id":id}
func submit(s,request:Dictionary,q:Dictionary,accept:bool=false,day:int=0)->Dictionary:
	return s.command({"api":1,"action":"plan_route_strip","request":request,"token":q.get("token",""),"accept_conditional":accept},day)
func owner_checks()->void:
	var w:=FixtureWorld.new()
	var s:=Session.new(true)
	ck(s.configure(w),"Real independent session and construction/prod ledger")
	s.construction.require_site_clearance(func(_a,_b,_w,_d,_day):return {"ok":true,"clear":true,"status":"clear"})
	var a:=[0.0,0.0];var b:=[16.0/R,0.0];var request:=req(a,b)
	var p:Dictionary=s.route_strip_quote(request,0)
	ck(p.ok and p.count==3 and p.length_m==24.0 and p.labor_hours==48 and p.materials=={"river_pebble":18,"river_gravel":36} and int(p.get("origincoin_price",0))==0,"Exact three canonical route segments with material/labor only")
	ck(p.shortage==p.materials and s.production.inventory_snapshot().is_empty(),"Missing owned stock displayed; no implicit credits")
	ck(s.construction.list_instances().is_empty(),"Read-only quote creates no plans")
	ck(not s.route_strip_quote(req(a,[80.0/R,0.0]),0).ok,"Bounded max-eight strip")
	ck(not s.route_strip_quote(req(a,[16.0/R,30.0/R]),0).ok,"No distant diagonal snapping")
	ck(not s.route_strip_quote(req(a,[0.0,0.0]),0).ok,"Minimum two segments")
	ck(not s.route_strip_quote(req(a,[200.0/R,0.0],0,Routes.ROAD_ID),0).ok,"Actual Stone Age cannot unlock Neolithic road")
	w.wet_edge=true
	var wet:Dictionary=s.route_strip_quote(request,0)
	ck(not wet.ok and wet.rows[0].status=="suitable" and wet.rows[1].status=="prohibited","Actual wet second segment blocks whole strip")
	ck(not submit(s,request,p).ok and s.construction.list_instances().is_empty(),"Stale terrain quote rejected atomically before planning")
	w.wet_edge=false;w.local_slope=.4
	var slope:Dictionary=s.route_strip_quote(request,0)
	ck(not slope.ok and slope.rows[0].status=="prohibited","Exact short-interval slope survey")
	w.local_slope=0;w.moisture=.72
	var amber:Dictionary=s.route_strip_quote(request,0)
	ck(amber.ok and amber.conditional,"Conditional hazards explicitly represented")
	ck(not submit(s,request,amber).ok,"Explicit caution acceptance required")
	w.moisture=.35
	# Credit exactly the full material quote, then reject the stale prior stock token.
	for id in p.materials:ck(s.production.credit_external(id,p.materials[id],"fixture:"+id),"Explicit finite fixture stock "+id)
	ck(not submit(s,request,p).ok,"Review stale if available material changes")
	p=s.route_strip_quote(request,0)
	ck(p.ok and p.shortage.is_empty(),"Exact total availability")
	var before:Dictionary=s.production.snapshot()
	var placed:Dictionary=submit(s,request,p)
	ck(placed.ok and placed.planned_ids.size()==3 and s.production.snapshot()==before,"Only ordinary planned records; no upfront stock or instant labor")
	ck(not submit(s,request,p).ok and s.construction.list_instances().size()==3,"Replay blocked by owner overlap/layout revision")
	ck(s.construction.path_connectivity(placed.planned_ids[1]).adjacent.size()==2 and s.construction.path_connectivity(placed.planned_ids[0]).operational_component_size==0,"Planned edge graph not operational")
	for day in range(1,5):
		for i in range(100):
			var result:Dictionary=s.advance(day,160)
			if not result.ok:break
			if not result.pending:break
		if day==2:ck(s.command({"api":1,"action":"set_crew","instance_id":placed.planned_ids[2],"workers":1},day).ok,"Third ordinary crew assignment")
	ck(s.construction.path_connectivity(placed.planned_ids[0]).operational_component_size==3 and s.production.inventory_snapshot().is_empty() and s.production.audit().valid,"Ordinary staged labor, all exact stock consumed, maintained graph connected")
	# Actual existing footprints block a new strip; no automatic bypass or overlap.
	var overlap:Dictionary=s.route_strip_quote(req([0.0,0.0],[16.0/R,0.0]),4)
	ck(not overlap.ok and overlap.rows[0].status=="prohibited","Existing path blocks duplicate strip")
	var opposite:Dictionary=s.route_strip_quote(req([0.0,30.0/R],[-16.0/R,30.0/R]),4)
	ck(opposite.ok and opposite.count==3 and opposite.rows[-1].lat<0,"Reverse cardinal alignment")
	# Fresh construction-owner snapshot persists each real segment without special batch state.
	var c2=Session.new(true)
	ck(c2.configure(w) and c2.production.restore(s.production.snapshot()) and c2.construction.restore(s.construction.snapshot()) and c2.construction.path_connectivity(placed.planned_ids[0]).operational_component_size==3,"Stable individual route records restore")
func ready(scene)->bool:
	return scene.workshop!=null and scene.workshop.ready and scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.workshop.synchronized(scene._current_game_day()) and scene.living._at_boundary() and scene.workshop.site_clearance!=null and scene.worker==null
func wait_boundary(scene)->bool:
	var deadline:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<deadline:
		if ready(scene):return true
		await create_timer(.04).timeout
	return false
func click(button:Control)->void:
	var point:=Geometry.point(button,button.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,false)
	await frames()
func show_click(panel,button:Control)->void:
	panel._tab_scroll.ensure_control_visible(button);await frames(5)
	await click(button)
func camera_at(scene,geo:Array)->void:
	var local:Array=scene.world.local_xy(geo[0],geo[1])
	scene.target.x=float(local[0]);scene.target.z=float(local[1]);scene._camera_input_dirty=true
	scene._flush_camera_input()

func run()->void:
	owner_checks()
	print("ROUTE OWNER checks=",checks," failures=",failures)
	if failures or "--owner-only" in OS.get_cmdline_user_args():quit(1 if failures else 0);return
	root.size=Vector2i(960,600);Input.use_accumulated_input=false
	var scene=load("res://planet_preview.tscn").instantiate()
	scene.set_requested_world(0,false);scene.enable_development_fixture_before_tree();root.add_child(scene)
	ck(await wait_boundary(scene),"Actual independent preview ready")
	if failures:scene.queue_free();quit(1);return
	scene.living.game_speed=0
	ck(await wait_boundary(scene),"Paused exact authoritative world")
	var w=scene.world;var s=scene.workshop
	var base_day:int=s.construction.current_day()
	var chosen:Dictionary={}
	for x in range(-5,6):
		for z in range(-5,6):
			var first:Array=w.geodesic(w.anchor_lat,w.anchor_lon,x*14.0,z*14.0)
			var end:Array=w.geodesic(first[0],first[1],0.0,16.0)
			var request:=req(first,end)
			var q:Dictionary=s.route_strip_quote(request,base_day)
			var deadline:=Time.get_ticks_msec()+5000
			while q.get("pending",false) and Time.get_ticks_msec()<deadline:
				await create_timer(.04).timeout
				q=s.route_strip_quote(request,base_day)
			if q.ok:chosen=request;break
		if not chosen.is_empty():break
	ck(not chosen.is_empty(),"Actual exact dry contiguous seeded route found")
	if chosen.is_empty():scene.queue_free();quit(1);return
	for k in {"river_pebble":18,"river_gravel":36}:
		ck(s.production.credit_external(k,{"river_pebble":18,"river_gravel":36}[k],"fixture:"+k),"Explicit fixture route materials "+k)
	camera_at(scene,chosen.start)
	ck(await wait_boundary(scene),"Actual camera reaches first segment")
	scene._toggle_workshop()
	var panel=scene.construction_panel
	ck(panel.select_building_definition(Routes.ID),"Actual route blueprint selected")
	await frames()
	var helper=panel._route_strip_panel
	var initial:=JSON.stringify([s.production.snapshot(),s.construction.snapshot()]).sha256_text()
	ck(helper.visible and not helper.active and not panel._place.disabled,"Single-placement flow preserved when connected planner idle")
	for size_value in [Vector2i(640,320),Vector2i(1600,720)]:
		root.size=size_value
		camera_at(scene,chosen.start)
		ck(await wait_boundary(scene),"Camera first endpoint on actual map")
		panel.refresh();await frames(8)
		await show_click(panel,helper.start)
		ck(helper.active and helper.request.has("start") and panel._place.disabled,"Actual physical start button enables route mode")
		camera_at(scene,chosen.end)
		ck(await wait_boundary(scene),"Camera moved to true end without placement")
		await show_click(panel,helper.review)
		var deadline:=Time.get_ticks_msec()+15000
		while helper.quote.get("pending",false) and Time.get_ticks_msec()<deadline:await create_timer(.1).timeout
		ck(helper.quote.get("ok",false) and helper.quote.count==3 and helper.quote.materials=={"river_pebble":18,"river_gravel":36},"Actual exact three-segment quote")
		ck(int(helper.quote.get("origincoin_price",0))==0 and not helper.caption.text.contains("OriginCoin"),"Actual route review displays material and labor requirements, no construction coin price")
		ck(scene.site_footprint.current.get("strip",[]).size()==3 and scene.site_footprint._strip_markers.size()==3,"Three real perimeter preview actors")
		ck(JSON.stringify([s.production.snapshot(),s.construction.snapshot()]).sha256_text()==initial,"Navigation and route preview read-only")
		if OS.get_environment("ROUTE_CAPTURE")!="":
			panel._tab_scroll.ensure_control_visible(helper.confirm);await frames(7)
			var image:=root.get_texture().get_image()
			if image!=null:image.save_png(OS.get_environment("ROUTE_CAPTURE")+"/route_%dx%d.png"%[root.size.x,root.size.y])
		if size_value.x==640:
			await show_click(panel,helper.reset)
			ck(not helper.active and s.construction.list_instances().is_empty(),"Physical cancel removes route without placements")
		else:
			if helper.quote.conditional:helper.accept.button_pressed=true
			await show_click(panel,helper.confirm)
			ck(s.construction.list_instances().size()==3 and not helper.active and s.production.available("river_gravel")==36,"Actual UI confirms three ordinary planned segments only")
	ck(s.production.audit().valid,"Conserved ledger after UI planning")
	print("CONNECTED_ROUTE_QA checks=",checks," failures=",failures)
	scene.queue_free();await frames();quit(1 if failures else 0)
