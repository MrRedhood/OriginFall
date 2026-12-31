extends "res://game/tests/verify_city_storage_local_haul.gd"
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const City=preload("res://game/scripts/independent_session.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable catalog")
	world=TileHaulWorld.new()
	var session=City.new();check(session.configure(world),"Current developer session config")
	if not session.ready:quit(1);return
	def_data=session.definitions.duplicate(true)
	var stock=Production.new(catalog);var owner=make(world,stock,0,16)
	var d:Dictionary=owner.definition(Reserve.ID)
	var gate:String=session.construction.research_family(Reserve.ID)
	check(gate==Reserve.GATE,"Exact existing storage research gate "+gate)
	owner.set_research_gates({Reserve.ID:gate})
	check(Reserve.matches(d) and d.era=="Industrial" and not d.has_foundation and d.site_width_m==11 and d.site_depth_m==11,"Exact authored reserve with bounded paid site")
	check(Classifier.building(d,catalog,owner).effects==["owned_storage"],"Only verified manual custody capability")
	check(Classifier.building(owner.definition(Reserve.VISUAL),catalog,owner).status==Classifier.REFERENCE,"Original emergency depot reference preserved")
	check(not Cache.haul_endpoint_supported(Reserve.ID),"No new auto haul or cargo route")
	var supply:=Supply.new(catalog)
	for id in Reserve.RESOURCES:
		check(supply.describe(id,session.construction).source_chain_witness==true,"Existing exact acquisition witness "+id)
	for res in ["limestone","structural_steel_beam","fired_brick","glass_pane"]:
		check(supply.describe(res,session.construction).source_chain_witness==true,"Paid material source witness "+res)
	check(not owner.place(Reserve.ID,0,0,0,["research."+gate],true,"Neolithic").ok,"No premature era admission")
	var original:Dictionary=owner.definition(Reserve.VISUAL)
	check(original.era=="Industrial" and original.site_width_m==16 and original.site_depth_m==13,"Original Industrial plan preserved")
	for i in d.stages.size():
		check(d.stages[i].labor_hours==ceili(float(original.stages[i].labor_hours)*121.0/208.0),"Scaled historical labor "+str(i))
		for res in original.stages[i].materials:check(d.stages[i].materials[res]==ceili(float(original.stages[i].materials[res])*121.0/208.0),"Scaled historical material "+res)
	var forged:=d.duplicate(true);forged.capacity+=1
	check(not Reserve.matches(forged) and Classifier.building(forged,catalog,owner).status==Classifier.REFERENCE,"Reject forged definition capacity")
	check(not owner.place(Reserve.ID,0,0,0,[],true,d.era).ok,"No build without research")
	add_materials(stock,d,"reserve-paid")
	var placed:Dictionary=owner.place(Reserve.ID,0,0,0,["research."+gate],true,d.era)
	check(placed.ok,"Exact researched paid site "+str(placed.get("reason","")))
	if not placed.ok:quit(1);return
	var site:String=placed.instance.id
	check(not owner.local_cache_view(site,0,0,0).ready,"No custody before actual paid build")
	check(owner.set_crew(site,8).ok and advance(owner,25,256,true) and owner.is_operational(site),"All real paid construction stages and labor")
	for i in d.stages.size():check(stock.reservation("build:"+site+":stage:"+str(i)).status=="consumed","Paid stage "+str(i))
	var today:int=owner.current_day()
	check(owner.local_cache_view(site,0,0,today).used==0,"No free stock on completion")
	var lot:=""
	for resource in Reserve.RESOURCES:
		lot=deposit_at(owner,stock,site,resource,25,"reserve-"+resource)
		check(not lot.is_empty(),"Owned exact finite lot "+resource)
	check(owner.local_cache_view(site,0,0,today).used==150,"Only exact paid held stock")
	check(stock.credit_external("hazelnut",150,"fixture:reserve:limit"),"Finite test stock")
	for i in 4:
		var v:Dictionary=owner.local_cache_view(site,0,0,today)
		var r:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":site,"resource_id":"hazelnut","units":25,"serial":v.next_serial},0,0,today)
		check(r.ok,"Finite deposit to capacity "+str(i))
	check(owner.local_cache_view(site,0,0,today).used==250,"Capacity exactly 250")
	var v:Dictionary=owner.local_cache_view(site,0,0,today)
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":site,"resource_id":"hazelnut","units":1,"serial":v.next_serial},0,0,today).ok,"Reject overfill")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":site,"lot_id":lot},180/world.radius,0,today).ok,"Reject distant retrieve")
	var peer=Production.new(catalog);check(peer.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"Exact stock save replay")
	var peer_owner=make(world,peer);peer_owner.set_research_gates({Reserve.ID:gate})
	check(peer_owner.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))) and peer_owner.snapshot()==owner.snapshot(),"Exact held-lot construction restore")
	var last_before:int=stock.available("rainwater")
	check(owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":site,"lot_id":lot},0,0,today).ok and stock.available("rainwater")==last_before+25,"Exact owned lot released without new goods")
	check(stock.audit().valid and peer.audit().valid,"Stock conservation valid")
	v=owner.local_cache_view(site,0,0,today)
	check(stock.credit_external("oak_log",5,"fixture:reserve:reject"),"Unrelated owned fixture stock")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":site,"resource_id":"oak_log","units":1,"serial":v.next_serial},0,0,today).ok,"Reject unrelated actual stock")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":site,"resource_id":"hazelnut","units":26,"serial":v.next_serial},0,0,today).ok,"Reject oversized lot")
	var profile:=Profiles.new(catalog);profile.construction_catalog=session.construction
	check(profile.definition(Reserve.ID).use.contains("Manually reserve") and profile.definition(Reserve.ID).acquire.contains("totaling 167 crew-hours") and profile.related_blueprint_id(Reserve.VISUAL,session.construction)==Reserve.ID,"Actual separate guide and historical related paid shortcut")
	var source:=Source.new()
	check(source.configure(world,session.construction),"Actual read-only building source")
	var presenter:=Presenter.new();root.add_child(presenter)
	check(presenter.bind_source(source),"Actual approved shared material pack")
	var allowed:Dictionary=presenter._allowed.get(Reserve.PACK,{})
	check(allowed.size()==6 and Reserve.TRIANGLES.keys().all(func(role):return allowed.has(Reserve.VISUAL+"_"+role)),"Exactly six original notice/depot nodes allowed")
	var path:="res://game/building_assets/"+Reserve.PACK
	check(FileAccess.get_file_as_bytes(path).size()==Reserve.PACK_BYTES and FileAccess.get_sha256(path)==Reserve.PACK_SHA256,"Exact reused original pack bytes")
	var model=(load(path) as PackedScene).instantiate()
	for lod in Reserve.TRIANGLES:
		var mesh:=model.find_child(Reserve.VISUAL+"_"+lod,true,false) as MeshInstance3D
		check(mesh!=null and mesh.mesh.get_faces().size()/3==int(Reserve.TRIANGLES[lod]),"Actual original imported mesh "+lod)
		if mesh!=null:
			var a:=mesh.mesh.get_aabb();check(absf(a.position.y)<.001 and a.position.x>=-5.5 and a.end.x<=5.5 and a.position.z>=-5.5 and a.end.z<=5.5,"Exact reservation contains original mesh "+lod)
	model.free()
	var deadline:=Time.get_ticks_msec()+15000
	var preview:Mesh=null
	while Time.get_ticks_msec()<deadline:
		preview=presenter.preview_mesh(Reserve.ID)
		if preview!=null:break
		await process_frame
	check(preview!=null and preview.get_faces().size()/3==272,"Actual source-bound R0 placement preview")
	presenter.queue_free();await process_frame
	var old=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	check(Reserve.enabled() and Reserve.matches(d) and Reserve.expand({"records":[]}).records.size()==1 and Cache.supports(Reserve.ID) and Cache.capacity_for(Reserve.ID)==250 and Cache.lot_limit_for(Reserve.ID)==25 and Reserve.eligible(stock,"rainwater"),"Compact V1 uses the same exact bounded custody authority")
	ProjectSettings.set_setting("application/config/v1_content_tier","unknown")
	check(not Reserve.enabled() and not Reserve.matches(d) and Reserve.expand({"records":[]}).records.is_empty() and not Cache.supports(Reserve.ID) and Cache.capacity_for(Reserve.ID)==0 and Cache.lot_limit_for(Reserve.ID)==0 and Cache.label_for(Reserve.ID).is_empty() and not Reserve.eligible(stock,"rainwater"),"Unknown content tier remains fail-closed")
	ProjectSettings.set_setting("application/config/v1_content_tier",old)
	print("MANUAL_RESERVE_DEPOT_QA checks=",tested," failures=",failed," exact_capacity=250 held=",owner.local_cache_view(site,0,0,today).used)
	quit(1 if failed else 0)
