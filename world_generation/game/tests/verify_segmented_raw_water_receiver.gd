extends "res://game/tests/verify_staffed_water_service.gd"
## Existing finite raw rainwater basin transfer owner. Controlled dry/rainy
## terrain and finite QA materials; no fabricated raw water or free stock.
const Session=preload("res://game/scripts/independent_session.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Tanks=preload("res://game/scripts/city_raw_water_catalog.gd")
const TankOwner=preload("res://game/scripts/city_raw_water_tanks.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
class RainV2 extends RainWorld:
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
func tank_day(owner,service,tanks,day:int)->bool:return _day(owner,service,day) and tanks.advance_day(day).ok
func run()->void:
	var w:=RainV2.new();var session:=Session.new(true)
	check(session.configure(w),"Actual current developer V2 owner")
	if not session.ready:quit(1);return
	catalog=session.catalog;def_data=session.definitions
	var p:=Production.new(catalog);var owner=make(w,p,0,8)
	var research:=Research.new();research.bind(owner,catalog,Session.TECHS)
	var d:Dictionary=owner.definition(Segmented.ID);var old:Dictionary=owner.definition(Segmented.VISUAL)
	check(Segmented.matches(d) and d.era=="Industrial" and owner.research_family(Segmented.ID)==Segmented.GATE and not d.has_foundation,"Exact distinct later reinforced paid receiver")
	check(old.era=="Neolithic" and old.capacity==0 and Classifier.building(old,catalog,owner).status==Classifier.REFERENCE and not Tanks.supports(owner,old),"Historical primitive shell remains reference")
	check(Classifier.building(d,catalog,owner).effects==["raw_water_storage"] and Classifier.executable_recipes(d,catalog,owner).is_empty(),"Only verified existing raw receiver capability")
	var supply:=Supply.new(catalog)
	for r in ["river_gravel","concrete_mix","steel_rebar","rainwater"]:
		check(supply.describe(r,owner).source_chain_witness==true,"Exact existing acquisition witness "+r)
	var forged:=d.duplicate(true);forged.capacity+=1
	check(not Segmented.supported(owner,forged) and Classifier.building(forged,catalog,owner).status==Classifier.REFERENCE,"Forged capacity inadmissible")
	check(TankOwner.manual_reach(Segmented.ID)==160 and TankOwner.manual_reach(Segmented.VISUAL)==0,"Only new supported receiver has actual manual range")
	owner.assign_camp([0.0,-200.0/w.radius])
	var water:=Water.new(w,p,owner);var tanks:=TankOwner.new(w,p,owner,water);owner.set_raw_tanks(tanks)
	check(water.valid and tanks.view("unknown").is_empty() and p.available("rainwater")==0,"No phantom stock or receiver")
	add_materials(p,owner.definition(Water.BASIN_TYPE),"segmented-basin",8)
	add_materials(p,d,"segmented-industrial",8)
	var source:=owner.place(Water.BASIN_TYPE,0,0,0,["stone_tools"],false,"Stone Age")
	var pos:=w.geodesic(0,0,40.0,0.0);var techs:=["research."+Segmented.GATE]
	check(source.ok and not owner.assess(Segmented.ID,pos[0],pos[1],0,[],"Industrial").ok and not owner.assess(Segmented.ID,pos[0],pos[1],0,techs,"Neolithic").ok,"Actual era and research gates")
	var tank:=owner.place(Segmented.ID,pos[0],pos[1],0,techs,false,"Industrial")
	check(tank.ok and tank.instance.tiles.width==3 and tank.instance.tiles.depth==3,"Actual containing snapped 3×3 site")
	if not source.ok or not tank.ok:quit(1);return
	var sid:String=source.instance.id;var tid:String=tank.instance.id
	check(not tanks.transfer(sid,tid,1,0,0,0,1).ok and owner.set_crew(sid,3).ok and owner.set_crew(tid,5).ok,"No unfinished reserve and actual paid crew")
	var day:=0
	while day<30:
		day+=1;check(tank_day(owner,water,tanks,day),"Actual weather and completed-day boundary "+str(day))
		if owner.is_operational(tid) and water.basins.has(sid) and int(water.basins[sid].remaining)>=20:break
	check(owner.is_operational(tid) and water.basins.has(sid) and tanks.view(tid).capacity==20 and tanks.view(tid).stored==0,"Paid complete receiver holds zero free stock")
	for i in d.stages.size():
		check(p.reservation("build:"+tid+":stage:"+str(i)).status=="consumed" and p.reservation("build:"+tid+":stage:"+str(i)).requirements==d.stages[i].materials,"Exact paid stage "+str(i))
	var before:int=p.available("rainwater")
	var q:=tanks.transfer(sid,tid,10,0,0,day,1)
	check(q.ok and tanks.view(tid).in_transit==10 and tanks.view(tid).stored==0 and p.available("rainwater")==before and not tanks.withdraw(q.id,0,0,day).ok,"Actual first collected raw lot held, no early withdrawal")
	if not q.ok:quit(1);return
	check(tanks.transfer(sid,tid,10,0,0,day,1).replayed and not tanks.transfer(sid,tid,9,0,0,day,1).ok,"Exact idempotent replay only")
	day+=1;check(tank_day(owner,water,tanks,day) and tanks.view(tid).stored==10,"First real following day arrival")
	var q2:=tanks.transfer(sid,tid,10,0,0,day,2)
	check(q2.ok and tanks.view(tid).free==0 and not tanks.transfer(sid,tid,1,0,0,day,3).ok,"Second actual whole lot reserves remaining cap, overflow rejected")
	if not q2.ok:quit(1);return
	w.freezing=true;day+=1
	check(tank_day(owner,water,tanks,day) and tanks.view(tid).in_transit==10 and not tanks.access_view(tid,0,0,day).ready,"Frozen receiver retains held stock without withdrawal")
	w.freezing=false;day+=1
	check(tank_day(owner,water,tanks,day) and tanks.view(tid).stored==20 and tanks.access_view(tid,0,0,day).withdrawable_lots==2,"Thaw, exactly two lots and finite cap")
	var view:Dictionary=owner.local_water_view(tid,0,0,day)
	check(view.summary.kind=="raw_water_tank" and view.summary.capacity==20 and view.summary.potable==false and view.lots.size()==2,"Actual selected site reads raw-only owner")
	check(not tanks.withdraw(q.id,0,1000.0/w.radius,day).ok and not owner.demolish(tid,techs).ok and water.summary().conserved and p.audit().valid,"Range, custody demolition guard and conservation")
	var save_p:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()));var save_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot()));var save_w:Dictionary=JSON.parse_string(JSON.stringify(water.snapshot()));var save_t:Dictionary=JSON.parse_string(JSON.stringify(tanks.snapshot()))
	var p2:=Production.new(catalog);var c2=make(w,p2,0,2);var r2:=Research.new();r2.bind(c2,catalog,Session.TECHS);c2.assign_camp([0.0,-200.0/w.radius])
	check(p2.restore(save_p) and c2.restore(save_c),"Exact actual stock/construction restore")
	var water2:=Water.new(w,p2,c2);var tanks2:=TankOwner.new(w,p2,c2,water2);c2.set_raw_tanks(tanks2)
	check(water2.restore(save_w) and tanks2.restore(save_t,day) and tanks2.snapshot()==tanks.snapshot(),"Exact paired raw owner replay")
	var omitted:Dictionary=save_c.duplicate(true)
	for row in omitted.buildings:
		if row.id==tid:row.accepted_techs.erase("research."+Segmented.GATE)
	check(not c2.restore(omitted) and c2.snapshot()==owner.snapshot(),"New alias cannot replay construction without accepted exact gate")
	var bad:Dictionary=save_t.duplicate(true);bad.rows[q.id].definition_id=Segmented.VISUAL
	check(not tanks2.restore(bad,day) and tanks2.snapshot()==tanks.snapshot(),"Historical reference cannot own current transfer")
	check(tanks2.withdraw(q.id,0,0,day).ok and not tanks2.withdraw(q.id,0,0,day).ok and tanks2.withdraw(q2.id,0,0,day).ok and tanks2.view(tid).stored==0 and p2.available("rainwater")==before+20 and p2.available("potable_water")==0 and p2.audit().valid and water2.summary().conserved,"Exact held 20 raw water returned only once; no potable stock")
	var profile:=Profiles.new(catalog);profile.construction_catalog=c2;profile.bind_gameplay_scope(w,null,p2)
	var guide:Dictionary=profile.inspect(Segmented.ID)
	check(guide.gameplay_connection.kind=="build" and guide.construction_requirements.capacity==20 and guide.use.contains("No passive") and guide.acquire.contains("totaling 60 crew-hours") and profile.related_blueprint_id(Segmented.VISUAL,c2)==Segmented.ID,"Actual separate guide and historical related paid plan")
	check(Art.category(d)=="Water" and Art.picture(Segmented.ID)!=null,"Actual Water menu category and bounded preview fallback")
	var vs:=Source.new();check(vs.configure(w,c2),"Actual source-bound view")
	var presenter:=PresenterScript.new();root.add_child(presenter);check(presenter.bind_source(vs),"Strict original shared pack binding")
	var allowed:Dictionary=presenter._allowed.get(Segmented.PACK,{})
	check(allowed.size()==6 and Segmented.TRIANGLES.keys().all(func(role):return allowed.has(Segmented.VISUAL+"_"+role)) and Tanks.TIMBER_TRIANGLES.keys().all(func(role):return allowed.has(Tanks.TIMBER_ID+"_"+role)),"Only exact original timber and segmented nodes allowed")
	var path:="res://game/building_assets/"+Segmented.PACK
	check(FileAccess.get_file_as_bytes(path).size()==Segmented.PACK_BYTES and FileAccess.get_sha256(path)==Segmented.PACK_SHA256,"Exact same staged pack bytes")
	var model=(load(path) as PackedScene).instantiate()
	for lod in Segmented.TRIANGLES:
		var mesh:=model.find_child(Segmented.VISUAL+"_"+lod,true,false) as MeshInstance3D
		check(mesh!=null and mesh.mesh.get_faces().size()/3==int(Segmented.TRIANGLES[lod]),"Actual imported mesh "+lod)
		if mesh!=null:
			var a:=mesh.mesh.get_aabb();check(a.position.y>=0 and a.position.x>=-1.5 and a.end.x<=1.5 and a.position.z>=-1.5 and a.end.z<=1.5,"Measured original contained by 3×3 tile site "+lod)
	model.free()
	var mesh:Mesh=null
	for i in 500:
		mesh=presenter.preview_mesh(Segmented.ID)
		if mesh!=null:break
		await create_timer(.01).timeout
	check(mesh!=null and mesh.get_faces().size()/3==344,"Actual original R0 preview")
	if mesh!=null:
		var visible:Dictionary=presenter.refresh(pos[0],pos[1],50)
		check(visible.ok and presenter.view_snapshot().meshes.has(tid),"Actual built segmented receiver visible in-world")
		var shown:Dictionary=presenter.view_snapshot().meshes.get(tid,{})
		var projected:Array=vs.render_snapshot(pos[0],pos[1],50,48).rows.filter(func(r):return r.id==tid)
		check(not shown.is_empty() and projected.size()==1 and absf(float(shown.position[1])-float(projected[0].position[1])+Segmented.SOURCE_MIN_Y)<.002,"Exact visual-only base correction to owner-approved ground")
	presenter.queue_free();await process_frame
	var old_tier:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	check(not Segmented.matches(d) and Segmented.expand({"records":[]}).records.is_empty() and TankOwner.manual_reach(Segmented.ID)==0 and Tanks.storage_capacity(Segmented.ID)==0 and tanks2.view(tid).is_empty(),"Compact V1 excludes new plan and raw owner")
	check(not TankOwner.new(w,p2,c2,water2).restore(save_t,day),"Compact V1 rejects unsupported prior held custody")
	ProjectSettings.set_setting("application/config/v1_content_tier",old_tier)
	print("SEGMENTED_RAW_RECEIVER_QA checks=",tested," failures=",failed," capacity=20 conserved_raw=20");quit(int(failed>0))
