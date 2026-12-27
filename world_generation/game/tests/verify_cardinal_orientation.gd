extends SceneTree
## Actual reference geography, actual vegetation/occupancy owner, genuine UI
## command and GLB presenter. No stock fixture grants or placement shortcuts.
const World=preload("res://planet_world.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const BuildPanel=preload("res://game/scripts/construction_panel.gd")
const TYPE="BLD-000132"
class ViewProvider:
	extends RefCounted
	var catalog:Dictionary
	var snapshot:Dictionary
	func visual_catalog()->Dictionary:return catalog
	func render_snapshot(_lat:float,_lon:float,_dist:float,_limit:int)->Dictionary:return snapshot
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func _wait_mesh(view,id:String,lat:float,lon:float)->bool:
	var end:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<end:
		view.refresh(lat,lon,420)
		if view.view_snapshot().meshes.has(id):return true
		await create_timer(.03).timeout
	return false
func run()->void:
	var w:=World.new();ck(w.load_atlas(),"actual reference atlas")
	var s:=Session.new();var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"actual owner setup")
	s.set_site_async_generation(false)
	var def:Dictionary=s.construction.definition(TYPE)
	ck(def.site_width_m>def.site_depth_m and def.era=="Stone Age","actual non-square Stone Age construction")
	var site:Array=[]
	var origin:Array=[-0.48476457217222,-2.10800875924686]
	for x in range(-5,6):
		for z in range(-5,6):
			var p:Array=w.geodesic(origin[0],origin[1],x*35.0,z*35.0)
			var a:Dictionary=s.construction.assess(TYPE,p[0],p[1],0,Session.TECHS,Session.ERA,0)
			var b:Dictionary=s.construction.assess(TYPE,p[0],p[1],0,Session.TECHS,Session.ERA,90)
			if a.ok and b.ok and a.get("vegetation",{}).get("clear",false) and b.get("vegetation",{}).get("clear",false):
				site=p;break
		if not site.is_empty():break
	ck(not site.is_empty(),"actual cleared site suitable for both orientations")
	if site.is_empty():quit(1);return
	var lat:float=site[0];var lon:float=site[1]
	var stock_before:Dictionary=s.production.snapshot()
	for degree in [0,90,180,270]:
		var a:Dictionary=s.construction.assess(TYPE,lat,lon,0,Session.TECHS,Session.ERA,degree)
		var expected_w:float=def.site_depth_m if degree in [90,270] else def.site_width_m
		var expected_d:float=def.site_width_m if degree in [90,270] else def.site_depth_m
		ck(a.ok and a.orientation_deg==degree and a.site_width_m==expected_w and a.site_depth_m==expected_d,"actual cardinal footprint "+str(degree))
		ck(a.vegetation.site_width_m==expected_w and a.vegetation.site_depth_m==expected_d,"actual vegetation assessment uses rotated width/depth "+str(degree))
	for wrong in [-90,360,45,90.5,"90",true,null,NAN,INF]:
		ck(not s.construction.assess(TYPE,lat,lon,0,Session.TECHS,Session.ERA,wrong).ok,"invalid orientation assessment rejected "+str(wrong))
		var r:Dictionary=s.command({"api":1,"action":"place","definition_id":TYPE,"lat":lat,"lon":lon,"orientation_deg":wrong,"accept_conditional":true},0)
		ck(not r.ok and s.construction.instance_count(true)==0,"invalid orientation command creates no record")
	ck(s.production.snapshot()==stock_before,"assessment/invalid commands create no stock receipts")
	# Actual ConstructionPanel selection and its dispatch to same session; no
	# test-only bypass. Integer option ID is the explicit cardinal orientation.
	var panel:=BuildPanel.new();root.add_child(panel)
	var ctx:=func():return s.context(lat,lon)
	ck(panel.bind(s.construction,s.production,ctx,func(raw):return s.command(raw,0)),"actual UI panel bound to single owner")
	ck(panel.select_building_definition(TYPE),"actual UI definition selected")
	panel._condition.button_pressed=true;panel._orientation_picker.select(1);panel._orientation_picker.item_selected.emit(1)
	ck(panel._orientation_deg==90 and not panel._condition.button_pressed and not panel._place.disabled,"cardinal UI change reassesses and resets risk acknowledgment")
	panel._condition.button_pressed=true;panel._place.pressed.emit()
	var rows:Array=s.construction.list_instances()
	ck(rows.size()==1 and rows[0].orientation_deg==90 and rows[0].status=="planned" and rows[0].lat==lat and rows[0].lon==lon,"actual UI places stable site and cardinal orientation")
	if rows.is_empty():quit(1);return
	var id:String=rows[0].id
	ck(panel._work_label.text.contains("Orientation: 90°"),"selected placed building displays orientation")
	ck(s.production.snapshot()==stock_before,"blueprint without labor consumes no stock")
	# Test rectangular vegetation area at the long-axis middle. The prior
	# default orientation protects east; ninety degrees now protects north.
	var offset:float=(float(def.site_width_m)+float(def.site_depth_m))/4.0
	var east:Array=w.geodesic(lat,lon,offset,0.0)
	var north:Array=w.geodesic(lat,lon,0.0,offset)
	ck(s.construction.vegetation_occupation(east[0],east[1],0.05).is_empty(),"rotated narrow east boundary not blocked")
	ck(s.construction.vegetation_occupation(north[0],north[1],0.05)==id,"rotated long north footprint blocks regrowth")
	var overlap:Dictionary=s.construction.assess(TYPE,lat,lon,0,Session.TECHS,Session.ERA,0)
	ck(not overlap.ok and "overlaps "+id in overlap.blockers,"same-site second building prohibited")
	# Real owner to projection to approved imported GLB; orientation survives cache.
	w.set_anchor(lat,lon)
	var source:=Source.new();ck(source.configure(w,s.construction),"local view source")
	var view:=Presenter.new();root.add_child(view);ck(view.bind_source(source),"actual renderer bound")
	ck(await _wait_mesh(view,id,lat,lon),"actual approved imported building exterior")
	if not view.view_snapshot().meshes.has(id):quit(1);return
	var mesh_state:Dictionary=view.view_snapshot().meshes[id]
	ck(mesh_state.orientation_deg==90 and absf(float(mesh_state.position[0]))<0.01 and absf(float(mesh_state.position[2]))<0.01,"actual model yaw preserves anchor center")
	var pick:Dictionary=view.inspection_candidates()[0]
	ck(pick.id==id and pick.transform.basis.x.is_equal_approx(Vector3(0,0,1)),"actual picking transform rotates with exterior")
	var shifted:Array=w.geodesic(lat,lon,25.0,10.0);w.set_anchor(shifted[0],shifted[1])
	view.refresh(lat,lon,420)
	ck(view.view_snapshot().meshes[id].orientation_deg==90 and absf(float(view.view_snapshot().meshes[id].position[0]))>1.0,"rebasing preserves same mesh orientation and identity")
	w.set_anchor(lat,lon)
	var fake:=ViewProvider.new();fake.catalog=source.visual_catalog();fake.snapshot=source.render_snapshot(lat,lon,420,48)
	ck(view.bind_source(fake),"native-style view provider protocol")
	# Same approved native-style provider exercises all cardinal render yaws.
	for degree in [0,90,180,270]:
		fake.snapshot.rows[0].orientation_deg=degree
		ck(view.refresh(lat,lon,420).ok and await _wait_mesh(view,id,lat,lon),"cardinal provider mesh "+str(degree))
		var expected:=Vector3(cos(deg_to_rad(degree)),0,sin(deg_to_rad(degree)))
		ck(view.view_snapshot().meshes[id].orientation_deg==degree and view.inspection_candidates()[0].transform.basis.x.is_equal_approx(expected),"actual cardinal mesh/pick basis "+str(degree))
	fake.snapshot.rows[0].orientation_deg=45
	ck(not view.refresh(lat,lon,420).ok,"renderer rejects unapproved orientation")
	fake.snapshot=source.render_snapshot(lat,lon,420,48);fake.snapshot.rows[0].erase("orientation_deg")
	ck(view.refresh(lat,lon,420).ok and await _wait_mesh(view,id,lat,lon) and view.view_snapshot().meshes[id].orientation_deg==0,"legacy provider optional orientation defaults zero")
	# Exact serialized construction/stock and aggregate session restore.
	var save:Dictionary=JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true))
	var peer:=Session.new();ck(peer.configure(w),"second ordinary owner")
	var restored:Dictionary=peer.load_snapshot(save)
	ck(not restored.is_empty() and peer.construction.get_instance(id).orientation_deg==90 and peer.construction.get_instance(id).lat==lat and peer.production.snapshot()==stock_before,"combined save restores matching orientation/position/no stock changes")
	ck(peer.construction.vegetation_occupation(north[0],north[1],0.05)==id and peer.construction.vegetation_occupation(east[0],east[1],0.05).is_empty(),"derived occupancy rebuilt with orientation")
	var bad:Dictionary=save.duplicate(true);bad.construction.buildings[0].orientation_deg=45
	var before_bad:Dictionary=peer.construction.snapshot()
	ck(peer.load_snapshot(bad).is_empty() and peer.construction.snapshot()==before_bad,"invalid saved orientation rejected atomically")
	bad=save.duplicate(true);bad.construction.buildings[0].erase("orientation_deg")
	ck(peer.load_snapshot(bad).is_empty(),"new schema requires explicit orientation")
	# Version 2 did not have orientation; old same footprint retains default0.
	var legacy:Dictionary=save.duplicate(true);legacy.construction.schema_version=2;legacy.construction.buildings[0].erase("orientation_deg")
	ck(not peer.load_snapshot(legacy).is_empty() and peer.construction.get_instance(id).orientation_deg==0,"legacy version2 record migrates to authored default")
	ck(peer.construction.vegetation_occupation(east[0],east[1],0.05)==id and peer.construction.vegetation_occupation(north[0],north[1],0.05).is_empty(),"legacy occupancy is unchanged unrotated")
	bad=legacy.duplicate(true);bad.construction.buildings[0].orientation_deg=90
	ck(peer.load_snapshot(bad).is_empty(),"legacy cannot masquerade as new rotated record")
	ck(peer.construction.cancel(id).ok and peer.construction.vegetation_occupation(east[0],east[1],0.05).is_empty(),"cancel unindexes rotated/default footprint")
	s.close_site_clearance();peer.close_site_clearance()
	panel.queue_free();view.queue_free();await process_frame
	print("CARDINAL_ORIENTATION checks=",checks," failures=",failures," site=",site," dimensions=",def.site_width_m,"x",def.site_depth_m," real_asset=",mesh_state.mesh," id=",id)
	quit(1 if failures else 0)
