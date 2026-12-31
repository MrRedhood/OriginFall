extends SceneTree
const PathType=preload("res://game/scripts/pedestrian_path_catalog.gd")
const Campus=preload("res://game/scripts/campus_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const PanelScript=preload("res://game/scripts/construction_panel.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const View=preload("res://game/scripts/building_view_source.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const TECHS=["stone_tools","stone.aggregate"]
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
	var sample_calls:=0
	func geodesic(a:float,b:float,x:float,north:float)->Array:return [a+north/R,b+x/R]
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*R
	func local_xy(a:float,b:float)->Array:return [(b-anchor_lon)*R,-(a-anchor_lat)*R]
	func sample(a:float,b:float,_day:int)->Dictionary:
		sample_calls+=1
		return {"height":12.0+a*R*local_slope,"water":"river" if wet_edge and a*R>3 else "none","water_height":12.0,"soil_moisture":moisture,"soil_type":"loam","landform":"plain","freshwater_distance_m":60.0,"biome":4,"hazards":[],"surface_color":Color("#64794d"),"climate":{}}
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
func _add_materials(d:Dictionary,amount:int)->Dictionary:
	var totals:Dictionary={}
	for stage in d.stages:
		for id in stage.materials:totals[id]=int(totals.get(id,0))+int(stage.materials[id])*amount
	for id in totals:ck(stock.credit_external(id,totals[id],"test:path:"+id),"finite path input "+id)
	return totals
func advance(day:int)->bool:
	for i in range(10000):
		var a:Dictionary=owner.advance_calendar(day,32)
		if not a.ok:return false
		if not a.pending:return true
	return false
func run()->void:
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var existing:Dictionary=Campus.expand(base)
	var defs:Dictionary=PathType.expand(existing)
	ck(base.records.size()==95 and existing.records.size()==110 and defs.records.size()==111 and defs.records.slice(0,110)==existing.records,"append one exact gameplay definition without changing 110 old entries")
	ck(defs.compatible_prefix_counts[-1]==110 and not defs.records.any(func(d):return d.id=="BLD-000038"),"legacy prefix and no Neolithic cart-road unlock")
	var catalog:=Catalog.new()
	var old_stock:=Production.new(catalog);var old_owner:=Construction.new()
	ck(old_owner.configure(world,old_stock,existing,0,2),"real old 110-type owner")
	var old_build:Dictionary=old_owner.place("BLD-000001",0.0,0.0,0)
	ck(old_build.ok,"existing planned shelter has old schema/fingerprint")
	stock=Production.new(catalog);owner=Construction.new()
	ck(stock.restore(old_stock.snapshot()) and owner.configure(world,stock,defs,0,2) and owner.restore(old_owner.snapshot()),"actual old fingerprint restores into appended path catalog")
	ck(owner.get_instance(old_build.instance.id)==old_build.instance and owner._predecessor_definition_ids(old_owner.catalog_fingerprint()).size()==110,"existing record retained and exact predecessor IDs")
	ck(not owner.assess(PathType.ID,0,0,0,TECHS).ok,"new path cannot overlap old shelter")
	ck(owner.cancel(old_build.instance.id).ok,"ordinary prior plan cancels")
	var def:Dictionary=owner.definition(PathType.ID)
	ck(def==PathType.definition() and def.era=="Stone Age" and def.pack_file.is_empty(),"explicit path gameplay metadata no claimed primary GLB")
	ck(not owner.assess(PathType.ID,0,100/R,0,[]).ok,"real Stone Age tool requirements enforced")
	ck(not owner.assess(PathType.ID,PI/2,0,0,TECHS).ok,"polar cardinal singularity is explicitly prohibited")
	world.wet_edge=true
	var w:Dictionary=owner.assess(PathType.ID,0,100/R,0,TECHS)
	ck(not w.ok and "footprint crosses water" in w.blockers,"water at path edge blocks even dry center")
	world.wet_edge=false;world.local_slope=.4
	var slope:Dictionary=owner.assess(PathType.ID,0,100/R,0,TECHS)
	ck(not slope.ok and slope.slope_degrees>12.0,"actual short-interval slope blocks")
	world.local_slope=0
	var materials:=_add_materials(def,3)
	var before_stock:Dictionary=stock.snapshot()
	ctx={"lat":0.0,"lon":100/R,"day":0,"techs":TECHS.duplicate(),"era":"Stone Age"}
	panel=PanelScript.new();root.add_child(panel);panel.site_preview_changed.connect(func(q):quote=q.duplicate(true))
	ck(panel.bind(owner,stock,func():return ctx,_dispatch) and panel.select_building_definition(PathType.ID),"actual Build panel selects Stone Age path")
	ck(panel._path_snap.visible and panel._site_label.text.contains("Pedestrian path only") and quote.width_m==2.0 and quote.depth_m==8.0,"true path footprint and bounded snap UI")
	panel._place.pressed.emit()
	var placed:Array=owner.list_instances()
	ck(placed.size()==1 and placed[0].definition_id==PathType.ID and stock.snapshot()==before_stock,"actual plan via UI consumes no stock")
	if placed.is_empty():quit(1);return
	var a:Dictionary=placed[0]
	ck(not owner.assess(PathType.ID,a.lat,a.lon,0,TECHS,"Stone Age",90).ok,"crossing interior or duplicate path prohibited")
	_move(100.0,8.9)
	await create_timer(.38).timeout
	ck(panel._review_context.path_snapped and absf(quote.lat*R-8.0)<.02 and absf(quote.lon*R-100.0)<.02 and panel._site_label.text.contains("Snapped"),"actual live UI snaps near shared edge")
	var reviewed:Dictionary=owner.assess(PathType.ID,quote.lat,quote.lon,0,TECHS)
	ck(reviewed.ok and reviewed.path_adjacency==[a.id],"shared edge legal and graph adjacency preview exact")
	# Move before the polling boundary: prior snapped quote cannot confirm.
	var sent:=calls.size();_move(104,0)
	panel._place.pressed.emit()
	ck(calls.size()==sent and owner.list_instances().size()==1,"stale snap review sends no construction command")
	_move(100,8.9);await create_timer(.38).timeout;panel._place.pressed.emit()
	placed=owner.list_instances()
	ck(placed.size()==2,"second adjoining path planned")
	if placed.size()!=2:quit(1);return
	var b:Dictionary=placed[1]
	ck(owner.path_connectivity(a.id).adjacent==[b.id] and owner.path_connectivity(a.id).operational_component_size==0,"planned adjacency does not claim operational route")
	# A perpendicular side connection: orientation 90, new width east-west.
	_move(105.4,0.0);panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	ck(quote.orientation_deg==90 and quote.width_m==8 and quote.depth_m==2 and panel._review_context.path_snapped,"cardinal rotation and perpendicular snap")
	panel._place.pressed.emit();placed=owner.list_instances()
	ck(placed.size()==3 and stock.snapshot()==before_stock,"three actual plans without stock duplication")
	if placed.size()!=3:quit(1);return
	var c:Dictionary=placed[2]
	ck(c.orientation_deg==90 and owner.path_connectivity(a.id).adjacent.size()==2,"T-junction joins shared edges")
	# Canceling an unfinished segment uses the ordinary owner and removes occupancy.
	var prior_layout:=int(owner.path_layout_revision())
	var separate:Dictionary=owner.place(PathType.ID,0,140/R,0,TECHS)
	ck(separate.ok and owner.cancel(separate.instance.id).ok and owner.path_connectivity(separate.instance.id).is_empty(),"ordinary cancelled path vacates graph")
	ck(int(owner.path_layout_revision())>prior_layout,"layout changes invalidate UI snap cache")
	ck(owner.set_crew(a.id,1).ok and owner.set_crew(b.id,1).ok,"actual finite shared workforce")
	ck(advance(3) and owner.is_operational(a.id) and owner.is_operational(b.id),"ordinary material reservations and labor complete first two paths")
	ck(owner.set_crew(c.id,1).ok and advance(6) and owner.is_operational(c.id),"ordinary labor completes T-junction segment")
	ck(owner.path_connectivity(a.id).operational_component_size==3 and owner.path_connectivity(c.id).maintained_neighbors==[a.id],"maintained graph reconciles three connected segments")
	for id in materials:ck(stock.available(id)==0,"completed path consumes exact material "+id)
	ck(stock.audit().valid,"actual production ledger conserved")
	var save:Dictionary=owner.snapshot();var inv:Dictionary=stock.snapshot()
	var restored_stock:=Production.new(catalog);var restored:=Construction.new()
	ck(restored_stock.restore(inv) and restored.configure(world,restored_stock,defs,0,2) and restored.restore(save),"path save/load through existing owner and escrow validation")
	ck(restored.snapshot()==save and restored.path_connectivity(a.id)==owner.path_connectivity(a.id),"derived connectivity rebuilt from exact path records")
	var bad:Dictionary=save.duplicate(true)
	for row in bad.buildings:
		if row.id==b.id:row.lat=a.lat;row.lon=a.lon
	ck(not restored.restore(bad) and restored.snapshot()==save,"forged duplicate path rejected atomically on restore")
	bad=save.duplicate(true)
	for row in bad.buildings:
		if row.id==b.id:row.height_m=999.0
	ck(not restored.restore(bad) and restored.snapshot()==save,"forged path survey elevation rejected on restore")
	bad=save.duplicate(true);bad.catalog_fingerprint=old_owner.catalog_fingerprint()
	ck(not restored.restore(bad),"old catalog fingerprint cannot smuggle new path record")
	var view:=View.new();ck(view.configure(world,owner),"actual independent read-only view binds")
	var rows:Dictionary=view.render_snapshot(0,100/R,100,48)
	ck(rows.ok and rows.rows.size()==3 and PathType.valid_surface(rows.rows[0].path_surface),"real bounded terrain surface samples for local paths")
	var cached_calls:=world.sample_calls
	var expected_surface:Array=rows.rows[0].path_surface.duplicate(true)
	rows.rows[0].path_surface[0][0]=999.0
	var repeated:Dictionary=view.render_snapshot(0,100/R,100,48)
	ck(repeated.ok and repeated.rows[0].path_surface==expected_surface and world.sample_calls==cached_calls,"read-only path surface cache prevents resampling and cannot be mutated by consumer")
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind_source(view),"verified visual provider accepts exact procedural marker")
	var result:Dictionary=presenter.refresh(0,100/R,100)
	ck(result.ok and result.visible==3 and result.cached_packs==0 and result.unresolved==0,"actual path surfaces render without a GLB request")
	var n:MeshInstance3D=presenter.get_node(a.id)
	ck(n.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==48 and n.mesh.get_aabb().size.x==2.0 and n.mesh.get_aabb().size.z==8.0,"real terrain-conforming 16-triangle path mesh in metres")
	ck(presenter.view_snapshot().meshes[c.id].orientation_deg==90 and presenter.inspection_candidates().size()==3,"actual rotated rendering and inspection identities")
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner
	var p:Dictionary=profiles.inspect(PathType.ID,a.id)
	ck(not p.is_empty() and int(p.observed["Maintained connected component"])==3 and p.use.contains("1.25× speed on footpaths") and p.use.contains("Character animation and freight remain unchanged"),"honest path profile from real owner")
	panel.queue_free();presenter.queue_free();await process_frame
	print("PEDESTRIAN_PATH_QA checks=",checks," failures=",failed)
	quit(1 if failed else 0)
