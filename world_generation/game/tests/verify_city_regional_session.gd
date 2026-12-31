extends "res://game/tests/verify_city_legacy_migrations.gd"
## A genuine historical save, real wilderness stock, normal session commands,
## the actual checksummed file writer and ordinary (non-fixture) reader.
const Loose=preload("res://game/scripts/loose_sources.gd")
const Route=preload("res://game/scripts/city_regional_route.gd")
const Assets=preload("res://game/scripts/city_haul_catalog.gd")
const SAVE_PATH="user://qa_regional_full_session.json"
var world
var session
var ecology
var view:Dictionary={}
var source_site:Dictionary={}
var target_site:Dictionary={}
var seen:Dictionary={}
var gather_checks:=0
var source_id:=""
var target_id:=""

func _require(ok:bool,label:String)->bool:
	check(ok,label)
	if not ok:printerr("BLOCKER ",label)
	return ok

func _supply_ready()->bool:
	return session.production.available("oak_branch")>=210 and session.production.available("willow_twig")>=48 and session.production.available("common_reed_fiber")>=60 and session.production.available("river_pebble")>=55 and session.survival.ration_food_available()>=540 and _water()>=540
func _water()->int:
	var ans:=0
	for id in session.survival._water_ids:ans+=session.production.available(id)
	return ans
func _day()->int:return session.construction.current_day()
func _gather_source(d:Dictionary):
	if d.is_empty() or seen.has(d.id):return
	seen[d.id]=true
	var resource:String=d.resource_id
	if (resource=="river_pebble" and session.production.available(resource)<55) or (resource in ["river_freshwater","lake_freshwater"] and _water()<540):
		for i in ceili(float(d.capacity)/10.0):
			var r:Dictionary=session.gather_loose(d.id,d.lat,d.lon,_day())
			if not r.ok:break
			gather_checks+=1

