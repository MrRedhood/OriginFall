extends "res://game/tests/verify_city_local_haul.gd"
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const Market=preload("res://game/scripts/city_starter_market.gd")
const Cache=preload("res://game/scripts/local_basket_storage.gd")
const HaulPanel=preload("res://game/scripts/city_haul_panel.gd")
class TileHaulWorld extends HaulWorld:
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
func build_store(owner,stock,id:String,offset:float,width:int=0,depth:int=0)->String:
	var d:Dictionary=owner.placement_definition(id,width,depth)
	add_materials(stock,d,"new-haul-"+id+":"+str(offset))
	var placed:Dictionary=owner.place(id,offset/world.radius,0,owner.current_day(),d.techs,true,d.era,0,"standard",width,depth)
	check(placed.ok,"Actual precise new storage placement "+id+" "+str(placed.get("reason","")))
	if not placed.ok:return ""
	var inst:String=placed.instance.id
	check(owner.set_crew(inst,8).ok and advance(owner,owner.current_day()+25,256,true) and owner.is_operational(inst),"Actual paid storage and bounded work "+id)
	return inst
func deposit_at(owner,stock,id:String,resource:String,units:int,tag:String)->String:
	check(stock.credit_external(resource,units,"fixture:new-haul:"+tag),"Explicit owned cargo "+tag)
	var b:Dictionary=owner.get_instance(id)
	var view:Dictionary=owner.local_cache_view(id,b.lat,b.lon,owner.current_day())
	var result:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":view.next_serial},b.lat,b.lon,owner.current_day())
	check(result.ok,"Actual finite local lot "+tag)
	return str(result.get("receipt",""))
func request_at(owner,haul,source:String,dest:String,lot:String,vehicle:String)->Dictionary:
	var site:Dictionary=owner.get_instance(source)
	return haul.request(source,dest,lot,vehicle,site.lat,site.lon,owner.current_day(),haul.job_serial+1)
