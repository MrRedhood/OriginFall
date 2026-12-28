extends SceneTree
## Actual planet/vegetation/finite inventories + explicit era-enabled owner test.
## Independent player remains Stone Age and cannot import this advanced record.
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const PathType=preload("res://game/scripts/pedestrian_path_catalog.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Profile=preload("res://game/scripts/asset_profiles.gd")
const NEED={"river_pebble":80,"river_gravel":200}
var checks:=0
var failures:=0
var point:Array=[]
func ck(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func sufficient(s)->bool:
	for id in NEED:
		if int(s.production.available(id))<int(NEED[id]):return false
	return true
func harvest_rivers(w,s)->void:
	var seen:Dictionary={};var visits:=0
	for river in w.features.rivers:
		for cell in river.path:
			var ll:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH));visits+=1
			for z in range(-2,3):
				for x in range(-2,3):
					var p:Array=w.geodesic(ll[0],ll[1],x*32,z*32)
					var ix:Array=s.loose._site_indices(p[0],p[1]);var d:Dictionary=s.loose._site_definition(ix[0],ix[1]);var id:String=d.get("resource_id","")
					if not NEED.has(id) or seen.has(d.id) or s.production.available(id)>=NEED[id]:continue
					seen[d.id]=true
					while s.production.available(id)<NEED[id]:
						var q:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not q.ok:break
						ck(q.units>0,"actual finite riverbank "+id+" receipt")
					if sufficient(s):return
			if visits>=12000:return
func day_to(e,s,target:int)->bool:
	while int(e.tick)/e.DAY_TICKS<target:
		var day:int=int(e.tick)/e.DAY_TICKS+1;var loops:=0
		while int(e.tick)/e.DAY_TICKS<day and loops<2000:e.advance_days(day,128);loops+=1
		if loops>=2000:return false
		loops=0
		while not s.synchronized(day) and loops<2000:
			var r:Dictionary=s.advance(day,48)
			if not r.ok:return false
			loops+=1
		if loops>=2000:return false
	return true

