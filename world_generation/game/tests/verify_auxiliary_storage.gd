extends "res://game/tests/verify_city_storage_local_haul.gd"
const Aux=preload("res://game/scripts/city_storage_catalog.gd")
const City=preload("res://game/scripts/independent_session.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Actual immutable resource catalog")
	world=TileHaulWorld.new();var session=City.new();check(session.configure(world),"Actual current V2 definitions")
	if not session.ready:quit(1);return
	def_data=session.definitions.duplicate(true)
	var stock=Production.new(catalog);var owner=make(world,stock,0,16)
	var profiles:=Profiles.new(catalog);profiles.construction_catalog=owner
	var sites:Dictionary={};var index:=0
	for id in Aux.AUX_STORES:
		var d:Dictionary=owner.definition(id)
		check(Aux.aux_matches(d) and d.role=="exterior" and Art.category(d)=="Stores" and Classifier.building(d,catalog,owner).effects.has("owned_storage"),"Unchanged exact historical definition and actual Stores grouping "+id)
		if not Aux.aux_matches(d):quit(1);return
		var card:=d.duplicate();card["playability"]="playable";card["survey_only"]=false
		check(Art.category(card)=="Stores" and profiles.definition(id).use.contains("Reserve owned"),"Decorated actual card stays in Stores and asset profile describes real custody "+id)
		var forged:=d.duplicate(true);forged.site_width_m+=1
		check(not Aux.aux_matches(forged) and Classifier.building(forged,catalog,owner).status==Classifier.REFERENCE,"Forged definition cannot advertise operational service "+id)
		for res in Aux.aux_resources(id):check(catalog.has_resource(res),"Exact catalog stock "+id+"/"+res)
		# Original cost, crew and staged construction, not a free storage grant.
		var built:=build_store(owner,stock,id,60.0+80.0*index)
		if built.is_empty():quit(1);return
		sites[id]=built;index+=1
		for i in d.stages.size():check(stock.reservation("build:"+built+":stage:"+str(i)).status=="consumed","Actual historical stage consumed "+id)
		var resource:String=Aux.aux_resources(id)[0];var lot:=deposit_at(owner,stock,built,resource,5,id)
		check(not lot.is_empty(),"Actual finite owned lot "+id)
		var row:Dictionary=owner.get_instance(built);var view:Dictionary=owner.local_cache_view(built,row.lat,row.lon,owner.current_day())
		check(view.ready and view.capacity==Aux.aux_capacity(id) and view.used==5 and view.lots[0].resource==resource,"Exact storage capacity and visible real inventory "+id)
		check(not owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":built,"resource_id":"acorn","units":1,"serial":view.next_serial},row.lat,row.lon,owner.current_day()).ok,"Reject unrelated stock "+id)
		var returned:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":built,"lot_id":lot},row.lat,row.lon,owner.current_day())
		check(returned.ok and stock.audit().valid,"Actual exact owned-lot retrieval and stock audit "+id)
	# Original cold-chain, underwater storage and energy generation references remain blocked.
	for id in ["BLD-001823","BLD-001827","BLD-000734","BLD-000740","BLD-000717"]:
		check(not Aux.aux_has(id) and not Cache.supports(id) and Classifier.building(owner.definition(id),catalog,owner).status==Classifier.REFERENCE,"No false stock, energy or marine operation "+id)
	var hub:String=sites[Aux.AUX_HAUL];var depot_id:=depot(owner,stock,Assets.LOADING,250)
	if depot_id.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var here:Dictionary=owner.get_instance(depot_id);var spec:=Assets.vehicle(Assets.SLEDGE)
	for res in spec.materials:check(stock.credit_external(res,int(spec.materials[res]),"fixture:aux:carrier:"+res),"Actual paid carrier materials")
	var made:Dictionary=haul.assemble(depot_id,Assets.SLEDGE,here.lat,here.lon,owner.current_day(),1,techs,"Stone Age")
	if not made.ok:check(false,"Paid carrier assembly");quit(1);return
	step(owner,haul,["porter:1"])
	var lot:=deposit_at(owner,stock,depot_id,"oak_branch",8,"freight-to-hub")
	var q:=request_at(owner,haul,depot_id,hub,lot,made.vehicle.id)
	check(q.ok,"Actual paid local haul to exact existing freight hub")
	if not q.ok:quit(1);return
	for i in 10:
		step(owner,haul,["porter:1"])
		if str(haul.jobs[q.job.id].status)=="complete":break
	var target:Dictionary=owner.get_instance(hub);var dest:Dictionary=owner.local_cache_view(hub,target.lat,target.lon,owner.current_day())
	check(dest.used==8 and dest.lots[0].resource=="oak_branch" and stock.audit().valid,"Existing named local carrier actually delivered eight owned stock units")
	var peer:=load_peer(owner,stock,haul)
	check(peer[0].snapshot()==owner.snapshot() and peer[1].snapshot()==stock.snapshot() and peer[2].snapshot()==haul.snapshot(),"Unchanged construction catalog and exact local cargo/save replay")
	print("AUXILIARY_STORAGE_QA checks=",tested," failures=",failed," activated_sites=",sites.size()," actual_hub_cargo=",dest.used);quit(1 if failed else 0)
