extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Minerals=preload("res://game/scripts/city_mineral_haul_catalog.gd")
const Carriers=preload("res://game/scripts/city_haul_catalog.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const ProfilesOwner=preload("res://game/scripts/asset_profiles.gd")
func depot_view(id:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.construction.local_cache_view(id,row.lat,row.lon,day)
func deposit(id:String,resource:String,units:int)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":id,"resource_id":resource,"units":units,"serial":depot_view(id).next_serial},row.lat,row.lon,day)
func retrieve(id:String,lot:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(id)
	return s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":lot},row.lat,row.lon,day)
func haul_cargo(source:String,target:String,lot:String,vehicle:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(source)
	return s.command_haul({"api":1,"action":"haul_request","source":source,"destination":target,"lot_id":lot,"vehicle_id":vehicle,"serial":s.haul.job_serial+1},row.lat,row.lon,day)
func wait_delivery(job:String)->bool:
	for i in 8:
		if s.haul.jobs[job].status=="delivered":return true
		if not step_with_ecology(day+1):return false
	return s.haul.jobs[job].status=="delivered"
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners and controlled dry terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"ore-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water") and s.production.credit_external("rainwater",10000,"fixture:sewer-connected:rain"),"Actual founders and finite QA supplies"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9,1).is_empty(),"Paid housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(90) and s.current_era()=="Medieval","Actual era milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research acceleration only"):quit(1);return
	if not need(buy_gate(Minerals.GATE) and buy_gate(str(s.research.gates[Carriers.TERMINAL])) and seed_bill(Carriers.LOADING,1,"ore-hub") and seed_bill(Minerals.IDS[0],6,"ore-ports"),"Research and exact common construction bill for six sites"):quit(1);return
	var hub:=request(Carriers.LOADING,750100,750110,8)
	if not need(not hub.is_empty(),"Paid original depot"):quit(1);return
	var ids:Dictionary={}
	var profiles:=ProfilesOwner.new(s.catalog);profiles.construction_catalog=s.construction
	profiles.bind_gameplay_scope(w,e,s.production)
	for i in Minerals.IDS.size():
		var def_id:String=Minerals.IDS[i]
		var def:Dictionary=s.construction.definition(def_id)
		var proof:=Play.building(def,s.catalog,s.construction)
		if not need(proof.effects==["owned_storage","local_cargo_transfer"] and s.research.gates[def_id]==Minerals.GATE,"Exact existing research and local effects "+def_id):quit(1);return
		var profile:Dictionary=profiles.definition(def_id)
		if not need(str(profile.get("use","")).contains(Minerals.resource(def_id)) and str(profile.get("use","")).contains("Within 160 m"),"Live profile gives exact cargo and range "+def_id):quit(1);return
		var id:=request(def_id,750118+(i%3)*23,750130+floori(float(i)/3.0)*24,2)
		if not need(not id.is_empty(),"Paid exact mineral site "+def_id):quit(1);return
		ids[def_id]=id
	if not need(step_with_ecology(day+35) and paid(hub),"Actual elapsed construction and consumed hub bill"):quit(1);return
	for def_id in ids:
		var id:String=ids[def_id]
		if not need(paid(id) and s.construction.is_operational(id) and depot_view(id).capacity==Minerals.CAPACITY and depot_view(id).lot_limit==Minerals.LOT,"Exact bill, worker completion and bounded storage "+def_id):quit(1);return
		var resource:String=Minerals.resource(def_id)
		if not need(s.production.credit_external(resource,12,"fixture:mineral-haul:"+def_id),"Explicit finite fixture mineral lot "+resource):quit(1);return
		var before:Dictionary=s.production.snapshot()
		if not need(not deposit(id,"oak_branch",1).ok and s.production.snapshot()==before,"Unrelated cargo refused without stock change "+def_id):quit(1);return
	# Carrier assembly remains at original depot, never at mineral shell.
	var hub_row:Dictionary=s.construction.get_instance(hub)
	for r in Carriers.vehicle(Carriers.SLEDGE).materials:
		if not need(s.production.credit_external(r,int(Carriers.vehicle(Carriers.SLEDGE).materials[r]),"fixture:mineral-haul:carrier:"+r),"Finite carrier supplies"):quit(1);return
	var visible_ids:Array=s.haul_view(hub_row.lat,hub_row.lon,day).endpoints.map(func(row):return row.id)
	if not need(ids.values().all(func(id):return id in visible_ids),"Actual logistics endpoint picker exposes six completed eligible stations"):quit(1);return
	var assembled:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":hub,"type":Carriers.SLEDGE,"serial":1},hub_row.lat,hub_row.lon,day)
	if not need(assembled.ok,"Real paid original carrier"):print(assembled);quit(1);return
	var vehicle:String=assembled.vehicle.id
	if not need(step_with_ecology(day+2) and s.haul.vehicles[vehicle].status=="ready","Named assembly and ready"):quit(1);return
	var saved_guard:Dictionary={}
	for def_id in ids:
		var id:String=ids[def_id];var resource:String=Minerals.resource(def_id)
		var initial:int=s.production.available(resource)
		var stored:=deposit(hub,resource,12)
		if not need(stored.ok and s.production.available(resource)==initial-12,"Paid lot debits exact mineral "+def_id):print(stored);quit(1);return
		var request_out:=haul_cargo(hub,id,stored.receipt,vehicle)
		if not need(request_out.ok and s.haul.jobs[request_out.job.id].status=="queued" and depot_view(id).incoming==12,"A queued exact incoming reservation, no teleport "+def_id):print(request_out);quit(1);return
		if saved_guard.is_empty():
			var pending:=checkpoint()
			var bad:Dictionary=pending.duplicate(true)
			for row in bad.construction.buildings:
				if row.id==id:row.accepted_techs=[]
			if not need(s.load_snapshot(bad).is_empty() and checkpoint()==pending,"Reject queued cargo targeting an unentitled historical shell atomically"):quit(1);return
			var restored:Dictionary=s.load_snapshot(pending)
			if not need(not restored.is_empty(),"Queued transfer loads"):quit(1);return
			e=restored.ecology;saved_guard=pending
			if not need(checkpoint()==pending and s.loose.ecology==e,"Exact queued transfer save/reload and active ecology binding"):quit(1);return
			s.construction.require_site_clearance(_clear)
			s.set_site_async_generation(false)
		if not need(wait_delivery(request_out.job.id) and depot_view(id).used==12,"Named actual mineral haul delivered "+def_id):print(s.haul.jobs[request_out.job.id]);quit(1);return
		var inbound:Dictionary=depot_view(id).lots[0]
		if not need(inbound.resource==resource and inbound.units==12,"Exact delivered custody "+def_id):quit(1);return
		var request_return:=haul_cargo(id,hub,inbound.id,vehicle)
		if not need(request_return.ok and wait_delivery(request_return.job.id),"Real reverse transit "+def_id):print(request_return);quit(1);return
		var returned:Dictionary=depot_view(hub).lots[0]
		if not need(returned.resource==resource and returned.units==12 and retrieve(hub,returned.id).ok and s.production.available(resource)==initial and depot_view(id).used==0,"Full conservation after 2 named transfers and retrieval "+def_id):quit(1);return
		var old:Array=s.construction._records[id].accepted_techs.duplicate()
		s.construction._records[id].accepted_techs=[]
		var denied:bool=s.haul._site(id).is_empty() and not deposit(id,resource,1).ok
		s.construction._records[id].accepted_techs=old
		if not need(denied,"Pre-research historical shell denies custody and haul "+def_id):quit(1);return
	var final:=checkpoint()
	var resumed:Dictionary=s.load_snapshot(final)
	if not need(not resumed.is_empty(),"Final session loads"):quit(1);return
	e=resumed.ecology
	if not need(checkpoint()==final and s.production.audit().valid and s.haul.jobs.size()==12,"Exact final full session replay and conservation"):quit(1);return
	print("MINERAL_HAUL_SESSION_QA checks=",checks," failures=",failures," sites=",ids.size()," routes=",s.haul.jobs.size()," named_work_shifts=",s.haul.worker_history.size()," day=",day)
	quit(int(failures>0))
