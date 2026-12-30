extends "res://game/tests/verify_city_regional_haul.gd"
## Production receipt exhaustion and all-spoiled cargo edge cases use the same
## real terrain and finite QA component owner, without bypassing API mutations.
func run()->void:
	var started:=Time.get_ticks_msec()
	real_world=Virtual.new()
	check(real_world.configure_virtual(SEED),"Actual deterministic terrain")
	catalog=Catalog.new()
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	var stock=Production.new(catalog);var owner=make(real_world,stock,0,16)
	var route:=find_corridor(owner)
	if route.is_empty():check(false,"Actual physical route");quit(1);return
	source_id=_build(owner,stock,Assets.LOADING,route.source)
	destination_id=_build(owner,stock,Assets.TERMINAL,route.destination)
	if source_id.is_empty() or destination_id.is_empty():quit(1);return
	if not advance(owner,20,128,true):quit(1);return
	var src:Dictionary=owner.get_instance(source_id);var dst:Dictionary=owner.get_instance(destination_id)
	source_geo=[src.lat,src.lon];destination_geo=[dst.lat,dst.lon]
	var geom:=Route.corridor(real_world,src,dst)
	check(not geom.is_empty(),"Actual physical geometry")
	var haul=Haul.new(real_world,stock,owner,owner._basket_storage)
	var camp:=Camp.new();camp.populate(src.lat,src.lon)
	var survival:=Survival.new(real_world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	var careers:=Careers.new(real_world,owner);var money:=Money.new(real_world,owner)
	check(careers.restore(null,registry.day,registry) and money.restore(null,registry.day,registry,careers,null,null,haul),"Named workforce owners initialized")
	var first:=_carrier(owner,stock,haul,1)
	var second:=_carrier(owner,stock,haul,2)
	for i in 2:
		if not _day(owner,haul,careers,money,registry):quit(1);return
	var food:=_load_lot(owner,stock,source_id,"dried_fruit",24,"all-spoil")
	var q:Dictionary=haul.request(source_id,destination_id,food,first,src.lat,src.lon,owner.current_day(),1,money)
	if not q.ok:check(false,"All-spoiled cargo actual dispatch quote "+str(q));quit(1);return
	var id:String=q.job.id
	for i in range(10):
		if haul.jobs[id].status=="outbound":break
		if not _day(owner,haul,careers,money,registry):quit(1);return
	check(haul.jobs[id].status=="outbound","Cargo genuinely in transit before withholding")
	if haul.jobs[id].status!="outbound":quit(1);return
	var progress:int=haul.jobs[id].progress_m
	for i in range(41):
		if not _day(owner,haul,careers,money,registry,128,true):quit(1);return
	check(haul.jobs[id].progress_m==progress and stock.reservation("haul:cargo:00000001").status=="reserved","41 days unavailable workers retain actual transit escrow without duplicating stock")
	for i in range(10):
		if haul.jobs[id].status=="delivered":break
		if not _day(owner,haul,careers,money,registry):quit(1);return
	var row:Dictionary=haul.jobs[id]
	check(row.status=="delivered" and row.regional.loss_units==24 and row.delivery_receipt.is_empty(),"Complete total spoilage consumes exactly 24; no invalid empty lot")
	check(stock.reservation("haul:loss:00000001").requirements=={"dried_fruit":24} and stock.reservation("haul:loss:00000001").status=="consumed" and stock.audit().valid,"Total spoilage exact consumed stock and ledger audit")
	check(owner._basket_storage.summary(destination_id,Assets.TERMINAL).incoming==0 and owner._basket_storage.summary(source_id,Assets.LOADING).incoming==0,"Full spoilage releases both actual capacity claims")
	check(not _peer(owner,stock,haul,careers,money,registry).is_empty(),"Full spoilage history restores without inventing surviving cache lot")
	# Test actual terrain/water barrier and deterministic real storm evaluation.
	var found_river:=false
	for z in [100000,300000,600000,900000,1200000]:
		for n in range(5):
			var phase:=float(posmod(real_world.world_seed,1000003))*TAU/1000003.0
			var bank:float=(n+.5)*float(real_world.side_length_m)/5+sin(z*.000047+phase+n)*14500+sin(z*.00011+phase*.7+n*2)*2500
			var a:Array=real_world.from_global_meters(bank-6000,z)
			var b:Array=real_world.from_global_meters(bank+6000,z)
			var aa:Dictionary={"id":"riverA","lat":a[0],"lon":a[1]}
			var bb:Dictionary={"id":"riverB","lat":b[0],"lon":b[1]}
			if Route.endpoints(real_world,aa,bb).is_empty():continue
			if real_world.sample_base(a[0],a[1],180).water!="none" or real_world.sample_base(b[0],b[1],180).water!="none":continue
			var middle:Array=real_world.from_global_meters(bank,z)
			if real_world.sample_base(middle[0],middle[1],180).water!="river":continue
			found_river=true;check(Route.corridor(real_world,aa,bb).is_empty(),"Actual real water barrier rejects corridor instead of inventing a bridge")
			break
		if found_river:break
	check(found_river,"Actual deterministic real river found")
	var blocked_weather_day:=-1
	# The first test corridor has relatively dry climate; use another real
	# geographically dry corridor through a humid region for actual storms.
	for z in range(100000,1400000,50000):
		for x in range(100000,1400000,100000):
			var from:Array=real_world.from_global_meters(x-6000,z)
			var to:Array=real_world.from_global_meters(x+6000,z)
			if float(real_world.sample_base(from[0],from[1],180).moisture)<.66:continue
			var aa:Dictionary={"id":"stormA","lat":from[0],"lon":from[1]}
			var bb:Dictionary={"id":"stormB","lat":to[0],"lon":to[1]}
			var humid:=Route.corridor(real_world,aa,bb)
			if humid.is_empty():continue
			for day in range(365*3):
				if not Route.weather_open(real_world,aa,bb,0,Route.speed(humid,Assets.BARROW),humid.distance_m,day):
					blocked_weather_day=day;break
			if blocked_weather_day>=0:break
		if blocked_weather_day>=0:break
	check(blocked_weather_day>=0,"Real dry corridor in humid region can defer travel due to actual storm")
	# Prepare actual remaining cargo and dispatch; fill exact global receipt
	# capacity using finite labelled component credits, then ensure refusal
	# before movement/escrow mutation at the attempted final workday.
	var wood:=_load_lot(owner,stock,source_id,"oak_branch",24,"cap")
	var request:Dictionary=haul.request(source_id,destination_id,wood,second,src.lat,src.lon,owner.current_day(),2,money)
	if not request.ok:check(false,"Cap fixture actual job "+str(request));quit(1);return
	var other:String=request.job.id
	for i in range(20):
		if haul.jobs[other].status=="outbound" and int(haul.jobs[other].distance_m)-int(haul.jobs[other].progress_m)<=int(haul.jobs[other].regional.speed_m):break
		if not _day(owner,haul,careers,money,registry):quit(1);return
	check(haul.jobs[other].status=="outbound","Actual near-arrival freight escrow")
	var slots:int=stock.receipt_capacity_remaining()
	for n in slots:
		if not stock.credit_external("cobble",1,"fixture:regional:receipt-cap:%d"%n):check(false,"Could not fill actual production receipt cap "+stock.last_error);quit(1);return
	check(stock.receipt_capacity_remaining()==0 and stock.audit().valid,"Actual 100000 receipt limit with balanced stock")
	var d:int=owner.current_day()+1
	if not advance(owner,d,128,true):check(false,"Construction day before cap refusal");quit(1);return
	var before:Dictionary=haul.snapshot();var before_stock:Dictionary=stock.snapshot()
	var failed_day:Dictionary=haul.advance_day(d,["camp-01","camp-02"])
	check(not failed_day.ok and str(failed_day.reason).contains("receipt limit"),"Explicit actual receipt-cap refusal before technical spoilage")
	check(_first_difference(before,haul.snapshot()).is_empty() and _first_difference(before_stock,stock.snapshot()).is_empty(),"Receipt-cap refusal leaves exact queued work, workers, escrow and stock untouched")
	print("CITY_REGIONAL_HAUL_BOUNDARY_EVIDENCE ",JSON.stringify({"fully_spoiled":row.regional.loss_units,"storm_day":blocked_weather_day,"filled_receipts":slots,"receipt_capacity":stock.receipt_capacity_remaining(),"day_retained":haul.last_day,"elapsed_ms":Time.get_ticks_msec()-started}))
	print("CITY_REGIONAL_HAUL_BOUNDARY_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
