extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelScript=preload("res://game/scripts/construction_panel.gd")
const PresenterScript=preload("res://game/scripts/building_presenter.gd")
const World=preload("res://planet_world.gd")

class FixtureWorld:
	extends RefCounted
	var world_seed:=763
	var anchor_height:=10.0
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var radius:=892062058.076
	var slope:=0.0
	var submerged:=false
	var hazard:=false
	var wetness:=0.4
	var fresh_distance:=100.0
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"prohibited" if submerged else "conditional" if hazard else "suitable","slope_degrees":slope,"submerged":submerged,"soil":"loam","water_distance_m":fresh_distance,"landform":"plain","hazards":["seasonal wind"] if hazard else []}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"river" if submerged else "none","soil_moisture":wetness,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:
		return [(lon-anchor_lon)*radius,-(lat-anchor_lat)*radius]

var failed:=0
var tested:=0
var def_data:Dictionary
var catalog
var ctx:Dictionary={}
var signals_seen:=0

func check(v:bool,label:String)->void:
	tested+=1
	if not v:
		failed+=1
		printerr("FAIL "+label)
	else:print("PASS "+label)

func _initialize()->void:call_deferred("run")

func make(w,stock,day:int=0,crew:int=2):
	var c=Construction.new()
	check(c.configure(w,stock,def_data,day,crew),"valid construction catalog config")
	return c

func add_materials(stock,d:Dictionary,tag:String,extra:int=0)->void:
	var req:Dictionary={}
	for s in d.stages:
		for k in s.materials:req[k]=int(req.get(k,0))+int(s.materials[k])
	for k in d.maintenance:req[k]=int(req.get(k,0))+int(d.maintenance[k])*2
	for k in req:check(stock.credit_external(k,int(req[k])+extra,"test:"+tag+":"+str(k)),"finite fixture material "+tag+"/"+str(k))

func advance(e,target:int,budget:int,calendar:bool=false)->bool:
	var max_calls:=50000
	for i in max_calls:
		var r:Dictionary=e.advance_calendar(target,budget) if calendar else e.advance_budget(target,budget)
		if not r.ok:printerr("advance failed ",r);return false
		if not bool(r.pending):return true
	return false

func prod_advance(p,target:int,budget:int)->bool:
	for i in 10000:
		if p.advance_budget(target,budget).complete:return true
	return false

