extends SceneTree
const Route=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Campus=preload("res://game/scripts/campus_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelScript=preload("res://game/scripts/construction_panel.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const View=preload("res://game/scripts/building_view_source.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Footprint=preload("res://game/scripts/site_footprint_preview.gd")
const TECHS=["stone_tools","stone.aggregate","wood.basic"]
const R=892062058.0763855

class FixtureWorld:
	extends RefCounted
	var world_seed:=42
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=12.0
	var wet_band:=false
	var steep_band:=false
	var moisture:=0.35
	var sample_calls:=0
	func geodesic(a:float,b:float,x:float,north:float)->Array:return [a+north/R,b+x/R]
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*R
	func local_xy(a:float,b:float)->Array:return [(b-anchor_lon)*R,-(a-anchor_lat)*R]
	func sample(a:float,b:float,_day:int)->Dictionary:
		sample_calls+=1
		var north:=a*R
		var h:=12.0+north*.022+.2*sin(north/20)
		if steep_band and north>29.0 and north<31.0:h+=2.0
		return {"height":h,"water":"river" if wet_band and north>39 and north<41 else "none","water_height":h,"soil_moisture":moisture,"soil_type":"loam","landform":"plain","freshwater_distance_m":60.0,"biome":4,"hazards":[],"surface_color":Color("#64794d"),"climate":{}}
	func assess_site(_a:float,_b:float,_width:float,_day:int)->Dictionary:return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":60.0,"landform":"plain","hazards":[]}

var checks:=0
var failed:=0
var ctx:Dictionary={}
var quote:Dictionary={}
var calls:Array=[]
var world:=FixtureWorld.new()
var owner
var stock
var panel
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failed+=1;printerr("FAIL "+msg)
	else:print("PASS "+msg)
func _initialize()->void:call_deferred("run")
func _dispatch(cmd:Dictionary)->Dictionary:
	calls.append(cmd.duplicate(true))
	return owner.execute_command(cmd)
func _move(x:float,north:float)->void:ctx.lon=x/R;ctx.lat=north/R
func advance(day:int)->bool:
	for i in range(10000):
		var a:Dictionary=owner.advance_calendar(day,32)
		if not a.ok:return false
		if not a.pending:return true
	return false
func run()->void:
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var campus:Dictionary=Campus.expand(base)
	var old:Dictionary=Route.expand(campus)
	var defs:Dictionary=Route.expand_road(old)
	ck(base.records.size()==95 and campus.records.size()==110 and old.records.size()==111 and defs.records.size()==112 and defs.records.slice(0,111)==old.records,"exact new last definition; all existing catalog prefixes unchanged")
	ck(defs.compatible_prefix_counts[-1]==111 and Route.expand_road(defs).is_empty(),"exact compatible prefix, duplicate ID rejected")
	var catalog:=Catalog.new()
	for prior in [base,campus,old]:
		var old_stock:=Production.new(catalog);var old_owner:=Construction.new()
		ck(old_owner.configure(world,old_stock,prior,0,2),"old owner config "+str(prior.records.size()))
		var prior_id:=Route.ID if prior.records.size()==111 else "BLD-000001"
		var old_build:Dictionary=old_owner.place(prior_id,0,0,0,TECHS)
		ck(old_build.ok,"old populated owner "+str(prior.records.size()))
		var new_stock:=Production.new(catalog);var new_owner:=Construction.new()
		ck(new_stock.restore(old_stock.snapshot()) and new_owner.configure(world,new_stock,defs,0,2) and new_owner.restore(old_owner.snapshot()) and new_owner.get_instance(old_build.instance.id)==old_build.instance,"restore exact old prefix "+str(prior.records.size()))
	stock=Production.new(catalog);owner=Construction.new()
	ck(owner.configure(world,stock,defs,0,2),"real current construction owner")
	var d:Dictionary=owner.definition(Route.ROAD_ID)
	ck(d==Route.road_definition() and d.width_m==3 and d.depth_m==100 and d.era=="Neolithic" and d.art_reference_id==Route.ROAD_ID,"canonical 100m × 3m road exact identity")
	var old_profile:=Profiles.new(catalog).definition(Route.ROAD_ID)
	ck(old_profile.description.contains("100 m × 3 m") and old_profile.era.begins_with("Neolithic"),"actual original verified visual profile and dimensions")
	var a:Dictionary=owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Stone Age")
	ck(not a.ok and "requires Neolithic" in a.blockers and not owner.place(Route.ROAD_ID,0,100/R,0,TECHS,true,"Stone Age").ok,"even accepted caution cannot bypass Stone Age lock")
	ck(not owner.assess(Route.ROAD_ID,0,100/R,0,["stone_tools","stone.aggregate"],"Neolithic").ok,"required wood knowledge cannot be bypassed")
	world.wet_band=true;a=owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Neolithic")
	ck(not a.ok and "footprint crosses water" in a.blockers,"water 40m from centre blocks full footprint")
	world.wet_band=false;world.steep_band=true;a=owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Neolithic")
	ck(not a.ok and a.slope_degrees>8,"short steep crest 30m from centre blocks road")
	world.steep_band=false;world.moisture=.79;a=owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Neolithic")
	ck(a.ok and a.result=="conditional" and not owner.place(Route.ROAD_ID,0,100/R,0,TECHS,false,"Neolithic").ok,"damp terrain requires real caution acknowledgement")
	world.moisture=.95
	ck(not owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Neolithic").ok,"saturated soil prohibited")
	world.moisture=.35
	ck(not owner.assess(Route.ROAD_ID,PI/2,0,0,TECHS,"Neolithic").ok,"polar singularity route guard")
	var before_calls:=world.sample_calls
	a=owner.assess(Route.ROAD_ID,0,100/R,0,TECHS,"Neolithic")
	ck(a.ok and world.sample_calls-before_calls==154,"bounded exact 2m terrain survey: 153 points plus centre")
	owner.require_site_clearance(func(_a,_b,width,depth,_day):return {"ok":true,"clear":false,"status":"blocked","reason":"Mapped vegetation obstruction","obstruction_count":1,"obstructions":[]})
	ck(not owner.place(Route.ROAD_ID,0,100/R,0,TECHS,true,"Neolithic").ok,"ordinary mapped vegetation clearance required even with acknowledged caution")
	owner.require_site_clearance(func(_a,_b,width,depth,_day):return {"ok":width<=100 and depth<=100,"clear":true,"status":"clear","reason":"","obstruction_count":0,"obstructions":[]})
	var materials:Dictionary={}
	for def in [d,Route.definition()]:
		for stage in def.stages:
			for id in stage.materials:materials[id]=int(materials.get(id,0))+int(stage.materials[id])
	for id in materials:ck(stock.credit_external(id,materials[id],"test:road:"+id),"actual finite test input "+id)
	var before:Dictionary=stock.snapshot()
	ctx={"lat":0.0,"lon":100/R,"day":0,"techs":TECHS,"era":"Neolithic"}
	panel=PanelScript.new();root.add_child(panel);panel.site_preview_changed.connect(func(q):quote=q.duplicate(true))
	ck(panel.bind(owner,stock,func():return ctx,_dispatch) and panel.select_building_definition(Route.ROAD_ID),"actual era-enabled Build panel selects road")
	ck(panel._path_snap.visible and quote.width_m==3 and quote.depth_m==100 and panel._site_label.text.contains("Neolithic dirt road"),"true road preview dimensions, snap and honest label")
	var ghost:=Footprint.new();root.add_child(ghost)
	ck(ghost.show_quote(world,quote,0) and ghost.marker.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==624,"real long road ghost uses terrain-conforming 2m edge resolution")
	panel._place.pressed.emit()
	var placed:Array=owner.list_instances()
	ck(placed.size()==1 and placed[0].construction_era=="Neolithic" and stock.snapshot()==before,"actual UI plan no stock mutation")
	if placed.size()!=1:quit(1);return
	var road:Dictionary=placed[0]
	ck(not owner.assess(Route.ID,20/R,100/R,0,TECHS).ok and not owner.assess("BLD-000001",40/R,100/R,0).ok,"interior road overlap blocked for path and building")
	ck(owner.assess(Route.ID,0,105/R,0,TECHS).ok,"narrow road does not claim giant circular footprint")
	_move(100,55.1)
	ck(panel.select_building_definition(Route.ID),"actual existing footpath selectable")
	await create_timer(.38).timeout
	ck(panel._review_context.path_snapped and absf(quote.lat*R-54.0)<.02 and absf(quote.lon*R-100)<.02,"footpath snaps to genuine road endpoint 54m away")
	var expect_adj:Dictionary=owner.assess(Route.ID,quote.lat,quote.lon,0,TECHS)
	ck(expect_adj.ok and expect_adj.path_adjacency==[road.id],"true mixed geometry endpoint adjacency")
	var count:=calls.size();_move(108,56)
	panel._place.pressed.emit()
	ck(calls.size()==count and owner.list_instances().size()==1,"stale snapped live quote rejects placement")
	_move(100,55.1);await create_timer(.38).timeout;panel._place.pressed.emit()
	placed=owner.list_instances()
	ck(placed.size()==2 and stock.snapshot()==before,"real footpath plan adjacent, no duplicated stock")
	if placed.size()!=2:quit(1);return
	var path:Dictionary=placed[1]
	ck(owner.path_connectivity(road.id).adjacent==[path.id] and owner.path_connectivity(road.id).operational_component_size==0,"planned graph distinct from operational connectivity")
	ck(owner.set_crew(road.id,1).ok and owner.set_crew(path.id,1).ok and advance(18) and owner.is_operational(road.id) and owner.is_operational(path.id),"ordinary shared crew and materials complete road/path after finite calendar work")
	for id in materials:ck(stock.available(id)==0,"exact stock exhausted "+id)
	ck(stock.audit().valid and owner.path_connectivity(road.id).operational_component_size==2 and owner.path_connectivity(path.id).maintained_neighbors==[road.id],"ledger valid and maintained connected mixed graph")
	var save:Dictionary=owner.snapshot();var inv:Dictionary=stock.snapshot()
	var rs:=Production.new(catalog);var restored:=Construction.new()
	ck(rs.restore(inv) and restored.configure(world,rs,defs,0,2) and restored.restore(save) and restored.snapshot()==save,"new actual road+path snapshot restore")
	ck(restored.path_connectivity(road.id)==owner.path_connectivity(road.id),"derived connectivity rebuilt")
	var bad:Dictionary=save.duplicate(true)
	for row in bad.buildings:
		if row.id==road.id:row.construction_era="Stone Age"
	ck(not restored.restore(bad) and restored.snapshot()==save,"forged Stone Age road save rejected atomically")
	bad=save.duplicate(true)
	for row in bad.buildings:
		if row.id==path.id:row.lat=road.lat;row.lon=road.lon;row.height_m=road.height_m
	ck(not restored.restore(bad),"forged mixed overlap rejected")
	var prior_stock:=Production.new(catalog);var prior_owner:=Construction.new();prior_owner.configure(world,prior_stock,old,0,2)
	bad=save.duplicate(true);bad.catalog_fingerprint=prior_owner.catalog_fingerprint()
	ck(not restored.restore(bad),"prior 111 fingerprint cannot smuggle road")
	var view:=View.new()
	ck(view.configure(world,owner),"actual read-only visual projection")
	var start_calls:=world.sample_calls
	var rows:Dictionary=view.render_snapshot(0,100/R,150,48)
	ck(rows.ok and rows.pending_routes==1 and rows.rows.size()==1 and world.sample_calls-start_calls==66,"cold road projection uses only 51 points plus ordinary 15-point footpath")
	start_calls=world.sample_calls;rows=view.render_snapshot(0,100/R,150,48)
	ck(rows.ok and rows.pending_routes==1 and rows.rows.size()==1 and world.sample_calls-start_calls==51,"road projection resumable, no repeated first points")
	start_calls=world.sample_calls;rows=view.render_snapshot(0,100/R,150,48)
	ck(rows.ok and rows.get("pending_routes",0)==0 and world.sample_calls-start_calls==51,"third budgeted projection completes road")
	ck(rows.ok and rows.rows.size()==2 and Route.valid_surface(rows.rows[0].path_surface,Route.ROAD_ID) and not Route.valid_surface(rows.rows[0].path_surface,Route.ID),"exact per-route bounded surface protocol")
	var cached:=world.sample_calls
	view.render_snapshot(0,100/R,150,48)
	ck(world.sample_calls==cached,"cached projected road and path samples reused")
	var old_day:=int(owner.current_day());ck(advance(old_day+1),"next ordinary game day")
	cached=world.sample_calls;view.render_snapshot(0,100/R,150,48)
	ck(world.sample_calls-cached==15,"new day samples only existing footpath, not long roadbed")
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind_source(view),"actual allowed visual source")
	var render:Dictionary=presenter.refresh(0,100/R,150)
	ck(render.ok and render.visible==2 and render.cached_packs==0 and render.unresolved==0,"terrain surface presentation no fake GLB or primary")
	var mesh:MeshInstance3D=presenter.get_node(road.id)
	ck(mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==600 and mesh.mesh.get_aabb().size.x==3 and mesh.mesh.get_aabb().size.z==100 and mesh.mesh.get_aabb().size.y>1.0,"real 200 triangle road follows non-flat reference terrain, exact 100×3m")
	var profile:=Profiles.new(catalog);profile.construction_catalog=owner
	var observed:Dictionary=profile.inspect(Route.ROAD_ID,road.id)
	ck(observed.use.contains("No simulated vehicle speed") and int(observed.observed["Maintained connected component"])==2,"actual observed connected road profile, no traffic claims")
	# Cold dense road presentation shares a strict 51 sample budget across
	# all requested rows, instead of issuing thousands of world samples.
	var stress_stock:=Production.new(catalog);var stress_owner:=Construction.new()
	var all_planned:=stress_owner.configure(world,stress_stock,defs,0,2)
	for ix in range(48):
		all_planned=all_planned and stress_owner.place(Route.ROAD_ID,0.0,(200+ix*4)/R,0,TECHS,false,"Neolithic").ok
	ck(all_planned and stress_owner.list_instances().size()==48 and stress_stock.inventory_snapshot().is_empty(),"dense 48 real planned roads, no stock minted")
	var dense:=View.new();ck(dense.configure(world,stress_owner),"dense exact read-only provider")
	var max_samples:=0;var total_samples:=0;var first_pending:=-1;var last_pending:=999;var last_rows:=0
	for step in range(145):
		var begin:=world.sample_calls
		var snapshot:=dense.render_snapshot(0,300/R,500,48)
		if not snapshot.ok:break
		var used:=world.sample_calls-begin;total_samples+=used;max_samples=maxi(max_samples,used)
		if step==0:first_pending=int(snapshot.pending_routes)
		last_pending=int(snapshot.get("pending_routes",0));last_rows=snapshot.rows.size()
	ck(first_pending==48 and last_pending==0 and last_rows==48 and max_samples==51 and total_samples==48*153,"dense roads progressively project exactly 7344 samples over 144 work slices")
	ck(dense._path_surface_cache.size()==48 and dense._path_surface_cache.size()<=View.PATH_SURFACE_CACHE_LIMIT,"dense road cache remains bounded")
	ghost.queue_free();panel.queue_free();presenter.queue_free();await process_frame
	print("NEOLITHIC_ROAD_QA checks=",checks," failures=",failed)
	quit(1 if failed else 0)
