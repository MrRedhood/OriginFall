extends "res://game/tests/verify_vegetable_fields_rev11.gd"
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const PRIOR_PATH="res://tests/fixtures/root_cellar_pre_activation.json"

func cellar_deposit(owner,stock,id:String,pos:Array,rid:String,qty:int)->Dictionary:
	var view:Dictionary=owner.local_cache_view(id,pos[0],pos[1],owner.current_day())
	return owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":rid,"units":qty,"serial":view.next_serial},pos[0],pos[1],owner.current_day())

func run()->void:
	var live_world:=VWorld.new()
	check(live_world.configure_virtual(20261230,1500000,0,11),"Actual seeded revision with root crops")
	var live:=Session.new();var eco:=Ecology.new()
	check(live.configure(live_world) and eco.initialize(live_world,Plants.new(live_world.world_seed),null,false) and live.ensure_gathering(eco),"Actual ordinary V2 catalog and gathering owner")
	if not live.ready:quit(1);return
	catalog=live.catalog;def_data=live.definitions
	var d:Dictionary=live.construction.definition(Stores.CELLAR)
	check(Stores.cellar_matches(d) and live.research.gates[Stores.CELLAR]==Stores.CELLAR_GATE,"Exact old paid exterior and original research family")
	check(Classifier.building(d,catalog,live.construction).effects==["owned_storage"],"Specific real storage effect, not preservation or production")
	var profile:=Profiles.new(catalog);profile.construction_catalog=live.construction;profile.bind_gameplay_scope(live_world,eco,live.production)
	check(profile.connection_kind(Stores.CELLAR)=="build" and profile.definition(Stores.CELLAR).use.contains("No temperature preservation"),"Actual profile and no unsupported preservation claim")
	check(FileAccess.get_sha256(PRIOR_PATH)=="d77ca0bcbdc2cebed9368230a587e02c4488a2b2c5b359c6ebd929eeda2c3d36","Pinned real preactivation fixture")
	var prior:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PRIOR_PATH))
	check(prior.definition==JSON.parse_string(JSON.stringify(d,"",true,true)) and int(prior.day)==20 and str(prior.id)=="BUILD-00000001","Actual prior complete reference cellar fixture")
	var prior_world:=FieldWorld.new();var prior_stock=Production.new(catalog)
	check(prior_stock.restore(prior.production),"Exact earlier paid stocks restore")
	var prior_owner=make(prior_world,prior_stock)
	check(prior_owner.restore(prior.construction) and prior_owner.is_operational(prior.id),"Old preactivation paid cellar restores without rewriting definition")
	var prior_view:Dictionary=prior_owner.local_cache_view(prior.id,0,0,20)
	check(prior_view.ready and prior_view.capacity==300 and prior_view.used==0 and prior_view.lot_limit==50 and prior_stock.audit().valid,"Legacy activation creates no fictional root stock or materials")

	# Genuine finite seed discovery through existing wilderness source owner.
	var carrot:Dictionary={}
	for z in 110:
		for x in 110:
			var point:Array=live_world.from_global_meters(1016.0+x*13600+32*(z%7),1016.0+z*13600+32*(x%5))
			var id:=Sites.cell_id(live_world,point[0],point[1]);var candidate:=Sites.definition(live_world,id)
			if candidate.get("resource_id")=="carrot_seed" and Sites.accessible(live_world,candidate.lat,candidate.lon,0):carrot=candidate;break
		if not carrot.is_empty():break
	check(not carrot.is_empty(),"Real finite carrot seed source")
	if carrot.is_empty():quit(1);return
	var collected:Dictionary=live.gather_loose(carrot.id,carrot.lat,carrot.lon,0)
	check(collected.ok and collected.units==carrot.capacity and live.production.available("carrot_seed")==carrot.capacity,"Actual source transfers exact seed quantity")
	if not collected.ok:quit(1);return
	# Explicit fixture copies only the actual discovered seed quantity.
	# Controlled seasonal field and construction owners do the real harvest.
	var world:=VegetableWorld.new();var p=Production.new(catalog);var day:=240
	check(prod_advance(p,day*24,10000),"Actual spring clock")
	var owner=make(world,p,day,2)
	owner.set_research_gates({Stores.CELLAR:Stores.CELLAR_GATE})
	var pos:Array=world.from_global_meters(750000,751000)
	var unlocked:Array=["research."+Stores.CELLAR_GATE]
	check(not owner.place(d.id,pos[0],pos[1],day,[],false,"Neolithic").ok,"Original research gate blocks unresearched cellar")
	add_materials(p,d,"root-cellar")
	var built:Dictionary=owner.place(d.id,pos[0],pos[1],day,unlocked,false,"Neolithic")
	check(built.ok,"Actual paid exact cellar placed")
	if not built.ok:quit(1);return
	var inst:String=built.instance.id;pos=[built.instance.lat,built.instance.lon]
	check(not cellar_deposit(owner,p,inst,pos,"carrot",1).ok,"No custody before construction")
	check(owner.set_crew(inst,2).ok,"Actual bounded construction workers")
	day+=10
	check(advance(owner,day,1000,true) and owner.is_operational(inst),"Actual three paid construction stages")
	for i in d.stages.size():
		var receipt:Dictionary=p.reservation("build:"+inst+":stage:"+str(i))
		check(receipt.status=="consumed" and receipt.requirements==d.stages[i].materials,"Exact unchanged material bill "+str(i))
	var area:int=collected.units
	check(p.credit_external("carrot_seed",area,"fixture:root-cellar:actual-seed-quantity"),"Explicit source-quantity fixture")
	var field:=_field(world,p,owner,"PBL-000115",750100,area,1,day)
	check(not field.is_empty() and owner.set_crew(field,2).ok,"Actual field and construction workers")
	day+=10
	check(advance(owner,day,1000,true) and owner.is_operational(field),"Actual paid field")
	var farm:=Farm.new(world,p,owner)
	check(farm.sow(field,"carrot_seed",day,["wood.basic"],"Neolithic").ok and p.available("carrot_seed")==0,"Real seed consumption")
	var start:=day
	while day<start+500 and not farm.active.is_empty():
		day+=1
		if not _day(owner,farm,day,32):check(false,"Actual crop advance");quit(1);return
		var row:Dictionary=farm.rows.get(farm.active.get(field,""),{})
		if not row.is_empty() and int(row.mature_day)>=0 and int(row.harvest_order_day)<0 and Calendar.season_slot(day) in Farm.CROPS.carrot_seed.harvest:
			check(farm.harvest(field,day).ok,"Mature seasonal carrot harvest")
	var harvested:int=p.available("carrot")
	check(harvested==area*3 and not farm.expected_external_ids().is_empty() and p.audit().valid,"Actual root crop output conserved")
	if harvested<=0:quit(1);return
	check(not cellar_deposit(owner,p,inst,pos,"carrot_seed",1).ok and not cellar_deposit(owner,p,inst,pos,"deer_meat",1).ok and not cellar_deposit(owner,p,inst,pos,"rainwater",1).ok and not cellar_deposit(owner,p,inst,pos,"einkorn_wheat_grain",1).ok,"Reject seeds, meat, water and grain")
	var moved:=cellar_deposit(owner,p,inst,pos,"carrot",harvested)
	check(moved.ok and p.available("carrot")==0 and p.reservation(moved.receipt).requirements=={"carrot":harvested},"Actual harvested roots held once")
	var view:Dictionary=owner.local_cache_view(inst,pos[0],pos[1],day)
	check(view.used==harvested and view.capacity==300 and view.lot_limit==50,"Exact cellar storage view")
	# Explicit added fixture to saturate all six legal lots while proving
	# actual ledger units and lot cap, not fictional production.
	check(p.credit_external("potato",300,"fixture:root-cellar:capacity-test"),"Explicit finite saturation fixture")
	var remaining:=300-harvested
	while remaining>0:
		var amount:=mini(50,remaining)
		var next:=cellar_deposit(owner,p,inst,pos,"potato",amount)
		check(next.ok,"Actual finite lot")
		if not next.ok:quit(1);return
		remaining-=amount
	check(not cellar_deposit(owner,p,inst,pos,"potato",1).ok and not cellar_deposit(owner,p,inst,pos,"potato",51).ok,"No overfill beyond capacity or lot bound")
	var state:Dictionary=owner.snapshot();var stock_state:Dictionary=p.snapshot()
	var restored_stock=Production.new(catalog);check(restored_stock.restore(JSON.parse_string(JSON.stringify(stock_state))),"Actual storage receipt restore")
	var restored=make(world,restored_stock)
	check(restored.restore(JSON.parse_string(JSON.stringify(state))) and restored.local_cache_view(inst,pos[0],pos[1],day).used==300,"Full exact cellar lots restored")
	var returned:Dictionary=restored.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":moved.receipt},pos[0],pos[1],day)
	check(returned.ok and restored_stock.available("carrot")==harvested and restored_stock.audit().valid,"Retrieve actual harvested roots once")

	# Original already staged GLB; all three actual meshes and exact
	# presentation approvals, no extra source packs or fabricated art.
	var packed:PackedScene=load("res://game/building_assets/"+Stores.PACK)
	check(packed!=null,"Existing exact storage pack")
	if packed==null:quit(1);return
	var node:=packed.instantiate();var meshes:Dictionary={};collect_meshes(node,meshes)
	for role in Stores.CELLAR_TRIANGLES:
		var name:String=Stores.CELLAR+"_"+role
		check(meshes.has(name),"Original exact cellar LOD "+role)
		if not meshes.has(name):continue
		var mesh:Mesh=meshes[name];var aabb:=mesh.get_aabb()
		check(mesh.get_faces().size()/3==Stores.CELLAR_TRIANGLES[role] and aabb.size.x<=5.0 and aabb.size.z<=4.0 and aabb.position.y>=-.03 and aabb.end.y<2.0,"Measured original low-poly subgrade cellar fits preserved site")
	node.free()
	var source:=Source.new()
	check(source.configure(world,restored),"Actual view source")
	var entry:Dictionary=source.visual_catalog().definitions.filter(func(r):return r.id==Stores.CELLAR)[0]
	check(entry.authored_root_cellar and entry.pack_file==Stores.PACK and entry.mesh_roles==Stores.CELLAR_ROLES,"Strict existing original mesh binding")
	var presenter:=PresenterScript.new();root.add_child(presenter)
	check(presenter.bind_source(source),"Existing pack plus exact new cellar-only allowlist")
	check(presenter._allowed[Stores.PACK].has(Stores.CELLAR+"_R0") and not presenter._allowed[Stores.PACK].has("BLD-000028_R0"),"Only exact approved original cellar nodes; other unapproved stores remain excluded")
	for pair in [[0.0,"R0"],[150.0,"R1"],[380.0,"R2"]]:
		var camera:Array=world.geodesic(pos[0],pos[1],float(pair[0]),0.0)
		var expected:String=Stores.CELLAR+"_"+pair[1];var deadline:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<deadline:
			presenter.refresh(camera[0],camera[1],420)
			var shown:Dictionary=presenter.view_snapshot().meshes
			if shown.has(inst) and shown[inst].mesh==expected:break
			await process_frame
		var shown:Dictionary=presenter.view_snapshot().meshes
		check(shown.has(inst) and shown[inst].mesh==expected,"Actual displayed authored root cellar "+pair[1])
	check(presenter.preview_mesh(Stores.CELLAR)!=null and presenter.preview_mesh(Stores.CELLAR).get_faces().size()/3==344,"Actual authored R0 build preview")
	presenter.queue_free();await process_frame
	print("CITY_ROOT_CELLAR_QA checks=",tested," failures=",failed," harvested=",harvested)
	quit(1 if failed else 0)
