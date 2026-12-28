extends SceneTree
const World=preload("res://planet_world.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const BuildView=preload("res://game/scripts/building_view_source.gd")
const BuildingPresenter=preload("res://game/scripts/building_presenter.gd")
const StockView=preload("res://game/scripts/production_view_source.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const LifeView=preload("res://game/scripts/living_view_source.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
class ExternalBuildingView:
	extends RefCounted
	var catalog:Dictionary={}
	var rows:Dictionary={}
	func visual_catalog()->Dictionary:return catalog.duplicate(true)
	func render_snapshot(_lat:float,_lon:float,_distance:float,_limit:int)->Dictionary:return rows.duplicate(true)
class ExternalStockView:
	extends RefCounted
	func stock_snapshot(_query:String,_limit:int)->Dictionary:return {"ok":true,"version":1,"rows":[{"id":"oak_log","name":"Copy-only external stock","units":5}],"matches":1}
	func jobs_snapshot(_limit:int)->Dictionary:return {"ok":true,"version":1,"rows":[],"matches":0}
	func job_snapshot(_id:String)->Dictionary:return {"ok":false}
var checks:=0
var failures:=0
var dispatch_count:=0
func ck(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func wait_mesh(p,id:String,lat:float,lon:float)->void:
	var deadline:=Time.get_ticks_msec()+12000
	while not p.view_snapshot().meshes.has(id) and Time.get_ticks_msec()<deadline:
		p.refresh(lat,lon,420)
		await process_frame
func run()->void:
	var a:=World.new();var b:=World.new()
	ck(a.load_atlas() and b.load_atlas() and a!=b and a.world_seed==b.world_seed,"actual distinct same-seed reference PlanetWorld instances")
	if failures:quit(1);return
	var pa:=Production.new();var pb:=Production.new();var c:=Construction.new()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(c.configure(a,pa,data) and pb.credit_external("oak_log",23,"fixture:other-owner"),"actual owners and deliberately distinct synthetic ledger")
	var loc:Array=[]
	for y in range(50,450,17):
		for x in range(0,1000,37):
			var q:=a.center(Vector2i(x,y))
			if c.assess("BLD-000001",q[0],q[1],0,["stone_tools"]).ok:loc=q;break
		if not loc.is_empty():break
	ck(not loc.is_empty(),"actual validated terrain")
	if loc.is_empty():quit(1);return
	var lat:float=loc[0];var lon:float=loc[1]
	a.set_anchor(lat,lon);var offset:Array=b.geodesic(lat,lon,40,30);b.set_anchor(offset[0],offset[1])
	var placed:Dictionary=c.place("BLD-000001",lat,lon,0,["stone_tools"],true)
	ck(placed.ok,"actual owner A building")
	if not placed.ok:quit(1);return
	var id:String=placed.instance.id
	var old_a:Dictionary=pa.snapshot();var old_b:Dictionary=pb.snapshot();var old_c:Dictionary=c.snapshot()
	var correct:=BuildView.new();var incorrect:=BuildView.new()
	ck(correct.configure(a,c) and correct.render_snapshot(lat,lon,420,48).rows[0].id==id,"exact owner local projection")
	ck(not incorrect.configure(b,c) and not incorrect.visual_catalog().ok and not incorrect.render_snapshot(lat,lon,420,48).ok,"same seed never permits different world owner")
	ck(c.matches_view_world(a) and not c.matches_view_world(b) and c.matches_view_production(pa) and not c.matches_view_production(pb),"read-only exact owner predicates")
	ck(not correct.configure(b,c) and not correct.render_snapshot(lat,lon,420,48).ok,"failed rebind clears previous valid local source")
	ck(correct.configure(a,c) and correct.render_snapshot(lat,lon,420,48).ok,"explicit exact owner recovers failed rebind")
	var view:=BuildingPresenter.new();root.add_child(view)
	ck(not view.bind(b,c),"actual presenter rejects mismatched local world")
	ck(view.bind(a,c) and view.refresh(lat,lon).ok,"actual presenter accepts exact local world")
	await wait_mesh(view,id,lat,lon)
	ck(view.view_snapshot().meshes.has(id) and view.inspection_candidates().size()==1,"actual imported building remains visible")
	# Generic external provider is copy-only; it need not implement owner predicates.
	var external:=ExternalBuildingView.new();external.catalog=correct.visual_catalog();external.rows=correct.render_snapshot(lat,lon,420,48)
	ck(view.bind_source(external) and view.refresh(lat,lon).ok,"native-style copy-only building provider unchanged")
	ck(c.get_signal_connection_list("campus_activity").is_empty(),"switching to external view detaches native activity callback")
	await wait_mesh(view,id,lat,lon)
	ck(view.view_snapshot().meshes.has(id),"actual external projected mesh")
	ck(view.bind(a,c) and view.refresh(lat,lon).ok,"rebind actual local provider")
	ck(c.get_signal_connection_list("campus_activity").size()==1,"exactly one current local activity subscription")
	var panel=BuildPanel.new();root.add_child(panel)
	var ctx=func():return {"lat":lat,"lon":lon,"day":0,"techs":["stone_tools"],"era":"Stone Age"}
	var dispatch=func(cmd):dispatch_count+=1;return c.execute_command(cmd)
	ck(panel.bind(c,pa,ctx,dispatch),"actual correct workshop owner binding")
	panel._stock_search.text="oak_log";panel._refresh_stock()
	ck(panel._stock_label.text=="none" and pa.available("oak_log")==0,"actual owner A stock exact")
	ck(not panel.bind(c,pb,ctx,dispatch),"wrong local ledger cannot bind")
	ck(panel._stock_label.text=="Workshop unavailable" and panel._place.disabled and panel._stock_reference.disabled,"stale authority labels and mutation buttons fail closed")
	panel._send({"action":"place","definition_id":"BLD-000001","lat":lat,"lon":lon})
	ck(dispatch_count==0,"rejected binding cannot dispatch")
	var wrong_view=StockView.new();ck(wrong_view.configure(pb),"actual local owner B display source")
	ck(not panel.bind(c,pa,ctx,dispatch,wrong_view),"wrong injected local stock source cannot bind")
	var correct_view=StockView.new();ck(correct_view.configure(pa) and panel.bind(c,pa,ctx,dispatch,correct_view),"correct injected local source remains supported")
	ck(panel._stock_label.text=="none","correct local injected stock exact")
	ck(correct_view.configure(pb),"actual local stock adapter reconfigured to another owner")
	panel._refresh_stock()
	ck(panel._stock_label.text=="Workshop unavailable" and not panel._dispatch.is_valid(),"stale injected local provider invalidates panel and dispatcher")
	ck(correct_view.configure(pa) and panel.bind(c,pa,ctx,dispatch,correct_view),"explicit local provider rebind recovers")
	ck(panel.bind(c,pa,ctx,dispatch,ExternalStockView.new()),"generic copy-only stock provider still supported")
	ck("Copy-only external stock 5" in panel._stock_label.text,"external copy-only source actual display")
	ck(pa.snapshot()==old_a and pb.snapshot()==old_b and c.snapshot()==old_c,"all guards and external display leave authoritative state unchanged")
	ck(panel.bind(c,pa,ctx,dispatch),"actual local panel can recover")
	var epoch:=c.view_binding_revision()
	# Reconfiguration with SAME world and stock is a new local owner epoch;
	# IDs may start at one again, so stale old projections must not survive.
	ck(c.configure(a,pa,data) and c.view_binding_revision()!=epoch,"same-world configure renews ephemeral binding epoch")
	ck(not correct.visual_catalog().ok and not correct.render_snapshot(lat,lon,420,48).ok,"old projection rejected after same-owner same-world reconfigure")
	ck(not view.refresh(lat,lon).ok and view.view_snapshot().meshes.is_empty(),"stale renderer fails closed")
	panel._send({"action":"place","definition_id":"BLD-000001","lat":lat,"lon":lon})
	ck(dispatch_count==0 and panel._stock_label.text=="Workshop unavailable","stale panel cannot direct commands after reconfigure")
	ck(panel.bind(c,pa,ctx,dispatch),"explicit local panel rebind accepted")
	ck(correct.configure(a,c) and correct.render_snapshot(lat,lon,420,48).ok,"explicit building source rebind accepted")
	# Reconfigure to a different same-seed world/stock, then rebind correct owners.
	ck(c.configure(b,pb,data),"reconfigure to world B and stock B")
	ck(not correct.render_snapshot(lat,lon,420,48).ok,"old world-A source cannot read new authority")
	panel._refresh_stock();ck(panel._stock_label.text=="Workshop unavailable","stale stock refresh cannot show unrelated owner")
	ck(panel.bind(c,pb,ctx,dispatch),"new exact owners bind explicitly")
	ck(panel._stock_label.text=="Oak log 23","new true stock owner appears only after valid rebind")
	ck(correct.configure(b,c) and correct.render_snapshot(lat,lon,420,48).ok,"new local construction projection uses exact world B")
	# Actual living source owner identity checks persist beyond initial configure.
	var plants_a=Plants.new(a.world_seed);var e=Ecology.new()
	ck(e.initialize(a,plants_a,null,false),"actual local ecology owner A")
	# Materialize genuine finite plants, not a fabricated ID or stock row.
	var life_loc:Array=[]
	for index in range(a.environment.provinces.size()):
		if a.environment.provinces[index] not in [6,42,44]:continue
		var center:=a.center(Vector2i(index%World.WIDTH,index/World.WIDTH))
		var terrain:=a.sample(center[0],center[1],180)
		if terrain.water=="none" and not a.habitat.flora_eligible(terrain.get("vegetation_pool",[]),terrain,center[0]).is_empty():life_loc=center;break
	ck(not life_loc.is_empty() and e.activate_region(life_loc[0],life_loc[1])>0 and not plants_a.plants.is_empty(),"actual registered plant stock")
	var plant_id:String=str(plants_a.plants.keys()[0]) if not plants_a.plants.is_empty() else "PLANT:missing"
	var life:=LifeView.new();ck(life.configure(a,e,plants_a) and life.wildlife_snapshot(lat,lon,450,0).ok,"living initial binding")
	ck(not life.plant_observed(plant_id).is_empty(),"actual finite plant inspection before stale owner")
	ck(e.initialize(b,plants_a,null,false),"actual ecology object configured for different world")
	ck(not life.wildlife_snapshot(lat,lon,450,0).ok and life.plant_observed(plant_id).is_empty(),"stale world identity rejected even count-only/actual plant inspect paths")
	var plants_b=Plants.new(b.world_seed)
	ck(e.initialize(b,plants_b,null,false),"actual replacement plant owner")
	ck(not life.configure(a,e,plants_b) and not life.wildlife_snapshot(lat,lon,450,0).ok,"mismatched rebind drops previous refs")
	ck(life.configure(b,e,plants_b) and life.wildlife_snapshot(lat,lon,450,0).ok,"correct life owners can bind")
	ck(e.initialize(b,plants_a,null,false) and not life.wildlife_snapshot(lat,lon,450,0).ok,"same-world replaced plant owner also fails closed")
	panel.queue_free();view.queue_free();await process_frame
	print("CROSS_OWNER_VIEW_BINDING checks=",checks," failures=",failures)
	quit(1 if failures else 0)
