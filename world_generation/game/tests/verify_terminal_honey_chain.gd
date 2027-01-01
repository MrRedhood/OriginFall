extends "res://game/tests/verify_caravan_terminal_trade.gd"
## Ordinary paid terminal, exact imported ingredient, then actually build
## and operate the already registered extraction hut. No bee species/source
## alias; no stock, money, progression or worker fixture grants.
const HONEY:="western_honey_bee_honey"
const HUT:="BLD-000107"
const HONEY_RECIPE:="city_107_sort_western_honey_bee_honey"
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")

func _collect_hut_inputs(peer,e,day:int)->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	var visited:Dictionary={}
	for z in range(800000,1400000,5000):
		for i in 5:
			var bank:float=(i+.5)*float(world.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			if peer.production.available("river_gravel")<7:
				for dx in range(-128,129,16):
					var p:Array=world.from_global_meters(bank+dx,z);var idx:=Loose.source_indices(world,p[0],p[1])
					var src:=Loose.geographic_source(world,idx[0],idx[1])
					if src.get("resource_id")=="river_gravel":
						for take in ceili(float(src.capacity)/10):
							if not peer.gather_loose(src.id,src.lat,src.lon,day).ok:break
							if peer.production.available("river_gravel")>=7:break
			var point:Array=world.from_global_meters(bank+100,z);vw.set_anchor(point[0],point[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+day):
						if visited.has(item.id):continue
						visited[item.id]=true
						if peer.production.available("oak_log")<30 and peer.gathering.bindings.get(item.asset,{}).get("lanes",{}).get("wood","")=="oak_log":
							peer.gather_plant(e,item,"wood",item.lat,item.lon)
						elif peer.production.available("common_reed_culm")<20 and item.asset=="PLT-000171":
							peer.gather_selected_loose(e,item,"common_reed_culm",item.lat,item.lon)
						if peer.production.available("oak_log")>=30 and peer.production.available("common_reed_culm")>=20 and peer.production.available("common_reed_fiber")>=4 and peer.production.available("river_gravel")>=7 and peer.production.available("alluvial_clay")>=2:return true
	return false

func _build_site(peer,id:String,day:int)->Dictionary:
	var camp:Array=peer.camp.point
	for distance in [20,30,40,60,80,100,120]:
		for heading in 24:
			var angle:=float(heading)*TAU/24
			var loc:Array=world.geodesic(camp[0],camp[1],float(distance)*cos(angle),float(distance)*sin(angle))
			var permit:Dictionary=peer.construction.assess(id,loc[0],loc[1],day,peer.current_techs(),peer.current_era())
			if permit.ok:return {"lat":permit.lat,"lon":permit.lon}
	return {}

func verify_expanded_terminal(peer,restored:Dictionary,day:int)->bool:
	var e=restored.ecology
	var site:Dictionary=peer.construction.get_instance(target_id)
	peer.set_site_async_generation(false)
	check(not peer.material_trade_quote(target_id,"buy",HONEY,1,site.lat,site.lon,day).ok,"No Western honey bee honey before actual food research")
	if not _require(peer.command({"api":1,"action":"research_unlock","research_id":"family_1_food"},day).ok,"Spend existing saved research points for exact food processing"):return false
	var supply:=Supply.new(peer.catalog);var sources:Array=supply.source_routes(HONEY)
	check(sources.size()==1 and sources[0].building_ids==[Trade.TERMINAL] and sources[0].purchase_only and sources[0].arrival_required and sources[0].finite_initial_units==10,"Only exact finite external terminal import route, no local apiary")
	for id in ["eastern_honey_bee_honey","giant_honey_bee_honey","stingless_bee_melipona_honey"]:
		check(supply.source_routes(id).is_empty() and not peer.material_trade_quote(target_id,"buy",id,1,site.lat,site.lon,day).ok and peer.production.available(id)==0,"No other unproved bee source or alias "+id)
	var q:Dictionary=peer.material_trade_quote(target_id,"buy",HONEY,10,site.lat,site.lon,day)
	if not _require(q.ok and q.amount==30 and peer.command_material_trade(_trade_command(q),site.lat,site.lon,day).ok and peer.money.public_balance==2 and peer.production.available(HONEY)==10,"Actual sale-earned coin buys exact Western honey bee lot, not a synthetic recipe grant"):return false
	var receipt:=Trade.receipt("buy",3,target_id,q.arrival)
	check(peer.production.snapshot().external[receipt].resource==HONEY and not peer.material_trade_quote(target_id,"buy",HONEY,1,site.lat,site.lon,day).ok,"Exact paid finite stock receipt; no passive restock")
	if not _require(_collect_hut_inputs(peer,e,day),"Actual natural logs, reeds and gravel for extraction hut; no granted construction materials "+str(peer.production.inventory_snapshot())):return false
	var hearth:="BUILD-00000004"
	for i in 2:
		var job:Dictionary=peer.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not _require(job.ok,"Real named reed-thatch handwork "+str(job.get("reason",""))):return false
		for shift in 4:
			if peer.production.job(job.job_id).status=="completed":break
			day+=1
			if not advance(peer,e,day,128):return false
		if not _require(peer.production.job(job.job_id).status=="completed","Actual completed reed thatch batch"):return false
	if not _require(peer.command({"api":1,"action":"research_unlock","research_id":str(peer.research.gates[HUT])},day).ok,"Actual Neolithic industry research authorizes construction (food research authorizes recipe)"):return false
	var point:=_build_site(peer,HUT,day)
	if not _require(not point.is_empty(),"Actual valid drained honey extraction hut site"):return false
	var built:Dictionary=peer.command({"api":1,"action":"place","definition_id":HUT,"lat":point.lat,"lon":point.lon,"accept_conditional":true},day)
	if not _require(built.ok,"Place real researched extraction hut "+str(built.get("reason",""))):return false
	var hut:String=built.instance.id
	if not _require(peer.command({"api":1,"action":"set_crew","instance_id":hut,"workers":12},day).ok,"Authorize normal named construction labor"):return false
	for shift in 7:
		if peer.construction.is_operational(hut):break
		day+=1
		if not advance(peer,e,day,128):return false
	if not _require(peer.construction.is_operational(hut),"Actual paid extraction hut completed "+str(peer.construction.get_instance(hut))):return false
	var definition:Dictionary=peer.construction.definition(HUT)
	for i in definition.stages.size():
		var stage:Dictionary=peer.production.reservation("build:"+hut+":stage:"+str(i))
		check(stage.status=="consumed" and stage.requirements==definition.stages[i].materials,"Actual own material bill "+str(i))
	var before:int=peer.production.available("honey")
	var production:Dictionary=peer.command({"api":1,"action":"start_recipe","instance_id":hut,"recipe_id":HONEY_RECIPE,"workers":2},day)
	if not _require(production.ok,"Actual exact researched Western honey bee sorting recipe "+str(production.get("reason",""))):return false
	check(peer.production.available(HONEY)==0,"Owned ten exact imported units reserved/consumed by real job")
	for shift in 4:
		if peer.production.job(production.job_id).status=="completed":break
		day+=1
		if not advance(peer,e,day,128):return false
	var finished:Dictionary=peer.production.job(production.job_id)
	if not _require(finished.status=="completed" and peer.production.available("honey")==before+8 and peer.production.available(HONEY)==0,"Actual conversion ten exact purchased untreated honey units to eight finished recipe honey units"):return false
	check(peer.production.audit().valid and peer.money.audit().valid and peer.money.public_balance==2 and peer.money.trade_receipts().size()==3,"All actual imported and processed material plus paid construction ledgers conserve; no taxes or gifts")
	var guide:=supply.recipe_source_chain(HONEY_RECIPE,peer.construction,{"flora_revision":world._flora_revision,"city_v2":true})
	check(guide.executable and guide.input_chain_witness,"Actual recipe source chain can now trace exact finite imported ingredient")
	var saved_view:Dictionary=view_for(peer,restored.view,day)
	var path:="user://qa_terminal_honey_chain.json"
	if not _require(not saved_view.is_empty() and peer.save(e,path,saved_view),"Actual completed import+production full game save "+str(peer.save_status)):return false
	var readback=Session.new();readback.configure(world)
	var reload:Dictionary=readback.restore_file(path)
	if not _require(not reload.is_empty() and readback.production.available("honey")==before+8 and readback.money.public_balance==2 and readback.production.job(production.job_id).status=="completed","Ordinary checksummed reload retains finished exact honey and receipts"):return false
	readback.close_site_clearance()
	print("TERMINAL_HONEY_CHAIN_QA checks=",checks," failures=",failures," day=",day," bought=10 processed=8 credits_spent=30 player=2")
	return true