func set_filter(owner,id:String,allowlist:Variant)->Dictionary:
	var b:Dictionary=owner.get_instance(id)
	return owner.transfer_local_cache({"api":1,"action":"cache_filter","instance_id":id,"allowlist":allowlist},b.lat,b.lon,owner.current_day())
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable resource catalog")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Market.expand(Plots.expand_storage_yard(Stores.expand(Assets.expand(base))))
	world=TileHaulWorld.new()
	var stock=Production.new(catalog);var owner=make(world,stock,0,16)
	var depot_id:=depot(owner,stock,Assets.LOADING,0)
	var yard:=build_store(owner,stock,Plots.STORAGE_YARD,80,2,2)
	var market:=build_store(owner,stock,Market.ID,140)
	var warehouse:=build_store(owner,stock,Stores.ID,210)
	var far_warehouse:=build_store(owner,stock,Stores.ID,450)
	if [depot_id,yard,market,warehouse,far_warehouse].has(""):quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var day:int=owner.current_day()
	var depot_site:Dictionary=owner.get_instance(depot_id)
	var yard_site:Dictionary=owner.get_instance(yard)
	var market_site:Dictionary=owner.get_instance(market)
	var warehouse_site:Dictionary=owner.get_instance(warehouse)
	check(Cache.capacity_for(Plots.STORAGE_YARD,yard_site)==16 and Cache.capacity_for(Stores.ID,warehouse_site)==5000,"Real sized yard and separate fixed warehouse capacities")
	for site in [yard_site,market_site,warehouse_site]:
		check(not haul.assembly_quote(site.id,Assets.SLEDGE,site.lat,site.lon,day,techs,"Classical").ok,"No carrier assembly at ordinary storage")
	var spec:=Assets.vehicle(Assets.SLEDGE)
	for res in spec.materials:check(stock.credit_external(res,int(spec.materials[res]),"fixture:new-haul:carrier:"+res),"Paid carrier bill")
	var made:Dictionary=haul.assemble(depot_id,Assets.SLEDGE,depot_site.lat,depot_site.lon,day,1,techs,"Stone Age")
	check(made.ok,"Original actual depot-only assembly")
	if not made.ok:quit(1);return
	step(owner,haul,["porter:1"])
	var vehicle:String=made.vehicle.id
	var base_lot:=deposit_at(owner,stock,yard,"oak_branch",4,"yard-base")
	var cargo:=deposit_at(owner,stock,depot_id,"oak_branch",12,"depot-cargo")
	var food:=deposit_at(owner,stock,market,"hazelnut",10,"market-ration")
	var before:int=stock.available("oak_branch")
	var endpoints:Array=haul.endpoint_views(depot_site.lat,depot_site.lon,owner.current_day()).map(func(row):return row.id)
	check(depot_id in endpoints and yard in endpoints and market in endpoints and warehouse in endpoints and far_warehouse not in endpoints,"Actual nearby storage endpoints only, far local warehouse excluded")
	# Filter affects future incoming reservations only; existing lots and
	# previously agreed shipments must preserve their custody and return rights.
	var filter_before:Dictionary=stock.snapshot()
	var haul_before:Dictionary=haul.snapshot()
	for invalid in [null,"cobble",["cobble","cobble"],["hazelnut"],["not_a_resource"],[true],["oak_branch","oak_log","willow_branch","willow_twig","dry_firewood","common_reed_fiber","common_reed_culm","cobble","river_pebble"]]:
		check(not set_filter(owner,yard,invalid).ok,"Invalid or unsupported exact allowlist rejected")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_filter","instance_id":yard,"allowlist":["cobble"]},depot_site.lat+1000/world.radius,depot_site.lon,owner.current_day()).ok,"Distant policy edit rejected")
	check(not owner.snapshot().has("storage_filters"),"No policy snapshot overhead when unused")
	check(set_filter(owner,yard,["cobble"]).ok,"Actual open yard configured for cobble")
	var filtered:Dictionary=owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day())
	check(filtered.filter==["cobble"] and filtered.used==4 and filtered.lots[0].id==base_lot,"Former held oak stays accessible despite filter")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":yard,"resource_id":"oak_branch","units":1,"serial":filtered.next_serial},yard_site.lat,yard_site.lon,owner.current_day()).ok,"New deposit rejected by filter")
	var denied:=request_at(owner,haul,depot_id,yard,cargo,vehicle)
	check(not denied.ok and str(denied.reason).contains("filter"),"New haul rejected explicitly by destination filter")
	check(stock.snapshot()==filter_before and haul.snapshot()==haul_before,"Policy edit and rejected deposit and cargo have no ledger mutations")
	check(set_filter(owner,yard,["oak_branch","cobble"]).ok and owner.snapshot().storage_filters.entries[yard]==["cobble","oak_branch"],"Sorted canonical independent allowlist")
	var queued:=request_at(owner,haul,depot_id,yard,cargo,vehicle)
	check(queued.ok and owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).incoming==12,"Actual new dynamic yard receiving slot")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":yard,"resource_id":"oak_branch","units":1,"serial":owner._basket_storage.serial+1},yard_site.lat,yard_site.lon,owner.current_day()).ok,"No overfill despite currently visible 4 held: 12 incoming reserved")
	if not queued.ok:quit(1);return
	check(set_filter(owner,yard,["cobble"]).ok,"Narrow filter after actual committed reservation")
	check(stock.snapshot()==filter_before and owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).incoming==12,"Filter does not cancel or move already committed cargo")
	step(owner,haul,[])
	check(haul.jobs[queued.job.id].status=="queued","No named worker, no cargo dispatch")
	step(owner,haul,["porter:1"])
	check(haul.jobs[queued.job.id].status=="outbound" and haul.jobs[queued.job.id].progress_m==60 and stock.available("oak_branch")==before,"Actual named carrier movement, only cargo escrow")
	var peer:=load_peer(owner,stock,haul)
	check(peer[2].snapshot()==haul.snapshot() and peer[0].local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).incoming==12,"Active dynamic target exact save/restore")
	check(peer[0].snapshot().storage_filters==owner.snapshot().storage_filters,"Exact filter persistence during outbound route")
	for bad in [{"policy":"wrong","entries":{yard:["cobble"]}},{"policy":Cache.FILTER_POLICY,"entries":{"BUILD-99999999":["cobble"]}},{"policy":Cache.FILTER_POLICY,"entries":{yard:[]}},{"policy":Cache.FILTER_POLICY,"entries":{yard:["oak_branch","cobble"]}}]:
		var invalid_filter:Dictionary=owner.snapshot()
		invalid_filter.storage_filters=bad
		check(not peer[0].restore(invalid_filter) and peer[0].snapshot().storage_filters==owner.snapshot().storage_filters,"Invalid persisted policy rejected without changing existing owner")
	var forged:Dictionary=owner.snapshot()
	for row in forged.buildings:
		if row.id==yard:row.plot_width=1
	check(not peer[0].restore(forged),"Forged smaller dynamic capacity rejected by real construction restore")
	step(owner,haul,["porter:1"]);step(peer[0],peer[2],["porter:1"])
	check(haul.jobs[queued.job.id].status=="delivered" and owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).used==16 and stock.snapshot()==peer[1].snapshot(),"Physical delivered yard lot and replay exact")
	check(owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).filter==["cobble"],"Grandfathered delivered cargo remains separate from active future admission policy")
	check(set_filter(owner,yard,[]).ok and not owner.snapshot().has("storage_filters"),"Clear restores default eligibility without serialized empty policy")
	var delivered:String=haul.jobs[queued.job.id].delivery_receipt
	check(not request_at(owner,haul,yard,market,delivered,vehicle).ok,"Market max lot10 rejects unsplit 12")
	check(not request_at(owner,haul,yard,far_warehouse,base_lot,vehicle).ok,"Local-only storage cannot initiate long regional shipment")
	day=owner.current_day()
	var policy:=haul.set_replenishment(yard,market,"oak_branch",4,12,yard_site.lat,yard_site.lon,day)
	check(policy.ok,"Actual yard to starter market replenishment policy")
	check(not haul.set_replenishment(yard,market,"oak_branch",121,12,yard_site.lat,yard_site.lon,day).ok,"Target bounded by actual market capacity")
	check(not haul.set_replenishment(yard,market,"oak_branch",4,17,yard_site.lat,yard_site.lon,day).ok,"Source retained floor bounded by actual yard area")
	check(set_filter(owner,market,["hazelnut"]).ok,"Actual market admits provisions only")
	step(owner,haul,[])
	check(haul.job_serial==1 and haul.view(owner.current_day()).replenishment[0].filter_blocked,"Automatic refill visibly waits while destination filter excludes material")
	check(set_filter(owner,market,[]).ok,"Market admits unrestricted eligible goods again")
	step(owner,haul,[])
	var refill:="HAUL-00000002"
	check(haul.jobs.has(refill) and haul.jobs[refill].status=="queued" and haul.jobs[refill].units==4 and owner._basket_storage.haul_unlocked_units(yard,"oak_branch")==12,"Actual automatic whole lot only, exact retain floor")
	if not haul.jobs.has(refill):quit(1);return
	step(owner,haul,["porter:1"])
	if haul.jobs[refill].status!="delivered":step(owner,haul,["porter:1"])
	check(haul.jobs[refill].status=="delivered" and owner._basket_storage.haul_unlocked_units(market,"oak_branch")==4 and haul.vehicles[vehicle].location==market,"Named physical delivery to starter market")
	check(haul.remove_replenishment(haul._rule_key(yard,market,"oak_branch"),owner.current_day()).ok,"Explicit stop removes future automatic rule without undoing delivered cargo")
	check(not request_at(owner,haul,market,warehouse,food,vehicle).ok and not owner._basket_storage.haul_lot(market,food).is_empty(),"Market ration lot protected and not locked by denied outgoing request")
	day=owner.current_day()
	check(not haul.set_replenishment(market,warehouse,"oak_branch",4,0,market_site.lat,market_site.lon,day).ok,"No automatic outgoing market policy")
	var market_material:String=haul.jobs[refill].delivery_receipt
	var out:=request_at(owner,haul,market,warehouse,market_material,vehicle)
	check(out.ok,"Explicit allowed non-ration material from market to warehouse")
	if not out.ok:quit(1);return
	step(owner,haul,["porter:1"])
	check(haul.jobs[out.job.id].status=="outbound","Actual measured market-warehouse journey in progress")
	check(set_filter(owner,market,["hazelnut"]).ok,"Source incoming policy changes during outbound material cargo")
	check(haul.cancel(out.job.id,market_site.lat,market_site.lon,owner.current_day()).return_required,"Cancel requires physical return")
	var returning:=load_peer(owner,stock,haul)
	step(owner,haul,["porter:1"]);step(returning[0],returning[2],["porter:1"])
	check(haul.jobs[out.job.id].status=="cancelled" and haul.vehicles[vehicle].location==market and stock.snapshot()==returning[1].snapshot(),"Actual physical return and save replay")
	check(returning[0].snapshot().storage_filters==owner.snapshot().storage_filters and owner.local_cache_view(market,market_site.lat,market_site.lon,owner.current_day()).filter==["hazelnut"],"Exact save/replay of return despite source now rejecting incoming material")
	check(set_filter(owner,market,[]).ok,"Clear market filter before next fresh material admission")
	var returned:String=haul.jobs[out.job.id].delivery_receipt
	var next:=request_at(owner,haul,market,warehouse,returned,vehicle)
	check(next.ok,"Requeue returned genuine lot")
	step(owner,haul,["porter:1"]);step(owner,haul,["porter:1"])
	check(haul.jobs[next.job.id].status=="delivered" and owner.local_cache_view(warehouse,warehouse_site.lat,warehouse_site.lon,owner.current_day()).used==4,"Real warehouse delivery")
	var provision:=deposit_at(owner,stock,warehouse,"hazelnut",5,"inbound-market-provision")
	var supply:=request_at(owner,haul,warehouse,market,provision,vehicle)
	check(supply.ok,"Market receives real ration goods from warehouse by paid carrier")
	if not supply.ok:quit(1);return
	step(owner,haul,["porter:1"]);step(owner,haul,["porter:1"])
	check(haul.jobs[supply.job.id].status=="delivered" and owner._basket_storage.haul_unlocked_units(market,"hazelnut")==15,"Incoming provision is ordinary unlocked market custody for existing ration service")
	check(not request_at(owner,haul,market,warehouse,haul.jobs[supply.job.id].delivery_receipt,vehicle).ok,"Delivered market food cannot be hauled away or lock ration lot")
	var back_lot:=deposit_at(owner,stock,market,"oak_branch",4,"back-to-warehouse")
	var back:=request_at(owner,haul,market,warehouse,back_lot,vehicle)
	check(back.ok,"Manual actual material return route without empty teleport")
	if not back.ok:quit(1);return
	step(owner,haul,["porter:1"]);step(owner,haul,["porter:1"])
	check(haul.jobs[back.job.id].status=="delivered","Actual carrier physically returned to warehouse")
	day=owner.current_day()
	check(haul.set_replenishment(warehouse,yard,"oak_branch",16,0,warehouse_site.lat,warehouse_site.lon,day).ok,"Existing warehouse auto policy to exact dynamic yard")
	step(owner,haul,[])
	var last:=haul.job_serial;var last_id:="HAUL-%08d"%last
	check(haul.jobs[last_id].status=="queued" and haul.jobs[last_id].units==4,"Warehouse reserves exact missing yard capacity")
	for i in 3:step(owner,haul,["porter:2"])
	check(haul.jobs[last_id].status=="delivered" and owner.local_cache_view(yard,yard_site.lat,yard_site.lon,owner.current_day()).used==16 and stock.available("oak_branch")==before and stock.audit().valid,"All cargo conserved with actual named work and target full")
	var final:=load_peer(owner,stock,haul)
	check(final[2].snapshot()==haul.snapshot() and final[1].snapshot()==stock.snapshot(),"Complete history policies and original receipts restore exactly")
	# Dense nearby cities must not let dozens of stockyards hide the
	# original depot or force unbounded endpoint presentation.
	var dense_stock=Production.new(catalog);var dense_owner=make(world,dense_stock,0,16)
	var dense_depot:=depot(dense_owner,dense_stock,Assets.LOADING,0)
	var dense_ids:Array[String]=[];var dense_day:int=dense_owner.current_day()
	for i in 30:
		var radius:=40.0 if i<15 else 65.0
		var bearing:=float(i%15)*TAU/15.0
		var spot:Array=world.geodesic(0,0,radius*cos(bearing),radius*sin(bearing))
		var yard_def:=Plots.definition(Plots.STORAGE_YARD,2,2)
		add_materials(dense_stock,yard_def,"dense-yard-"+str(i))
		var plan:Dictionary=dense_owner.place(Plots.STORAGE_YARD,spot[0],spot[1],dense_day,[],true,"Stone Age",0,"standard",2,2)
		check(plan.ok,"Actual dense distinct paid yard "+str(i))
		if not plan.ok:quit(1);return
		dense_ids.append(plan.instance.id)
		if i<15:check(dense_owner.set_crew(plan.instance.id,1).ok,"Bounded dense worker request")
		else:check(dense_owner.set_crew(plan.instance.id,0).ok,"Second batch waits without assigned crew")
	check(advance(dense_owner,dense_day+1,256,true),"First 15 dense yards completed")
	for id in dense_ids.slice(15):check(dense_owner.set_crew(id,1).ok,"Second bounded crew")
	check(advance(dense_owner,dense_day+2,256,true) and dense_ids.all(func(id):return dense_owner.is_operational(id)),"30 real nearby yards complete")
	var unfinished:Dictionary=dense_owner.place(Plots.STORAGE_YARD,30/world.radius,0,dense_day+2,[],true,"Stone Age",0,"standard",2,2)
	check(unfinished.ok,"Planned closer yard exists but is not operational")
	var dense_haul:=Haul.new(world,dense_stock,dense_owner,dense_owner._basket_storage)
	var dense_before:Dictionary=dense_stock.snapshot()
	var dense_endpoints:Array=dense_haul.endpoint_views(0,0,dense_owner.current_day())
	var local_count:=dense_endpoints.filter(func(row):return row.definition_id==Plots.STORAGE_YARD).size()
	check(dense_endpoints.size()==25 and local_count==Haul.MAX_LOCAL_ENDPOINT_VIEWS and dense_endpoints.any(func(row):return row.id==dense_depot),"Exact bounded 24 nearby local storage views preserve original depot")
	check(not dense_endpoints.any(func(row):return row.id==unfinished.instance.id) and dense_stock.snapshot()==dense_before and dense_stock.audit().valid,"Unfinished local site excluded, read-only bounded query")
	var first_id:String=dense_ids[0];var second_id:String=dense_ids[1]
	check(set_filter(dense_owner,first_id,["oak_branch"]).ok and set_filter(dense_owner,second_id,["cobble"]).ok,"Separate physical sites independently specialize")
	var first_site:Dictionary=dense_owner.get_instance(first_id)
	var second_site:Dictionary=dense_owner.get_instance(second_id)
	check(dense_stock.credit_external("oak_branch",3,"fixture:filter:allowed") and dense_stock.credit_external("cobble",3,"fixture:filter:other"),"Finite stock for actual filtered deposits")
	var stock_before:int=dense_stock.available("oak_branch")
	var serial:int=dense_owner._basket_storage.serial+1
	var accepted:Dictionary=dense_owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":first_id,"resource_id":"oak_branch","units":3,"serial":serial},first_site.lat,first_site.lon,dense_owner.current_day())
	check(accepted.ok and dense_stock.available("oak_branch")==stock_before-3,"Allowed new deposit uses ordinary exact owned escrow")
	var rejected:Dictionary=dense_owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":second_id,"resource_id":"oak_branch","units":1,"serial":serial+1},second_site.lat,second_site.lon,dense_owner.current_day())
	check(not rejected.ok and str(rejected.reason).contains("filter"),"Different physical site rejects same resource")
	check(set_filter(dense_owner,first_id,["cobble"]).ok,"Narrow filter while holding disallowed material")
	check(dense_owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":first_id,"lot_id":accepted.receipt},first_site.lat,first_site.lon,dense_owner.current_day()).ok and dense_stock.available("oak_branch")==stock_before and dense_stock.audit().valid,"Disallowed held lot remains exactly retrievable")
	print("CITY_STORAGE_LOCAL_HAUL_QA checks=",tested," failures=",failed," jobs=",haul.job_serial)
	quit(1 if failed else 0)