func run()->void:
	var w:=World.new();ck(w.load_atlas(),"actual seeded atlas")
	var e:=Ecology.new();var s:=Session.new()
	ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"actual independent terrain, flora, gathering and construction owners")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty(),"ordinary no-stock start")
	harvest_rivers(w,s)
	ck(sufficient(s),"actual finite bank sources supply road recipe")
	if not sufficient(s):s.close_site_clearance();quit(1);return
	var initial:Dictionary=s.production.inventory_snapshot()
	var origin:Array=[-0.48476457217222,-2.10800875924686]
	var road_site:Array=[];var tested:=0;var selected_orientation:=0
	var sample_start:=Time.get_ticks_usec()
	for x in range(-6,7):
		for z in range(-6,7):
			var p:Array=w.geodesic(origin[0],origin[1],x*70.0,z*70.0)
			for orientation in [0,90]:
				tested+=1
				var a:Dictionary=s.construction.assess(PathType.ROAD_ID,p[0],p[1],0,Session.TECHS,"Neolithic",orientation)
				if a.ok and a.get("vegetation",{}).get("clear",false):
					road_site=p;selected_orientation=orientation;break
			if not road_site.is_empty():break
		if not road_site.is_empty():break
	ck(not road_site.is_empty(),"real terrain and actual mandatory site vegetation survey permit full 100×3m")
	print("REAL_ROAD_SITE_SURVEY candidates=",tested," elapsed_us=",Time.get_ticks_usec()-sample_start)
	if road_site.is_empty():s.close_site_clearance();quit(1);return
	var blocked:Dictionary=s.command({"api":1,"action":"place","definition_id":PathType.ROAD_ID,"lat":road_site[0],"lon":road_site[1],"orientation_deg":selected_orientation,"accept_conditional":true,"era":"Neolithic","techs":Session.TECHS},0)
	ck(not blocked.ok and s.construction.list_instances().is_empty(),"actual independent player cannot spoof legitimate Neolithic authority")
	# Trusted test-only explicit era context to exercise the real generic owner.
	# This does not change the independent session's authoritative Stone Age era.
	var setup:Dictionary=s.construction.place(PathType.ROAD_ID,road_site[0],road_site[1],0,Session.TECHS,true,"Neolithic",selected_orientation)
	ck(setup.ok and s.production.inventory_snapshot()==initial,"actual era-enabled owner plans exact real site without stock debit")
	if not setup.ok:s.close_site_clearance();quit(1);return
	var id:String=setup.instance.id
	var planned_data:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var rejected:=Session.new();ck(rejected.configure(w) and rejected.load_snapshot(planned_data).is_empty() and rejected.construction.list_instances().is_empty(),"independent save import cannot bypass Stone Age road lock")
	ck(s.construction.set_crew(id,2).ok and day_to(e,s,8) and s.construction.is_operational(id),"actual shared calendar and 96 finite work hours complete road")
	for resource in NEED:ck(s.production.available(resource)==int(initial[resource])-int(NEED[resource]),"exact finite bank debit "+resource)
	ck(s.production.audit().valid and s.construction.path_connectivity(id).operational_component_size==1,"actual stock conservation and no invented road connections")
	w.set_anchor(road_site[0],road_site[1])
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind(w,s.construction),"actual route presenter alongside existing verified packs")
	var started:=Time.get_ticks_usec()
	var shown:Dictionary=presenter.refresh(road_site[0],road_site[1],200)
	var cold:Array=[Time.get_ticks_usec()-started]
	ck(shown.ok and shown.visible==0 and shown.unresolved==1,"actual cold roadbed starts budgeted preparation")
	started=Time.get_ticks_usec();shown=presenter.refresh(road_site[0],road_site[1],200);cold.append(Time.get_ticks_usec()-started)
	ck(shown.ok and shown.visible==0 and shown.unresolved==1,"actual roadbed remains pending while preparing second batch")
	started=Time.get_ticks_usec();shown=presenter.refresh(road_site[0],road_site[1],200);cold.append(Time.get_ticks_usec()-started)
	started=Time.get_ticks_usec();presenter.refresh(road_site[0],road_site[1],200)
	var cached_us:=Time.get_ticks_usec()-started
	ck(shown.ok and shown.visible==1 and shown.unresolved==0 and shown.cached_packs==0,"actual road terrain projection, no fake flat pack")
	var mesh:MeshInstance3D=presenter.get_node(id)
	ck(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==600 and mesh.mesh.get_aabb().size.x==3.0 and mesh.mesh.get_aabb().size.z==100.0 and presenter.inspection_candidates().size()==1,"actual terrain-conforming 200 triangles and inspectable road identity")
	print("REAL_ROAD_RENDER cold_us=",cold," cached_us=",cached_us," relief_m=",mesh.mesh.get_aabb().size.y)
	# The advanced generic owner can restore its real validated receipt data;
	# only the currently Stone Age independent session refuses this scenario.
	var stock2=preload("res://production_engine.gd").new(s.catalog);var owner2=preload("res://game/scripts/building_construction.gd").new()
	var raw_stock:Dictionary=JSON.parse_string(JSON.stringify(s.production.snapshot(),"",true,true))
	var raw_construction:Dictionary=JSON.parse_string(JSON.stringify(s.construction.snapshot(),"",true,true))
	ck(stock2.restore(raw_stock) and owner2.configure(w,stock2,s.definitions,0,2) and owner2.restore(raw_construction),"actual era-enabled owner road save and receipt restore")
	ck(owner2.snapshot()==s.construction.snapshot() and stock2.snapshot()==s.production.snapshot() and owner2.path_connectivity(id)==s.construction.path_connectivity(id),"exact advanced owner saved material/labor, position, era and derived state")
	var p:=Profile.new(s.catalog);p.construction_catalog=s.construction
	ck(p.inspect(PathType.ROAD_ID,id).use.contains("No simulated vehicle speed"),"actual honest road profile")
	presenter.queue_free();s.close_site_clearance();rejected.close_site_clearance();await process_frame
	print("REAL_NEOLITHIC_DIRT_ROAD checks=",checks," failures=",failures," day=",s.construction.current_day()," stock=",s.production.inventory_snapshot())
	quit(1 if failures else 0)
