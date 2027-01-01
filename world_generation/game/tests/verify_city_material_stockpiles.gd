extends SceneTree
const Special=preload("res://game/scripts/city_specialized_storage.gd")
const Storage=preload("res://game/scripts/local_basket_storage.gd")
const AuxStores=preload("res://game/scripts/city_storage_catalog.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=20261230
	var radius:=892062058.076
	var anchor_height:=10.0
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"woodland","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":2,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func advance(owner,day:int,budget:int)->bool:
	for i in 100000:
		var progress:Dictionary=owner.advance_calendar(day,budget)
		if not progress.ok:return false
		if not progress.pending:return true
	return false
func issue(owner,id:String,resource:String,units:int,serial:int,point:Array)->Dictionary:
	return owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":serial},point[0],point[1],owner.current_day())
func retrieve(owner,id:String,lot:String,point:Array)->Dictionary:
	return owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot},point[0],point[1],owner.current_day())
func run()->void:
	var audit:=Special.late_summary()
	ck(Special.LATE_IDS.size()==16 and audit.audited==18 and audit.blocked==2 and Special.IDS.size()==23,"actual exact source data")
	for id in ["BLD-001697","PBL-000034"]:
		ck(not Special.has(id) and not Storage.supports(id),"unsupported stock/coldchain/power not faked "+id)
	ck(not Special.has("BLD-001735") and Storage.supports("BLD-001735") and Storage.capacity_for("BLD-001735")==120 and Storage.lot_limit_for("BLD-001735")==24 and AuxStores.aux_resources("BLD-001735")==["coastal_beach_pebble"] and not AuxStores.aux_allows("BLD-001735","coastal_driftwood") and not AuxStores.aux_allows("BLD-001735","cobble"),"Exact separately admitted coastal beach-pebble custody; no stock alias")
	# BLD-000028 retains its historical exterior definition. V2 admits
	# only already-prepared preserved food custody, not a cold chain or
	# a production station; the specialized-storage catalog is unchanged.
	var preserved:="BLD-000028"
	ck(not Special.has(preserved) and Storage.supports(preserved) and Storage.capacity_for(preserved)==250 and Storage.lot_limit_for(preserved)==50,"Exact separately admitted preserved-food custody")
	ck(AuxStores.aux_resources(preserved)==["smoked_meat","dried_fruit","camp_dried_wild_forage"] and not AuxStores.aux_allows(preserved,"salt") and not AuxStores.aux_allows(preserved,"dried_fish") and not AuxStores.aux_allows(preserved,"glacier_ice"),"Only proven prepared goods; no invented salting, fish or ice stock")
	ck(not Special.has("BLD-000732") and Storage.supports("BLD-000732"),"Original powered-energy art remains outside specialized catalog; exact historical dry charcoal custody is now supported separately")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var expanded:=Special.expand_late(base)
	ck(expanded.records.size()==base.records.size()+16 and expanded.compatible_prefix_counts.back()==base.records.size(),"append-only specialized warehouses")
	ck(Special.expand_late(expanded)==expanded,"no duplicate definition")
	for i in base.records.size():ck(expanded.records[i]==base.records[i],"existing construction unchanged")
	var catalog=Catalog.new()
	ck(catalog.valid,"actual production resource catalog")
	var world:=FixtureWorld.new()
	if "--data-only" not in OS.get_cmdline_user_args():
		var session=Session.new()
		ck(session.configure(world),"actual V2 session with all expanded storage")
		var preserved_def:Dictionary=session.construction.definition(preserved)
		var evidence:=Playability.building(preserved_def,catalog,session.construction)
		ck(session.construction.tile_placement_enabled() and AuxStores.aux_matches(preserved_def) and preserved_def.role=="exterior" and preserved_def.capacity==0 and evidence.effects==["owned_storage"] and Playability.executable_recipes(preserved_def,catalog,session.construction).is_empty(),"Actual V2 owner grants finite stock custody only; no production, cooling or power")
		var prior:Dictionary=session.definitions.duplicate(true)
		ck(prior.records.size()>=716 and 691 in prior.compatible_prefix_counts and 707 in prior.compatible_prefix_counts,"actual 691-definition predecessor preserved")
		for i in Special.LATE_IDS.size():ck(prior.records[691+i].id==Special.LATE_IDS[i],"actual append-only material stockpile identity")
		prior.records.resize(691);prior.compatible_prefix_counts=prior.compatible_prefix_counts.filter(func(n):return int(n)<691)
		var old_stock=Production.new(catalog);var new_stock=Production.new(catalog)
		var old_owner=Construction.new();var new_owner=Construction.new()
		ck(old_owner.configure(world,old_stock,prior,0,2) and new_owner.configure(world,new_stock,session.definitions,0,2),"exact predecessor/current owners")
		var old_home:Dictionary=old_owner.place("BLD-000001",0,0,0)
		ck(old_home.ok,"old actual planned structure")
		ck(new_owner.restore(old_owner.snapshot()) and new_owner.get_instance(old_home.instance.id)==old_home.instance,"exact old construction snapshot accepted after addition")
		var old_research:=Research.new();old_research.bind(old_owner,catalog,Session.TECHS)
		var new_research:=Research.new();new_research.bind(new_owner,catalog,Session.TECHS)
		for id in old_research.gates:ck(new_research.gates.get(id)==old_research.gates[id],"preserved predecessor research building gate "+id)
		for id in Special.LATE_IDS:
			var row:=Special.definition(id);var gate:=str(new_research.gates.get(id,""))
			ck((row.era=="Stone Age" and gate.is_empty()) or (not gate.is_empty() and gate.ends_with("_storage")),"actual specialized storage research family "+id)
		var old_research_fixture:Dictionary={"schema":1,"earned":25,"spent":0,"last_day":10,"purchased":{},"legacy":[]}
		ck(old_research.restore(old_research_fixture,10,10,Session.TECHS),"explicit migrated historical points fixture")
		var storage_gate:String=str(old_research.gates.get("BLD-000023",""))
		var chain:Array[String]=[]
		var cursor:=storage_gate
		while not cursor.is_empty() and chain.size()<12:
			chain.push_front(cursor);cursor=str(old_research.nodes[cursor].prior)
		ck(not storage_gate.is_empty() and cursor.is_empty(),"finite genuine predecessor storage research chain")
		for node in chain:
			var purchase:Dictionary=old_research.buy(node,10,10)
			ck(purchase.ok,"predecessor storage family purchase "+node+" "+str(purchase.get("reason")))
		ck(new_research.restore(JSON.parse_string(JSON.stringify(old_research.snapshot())),10,10,Session.TECHS) and new_research.snapshot()==old_research.snapshot(),"historical research purchase/points exact restore after expansion")
	var max_triangles:=0;var complete_count:=0;var lot_count:=0
	for id in Special.LATE_IDS:
		var row:=Special.definition(id);var cap:=Special.capacity(id);var lot:=Special.lot_limit(id)
		ck(not row.is_empty() and row.notes.begins_with("Stockpile/storage function only") and row.role=="storage" and row.capacity==cap and cap>0 and cap<=5000 and lot>0 and lot<=500 and Storage.supports(id) and Storage.capacity_for(id)==cap and Storage.lot_limit_for(id)==lot and Storage.label_for(id)==row.name,"actual storage policy "+id)
		var goods:=Special.storage_resources(id)
		ck(not goods.is_empty(),"specific permitted stock "+id)
		for res in goods:ck(catalog.has_resource(res) and Special.storage_allows(id,res),"verified exact resource "+id+"/"+res)
		ck(not Special.storage_allows(id,"unavailable_fake_stock"),"unknown resource not accepted")
		var mesh:=Special.mesh(id);var pic:=Special.picture(id)
		ck(mesh!=null and pic!=null and pic.get_width()==128,"actual bounded geometry and card")
		if mesh!=null:
			var n:=mesh.surface_get_array_len(0)/3;max_triangles=maxi(max_triangles,n)
			ck(n>0 and n<=200 and mesh.get_aabb().size.x<=float(row.width_m)+.001 and mesh.get_aabb().size.z<=float(row.depth_m)+.001 and absf(mesh.get_aabb().position.y)<.0001,"measured mobile exterior")
		if "--data-only" in OS.get_cmdline_user_args():continue
		var stock=Production.new(catalog);var owner=Construction.new()
		ck(owner.configure(world,stock,expanded,0,16),"actual construction authority "+id)
		if owner.definition(id).is_empty():continue
		var resource:String=goods[0]
		var supplied:=0
		for stage in row.stages:
			for res in stage.materials:ck(stock.credit_external(res,int(stage.materials[res]),"fixture:build:"+str(checks)+":"+res),"finite construction inputs")
		ck(stock.credit_external(resource,cap+lot+1,"fixture:owned_stock"),"owned resource fixture")
		var point:=world.from_global_meters(750000.2,750000.4)
		var placed:Dictionary=owner.place(id,point[0],point[1],0,row.techs,false,row.era)
		ck(placed.ok and placed.instance.tiles.width==ceili(row.site_width_m) and placed.instance.tiles.depth==ceili(row.site_depth_m),"actual snapped specialized storage")
		if not placed.ok:continue
		var inst:String=placed.instance.id
		ck(not issue(owner,inst,resource,1,1,point).ok,"no access before construction")
		ck(owner.set_crew(inst,16).ok,"actual paid crew allocated")
		var target:=0
		for stage in row.stages:target+=ceili(int(stage.labor_hours)/128.0)
		ck(advance(owner,target+1,10000) and owner.is_operational(inst),"actual completed store")
		if not owner.is_operational(inst):continue
		complete_count+=1
		var before:=int(stock.available(resource))
		var deposit:=issue(owner,inst,resource,lot,1,point)
		ck(deposit.ok and stock.available(resource)==before-lot,"actual stock reserved once "+id)
		if not deposit.ok:continue
		lot_count+=1
		ck(not issue(owner,inst,resource,lot,1,point).ok,"stale serial cannot double deposit")
		ck(stock.credit_external("rainwater",2,"fixture:forbidden"),"actual foreign stock present")
		ck(not issue(owner,inst,"rainwater",1,2,point).ok and stock.available("rainwater")==2,"unapproved stock blocked despite ownership")
		var remote_point:=world.geodesic(point[0],point[1],300,0)
		ck(not issue(owner,inst,resource,1,2,remote_point).ok,"distant unauthorized transfer blocked")
		var view:Dictionary=owner.local_cache_view(inst,point[0],point[1],owner.current_day())
		ck(view.ready and view.used==lot and view.capacity==cap and view.lots.size()==1 and view.storage_name==row.name,"actual local escrow view")
		var p2=Production.new(catalog);var restored=Construction.new()
		ck(p2.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and restored.configure(world,p2,expanded,0,16) and restored.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))),"persistent paired storage ledger")
		var v2:Dictionary=restored.local_cache_view(inst,point[0],point[1],owner.current_day())
		ck(v2.get("used",-1)==lot,"exact lot restored")
		ck(retrieve(restored,inst,deposit.receipt,point).ok and int(p2.available(resource))==before,"retrieve exact stock")
		ck(not retrieve(restored,inst,deposit.receipt,point).ok and p2.audit().valid and stock.audit().valid,"no duplicate retrieval and conservation")
		ck(not restored.demolish(inst,[]).ok,"storage ownership prevents destruction")
		if id==Special.LATE_IDS[0]:
			var badstock=Production.new(catalog);var reject=Construction.new()
			ck(badstock.restore(stock.snapshot()) and badstock.credit_external("rainwater",2,"fixture:wrong") and badstock.reserve_inputs({"rainwater":1},"cache:"+inst+":2"),"malicious alternate escrow fixture")
			ck(reject.configure(world,badstock,expanded,0,16) and not reject.restore(owner.snapshot()),"cross-owner restore rejects foreign stored resource")
			var remaining:=cap;var serial:=2
			while remaining>0:
				var amount:=mini(remaining,lot)
				ck(issue(restored,inst,resource,amount,serial,point).ok,"real capacity filled using exact owned lots")
				remaining-=amount;serial+=1
			ck(restored.local_cache_view(inst,point[0],point[1],restored.current_day()).used==cap and not issue(restored,inst,resource,1,serial,point).ok,"capacity overflow rejected at full")
			ck(p2.audit().valid,"full capacity inventory audit")
			var presenter=Presenter.new();root.add_child(presenter)
			ck(presenter.bind(world,restored),"actual presenter binds all specialized storage")
			var shown:Dictionary=presenter.refresh(point[0],point[1],200)
			ck(shown.ok and presenter.view_snapshot().meshes.has(inst) and Art.v1_picture(id)!=null,"actual storage exterior and build card")
			presenter.free()
	print("CITY_MATERIAL_STOCKPILE_QA checks=",checks," failures=",failures," built=",complete_count," reserved=",lot_count," max_triangles=",max_triangles)
	quit(1 if failures else 0)
