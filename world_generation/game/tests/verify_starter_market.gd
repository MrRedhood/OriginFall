extends "res://game/tests/verify_winnowing_yard.gd"
const Starter=preload("res://game/scripts/city_starter_market.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const Cache=preload("res://game/scripts/local_basket_storage.gd")
const AuxStores=preload("res://game/scripts/city_storage_catalog.gd")
const Tailor=preload("res://game/scripts/city_tailor_workshop.gd")

func meshes_market(node:Node,out:Dictionary)->void:
	if node is MeshInstance3D and str(node.name).begins_with(Starter.VISUAL+"_"):out[str(node.name)]=node.mesh
	for child in node.get_children():meshes_market(child,out)

func market_appearance(w,s,inst:String)->bool:
	var raw:PackedScene=load("res://game/building_assets/"+Starter.PACK)
	if not ck(raw!=null,"Original village store GLB staged"):return false
	var scene:=raw.instantiate();var meshes:Dictionary={};meshes_market(scene,meshes)
	var tris:=[316,208,136]
	for i in Starter.GEOMETRY.size():
		var name:String=Starter.VISUAL+"_"+Starter.GEOMETRY[i]
		if not ck(meshes.has(name),"Original exact LOD node "+name):scene.free();return false
		var m:Mesh=meshes[name];var box:=m.get_aabb()
		ck(m.get_faces().size()/3==tris[i] and box.position.x>=-3.5 and box.end.x<=3.5 and box.position.z>=-3 and box.end.z<=3 and absf(box.position.y)<=.001,"Exact triangles and fixed 7×6 reservation")
	scene.free()
	var source:=Source.new()
	if not ck(source.configure(w,s.construction),"Current construction view"):return false
	var entry:Dictionary=source.visual_catalog().definitions.filter(func(r):return r.id==Starter.ID)[0]
	ck(entry.authored_starter_market and entry.pack_file==Starter.PACK and entry.mesh_roles==Starter.ROLES,"Approved real asset bound to new gameplay-only ID")
	var presenter:=Presenter.new();root.add_child(presenter)
	var approved:Dictionary={}
	for role in Starter.GEOMETRY:approved[Starter.VISUAL+"_"+role]=true
	if Cobbler.enabled():
		for role in Cobbler.TRIANGLES:approved[Cobbler.VISUAL+"_"+str(role)]=true
	for id in AuxStores.AUX_AUTHORED_TRIANGLES:
		for role in AuxStores.AUX_AUTHORED_TRIANGLES[id]:approved[id+"_"+str(role)]=true
	for role in Tailor.TRIANGLES:approved[Tailor.ID+"_"+str(role)]=true
	if not ck(presenter.bind_source(source) and presenter._allowed.get(Starter.PACK,{})==approved,"Strict exact market, developer cobbler and three supply-shop node approval"):presenter.queue_free();return false
	var site:Dictionary=s.construction.get_instance(inst);w.set_anchor(site.lat,site.lon)
	for pair in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(site.lat,site.lon,float(pair[0]),0.0)
		var wanted:String=Starter.ID+"_"+str(pair[1]);var timeout:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<timeout:
			presenter.refresh(cam[0],cam[1],420)
			var snap:Dictionary=presenter.view_snapshot()
			if snap.meshes.has(inst) and snap.meshes[inst].mesh==wanted:break
			await process_frame
		ck(presenter.view_snapshot().meshes.get(inst,{}).get("mesh")==wanted,"Actual loaded render LOD "+str(pair[1]))
	ck(presenter.preview_mesh(Starter.ID)!=null and presenter.preview_mesh(Starter.ID).get_faces().size()/3==316,"Actual model placement preview")
	presenter.queue_free();await process_frame;return true

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Ordinary seeded V2 world"):quit(1);return
	s.set_site_async_generation(false)
	var d:Dictionary=s.construction.definition(Starter.ID);var original:Dictionary=s.construction.definition(Starter.VISUAL)
	ck(d==Starter.definition(Starter.ID) and d.site_width_m==7 and d.site_depth_m==6 and d.era=="Stone Age" and original.role=="exterior" and original.era=="Copper Age","New fixed paid plan, historical visual definition unchanged")
	ck(not s.research.gates.has(Starter.ID) and s.research.gates.has(Starter.VISUAL) and Playability.building(d,s.catalog,s.construction).effects==["owned_market_distribution","local_cargo_transfer"],"No starter research gate; original reference remains historical")
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and gather_other_stock(w,s,e) and collect_sources(w,s) and gather_mineral(w,s,"cobble",[43811962,87578895],12),"Actual gathered resources and normal opening stock"):quit(1);return
	var p:=find_site(w,s,Starter.ID,camp,0)
	if not ck(not p.is_empty(),"Actual starter market dry fixed footprint"):quit(1);return
	var wrong:Dictionary=s.command({"api":1,"action":"place","definition_id":Starter.ID,"lat":p[0],"lon":p[1],"accept_conditional":true,"plot_width":10,"plot_depth":10},0)
	ck(not wrong.ok,"Fixed market rejects drag dimensions")
	var r:Dictionary=s.command({"api":1,"action":"place","definition_id":Starter.ID,"lat":p[0],"lon":p[1],"accept_conditional":true},0)
	if not ck(r.ok and s.current_era()=="Stone Age" and s.research.purchased.is_empty() and not s.money.active() and s.command({"api":1,"action":"set_crew","instance_id":r.instance.id,"workers":8},0).ok,"Actually place at beginning without money or research"):quit(1);return
	var inst:String=r.instance.id
	ck(s.construction.local_cache_view(inst,p[0],p[1],0).ready==false,"Unfinished market refuses stock")
	var hearth:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not hearth.is_empty(),"Separate actual paid hearth for thatch"):quit(1);return
	var day:=0
	for i in range(1,10):
		day=i;if not ck(day_to(e,s,day),"Actual named construction day"):quit(1);return
		if s.construction.is_operational(hearth.id):break
	if not ck(s.construction.is_operational(hearth.id),"Actual completed hearth"):quit(1);return
	for i in range(2):
		var j:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth.id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not ck(j.ok,"Actual paid starter thatch"):quit(1);return
		day+=1
		if not ck(day_to(e,s,day) and s.production.job(j.job_id).status=="completed","Elapsed actual named production"):quit(1);return
	while not s.construction.is_operational(inst) and day<18:
		day+=1;if not ck(day_to(e,s,day),"Paid market construction day"):quit(1);return
	if not ck(s.construction.is_operational(inst),"Completed market"):quit(1);return
	for i in d.stages.size():
		var bill:Dictionary=s.production.reservation("build:"+inst+":stage:"+str(i))
		ck(bill.status=="consumed" and d.stages[i].materials.keys().all(func(k):return int(bill.requirements.get(k,0))==int(d.stages[i].materials[k])),"Exact paid bill "+str(i))
	ck(not s.money.active() and s.research.purchased.is_empty(),"No currency or research was unlocked to build")
	var profile:=Profiles.new(s.catalog);profile.construction_catalog=s.construction
	ck(profile.definition(Starter.ID).visual_asset_id==Starter.VISUAL and profile.definition(Starter.VISUAL).name=="Village general store","New plan has exact visual reference, original asset profile untouched")
	if not ck(await market_appearance(w,s,inst),"Actual original art renders at all three LODs"):quit(1);return
	var resource:="river_freshwater"
	if s.production.available(resource)<10:resource="lake_freshwater"
	var before:int=s.production.available(resource)
	if not ck(before>=10,"Actual owned finite water source"):quit(1);return
	var view:Dictionary=s.construction.local_cache_view(inst,p[0],p[1],day)
	ck(view.ready and view.capacity==120 and view.lot_limit==10 and view.used==0 and view.storage_name=="Starter Market","Exact empty bounded store")
	var command:Dictionary={"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":resource,"units":10,"serial":view.next_serial}
	var far:Array=w.geodesic(p[0],p[1],500,0)
	ck(not s.command_local_cache(command,far[0],far[1],day).ok,"Distant transfer denied")
	var dep:Dictionary=s.command_local_cache(command,p[0],p[1],day)
	if not ck(dep.ok and s.production.available(resource)==before-10 and s.production.reservation(dep.receipt).status=="reserved","Exact owned stock held as one existing ledger lot"):quit(1);return
	ck(not s.command_local_cache(command,p[0],p[1],day).ok,"Duplicate deposit denied")
	var saved:=checkpoint(w,s,e,camp);var restored:=s.load_snapshot(saved)
	if not ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==saved,"Exact market custody save/restore"):quit(1);return
	e=restored.ecology
	var retrieve:Dictionary={"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":dep.receipt}
	ck(s.command_local_cache(retrieve,p[0],p[1],day).ok and s.production.available(resource)==before and s.production.reservation(dep.receipt).status=="released","Exact finite release, not new stock")
	ck(not s.command_local_cache(retrieve,p[0],p[1],day).ok,"Duplicate release denied")
	ck(s.production.audit().valid and not s.money.active() and s.production.snapshot().external.keys().all(func(k):return str(k).begins_with("camp:") or str(k).begins_with("gather:") or str(k).begins_with("loose:")),"Conservation, no new stock or money")
	var final:=checkpoint(w,s,e,camp);restored=s.load_snapshot(final)
	ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==final,"Exact released stock full save")
	print("STARTER_MARKET_QA checks=",checks," failures=",failures," day=",day," deposited=10 released=10 state_sha256=",JSON.stringify(final,"",true,true).sha256_text())
	s.close_site_clearance();quit(1 if failures else 0)
