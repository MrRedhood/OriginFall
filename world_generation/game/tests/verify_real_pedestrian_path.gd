extends SceneTree
## Actual reference planet, finite riverbank receipts, ordinary independent
## construction/calendar, exact shared-edge paths and combined save/load.
const World=preload("res://planet_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const PathType=preload("res://game/scripts/pedestrian_path_catalog.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Profile=preload("res://game/scripts/asset_profiles.gd")
const NEED={"river_pebble":12,"river_gravel":24}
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
	ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"ordinary real independent owner and ecology")
	s.set_site_async_generation(false)
	ck(s.production.inventory_snapshot().is_empty(),"ordinary game begins with no stock")
	ck(s.construction.definition(PathType.ID)==PathType.definition() and s.construction.definition(PathType.ROAD_ID)==PathType.road_definition() and not s.construction.assess(PathType.ROAD_ID,w.anchor_lat,w.anchor_lon,0,Session.TECHS,Session.ERA).ok,"Stone Age path remains available; Neolithic road catalog entry is locked")
	harvest_rivers(w,s)
	ck(sufficient(s),"actual finite river sources provide two path recipes")
	if not sufficient(s):quit(1);return
	var initial:Dictionary=s.production.inventory_snapshot()
	var origin:Array=[-0.48476457217222,-2.10800875924686]
	var site:Array=[];var next_site:Array=[]
	for x in range(-6,7):
		for z in range(-6,7):
			var p:Array=w.geodesic(origin[0],origin[1],x*35.0,z*35.0)
			var second:Array=w.geodesic(p[0],p[1],0.0,8.0)
			var a:Dictionary=s.construction.assess(PathType.ID,p[0],p[1],0,Session.TECHS,Session.ERA,0)
			var b:Dictionary=s.construction.assess(PathType.ID,second[0],second[1],0,Session.TECHS,Session.ERA,0)
			if a.ok and b.ok and a.get("vegetation",{}).get("clear",false) and b.get("vegetation",{}).get("clear",false):
				site=p;next_site=second;break
		if not site.is_empty():break
	ck(not site.is_empty(),"actual dry, cleared adjacent sites from real terrain/vegetation owner")
	if site.is_empty():s.close_site_clearance();quit(1);return
	# Find an actual submerged site, not a synthetic blocker.
	var wet:Array=[]
	for y in range(0,World.HEIGHT,32):
		for x in range(0,World.WIDTH,32):
			var p:Array=w.center(Vector2i(x,y))
			if w.sample(p[0],p[1],0).water!="none":wet=p;break
		if not wet.is_empty():break
	ck(not wet.is_empty(),"actual submerged geography found")
	if not wet.is_empty():
		var blocked:Dictionary=s.construction.assess(PathType.ID,wet[0],wet[1],0,Session.TECHS,Session.ERA,0)
		ck(not blocked.ok and "footprint crosses water" in blocked.blockers,"actual water blocks footpath")
	point=site.duplicate()
	var panel:=BuildPanel.new();root.add_child(panel)
	ck(panel.bind(s.construction,s.production,func():return s.context(point[0],point[1]),func(raw):return s.command(raw,s.construction.current_day())) and panel.select_building_definition(PathType.ID),"actual player Build panel binds new path")
	if panel._place.disabled:print(panel._site_label.text);quit(1);return
	panel._condition.button_pressed=true;panel._place.pressed.emit()
	var paths:Array=s.construction.list_instances()
	ck(paths.size()==1 and paths[0].definition_id==PathType.ID and s.production.inventory_snapshot()==initial,"ordinary UI plans real path, no instant stock debit")
	if paths.is_empty():quit(1);return
	var first:String=paths[0].id
	var overlap:Dictionary=s.command({"api":1,"action":"place","definition_id":PathType.ID,"lat":site[0],"lon":site[1],"accept_conditional":true},0)
	ck(not overlap.ok and s.construction.list_instances().size()==1,"actual overlap cannot create duplicate path")
	point=w.geodesic(site[0],site[1],0,8.8)
	await create_timer(.4).timeout
	ck(panel._review_context.get("path_snapped",false) and s.construction._world.distance_m(panel._review_context.lat,panel._review_context.lon,next_site[0],next_site[1])<.03,"actual world UI snap to adjoining path endpoint")
	panel._condition.button_pressed=true;panel._place.pressed.emit()
	paths=s.construction.list_instances()
	ck(paths.size()==2 and s.construction.path_connectivity(first).adjacent.size()==1 and s.production.inventory_snapshot()==initial,"second adjacent plan accepted, still no stock debit")
	if paths.size()!=2:print(panel._site_label.text);quit(1);return
	var second_id:String=paths[1].id
	ck(day_to(e,s,3) and s.construction.is_operational(first) and s.construction.is_operational(second_id),"ordinary shared calendar consumes time and completes path work")
	for id in NEED:ck(s.production.available(id)==int(initial.get(id,0))-int(NEED[id]),"actual finite material debit exactly "+id)
	ck(s.production.audit().valid and s.construction.path_connectivity(first).operational_component_size==2,"real completed adjacency and stock conservation")
	w.set_anchor(site[0],site[1])
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind(w,s.construction),"actual world presenter binds procedural path alongside existing pack catalog")
	var shown:Dictionary=presenter.refresh(site[0],site[1],200)
	ck(shown.ok and shown.visible==2 and shown.unresolved==0,"actual two terrain-conforming surfaces rendered")
	var n:MeshInstance3D=presenter.get_node(first)
	ck(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==48 and presenter.inspection_candidates().size()==2,"real render mesh and inspectable identity")
	var old:=presenter.view_snapshot()
	var shift:Array=w.geodesic(site[0],site[1],20,7);w.set_anchor(shift[0],shift[1]);presenter.refresh(site[0],site[1],200)
	ck(presenter.view_snapshot().meshes[first].mesh==old.meshes[first].mesh and presenter.view_snapshot().meshes[first].position!=old.meshes[first].position,"render rebase preserves same path identity")
	var data:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var peer:=Session.new();ck(peer.configure(w) and not peer.load_snapshot(data).is_empty(),"actual combined game save restores paths and original finite world receipts")
	ck(peer.construction.path_connectivity(first).operational_component_size==2 and peer.production.snapshot()==s.production.snapshot() and peer.construction.snapshot()==s.construction.snapshot(),"restore keeps exact inventory, work records and derived graph")
	var p:=Profile.new(peer.catalog);p.construction_catalog=peer.construction
	ck(int(p.inspect(PathType.ID,first).observed["Maintained connected component"])==2,"actual read-only path profile")
	panel.queue_free();presenter.queue_free();s.close_site_clearance();peer.close_site_clearance();await process_frame
	print("REAL_PEDESTRIAN_PATH checks=",checks," failures=",failures," day=",s.construction.current_day()," first=",first," actual_stock=",s.production.inventory_snapshot())
	quit(1 if failures else 0)
