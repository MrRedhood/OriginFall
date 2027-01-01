extends "res://game/tests/verify_construction.gd"
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const VirtualWorld=preload("res://game/scripts/virtual_world.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
func run()->void:
	root.size=Vector2i(640,320)
	var w:=VirtualWorld.new();var session:=Session.new()
	check(w.configure_virtual(20261230,1500000,0,9) and session.configure(w),"Actual developer V2 world and owner")
	if not session.ready:quit(1);return
	var d:Dictionary=session.construction.definition(Grain.ID)
	var old:Dictionary=session.construction.definition(Grain.VISUAL)
	check(Grain.matches(d) and d.era=="Modern" and session.research.gates[Grain.ID]==Grain.GATE and int(session.research.nodes[Grain.GATE].rank)==8,"Exact Modern alias and existing research family")
	check(old.era=="Neolithic" and old.role=="exterior" and session.research.gates[Grain.VISUAL]=="family_1_food" and Playability.building(old,session.catalog,session.construction).status=="reference_only","Historical primitive bill remains immutable reference")
	check(Playability.building(d,session.catalog,session.construction).effects==["owned_storage"],"Only actual storage capability")
	var previous:Dictionary=session.definitions.duplicate(true)
	previous.records.resize(2365);previous.compatible_prefix_counts=previous.compatible_prefix_counts.filter(func(n):return int(n)<2365)
	var prior:=JSON.stringify(previous).sha256_text()
	check(session.definitions.records.size()==2366+2+int(preload("res://game/scripts/city_manual_reserve_depot.gd").enabled())+int(preload("res://game/scripts/city_glass_workshop.gd").enabled())+int(preload("res://game/scripts/city_segmented_raw_tank.gd").enabled())+int(preload("res://game/scripts/city_seed_bank.gd").enabled())+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled()) and session.definitions.records[2365].id==Grain.ID and previous.records.size()==2365 and session.construction._predecessor_definition_ids(prior).size()==2365,"Append-only previous exact catalog prefix")
	print("GRAIN_ELEVATOR_PRIOR ",prior)
	var model_path:="res://game/building_assets/"+Grain.PACK
	check(FileAccess.get_sha256(model_path)==Grain.PACK_SHA256 and FileAccess.get_file_as_bytes(model_path).size()==Grain.PACK_BYTES,"Exact original source bytes")
	var packed:=load(model_path) as PackedScene
	if packed==null:quit(1);return
	var model:=packed.instantiate()
	for role in Grain.TRIANGLES:
		var node:=model.find_child(Grain.VISUAL+"_"+str(role),true,false) as MeshInstance3D
		check(node!=null and node.mesh.get_faces().size()/3==int(Grain.TRIANGLES[role]),"Actual original imported "+role)
		if node!=null:
			var b:=node.mesh.get_aabb()
			check(absf(b.position.y-Grain.SOURCE_MIN_Y)<.001 and b.position.x>=-2 and b.end.x<=2 and b.position.z>=-1.5 and b.end.z<=1.5,"Original mesh fits 4×3 site; explicit render pivot correction "+role)
	check(model.find_child(Grain.VISUAL+"_R2",true,false)==null and Grain.ROLES.far=="R1","No false R2 claim; far uses original R1")
	model.free()
	var stock:=Production.new(session.catalog)
	var owner:=Construction.new()
	check(owner.configure(w,stock,session.definitions,0,8),"Independent real construction and single production ledger")
	var research:=Research.new();research.bind(owner,session.catalog,Session.TECHS)
	check(owner.research_family(Grain.ID)==Grain.GATE and owner.tile_footprint(Grain.ID,0)==Vector2i(4,3) and owner.tile_footprint(Grain.ID,90)==Vector2i(3,4),"Exact research and cardinal tiles")
	var chain:Array=[];var gate:=Grain.GATE
	while not gate.is_empty():chain.push_front(gate);gate=str(research.nodes[gate].prior)
	check(not research.buy(Grain.GATE,8,0).ok,"No skip or unpaid unlock")
	var points:=0
	for id in chain:points+=int(research.nodes[id].cost)
	# QA acceleration of age and point accrual only. Every purchase is real.
	research.earned=points
	for id in chain:check(research.buy(id,8,0).ok,"Actual ordered finite research purchase "+id)
	var techs:Array=research.techs();check(research.points()==0 and "research."+Grain.GATE in techs,"Actual spent points and exact entitlement")
	var site:Array=[]
	for z in range(800000,1400000,50000):
		for x in range(100000,1400000,50000):
			var p:Array=w.from_global_meters(x,z)
			var q:Dictionary=owner.assess(Grain.ID,p[0],p[1],0,techs,"Modern",90)
			if q.get("ok",false) or q.get("result","")=="conditional":site=p;break
		if not site.is_empty():break
	if site.is_empty():printerr("No eligible site");quit(1);return
	# Exact owned construction commodities are finite QA inputs, not runtime grants.
	# Existing source-route compiler + steel/concrete regression prove acquisition.
	add_materials(stock,d,"grain_paid")
	var before=stock.snapshot()
	check(not owner.place(Grain.ID,site[0],site[1],0,techs,true,"Industrial",90).ok and not owner.place(Grain.ID,site[0],site[1],0,[],true,"Modern",90).ok,"Reject wrong era and missing research")
	check(stock.snapshot()==before,"Rejected placement unchanged")
	var placed:Dictionary=owner.place(Grain.ID,site[0],site[1],0,techs,true,"Modern",90)
	if not placed.ok:printerr("PLACE ",placed);quit(1);return
	var id:String=placed.instance.id
	check(not owner.local_cache_view(id,site[0],site[1],0).get("ready",false),"Incomplete storage no access")
	check(owner.set_crew(id,8).ok and advance(owner,10,64,true) and owner.is_operational(id),"Actual paid 48 crew-hours")
	for i in d.stages.size():check(stock.reservation("build:"+id+":stage:"+str(i)).status=="consumed","Exact stage consumed "+str(i))
	var at:int=owner.current_day()
	var view:Dictionary=owner.local_cache_view(id,site[0],site[1],at)
	check(view.ready and view.capacity==96 and view.lot_limit==24 and view.used==0,"Finite storage empty after construction")
	for item in ["bread_wheat","barley","maize","oats","millet","rice","rye","sorghum","wheat_flour","oak_log","hazelnut"]:
		var n:=96 if item=="bread_wheat" else 1
		check(stock.credit_external(item,n,"fixture:grain:"+item),"Owned finite QA stock "+item)
		view=owner.local_cache_view(id,site[0],site[1],at)
		check(view.choices.any(func(r):return r.id==item)==Grain.allows(item),"Exact grain allowlist "+item)
	var raw:={"api":1,"action":"cache_deposit","instance_id":id,"resource_id":"wheat_flour","units":1,"serial":view.next_serial}
	check(not owner.transfer_local_cache(raw,site[0],site[1],at).ok,"Flour not a whole grain")
	raw.resource_id="bread_wheat";raw.units=25
	check(not owner.transfer_local_cache(raw,site[0],site[1],at).ok,"Reject over-lot quantity")
	var lots:Array=[]
	for i in 4:
		raw.units=24;raw.serial=owner.local_cache_view(id,site[0],site[1],at).next_serial
		var deposit:Dictionary=owner.transfer_local_cache(raw,site[0],site[1],at)
		check(deposit.ok,"Actual reserved paid grain lot "+str(i));if deposit.ok:lots.append(deposit.receipt)
	view=owner.local_cache_view(id,site[0],site[1],at)
	check(view.used==96 and stock.available("bread_wheat")==0 and view.choices.is_empty(),"Four exact 24-unit lots exhaust owned stock and capacity")
	var remote:=w.geodesic(site[0],site[1],200,0)
	var retrieve:={"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lots[0]}
	check(not owner.transfer_local_cache(retrieve,remote[0],remote[1],at).ok,"Remote retrieval denied")
	var later:=Production.new(session.catalog);var restored:=Construction.new()
	check(restored.configure(w,later,session.definitions,0,8) and later.restore(stock.snapshot()) and restored.restore(owner.snapshot()) and restored.snapshot()==owner.snapshot() and later.snapshot()==stock.snapshot(),"Exact real paid storage and reservation reload")
	var bad:=owner.snapshot();bad.catalog_fingerprint=prior
	var rejected:=Construction.new()
	check(rejected.configure(w,later,session.definitions,0,8) and not rejected.restore(bad),"Old prefix cannot impersonate new alias")
	check(restored.transfer_local_cache(retrieve,site[0],site[1],at).ok and later.available("bread_wheat")==24 and not restored.transfer_local_cache(retrieve,site[0],site[1],at).ok,"Exactly one whole-lot return; no duplicate or external receipt")
	var source:=Source.new();check(source.configure(w,owner),"Exact real building projection")
	var presenter:=PresenterScript.new();root.add_child(presenter)
	check(presenter.bind(w,owner) and presenter._allowed[Grain.PACK].size()==3 and not presenter._allowed[Grain.PACK].has("INF-000097_used"),"Only exact three existing mesh roles admitted")
	w.set_anchor(site[0],site[1])
	var preview:Mesh
	for i in 500:
		preview=presenter.preview_mesh(Grain.ID)
		if preview!=null:break
		await create_timer(.01).timeout
	check(preview!=null and preview.get_faces().size()/3==564,"Actual lazy authored R0 placement preview")
	check(presenter._cache.get(Grain.PACK,{}).size()==3,"Lazy cache owns only three authorized original nodes")
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R1"]]:
		var cam:Array=w.geodesic(site[0],site[1],float(lod[0]),0)
		var wanted:=Grain.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+5000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted:break
			await process_frame
		var shown:Dictionary=presenter.view_snapshot().meshes.get(id,{})
		check(shown.get("mesh")==wanted,"Actual original in-world "+str(lod))
		var projected:Array=source.render_snapshot(cam[0],cam[1],420,48).rows.filter(func(r):return r.id==id)
		check(not shown.is_empty() and projected.size()==1 and absf(float(shown.position[1])-float(projected[0].position[1])+Grain.SOURCE_MIN_Y)<.002,"Rendered base correction relative to exact owner-approved ground projection")
	var prof:=Profiles.new(session.catalog);prof.construction_catalog=session.construction
	prof.bind_gameplay_scope(w,null,session.production)
	check(prof.related_blueprint_id(Grain.VISUAL,session.construction)==Grain.ID and prof.inspect(Grain.VISUAL).gameplay_connection.kind=="reference","Original guide remains reference with exact related alias")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:=Session.new()
	check(compact.configure(w) and compact.construction.definition(Grain.ID).is_empty() and not Storage.supports(Grain.ID) and prof.related_blueprint_id(Grain.VISUAL,session.construction).is_empty(),"Compact V1 no gameplay alias, custody, or stale link")
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	print("GRAIN_ELEVATOR_QA checks=",tested," failures=",failed)
	presenter.queue_free();session.close_site_clearance();compact.close_site_clearance();await process_frame;quit(int(failed>0))
