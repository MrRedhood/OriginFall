extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Receiver=preload("res://game/scripts/city_manual_raw_receivers.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const ProfilesOwner=preload("res://game/scripts/asset_profiles.gd")
const WaterOwner=preload("res://game/scripts/local_water_service.gd")
func send_raw(source:String,destination:String,units:int)->Dictionary:
	var row:Dictionary=s.construction.get_instance(source)
	return s.command_raw_water_tank({"api":1,"action":"raw_tank_transfer","source":source,"destination":destination,"units":units,"serial":s.raw_tanks.serial+1},row.lat,row.lon,day)
func withdraw_raw(transfer:String,dest:String)->Dictionary:
	var row:Dictionary=s.construction.get_instance(dest)
	return s.command_raw_water_tank({"api":1,"action":"raw_tank_withdraw","destination":dest,"transfer_id":transfer},row.lat,row.lon,day)
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Real combined V2 owners on declared rainfall/dry land fixture"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"raw-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water"),"Actual founders and only finite food/water QA stock; raw rainwater not injected"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Paid housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(90) and s.current_era()=="Medieval","Actual era milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA points only"):quit(1);return
	if not need(buy_gate("family_1_water") and buy_gate("family_1_industry") and seed_bill(WaterOwner.BASIN_TYPE,1,"water-basin"),"Exact approved research and original basin bill"):quit(1);return
	var profiles:=ProfilesOwner.new(s.catalog);profiles.construction_catalog=s.construction
	profiles.bind_gameplay_scope(w,e,s.production)
	var source:=request(WaterOwner.BASIN_TYPE,750100,750100,5)
	if not need(not source.is_empty(),"Actual paid rain catchment"):quit(1);return
	var ids:Dictionary={}
	for i in Receiver.IDS.size():
		var def_id:String=Receiver.IDS[i]
		var d:Dictionary=s.construction.definition(def_id)
		var original:=d.duplicate(true);var forged:=d.duplicate(true);forged.site_width_m+=1
		if not need(Receiver.supported(s.construction,d) and not Receiver.supported(s.construction,forged) and s.research.gates[def_id]==Receiver.gate(def_id) and Play.building(d,s.catalog,s.construction).effects==["raw_water_storage"],"Only exact current exterior and original family admitted "+def_id):quit(1);return
		var profile:Dictionary=profiles.inspect(def_id)
		if not need(profile.construction_requirements.capacity==Receiver.capacity(def_id) and profile.construction_requirements.role=="water" and profile.use.contains("existing collected raw rainwater"),"Actual guide exact receiver capacity and no fake water "+def_id):quit(1);return
		if not need(seed_bill(def_id,1,"raw-receiver-"+def_id),"Finite paid receiver materials"):quit(1);return
		var id:=request(def_id,750120+i*25,750124,4)
		if not need(not id.is_empty() and s.construction.definition(def_id)==original,"No historical definition rewrite; paid plan "+def_id):quit(1);return
		ids[def_id]=id
		if not need(not send_raw(source,id,1).ok,"Unbuilt receiver has no custody"):quit(1);return
	if not need(step_with_ecology(day+25) and paid(source) and s.water_service.basins.has(source),"Actual paid basin and captured rain"):quit(1);return
	var first_stock:int=s.production.available("rainwater")
	var transfers:Dictionary={}
	for def_id in ids:
		var id:String=ids[def_id]
		if not need(paid(id) and s.construction.is_operational(id) and s.raw_tanks.view(id).capacity==Receiver.capacity(def_id) and s.raw_tanks.view(id).stored==0,"Actual completed receiver holds zero initial water "+def_id):quit(1);return
		var opening:int=s.water_service.basins[source].remaining
		var q:=send_raw(source,id,10)
		if not need(q.ok and s.water_service.basins[source].remaining==opening-10 and s.raw_tanks.view(id).in_transit==10 and s.production.available("rainwater")==first_stock,"Ten real captured units escrowed and no communal stock minted "+def_id):print(q);quit(1);return
		transfers[id]=q.id
	var pending:=checkpoint()
	var bad:=pending.duplicate(true)
	for row in bad.construction.buildings:
		if row.id==ids[Receiver.IDS[0]]:row.accepted_techs.erase("research."+Receiver.gate(Receiver.IDS[0]))
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==pending,"Forged historical shell cannot hold new raw-water transfer"):quit(1);return
	var loaded:Dictionary=s.load_snapshot(pending)
	if not need(not loaded.is_empty(),"Pending actual raw receiver checkpoint loads"):quit(1);return
	e=loaded.ecology
	if not need(checkpoint()==pending and s.loose.ecology==e,"Exact pending owner roundtrip and ecology binding"):quit(1);return
	w.freezing=true
	if not need(step_with_ecology(day+1),"Actual frozen next-day calendar"):quit(1);return
	for id in transfers:
		if not need(s.raw_tanks.view(id).in_transit==10 and not withdraw_raw(transfers[id],id).ok,"Frozen incoming receiver does not release water"):quit(1);return
	w.freezing=false
	if not need(step_with_ecology(day+1),"Thawed next-day calendar"):quit(1);return
	for id in transfers:
		if not need(s.raw_tanks.view(id).stored==10 and not s.command({"api":1,"action":"demolish","instance_id":id},day).ok,"Actual stored custody and demolition guard"):quit(1);return
		if not need(withdraw_raw(transfers[id],id).ok and not withdraw_raw(transfers[id],id).ok and s.raw_tanks.view(id).stored==0,"Whole raw-water lot released exactly once"):quit(1);return
	if not need(s.production.available("rainwater")==first_stock+20 and s.production.available("potable_water")==0 and s.water_service.summary().conserved and s.production.audit().valid,"Conservation of 20 raw units and no potable water creation"):quit(1);return
	var final:=checkpoint()
	var reloaded:Dictionary=s.load_snapshot(final)
	if not need(not reloaded.is_empty(),"Full receiver checkpoint loads"):quit(1);return
	e=reloaded.ecology
	if not need(checkpoint()==final,"Exact final replay"):quit(1);return
	print("MANUAL_RAW_RECEIVERS_SESSION_QA checks=",checks," failures=",failures," receivers=",ids.size()," transferred_units=20 day=",day)
	quit(int(failures>0))
