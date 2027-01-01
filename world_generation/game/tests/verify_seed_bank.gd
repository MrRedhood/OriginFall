extends "res://game/tests/verify_construction.gd"
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const VirtualWorld=preload("res://game/scripts/virtual_world.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
func run()->void:
	root.size=Vector2i(640,320)
	var w:=VirtualWorld.new();var session:=Session.new()
	check(w.configure_virtual(20261230,1500000,0,9) and session.configure(w),"Actual developer V2 world and owner")
	if not session.ready:quit(1);return
	var d:Dictionary=session.construction.definition(SeedBank.ID)
	var old:Dictionary=session.construction.definition(SeedBank.VISUAL)
	check(SeedBank.SEEDS.size()==17 and SeedBank.SEEDS.all(func(id):return Farm.CROPS.has(id) and Farm.CROPS[id].kind=="general" and Farm.CROP_ASSETS.has(id) and Farm.CROPS[id].output!=id),"All exact custody inputs are actual vegetable planting routes, not invented stock")
	var card:=Art.picture(SeedBank.ID) as AtlasTexture
	var exact_card:=Art.exterior(862) as AtlasTexture
	check(Exteriors.cell(SeedBank.VISUAL)==862 and card!=null and exact_card!=null and card.atlas==exact_card.atlas and card.region==exact_card.region,"Exact existing original PBL-000035 gallery artwork")
	check(SeedBank.matches(d) and d.era=="Modern" and session.research.gates[SeedBank.ID]==SeedBank.GATE and int(session.research.nodes[SeedBank.GATE].rank)==8,"Exact Modern alias and existing research family")
	check(old.era=="Neolithic" and old.role=="exterior" and Playability.building(old,session.catalog,session.construction).status=="reference_only","Historical primitive bill remains immutable reference")
	check(Playability.building(d,session.catalog,session.construction).effects==["owned_storage"],"Only actual storage capability")
	var previous:Dictionary=session.definitions.duplicate(true)
	previous.records.resize(2369);previous.compatible_prefix_counts=previous.compatible_prefix_counts.filter(func(n):return int(n)<2369)
	var prior:=JSON.stringify(previous).sha256_text()
	check(session.definitions.records.size()==2370+2+int(preload("res://game/scripts/city_wood_tool_workshop.gd").enabled())+int(preload("res://game/scripts/city_wood_tub_workshop.gd").enabled())+int(preload("res://game/scripts/city_cobbler_workshop.gd").enabled()) and session.definitions.records[2369].id==SeedBank.ID and session.construction._predecessor_definition_ids(prior).size()==2369,"Append-only previous exact catalog prefix")
	print("SEED_BANK_PRIOR ",prior)
	var model_path:="res://game/building_assets/"+SeedBank.PACK
	check(FileAccess.get_sha256(model_path)==SeedBank.PACK_SHA256 and FileAccess.get_file_as_bytes(model_path).size()==SeedBank.PACK_BYTES,"Exact original source bytes")
	var packed:=load(model_path) as PackedScene
	if packed==null:quit(1);return
	var model:=packed.instantiate()
	for role in SeedBank.TRIANGLES:
		var node:=model.find_child(SeedBank.VISUAL+"_"+str(role),true,false) as MeshInstance3D
		check(node!=null and node.mesh.get_faces().size()/3==int(SeedBank.TRIANGLES[role]),"Actual original imported "+role)
		if node!=null:
			var b:=node.mesh.get_aabb()
			check(absf(b.position.y)<.001 and b.position.x>=-7 and b.end.x<=7 and b.position.z>=-5 and b.end.z<=5,"Original mesh fits 14×10 site; original ground "+role)
	check(model.find_child(SeedBank.VISUAL+"_R2",true,false)!=null and SeedBank.ROLES.far=="R2","Exact actual far source tier")
	model.free()
	var stock:=Production.new(session.catalog)
	var owner:=Construction.new()
	check(owner.configure(w,stock,session.definitions,0,8),"Independent real construction and single production ledger")
	var research:=Research.new();research.bind(owner,session.catalog,Session.TECHS)
	check(owner.research_family(SeedBank.ID)==SeedBank.GATE and owner.tile_footprint(SeedBank.ID,0)==Vector2i(14,10) and owner.tile_footprint(SeedBank.ID,90)==Vector2i(10,14),"Exact research and cardinal tiles")
	var chain:Array=[];var gate:=SeedBank.GATE
	while not gate.is_empty():chain.push_front(gate);gate=str(research.nodes[gate].prior)
	check(not research.buy(SeedBank.GATE,8,0).ok,"No skip or unpaid unlock")
	var points:=0
	for id in chain:points+=int(research.nodes[id].cost)
	# QA acceleration of age and point accrual only. Every purchase is real.
	research.earned=points
	for id in chain:check(research.buy(id,8,0).ok,"Actual ordered finite research purchase "+id)
	var techs:Array=research.techs();check(research.points()==0 and "research."+SeedBank.GATE in techs,"Actual spent points and exact entitlement")
	var site:Array=[]
	for z in range(800000,1400000,50000):
		for x in range(100000,1400000,50000):
			var p:Array=w.from_global_meters(x,z)
			var q:Dictionary=owner.assess(SeedBank.ID,p[0],p[1],0,techs,"Modern",90)
			if q.get("ok",false) or q.get("result","")=="conditional":site=p;break
		if not site.is_empty():break
	if site.is_empty():printerr("No eligible site");quit(1);return
	# Exact owned construction commodities are finite QA inputs, not runtime grants.
	# Existing source-route compiler + steel/concrete regression prove acquisition.
	add_materials(stock,d,"seed-bank_paid")
	var before=stock.snapshot()
	check(not owner.place(SeedBank.ID,site[0],site[1],0,techs,true,"Industrial",90).ok and not owner.place(SeedBank.ID,site[0],site[1],0,[],true,"Modern",90).ok,"Reject wrong era and missing research")
	check(stock.snapshot()==before,"Rejected placement unchanged")
	var placed:Dictionary=owner.place(SeedBank.ID,site[0],site[1],0,techs,true,"Modern",90)
	if not placed.ok:printerr("PLACE ",placed);quit(1);return
	var id:String=placed.instance.id
	check(not owner.local_cache_view(id,site[0],site[1],0).get("ready",false),"Incomplete storage no access")
	check(owner.set_crew(id,8).ok and advance(owner,10,240,true) and owner.is_operational(id),"Actual paid 180 crew-hours")
	for i in d.stages.size():check(stock.reservation("build:"+id+":stage:"+str(i)).status=="consumed","Exact stage consumed "+str(i))
	var at:int=owner.current_day()
	var view:Dictionary=owner.local_cache_view(id,site[0],site[1],at)
	check(view.ready and view.capacity==600 and view.lot_limit==50 and view.used==0,"Finite storage empty after construction")
	for item in SeedBank.SEEDS+["carrot","bread_wheat","wheat_flour","oak_log","hazelnut"]:
		var n:=650 if item=="carrot_seed" else 1
		check(stock.credit_external(item,n,"fixture:seed-bank:"+item),"Owned finite QA stock "+item)
		view=owner.local_cache_view(id,site[0],site[1],at)
		check(view.choices.any(func(r):return r.id==item)==SeedBank.eligible(stock,item),"Exact seed-bank allowlist "+item)
	var raw:={"api":1,"action":"cache_deposit","instance_id":id,"resource_id":"wheat_flour","units":1,"serial":view.next_serial}
	check(not owner.transfer_local_cache(raw,site[0],site[1],at).ok,"Flour not a whole seed-bank")
	raw.resource_id="carrot_seed";raw.units=51
	check(not owner.transfer_local_cache(raw,site[0],site[1],at).ok,"Reject over-lot quantity")
	var lots:Array=[]
	for i in 12:
		raw.units=50;raw.serial=owner.local_cache_view(id,site[0],site[1],at).next_serial
		var deposit:Dictionary=owner.transfer_local_cache(raw,site[0],site[1],at)
		check(deposit.ok,"Actual reserved paid seed-bank lot "+str(i));if deposit.ok:lots.append(deposit.receipt)
	view=owner.local_cache_view(id,site[0],site[1],at)
	check(view.used==600 and stock.available("carrot_seed")==50,"Twelve exact 50-unit lots fill finite capacity, leaving 50 in inventory")
	var remote:=w.geodesic(site[0],site[1],200,0)
	var retrieve:={"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lots[0]}
	check(not owner.transfer_local_cache(retrieve,remote[0],remote[1],at).ok,"Remote retrieval denied")
	var later:=Production.new(session.catalog);var restored:=Construction.new()
	check(restored.configure(w,later,session.definitions,0,8) and later.restore(stock.snapshot()) and restored.restore(owner.snapshot()) and restored.snapshot()==owner.snapshot() and later.snapshot()==stock.snapshot(),"Exact real paid storage and reservation reload")
	var bad:=owner.snapshot();bad.catalog_fingerprint=prior
	var rejected:=Construction.new()
	check(rejected.configure(w,later,session.definitions,0,8) and not rejected.restore(bad),"Old prefix cannot impersonate new alias")
	check(restored.transfer_local_cache(retrieve,site[0],site[1],at).ok and later.available("carrot_seed")==100 and not restored.transfer_local_cache(retrieve,site[0],site[1],at).ok,"Exactly one whole-lot return; no duplicate or external receipt")
	var full:=owner.local_cache_view(id,site[0],site[1],at)
	raw.units=50;raw.serial=full.next_serial
	check(not owner.transfer_local_cache(raw,site[0],site[1],at).ok,"Over-capacity deposit denied")
	var source:=Source.new();check(source.configure(w,owner),"Exact real building projection")
	var presenter:=PresenterScript.new();root.add_child(presenter)
	check(presenter.bind(w,owner) and SeedBank.TRIANGLES.keys().all(func(role):return presenter._allowed[SeedBank.PACK].has(SeedBank.VISUAL+"_"+role)) and presenter._allowed[SeedBank.PACK].size()==27 and not presenter._allowed[SeedBank.PACK].has("PBL-000034_R0"),"Only exact new three roles plus prior 24 authorized nodes")
	w.set_anchor(site[0],site[1])
	var preview:Mesh
	for i in 500:
		preview=presenter.preview_mesh(SeedBank.ID)
		if preview!=null:break
		await create_timer(.01).timeout
	check(preview!=null and preview.get_faces().size()/3==140,"Actual lazy authored R0 placement preview")
	check(SeedBank.TRIANGLES.keys().all(func(role):return presenter._cache.get(SeedBank.PACK,{}).has(SeedBank.VISUAL+"_"+role)),"Lazy cache owns exact authorized source nodes")
	for lod in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var cam:Array=w.geodesic(site[0],site[1],float(lod[0]),0)
		var wanted:=SeedBank.ID+"_"+str(lod[1]);var deadline:=Time.get_ticks_msec()+5000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(cam[0],cam[1],420)
			if presenter.view_snapshot().meshes.get(id,{}).get("mesh")==wanted:break
			await process_frame
		var shown:Dictionary=presenter.view_snapshot().meshes.get(id,{})
		check(shown.get("mesh")==wanted,"Actual original in-world "+str(lod))
		var projected:Array=source.render_snapshot(cam[0],cam[1],420,48).rows.filter(func(r):return r.id==id)
		check(not shown.is_empty() and projected.size()==1 and absf(float(shown.position[1])-float(projected[0].position[1]))<.002,"Rendered base correction relative to exact owner-approved ground projection")
	var prof:=Profiles.new(session.catalog);prof.construction_catalog=session.construction
	prof.bind_gameplay_scope(w,null,session.production)
	check(prof.related_blueprint_id(SeedBank.VISUAL,session.construction)==SeedBank.ID and prof.inspect(SeedBank.VISUAL).gameplay_connection.kind=="reference","Original guide remains reference with exact related alias")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:=Session.new()
	check(compact.configure(w) and compact.construction.definition(SeedBank.ID).is_empty() and not Storage.supports(SeedBank.ID) and prof.related_blueprint_id(SeedBank.VISUAL,session.construction).is_empty(),"Compact V1 no gameplay alias, custody, or stale link")
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	print("SEED_BANK_QA checks=",tested," failures=",failed)
	presenter.queue_free();session.close_site_clearance();compact.close_site_clearance();await process_frame;quit(int(failed>0))
