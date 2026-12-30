extends "res://game/tests/verify_construction.gd"
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const Haul=preload("res://game/scripts/city_local_haul.gd")
class HaulWorld extends FixtureWorld:
	var blocked:=false
	func sample(lat:float,_lon:float,_day:int)->Dictionary:
		var middle:=blocked and lat*radius>40 and lat*radius<90
		return {"height":10.0,"water":"river" if middle else "none","soil_moisture":wetness,"biome":4,"climate":{},"travel_cost":1.0,"hazards":[]}
var world:=HaulWorld.new()
var techs:Array=["stone_tools","wood.basic","fiber.prepare"]
func step(owner,haul,workers:Array)->Dictionary:
	var day:int=owner.current_day()+1
	check(advance(owner,day,37,true),"Real synchronized construction/stock day "+str(day))
	var result:Dictionary=haul.advance_day(day,workers)
	check(result.ok,"Actual haul day "+str(day)+" "+str(result.get("reason","")))
	return result
func depot(owner,stock,id:String,offset:float)->String:
	var def:Dictionary=owner.definition(id)
	add_materials(stock,def,"haul"+id)
	var placed:Dictionary=owner.place(id,offset/world.radius,0,owner.current_day(),techs,false,def.era)
	check(placed.ok,"Measured real depot placement "+id)
	if not placed.ok:return ""
	var b:String=placed.instance.id
	check(owner.set_crew(b,2).ok,"Two ordinary construction workers")
	check(advance(owner,owner.current_day()+20,50,true) and owner.is_operational(b),"Completed finite depot "+id)
	return b
func deposit(owner,stock,id:String,resource:String,units:int,tag:String)->String:
	check(stock.credit_external(resource,units,"fixture:haul:"+tag),"Finite "+resource+" stock")
	var view:Dictionary=owner.local_cache_view(id,0,0,owner.current_day())
	var moved:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":view.next_serial},0,0,owner.current_day())
	check(moved.ok,"Actual owned lot deposit")
	return str(moved.get("receipt",""))
func view_lot(owner,id:String,key:String)->Dictionary:
	for row in owner.local_cache_view(id,0,0,owner.current_day()).get("lots",[]):
		if row.id==key:return row
	return {}