func _materials()->bool:
	var phase:=float(posmod(world.world_seed,1000003))*TAU/1000003.0
	var vw=world.render_snapshot()
	# Real named tree litter and precise finite river surface stock.
	# Sample deterministic river neighbourhoods; natural sources are
	# verified by normal gather API, not inserted into production directly.
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(world.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=world.from_global_meters(bank+dx,z)
				var ix:=Loose.source_indices(world,p[0],p[1])
				var d:=Loose.geographic_source(world,ix[0],ix[1])
				_gather_source(d)
			var dry:Array=world.from_global_meters(bank+100,z)
			if session.production.available("oak_branch")<210 or session.production.available("willow_twig")<48 or session.production.available("common_reed_fiber")<60 or session.survival.ration_food_available()<540:
				vw.set_anchor(dry[0],dry[1])
				for x in range(-1,2):
					for zz in range(-1,2):
						for item in vw.natural_instances(Vector2i(x,zz),180):
							if seen.has(item.id):continue
							var res:=""
							if item.asset=="PLT-000026" and session.production.available("oak_branch")<210:res="oak_branch"
							elif item.asset=="PLT-000055" and session.production.available("willow_twig")<48:res="willow_twig"
							elif item.asset=="PLT-000171" and session.production.available("common_reed_fiber")<60:res="common_reed_fiber"
							if not res.is_empty():
								var r:Dictionary=session.gather_selected_loose(ecology,item,res,item.lat,item.lon)
								if r.ok:gather_checks+=1;seen[item.id]=true
							elif session.survival.ration_food_available()<540 and session.gathering.bindings.has(item.asset):
								var binding:Dictionary=session.gathering.bindings[item.asset]
								if not binding.get("lanes",{}).get("edible","") in session.survival._food_ids:continue
								var r:Dictionary=session.gather_plant(ecology,item,"edible",item.lat,item.lon)
								if r.ok:gather_checks+=1;seen[item.id]=true
			if _supply_ready():return true
		if z%100000==0:print("SUPPLY ",z," ",session.production.inventory_snapshot()," food=",session.survival.ration_food_available()," water=",_water())
	return _supply_ready()

func _find_sites()->bool:
	# Both site assessments include the real spatial obstruction validator.
	# Search bounded 12km transects between separate 10km regions.
	for z in [101000,301000,651000,801000,1001000,1201000]:
		for x in range(100000,1400000,100000):
			for offset in [0,64,128,256]:
				var a:Array=world.from_global_meters(x-6000.0,z+offset)
				var b:Array=world.from_global_meters(x+6000.0,z+offset)
				var aa:Dictionary=session.construction.assess(Assets.LOADING,a[0],a[1],_day(),session.current_techs(),session.current_era())
				if not aa.ok:continue
				var bb:Dictionary=session.construction.assess(Assets.TERMINAL,b[0],b[1],_day(),session.current_techs(),session.current_era())
				if not bb.ok:continue
				source_site={"id":"A","lat":aa.lat,"lon":aa.lon}
				target_site={"id":"B","lat":bb.lat,"lon":bb.lon}
				if not Route.corridor(world,source_site,target_site).is_empty():return true
	return false

func _build(id:String,p:Dictionary)->String:
	var r:Dictionary=session.command({"api":1,"action":"place","definition_id":id,"lat":p.lat,"lon":p.lon,"accept_conditional":true},_day())
	if not _require(r.ok,"Place actual authorized "+id+" "+str(r.get("reason",""))):return ""
	var built:String=r.instance.id
	if not _require(session.command({"api":1,"action":"set_crew","instance_id":built,"workers":12},_day()).ok,"Authorize real building workers"):return ""
	return built

func _next(budget:int=128)->bool:
	var day:int=_day()+1
	if not advance(session,ecology,day,budget):return false
	view=view_for(session,view,day)
	if view.is_empty():printerr("VIEW BAD ",day);return false
	print("DAY ",day," alive=",session.survival.living_count()," food=",session.survival.ration_food_available()," water=",_water()," public=",session.money.public_balance)
	return true

func run():
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(SAVE_PATH+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+ext))
	var started:=Time.get_ticks_msec()
	var source:=FIXTURES+"schema1_research.json"
	var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic old ordinary historical save"):quit(1);return
	world=create_world(read.data)
	session=Session.new()
	if not _require(session.configure(world),"Configure actual ordinary Session"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty(),"Restore authentic historical game"):quit(1);return
	ecology=loaded.ecology;view=loaded.view
	session.set_site_async_generation(false)
	var gate:String=session.research.gates[Assets.TERMINAL]
	print("Gate ",gate)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":gate},_day()).ok,"Spend actual saved school points on terminal gate"):quit(1);return
	if not _require(_materials(),"Finite natural materials and food/water via normal validated owner"):print("STOCK ",session.production.inventory_snapshot()," gather=",gather_checks);quit(1);return
	print("STOCK ",session.production.inventory_snapshot()," gather=",gather_checks)
	if not _require(_find_sites(),"Actual unobstructed separate-region construction sites"):quit(1);return
	source_id=_build(Assets.LOADING,source_site);target_id=_build(Assets.TERMINAL,target_site)
	if source_id.is_empty() or target_id.is_empty():quit(1);return
	for i in range(12):
		if session.construction.is_operational(source_id) and session.construction.is_operational(target_id):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(source_id) and session.construction.is_operational(target_id),"Both actual depots complete"):print(session.construction.get_instance(source_id),session.construction.get_instance(target_id));quit(1);return
	source_site=session.construction.get_instance(source_id);target_site=session.construction.get_instance(target_id)
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},_day()).ok and not session.command({"api":1,"action":"set_origincoin_tax","percent":100},_day()).ok,"Unlock currency with actual school points; tax command retired"):quit(1);return
	var assembled:Dictionary=session.command_haul({"api":1,"action":"haul_assemble","depot":source_id,"type":Assets.BARROW,"serial":1},source_site.lat,source_site.lon,_day())
	if not _require(assembled.ok,"Real paid barrow assembly "+str(assembled)):quit(1);return
	var carrier:String=assembled.vehicle.id
	for i in range(8):
		if session.haul.vehicles[carrier].status=="ready":break
		if not _next():quit(1);return
	if not _require(session.haul.vehicles[carrier].status=="ready","Named actual material and labor assembly"):quit(1);return
	var cache:Dictionary=session.construction.local_cache_view(source_id,source_site.lat,source_site.lon,_day())
	var loaded_cargo:Dictionary=session.command_local_cache({"api":1,"action":"cache_deposit","instance_id":source_id,"resource_id":"oak_branch","units":24,"serial":cache.next_serial},source_site.lat,source_site.lon,_day())
	if not _require(loaded_cargo.ok,"Actual wilderness-derived material into source escrow"):quit(1);return
	var raw:Dictionary={"api":1,"action":"haul_request_quote","source":source_id,"destination":target_id,"lot_id":loaded_cargo.receipt,"vehicle_id":carrier}
	# Public session rejects invalid/insufficient floor before changing
	# cargo, serial or receipts. Actual internal route remains unchanged.
	var preserved:Dictionary=session.snapshot(ecology)
	raw["retain_units"]=1
	check(not session.haul_quote(raw,source_site.lat,source_site.lon,_day()).ok,"Ordinary session quote refuses depletion below requested source reserve")
	raw.action="haul_request";raw.serial=1
	check(not session.command_haul(raw,source_site.lat,source_site.lon,_day()).ok,"Ordinary session dispatch refuses guard failure before reserving cargo")
	raw.retain_units=1.5
	check(not session.command_haul(raw,source_site.lat,source_site.lon,_day()).ok,"Ordinary session rejects fractional retained floor")
	check(session.snapshot(ecology)==preserved,"Rejected commands leave actual stocks, jobs and currency unchanged")
	raw.action="haul_request_quote";raw.erase("serial");raw.erase("retain_units")
	check(not session.command_haul({"api":1,"action":"haul_replenish_set","source":source_id,"destination":target_id,"resource":"oak_branch","target":24,"retain":0},source_site.lat,source_site.lon,_day()).ok,"Ordinary public session rejects automatic regional route through local-only control")
	var q:Dictionary=session.haul_quote(raw,source_site.lat,source_site.lon,_day())
	if not _require(q.ok and q.has("regional") and q.regional.fee_amount==0,"Actual regional command quote "+str(q)):quit(1);return
	raw.action="haul_request";raw.serial=1
	var dispatched:Dictionary=session.command_haul(raw,source_site.lat,source_site.lon,_day())
	if not _require(dispatched.ok,"Actual session dispatch "+str(dispatched)):quit(1);return
	var job:String=dispatched.job.id
	check(session.money.audit().tax_collected==0 and session.money.audit().freight_fees==0 and session.money.public_balance==0,"Actual regional dispatch creates no tax or currency toll")
	if not _next():quit(1);return
	if not _require(session.haul.jobs[job].status=="outbound","Actual outbound cargo prior to save"):quit(1);return
	if not _require(session.save(ecology,SAVE_PATH,view),"Real checksummed Session.save after regional dispatch "+str(session.save_status)):quit(1);return
	var peer=Session.new()
	peer.configure(world)
	var restored:Dictionary=peer.restore_file(SAVE_PATH)
	if not _require(not restored.is_empty(),"Ordinary public reader accepts actual freight save "+str(peer.save_status)):quit(1);return
	for i in range(12):
		if session.haul.jobs[job].status=="delivered":break
		if not _next() or not advance(peer,restored.ecology,_day(),1):quit(1);return
	if not _require(session.haul.jobs[job].status=="delivered","Regional delivery complete"):quit(1);return
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(restored.ecology)
	var cargo_equal=equal_value(own.local_haul,other.local_haul) and equal_value(own.production,other.production) and equal_value(own.citizen_money,other.citizen_money) and equal_value(own.citizen_careers,other.citizen_careers)
	check(cargo_equal,"Exact authoritative cargo, stock, money and career state across real file and budgets")
	var finished:Dictionary=session.haul.jobs[job]
	check(session.survival.living_count()==30 and session.production.audit().valid and session.money.audit().valid and session.money.audit().tax_collected==0 and session.money.audit().freight_spent==0,"All actual inhabitants alive; stock and trade-only currency ledger conserved")
	check(finished.regional.loss_units==0 and session.production.reservation(finished.delivery_receipt).requirements=={"oak_branch":24},"Exactly 24 real wilderness oak branches at destination; no invented cargo or loss")
	check(session.save(ecology,SAVE_PATH,view),"Actual completed state saves")
	check(not peer.restore_file(SAVE_PATH).is_empty(),"Actual completed state reloads")
	print("CITY_REGIONAL_SESSION_EVIDENCE ",JSON.stringify({"gathers":gather_checks,"source":source_site.id,"target":target_site.id,"route":session.haul.jobs[job],"money":session.money.audit(),"alive":session.survival.living_count(),"save_bytes":FileAccess.get_file_as_bytes(SAVE_PATH).size(),"cargo_sha":JSON.stringify(own.local_haul,"",true,true).sha256_text(),"elapsed_ms":Time.get_ticks_msec()-started}))
	print("CITY_REGIONAL_SESSION_QA checks=",checks," failures=",failures);quit(1 if failures else 0)
