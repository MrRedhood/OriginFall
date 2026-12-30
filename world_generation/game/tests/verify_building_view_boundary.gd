extends SceneTree
const World=preload("res://planet_world.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
class Provider:
	extends RefCounted
	var catalog:Dictionary={}
	var snapshot:Dictionary={}
	func visual_catalog()->Dictionary:return catalog
	func render_snapshot(_lat:float,_lon:float,_distance:float,_limit:int)->Dictionary:return snapshot
var checks:=0
var failures:=0
func expect(v:bool,label:String)->void:
	checks+=1
	if not v:failures+=1;push_error(label)
func _initialize()->void:call_deferred("_test")
func key_set(a:Dictionary)->Array:
	var k:=a.keys();k.sort();return k
func wait_mesh(p,id:String,lat:float,lon:float)->void:
	var deadline:=Time.get_ticks_msec()+12000
	while not p.view_snapshot().meshes.has(id) and Time.get_ticks_msec()<deadline:
		p.refresh(lat,lon,420)
		await process_frame
func _test()->void:
	var w:=World.new()
	expect(w.load_atlas(),"actual reference planet")
	var p:=Production.new();var c:=Construction.new()
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	expect(c.configure(w,p,data),"actual canonical construction owner")
	# Search deterministic reference atlas terrain, not fixture-only records.
	var location:Array=[]
	for y in range(50,450,17):
		for x in range(0,1000,37):
			var xy:=w.center(Vector2i(x,y))
			var assess:Dictionary=c.assess("BLD-000001",xy[0],xy[1],0,["stone_tools"])
			if assess.ok:location=xy;break
		if not location.is_empty():break
	expect(not location.is_empty(),"actual terrain candidate")
	if location.is_empty():quit(1);return
	var lat:float=location[0];var lon:float=location[1]
	w.set_anchor(lat,lon)
	var first:Dictionary=c.place("BLD-000001",lat,lon,0,["stone_tools"],true)
	expect(first.ok,"actual placement")
	if not first.ok:quit(1);return
	var id:String=first.instance.id
	var before:Dictionary=c.snapshot();var before_stock:Dictionary=p.snapshot()
	var s:=Source.new();expect(s.configure(w,c),"local provider configured")
	var cat:Dictionary=s.visual_catalog();var snap:Dictionary=s.render_snapshot(lat,lon,420,48)
	expect(cat.ok and cat.version==1 and cat.world_seed==str(w.world_seed) and cat.definitions.size()==95,"read-only versioned catalog")
	expect(snap.ok and snap.rows.size()==1 and snap.rows[0].id==id and snap.rows[0].definition_id=="BLD-000001","actual stable projected ID")
	expect(key_set(snap.rows[0])==["condition","definition_id","distance_m","id","labor_progress_bp","orientation_deg","position","status"],"only approved snapshot primitives")
	var rows:Array=c.building_view_rows()
	expect(key_set(rows[0])==["condition","definition_id","height_m","id","lat","lon","orientation_deg","status"],"owner projection excludes receipt/history/materials")
	rows[0].condition=-999;rows[0].id="forged"
	var compact:Array=c.building_visual_definitions()
	var choices:Array=c.building_choice_rows()
	expect(compact.size()==95 and not compact[0].has("stages") and choices==[{"id":id,"definition_id":"BLD-000001","name":c.definition("BLD-000001").name}],"actual compact immutable geometry and selector rows")
	compact[0].mesh_roles.near="forged";choices[0].name="forged"
	expect(c.definition("BLD-000001").mesh_roles.near!="forged" and c.building_choice_rows()[0].name!="forged","compact metadata mutation never escapes into authority")
	cat.definitions[0].mesh_roles.near="forged";snap.rows[0].position[0]=99999
	expect(c.snapshot()==before and p.snapshot()==before_stock,"external projection mutations cannot affect owners")
	expect(s.render_snapshot(lat,lon,420,48).rows[0].id==id and is_zero_approx(s.render_snapshot(lat,lon,420,48).rows[0].position[0]),"fresh isolated projection")
	expect(s.render_snapshot(lat,lon,420,0).rows.is_empty(),"zero cap returns no rows")
	expect(not s.render_snapshot(lat,lon,420,49).ok,"over cap rejected")
	expect(not s.render_snapshot(lat,lon,2001,48).ok,"nonlocal scope rejected")
	expect(not s.render_snapshot(NAN,lon,420,48).ok,"non-finite query rejected")
	var away:Array=w.geodesic(lat,lon,5000,0)
	expect(s.render_snapshot(away[0],away[1],420,48).rows.is_empty(),"real distance filtering")
	var shifted:Array=w.geodesic(lat,lon,25,10);w.set_anchor(shifted[0],shifted[1])
	var new_position:Array=s.render_snapshot(lat,lon,420,48).rows[0].position
	expect(absf(float(new_position[0]))>1 and s.render_snapshot(lat,lon,420,48).rows[0].id==id,"anchor rebase moves view not identity")
	w.set_anchor(lat,lon)
	var view:=Presenter.new();root.add_child(view)
	expect(view.bind(w,c),"legacy bind delegates to provider")
	expect(view.refresh(lat,lon).ok,"real refresh")
	await wait_mesh(view,id,lat,lon)
	var actual:Dictionary=view.view_snapshot()
	expect(actual.meshes.has(id),"actual imported exterior mesh")
	expect(view.inspection_candidates().size()==1 and view.inspection_candidates()[0].id==id and view.inspection_candidates()[0].asset=="BLD-000001","actual renderer has same inspection ID")
	var picked:Array=view.inspection_candidates()
	expect(key_set(picked[0])==["asset","bounds","id","kind","transform"],"pick result contains value types, no owner handles")
	picked[0].id="forged"
	expect(view.inspection_candidates()[0].id==id,"inspection copy isolation")
	var fake:=Provider.new()
	fake.catalog=s.visual_catalog();fake.snapshot=s.render_snapshot(lat,lon,420,48)
	expect(view.bind_source(fake),"independent conforming provider bind")
	expect(view.refresh(lat,lon).ok,"provider without authority methods refreshes")
	await wait_mesh(view,id,lat,lon)
	expect(view.view_snapshot().meshes==actual.meshes,"same exact meshes and transforms across providers")
	var valid:=fake.snapshot.duplicate(true)
	expect(valid.rows[0].labor_progress_bp==0,"real planned work has zero derived progress")
	fake.snapshot.rows[0].erase("labor_progress_bp")
	expect(view.refresh(lat,lon).ok,"older provider may omit optional progress")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].labor_progress_bp=10001
	expect(not view.refresh(lat,lon).ok,"invalid optional progress rejected before display")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].labor_progress_bp=0.5
	expect(not view.refresh(lat,lon).ok,"fractional optional progress rejected")
	fake.snapshot=valid.duplicate(true)
	fake.snapshot.version=2
	expect(not view.refresh(lat,lon).ok and view.view_snapshot().meshes.is_empty(),"foreign schema fails closed")
	fake.snapshot=valid.duplicate(true);fake.snapshot.world_seed="999"
	expect(not view.refresh(lat,lon).ok,"foreign world fails closed")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].position[0]=NAN
	expect(not view.refresh(lat,lon).ok,"nonfinite projected transform rejected")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].definition_id="BLD-999999"
	expect(not view.refresh(lat,lon).ok,"unknown visual ID rejected")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows.append(valid.rows[0])
	expect(not view.refresh(lat,lon).ok,"duplicate stable ID rejected")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].id="../path"
	expect(not view.refresh(lat,lon).ok,"unsafe node ID rejected")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].condition=10001
	expect(not view.refresh(lat,lon).ok,"invalid condition rejected")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].status="cancelled"
	expect(not view.refresh(lat,lon).ok,"cancelled status cannot appear in native view")
	fake.snapshot=valid.duplicate(true)
	for i in 48:fake.snapshot.rows.append(valid.rows[0])
	expect(not view.refresh(lat,lon).ok,"oversized provider result rejected before rendering")
	fake.snapshot=valid.duplicate(true);fake.snapshot.rows[0].distance_m=1000000
	expect(not view.refresh(lat,lon).ok,"out of scope distance rejected")
	fake.snapshot=valid.duplicate(true);fake.catalog.definitions[0].pack_file="../foreign.glb"
	expect(not view.bind_source(fake),"unapproved path rejected at bind")
	fake.catalog=s.visual_catalog();fake.catalog.definitions[0].mesh_roles.near="unapproved"
	expect(not view.bind_source(fake),"unapproved mesh role rejected at bind")
	fake.catalog=s.visual_catalog();fake.catalog.world_seed="-9223372036854775808"
	fake.snapshot=valid.duplicate(true);fake.snapshot.world_seed=fake.catalog.world_seed
	expect(view.bind_source(fake) and view.refresh(lat,lon).ok,"exact signed 64-bit string seed accepted")
	fake.catalog=s.visual_catalog()
	fake.snapshot=valid.duplicate(true)
	# The manifest and incoming snapshot are runtime references, not inventory.
	expect(view.bind_source(fake) and view.refresh(lat,lon).ok,"valid provider survives prior invalid data")
	expect(c.snapshot()==before and p.snapshot()==before_stock,"all render/provider queries preserve authority and stock")
	view.free()
	# Weak refs do not extend owner's lifecycle. Source rejects expired owner.
	c=null
	expect(not s.visual_catalog().ok and not s.render_snapshot(lat,lon,420,48).ok,"expired owner cannot return stale projection")
	print("BUILDING_VIEW_BOUNDARY checks=",checks," failures=",failures," definitions=95 packs=30")
	quit(1 if failures else 0)