func load_peer(owner,stock,haul)->Array:
	var p=Production.new(catalog)
	check(p.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))),"Exact saved inventory and cargo receipts restore")
	var o=make(world,p)
	check(o.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))),"Exact saved physical depots restore")
	var h=Haul.new(world,p,o,o._basket_storage)
	check(h.restore(JSON.parse_string(JSON.stringify(haul.snapshot())),owner.current_day()),"Exact saved haul claims and carrier progress restore")
	return [o,p,h]

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable resource catalog")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	check(def_data.records.size()==base.records.size()+2 and def_data.records.slice(0,base.records.size())==base.records,"Only two authored endpoint additions; old rows unchanged")
	for id in Assets.IDS:
		var d:=Assets.definition(id);var m:=Assets.mesh(id);var t:=Assets.picture(id)
		check(m!=null and m.get_aabb().position.y==0 and m.get_aabb().size.x<=d.site_width_m and m.get_aabb().size.z<=d.site_depth_m,"Grounded bounded measured endpoint mesh")
		check(t!=null and t.get_width()==128 and t.get_height()==128,"Actual bounded endpoint preview")
		check(not Assets.profile(id).is_empty(),"Actual endpoint usage profile")
	for id in Assets.VEHICLES:check(not Assets.vehicle_profile(id).is_empty() and Assets.vehicle(id).r0_triangles>0,"Measured original carrier identity "+id)
	var stock=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0)
	var dst:=depot(owner,stock,Assets.TERMINAL,140)
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var d:int=owner.current_day()
	check(haul.valid and haul.last_day==d,"New empty haul authority starts at completed day")
	check(not haul.assembly_quote(src,Assets.BARROW,0,0,d,techs,"Stone Age").ok,"Age gate denies hand barrow")
	check(not haul.assembly_quote(src,"VEH-000006",0,0,d,techs,"Far Future").ok,"Iron-rimmed handcart not falsely enabled")
	# Verified material receipt, no actual vehicle before willing labor.
	var spec:=Assets.vehicle(Assets.SLEDGE)
	for k in spec.materials:check(stock.credit_external(k,int(spec.materials[k]),"fixture:carrier:sledge:"+k),"Finite sledge material "+k)
	var made:Dictionary=haul.assemble(src,Assets.SLEDGE,0,0,d,1,techs,"Stone Age")
	check(made.ok and made.vehicle.status=="assembling" and stock.reservation("haul:assembly:00000001").status=="reserved","Paid materials escrow; no free carrier")
	check(haul.assemble(src,Assets.SLEDGE,0,0,d,1,techs,"Stone Age").replayed and not haul.assemble(src,Assets.BARROW,0,0,d,1,techs,"Neolithic").ok,"Idempotent assembly and conflicting replay rejection")
	step(owner,haul,[])
	check(haul.vehicles[made.vehicle.id].status=="assembling","No unnamed assembly work")
	step(owner,haul,["porter:1"])
	var vehicle_id:String=made.vehicle.id
	check(haul.vehicles[vehicle_id].status=="ready" and stock.reservation("haul:assembly:00000001").status=="consumed","Actual named labor completes paid carrier")
	check(haul.daily_assignments(owner.current_day()).size()==1 and haul.proof("porter:1",owner.current_day()).action=="assemble","Real named assembly receipt evidence")
	check(haul.advance_day(owner.current_day(),["porter:1"]).replayed and not haul.advance_day(owner.current_day(),["imposter"]).ok,"Idempotent same day; incompatible proof denied")
	var lot:=deposit(owner,stock,src,"river_gravel",12,"stone")
	d=owner.current_day()
	var before_available:int=stock.available("river_gravel")
	check(not haul.haul_quote(src,dst,lot,vehicle_id,0,0,d).is_empty(),"Bounded cargo quote")
	var sent:Dictionary=haul.request(src,dst,lot,vehicle_id,0,0,d,1)
	check(sent.ok and sent.job.status=="queued" and sent.job.progress_m==0 and stock.reservation(lot).status=="reserved" and stock.reservation("haul:cargo:00000001").is_empty(),"Queued load retains original source escrow")
	var blocked_retrieve:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":src,"lot_id":lot},0,0,d)
	check(not blocked_retrieve.ok and view_lot(owner,src,lot).haul_locked and owner.local_cache_view(dst,0,0,d).incoming==12,"Source lot locked and destination capacity reserved")
	check(haul.request(src,dst,lot,vehicle_id,0,0,d,1).replayed and not haul.request(src,dst,lot,vehicle_id,0,0,d,2).ok,"Duplicate queue cannot reserve a second trip")
	var job_id:String=sent.job.id
	step(owner,haul,[])
	check(haul.jobs[job_id].status=="queued" and haul.jobs[job_id].progress_m==0,"No named workers: no dispatch or travel")
	step(owner,haul,["porter:1"])
	check(haul.jobs[job_id].status=="outbound" and haul.jobs[job_id].progress_m==60 and stock.reservation(lot).status=="released" and stock.reservation("haul:cargo:00000001").status=="reserved","First actual shift moves exact lot into transit; not delivered")
	check(owner.local_cache_view(src,0,0,owner.current_day()).incoming==12 and owner.local_cache_view(dst,0,0,owner.current_day()).used==0 and stock.available("river_gravel")==before_available,"Both return and delivery capacity reserved, available inventory unchanged")
	check(stock.audit().valid,"Conservation while goods travel")
	var peers:=load_peer(owner,stock,haul);var peer_owner=peers[0];var peer_stock=peers[1];var peer_haul=peers[2]
	var bad:=haul.snapshot();bad.jobs[job_id].progress_m+=1
	check(not peer_haul.restore(bad,owner.current_day()),"Forged travel distance rejected")
	bad=haul.snapshot();bad.jobs[job_id].units=11
	check(not peer_haul.restore(bad,owner.current_day()),"Forged cargo quantity rejected")
	check(not peer_haul.restore(null,owner.current_day()),"Old no-haul save cannot hide actual cargo receipts")
	check(haul.cancel(job_id,0,0,owner.current_day()).return_required and peer_haul.cancel(job_id,0,0,peer_owner.current_day()).return_required,"Cancellation becomes physical return trip")
	check(haul.jobs[job_id].progress_m==60 and owner.local_cache_view(src,0,0,owner.current_day()).used==0,"No teleport or refund at cancel request")
	step(owner,haul,["porter:1"]);step(peer_owner,peer_haul,["porter:1"])
	check(haul.jobs[job_id].status=="cancelled" and haul.jobs[job_id].progress_m==0 and stock.reservation("haul:cargo:00000001").status=="released" and owner.local_cache_view(src,0,0,owner.current_day()).used==12,"Actual return shift restores source as a new cache receipt")
	check(haul.snapshot()==peer_haul.snapshot() and stock.snapshot()==peer_stock.snapshot(),"Exact restored reverse-trip continuation")
	var returned:String=haul.jobs[job_id].delivery_receipt
	d=owner.current_day()
	check(haul.request(src,dst,returned,vehicle_id,0,0,d,2).ok,"Can forward physically returned lot again")
	var second:="HAUL-00000002"
	step(owner,haul,["porter:2"])
	check(haul.jobs[second].progress_m==60,"Actual repeated outbound trip")
	world.blocked=true
	step(owner,haul,["porter:2"])
	check(haul.jobs[second].progress_m==60 and haul.daily_assignments(owner.current_day()).is_empty(),"Flooded route pauses cargo; unused porter gets no proof")
	world.blocked=false
	step(owner,haul,["porter:2"])
	check(haul.jobs[second].progress_m==120 and owner.local_cache_view(dst,0,0,owner.current_day()).used==0,"Second dry shift still not arrived at measured 140 m")
	step(owner,haul,["porter:2"])
	check(haul.jobs[second].status=="delivered" and haul.vehicles[vehicle_id].location==dst and owner.local_cache_view(dst,0,0,owner.current_day()).used==12 and stock.available("river_gravel")==before_available,"Third shift delivers exact cargo; actual carrier at destination")
	check(not haul.request(src,dst,returned,vehicle_id,0,0,owner.current_day(),3).ok,"Carrier cannot teleport back to previous source")
	check(stock.audit().valid and stock.reservation(returned).status=="released","Transit, cancellation, delivery conserve exact goods")
	peers=load_peer(owner,stock,haul)
	check(peers[2].snapshot()==haul.snapshot(),"Delivered carrier and historical source/destination receipts restore exactly")

	# Hand barrow consumes a distinct real paid bill, takes two assembly
	# shifts, then refuses a one-worker travel offer.
	spec=Assets.vehicle(Assets.BARROW)
	for k in spec.materials:check(stock.credit_external(k,int(spec.materials[k]),"fixture:carrier:barrow:"+k),"Finite barrow material "+k)
	d=owner.current_day();made=haul.assemble(src,Assets.BARROW,0,0,d,2,techs,"Neolithic")
	check(made.ok,"Voluntary paid hand-barrow assembly")
	step(owner,haul,["porter:1"])
	check(haul.vehicles[made.vehicle.id].status=="assembling","Hand barrow requires two assembly days")
	step(owner,haul,["porter:1"])
	check(haul.vehicles[made.vehicle.id].status=="ready","Second actual assembly shift completes")
	lot=deposit(owner,stock,src,"oak_branch",18,"wood")
	d=owner.current_day();check(haul.request(src,dst,lot,made.vehicle.id,0,0,d,3).ok,"Two-porter barrow carries larger owned lot")
	step(owner,haul,["porter:1"])
	check(haul.jobs["HAUL-00000003"].status=="queued","One worker cannot move two-handled barrow")
	check(not haul.advance_day(owner.current_day()+1,["porter:1","porter:1"]).ok,"Duplicate same worker cannot form a crew")
	step(owner,haul,["porter:1","porter:2"])
	check(haul.jobs["HAUL-00000003"].progress_m==80 and haul.daily_assignments(owner.current_day()).size()==2,"Two willing distinct workers complete one travel shift")
	step(owner,haul,["porter:1","porter:2"])
	check(haul.jobs["HAUL-00000003"].status=="delivered","Two actual shifts deliver larger lot")
	check(stock.audit().valid,"All actual cache, assembly and transport transactions conserved")
	peers=load_peer(owner,stock,haul)
	check(peers[2].snapshot()==haul.snapshot(),"All three jobs and both paid carrier identities survive save/load")
	# Historical named work is a verified production/transport fact, not
	# a career label or arbitrary salary entitlement.
	check(haul.lifetime_assignments().size()==12 and haul.history_summary("porter:1").days==7 and haul.history_summary("porter:2").days==5,"Exact twelve actual named shifts and per-person counts")
	var corrupt:=haul.snapshot();corrupt.worker_history.pop_back()
	check(not peers[2].restore(corrupt,owner.current_day()),"Missing historical shift proof rejected")
	corrupt=haul.snapshot();corrupt.worker_history.append(corrupt.worker_history[-1].duplicate(true))
	check(not peers[2].restore(corrupt,owner.current_day()),"Duplicate historical wage/work proof rejected")
	corrupt=haul.snapshot();corrupt.worker_history[0].action="haul cargo"
	check(not peers[2].restore(corrupt,owner.current_day()),"Wrong historical work station/action rejected")
	check(peers[2].snapshot()==haul.snapshot(),"Rejected history data leaves valid live state unchanged")
	# Capacity is a reservation on the real destination, not a UI estimate.
	# The sledge remains at the destination of its preceding trip.
	var gravel_lot:String=haul.jobs["HAUL-00000002"].delivery_receipt
	for i in 6:deposit(owner,stock,src,"river_pebble",24,"fill-"+str(i))
	deposit(owner,stock,src,"river_pebble",4,"fill-tail") # 148/160, 12 slots remain
	d=owner.current_day()
	world.blocked=true
	check(not haul.request(dst,src,gravel_lot,vehicle_id,0,0,d,4).ok,"Blocked route refused before any cargo reservation")
	world.blocked=false
	check(haul.request(dst,src,gravel_lot,vehicle_id,0,0,d,4).ok and owner.local_cache_view(src,0,0,d).incoming==12,"Exactly remaining 12 receive units reserved for queue")
	var free_before:int=stock.available("river_pebble")
	var view:Dictionary=owner.local_cache_view(src,0,0,d)
	check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":src,"resource_id":"river_pebble","units":1,"serial":view.next_serial},0,0,d).ok and stock.available("river_pebble")==free_before,"Queued destination reservation blocks overfill without debit")
	check(haul.cancel("HAUL-00000004",0,0,d).ok and haul.jobs["HAUL-00000004"].status=="cancelled" and stock.reservation(gravel_lot).status=="reserved" and stock.reservation("haul:cargo:00000004").is_empty(),"Undispatched cancel unlocks exact original lot, creates no transit receipt")
	check(owner.local_cache_view(src,0,0,d).incoming==0 and haul.vehicles[vehicle_id].location==dst,"Queued cancel releases incoming slot, equipment remains at actual site")
	check(not stock.relocate_local_cargo("build:"+src+":stage:0","haul:cargo:unauthorized") and stock.audit().valid,"Private cargo relocation cannot move construction escrow")
	peers=load_peer(owner,stock,haul)
	check(peers[2].snapshot()==haul.snapshot(),"Queued-cancel history and real occupied receiving capacities survive restore")
	print("CITY_LOCAL_HAUL_QA checks=",tested," failures=",failed," endpoints=",Assets.IDS.size()," carriers=",Assets.VEHICLES.size()," jobs=",haul.jobs.size()," completed_vehicles=",haul.vehicles.size())
	quit(1 if failed else 0)