func collect_meshes(node:Node,found:Dictionary)->void:
	if node is MeshInstance3D and node.mesh!=null:found[str(node.name)]=node.mesh
	for child in node.get_children():collect_meshes(child,found)

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"actual production catalog loaded")
	if not catalog.valid:quit(1);return
	var f:=FixtureWorld.new();var p=Production.new(catalog);var c=make(f,p)
	check(c.definitions().size()==95,"95 civilian building definitions (49 preserved + 46 exact additions)")
	# The exact prior 846-recipe catalog proves all original workstation
	# bindings remain unmodified. Two additions use the already operational stonecutting workshop.
	var previous=Catalog.new("res://tests/fixtures/production_catalog_846.json")
	check(previous.valid and previous.digest=="cf518d858c1c9e9db8b9b68b457764abeeb20459709853a35b94a45f1175abc1","exact immutable prior 846-recipe catalog")
	# Preserve the exact 855 release independently of later additions.
	var civilian=Catalog.new("res://tests/fixtures/production_catalog_855.json")
	check(civilian.valid and civilian.digest=="b3894b159ebed372bee43085cc2d2f6202345199c6b165acd5a76c127794dc0f" and civilian.list_recipes().size()==855 and catalog.accepts_save_digest(civilian.digest),"Exact immutable 855 predecessor and live compatibility")
	# Derive the current expected index directly from canonical raw rows,
	# not from the catalog's list_recipes() implementation under test.
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/production_catalog.json"))
	var by_station:Dictionary={}
	if raw is Dictionary and raw.get("recipes") is Array:
		for recipe in raw.recipes:
			var station:String=str(recipe.get("workstation",""))
			if not by_station.has(station):by_station[station]=[]
			by_station[station].append(recipe)
	var matched:=0;var expected_live:=0;var baseline_matched:=0;var civilian_matched:=0;var unchanged:=true;var exact_live:=true
	var added_stations:Array[String]=[]
	for d in c.definitions():
		var old_rows:Array[Dictionary]=previous.list_recipes("",d.id)
		var civilian_rows:Array[Dictionary]=civilian.list_recipes("",d.id)
		var new_rows:Array[Dictionary]=p.list_recipes("",d.id)
		var expected:Array=by_station.get(d.id,[])
		var retained:Array[Dictionary]=[]
		for row in civilian_rows:
			if row.id in ["stonework_pumice_aggregate","stonework_pozzolanic_concrete","civilian_kiln_potash_flux","civilian_kiln_small_glass_pane"]:added_stations.append(str(d.id))
			else:retained.append(row)
			unchanged=unchanged and catalog.recipe(row.id)==row and catalog.save_recipe_allowed(civilian.digest,row.id)
		baseline_matched+=old_rows.size();civilian_matched+=civilian_rows.size();matched+=new_rows.size();expected_live+=expected.size()
		unchanged=unchanged and retained==old_rows
		exact_live=exact_live and new_rows==expected
	check(baseline_matched==694 and civilian_matched==698 and unchanged and added_stations==["BLD-000040","BLD-000040","BLD-000195","BLD-000195"],"All 694 exact 846 bindings and four original concrete/glass additions unchanged in immutable 855 and live successor")
	check(exact_live and matched==expected_live and matched>=civilian_matched,"Every live canonical BLD/PBL recipe is indexed exactly once at the correct original station: "+str(matched))
	check(p.inventory_snapshot().is_empty(),"no starting stock grant")
	f.submerged=true
	check(c.assess("BLD-000001",0,0,0).result=="prohibited","water footprint forbidden")
	f.submerged=false;f.slope=18
	check(c.assess("BLD-000001",0,0,0).result=="prohibited","steep site forbidden")
	f.slope=0
	check(c.assess("PBL-000014",0,0,0).result=="prohibited","modern factory era gated")
	check(not c.assess("BLD-000003",0,0,0).ok,"missing tech gate")
	f.wetness=0.95
	check(not c.assess("BLD-000001",0,0,0).ok,"saturated site forbidden")
	f.wetness=0.4;f.hazard=true
	check(c.assess("BLD-000001",0,0,0).result=="conditional","explicit conditional hazard")
	check(not c.place("BLD-000001",0,0,0).ok,"conditional requires consent")
	check(not c.execute_command({"api":1,"action":"place","definition_id":"BLD-000001","lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age","accept_conditional":"false"}).ok,"malformed conditional flag rejected")
	f.hazard=false
	var clearance_p=Production.new(catalog);var clearance_c=make(f,clearance_p)
	var rope_def:Dictionary=clearance_c.definition("BLD-000119")
	check(float(rope_def.site_width_m)>=12.0 and float(rope_def.width_m)==8.0,"collision clearance uses actual wide mesh beyond source footprint")
	check(clearance_c.place("BLD-000119",0,0,0,["stone_tools","woven_fiber"],false,"Neolithic").ok,"wide workshop placed")
	check(not clearance_c.place("BLD-000001",0,8.0/f.radius,0).ok,"visible overhang collision rejected at eight metres")
	check(not c.place("unknown",0,0,0).ok,"unknown profile rejected")
	check(not c.place("BLD-000001",INF,0,0).ok,"non-finite placement rejected")
	var x:Dictionary=c.execute_command({"api":1,"action":"place","definition_id":"BLD-000001","lat":0.0,"lon":0.0,"day":0,"techs":[],"era":"Stone Age"})
	check(x.ok and x.instance.status=="planned","valid issued blueprint")
	var id:String=x.instance.id
	check(not c.place("BLD-000001",0,0,0).ok,"overlap collision rejected")
	check(not c.start_recipe(id,"jam_wild_apple",["food.preserve"],"Neolithic").ok,"unfinished site not a workstation")
	check(advance(c,1,1) and c.get_instance(id).stage_index==0 and p.inventory_snapshot().is_empty(),"missing stock prevents work; no partial debit")
	add_materials(p,c.definition("BLD-000001"),"shelter")
	var step:Dictionary=c.advance_budget(2,1)
	check(step.ok and step.pending and c.pending_work(),"one bounded building tick mid-day state")
	check(not c.place("BLD-000001",0.0001,0,1).ok,"commands blocked during partial day")
	var save_prod:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()))
	var save_build:Dictionary=JSON.parse_string(JSON.stringify(c.snapshot()))
	var p2=Production.new(catalog);check(p2.restore(save_prod),"actual paired stock save restored")
	var c2=make(f,p2)
	check(c2.restore(save_build),"partial construction state restore")
	check(advance(c,4,1) and advance(c2,4,1000),"bounded and full replay commit")
	check(JSON.stringify(c.snapshot())==JSON.stringify(c2.snapshot()) and JSON.stringify(p.snapshot())==JSON.stringify(p2.snapshot()),"budget invariant authoritative state and resources")
	check(c.get_instance(id).status=="complete" and c.is_operational(id),"staged building completed, allowed operation")
	check(p.reservation("build:"+id+":stage:0").status=="consumed" and p.reservation("build:"+id+":stage:1").status=="consumed" and p.reservation("build:"+id+":stage:2").status=="consumed","all completed stages consumed exactly once")
	check(p.audit().valid,"shared stock ledger audit")
	var bad:=c.snapshot();bad.buildings[0].stage_index=1
	var before:=JSON.stringify(c.snapshot())
	check(not c.restore(bad) and JSON.stringify(c.snapshot())==before,"malformed state rejected without mutation")
	bad=c.snapshot();bad.catalog_fingerprint="invalid"
	check(not c.restore(bad),"mismatched catalog rejected")
	var p3=Production.new(catalog);var c3=make(f,p3)
	check(not c3.restore(c.snapshot()),"missing matching stock receipt rejected")
	check(advance(c,104,20),"offscreen day wear")
	check(c.get_instance(id).condition<10000 and c.is_operational(id),"normal condition wear real")
	check(c.request_repair(id).ok and not c.is_operational(id),"repair isolates operation")
	check(advance(c,110,100),"budgeted repair completes")
	check(c.get_instance(id).status=="complete" and p.reservation("build:"+id+":repair:1").status=="consumed","repair consumed actual stock once")
	# Build a second site far enough away and cancel an active incomplete stage.
	var p4=Production.new(catalog);var c4=make(f,p4)
	add_materials(p4,c4.definition("BLD-000133"),"yard")
	var yard:Dictionary=c4.place("BLD-000133",0,0,0)
	check(yard.ok,"wood yard placement")
	var yid:String=yard.instance.id
	check(advance(c4,1,20) and p4.reservation("build:"+yid+":stage:0").status=="reserved","active building stage reserves finite stock")
	var held:=p4.available("river_pebble")
	check(c4.cancel(yid).ok and p4.available("river_pebble")==held+3,"cancel returns unconsumed escrow")
	check(not c4.cancel(yid).ok and p4.reservation("build:"+yid+":stage:0").status=="released","cancel idempotence")
	check(c4.place("BLD-000133",0,0,1).ok,"cancelled footprint reused without ID reuse")
	var second:String=c4.list_instances()[0].id
	check(second!=yid,"stable unique instance IDs")
	check(c4.place("BLD-000001",0.0001,0,1).ok,"separate site accepted")
	check(not c4.set_crew(second,2).ok,"finite shared crew pool")
	check(p4.audit().valid,"cancellation conserves stock")
	# Unified full calendar with real recipes and panel commands.
	var pc=Production.new(catalog);var cc=make(f,pc)
	add_materials(pc,cc.definition("BLD-000133"),"ui-yard",12)
	add_materials(pc,cc.definition("BLD-000132"),"ui-dryer",10)
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":["stone_tools","wood.basic","wood.drying"],"era":"Stone Age"}
	var panel=PanelScript.new();get_root().add_child(panel)
	check(panel.bind(cc,pc,func():return ctx,func(cmd):signals_seen+=1;return cc.execute_command(cmd)),"actual scene UI bind and command dispatch")
	check(panel.select_building_definition("PBL-000014") and panel._place.disabled,"UI blocks unavailable industrial factory")
	panel.refresh();check(panel._place.disabled,"refresh preserves prohibited-site disable")
	check(panel.select_building_definition("BLD-000133"),"player selects wood yard")
	panel._place.pressed.emit()
	check(panel.shown_state().ok and signals_seen==1 and cc.list_instances().size()==1,"actual place button -> validated authority")
	var rid:String=cc.list_instances()[0].id
	check(panel.select_building_instance(rid) and panel.select_recipe("split_oak_log"),"UI selects matching recipe")
	check(panel._start.disabled,"actual UI disables premature production")
	var cp:Dictionary=cc.advance_calendar(1,3)
	check(cp.ok and cp.pending and cc.pending_work(),"calendar bounded production hours")
	var ccp=Production.new(catalog);check(ccp.restore(JSON.parse_string(JSON.stringify(pc.snapshot()))),"mid-calendar production restore")
	var ccr=make(f,ccp)
	check(ccr.restore(JSON.parse_string(JSON.stringify(cc.snapshot()))),"mid-calendar combined restore")
	check(advance(cc,12,1,true) and advance(ccr,12,900,true),"combined clock replay")
	check(JSON.stringify(cc.snapshot())==JSON.stringify(ccr.snapshot()) and JSON.stringify(pc.snapshot())==JSON.stringify(ccp.snapshot()),"combined calendar invariant across work budgets")
	check(pc.clock==cc.current_day()*24 and cc.is_operational(rid),"clock sync and real station complete")
	ctx.day=cc.current_day();panel.refresh()
	check(not panel._start.disabled,"completed station UI action enabled")
	var log_before:=pc.available("oak_log")
	panel._start.pressed.emit()
	var jid:String=panel.shown_state().job
	check(panel.shown_state().ok and signals_seen==2 and jid.begins_with("BUILDJOB-"),"UI recipe start accepted by validated station")
	check(pc.available("oak_log")==log_before-10 and pc.available("green_firewood")==0,"recipe reserves exact input, no instant output")
	check(not cc.start_recipe(rid,"split_oak_log",ctx.techs,"Stone Age").ok,"workstation duplicate job rejected")
	var busy_before:=JSON.stringify([cc.snapshot(),pc.snapshot()])
	var busy_quote:Dictionary=cc.maintenance_repair_quote(rid)
	check(not busy_quote.ok and busy_quote.reason=="finish_production_first" and not cc.request_repair(rid).ok and JSON.stringify([cc.snapshot(),pc.snapshot()])==busy_before,"Busy real production station refuses maintenance review and request without mutation")
	check(advance(cc,13,10,true),"workshop production uses bounded actual game hours")
	check(pc.job(jid).status=="completed" and pc.available("green_firewood")==8 and pc.audit().valid,"real finished output and exact conservation")
	panel.refresh()
	check(panel.select_active_job(jid) and panel._cancel_recipe.disabled and "completed" in panel._job_detail.text,"completed job remains inspectable and cancellation disabled")
	panel._stock_search.text="green_firewood";panel._refresh_stock()
	check("Green firewood" in panel._stock_label.text and "Oak log" not in panel._stock_label.text,"inventory search actual filter")
	panel._stock_search.text=""
	ctx.day=cc.current_day();ctx.lat=0.0001;panel.refresh();check(panel.select_building_definition("BLD-000132"),"player selects next dependency")
	panel._place.pressed.emit()
	var dryer:String=panel.shown_state().instance
	check(panel.shown_state().ok and dryer!=rid,"second actual building through UI")
	check(advance(cc,40,100,true) and cc.is_operational(dryer),"drying station constructed")
	check(pc.credit_external("green_firewood",2,"test:external-green"),"finite extra upstream input for chain")
	ctx.day=cc.current_day();panel.refresh();check(panel.select_building_instance(dryer) and panel.select_recipe("dry_firewood"),"player selects dependent recipe")
	panel._start.pressed.emit()
	var dryjob:String=panel.shown_state().job
	check(panel.shown_state().ok and pc.available("green_firewood")==0,"dependent recipe uses conserved upstream output")
	check(advance(cc,45,100,true) and pc.job(dryjob).status=="completed" and pc.available("dry_firewood")>0,"full material chain completed")
	check(pc.audit().valid and pc.clock==45*24,"shared ledger conserved after two real production jobs")
	var savedpc=Production.new(catalog);check(savedpc.restore(JSON.parse_string(JSON.stringify(pc.snapshot()))),"completed calendar ledger restore")
	var savedcc=make(f,savedpc);check(savedcc.restore(JSON.parse_string(JSON.stringify(cc.snapshot()))),"completed buildings/jobs restore")
	# Actual imported meshes, no scene-wide instantiation.
	var pack_meshes:Dictionary={}
	var required:=0
	for d in cc.definitions():
		var pack_name:String=d.pack_file
		if not pack_meshes.has(pack_name):
			var scene:=load("res://game/building_assets/"+pack_name) as PackedScene
			check(scene!=null,"actual imported GLB "+pack_name)
			if scene==null:continue
			var rn:=scene.instantiate();var meshes:Dictionary={}
			collect_meshes(rn,meshes);rn.free();pack_meshes[pack_name]=meshes
		var seen:Dictionary={}
		for role in d.mesh_roles.values():
			var mesh_key:=str(d.id)+"_"+str(role)
			if not seen.has(mesh_key):
				seen[mesh_key]=true;required+=1
				var meshes:Dictionary=pack_meshes.get(pack_name,{})
				var exists:=false
				for k in meshes:
					if str(k).replace("_","-")==mesh_key.replace("_","-"):
						exists=meshes[k].get_surface_count()>0
				check(exists,"exact authored mesh "+mesh_key)
	check(required==451 and pack_meshes.size()==30,"actual all 451 runtime mesh role checks")
	var presenter=PresenterScript.new();get_root().add_child(presenter);check(presenter.bind(f,cc),"scene-independent presenter bind")
	for i in 120:
		presenter.refresh(0,0,200)
		await process_frame
		if presenter.view_snapshot().meshes.has(rid):break
	var view:Dictionary=presenter.view_snapshot();check(view.meshes.has(rid),"actual visible building independently selected")
	if view.meshes.has(rid):check(str(view.meshes[rid].mesh).begins_with("BLD-000133_"),"correct individual R0/R1/R2 visual")
	check(presenter.get_child_count()<=2,"only placed buildings, not entire source pack")
	presenter.refresh(1.0,1.0,200);await process_frame
	check(presenter.view_snapshot().meshes.is_empty(),"distance-based unloading preserves authoritative buildings")
	presenter.queue_free();panel.queue_free()
	# Real shipped sparse procedural geography, not just fixture terrain.
	var actual=World.new();check(actual.load_atlas(),"actual planet atlas and environment loaded")
	if not actual.atlas.is_empty():
		var real_prod=Production.new(catalog);var real=make(actual,real_prod)
		var good_coord:Array=[]
		for index in range(0,World.WIDTH*World.HEIGHT,1031):
			var cell:=Vector2i(index%World.WIDTH,index/World.WIDTH)
			var co:=actual.center(cell)
			var site:Dictionary=real.assess("BLD-000001",co[0],co[1],0)
			if site.ok:
				good_coord=co;break
		check(not good_coord.is_empty(),"real geography suitable land located")
		if not good_coord.is_empty():
			var r:Dictionary=real.place("BLD-000001",good_coord[0],good_coord[1],0,[],true)
			check(r.ok,"actual geodetic terrain assessment accepts building")
			check(not real.place("BLD-000001",good_coord[0],good_coord[1],0,[],true).ok,"real world overlapping footprint rejected")
			add_materials(real_prod,real.definition("BLD-000001"),"real")
			check(advance(real,3,10) and real.get_instance(r.instance.id).status=="complete","real terrain + inventory + staged construction")
	print("SUMMARY ",tested," checks; ",failed," failures")
	quit(1 if failed else 0)
