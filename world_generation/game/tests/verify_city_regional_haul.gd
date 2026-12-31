extends "res://game/tests/verify_city_haul_careers.gd"
## Actual virtual terrain and construction with labelled, finite QA materials.
## The same one production ledger, loading depots, named career and money
## owners handle regional freight. No external simulated inhabitants or stock.
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Route=preload("res://game/scripts/city_regional_route.gd")
const Presenter=preload("res://game/scripts/city_haul_presenter.gd")
const HaulPanel=preload("res://game/scripts/city_haul_panel.gd")
const SEED:=20261230
var real_world
var source_geo:Array=[]
var destination_geo:Array=[]
var source_id:=""
var destination_id:=""

func _json(value):return JSON.parse_string(JSON.stringify(value,"",true,true))

func find_corridor(owner)->Dictionary:
	# Source and destination intentionally lie in different 10km regions.
	# Each placement and the entire bounded dry corridor use real terrain.
	for z in [100000,180000,300000,450000,650000,800000,1000000,1200000]:
		for x in range(100000,1400000,100000):
			var a:Array=real_world.from_global_meters(x-6000.0,z+1000.0)
			var b:Array=real_world.from_global_meters(x+6000.0,z+1000.0)
			if not owner.assess(Assets.LOADING,a[0],a[1],0,techs,"Neolithic").ok or not owner.assess(Assets.TERMINAL,b[0],b[1],0,techs,"Neolithic").ok:continue
			var survey:=Route.corridor(real_world,{"id":"A","lat":a[0],"lon":a[1]},{"id":"B","lat":b[0],"lon":b[1]})
			if not survey.is_empty():return {"source":a,"destination":b,"survey":survey}
	return {}

func _build(owner,stock,id:String,point:Array)->String:
	var d:Dictionary=owner.definition(id)
	add_materials(stock,d,"regional-"+id)
	var placed:Dictionary=owner.place(id,point[0],point[1],owner.current_day(),techs,true,"Neolithic")
	check(placed.ok,"Actual real-terrain depot blueprint "+id)
	if not placed.ok:printerr(placed);return ""
	check(owner.set_crew(placed.instance.id,4).ok,"Actual finite construction crew")
	return str(placed.instance.id)

func _load_lot(owner,stock,site:String,resource:String,units:int,tag:String)->String:
	var b:Dictionary=owner.get_instance(site);var day:int=owner.current_day()
	check(stock.credit_external(resource,units,"fixture:regional:"+tag),"Finite QA-origin cargo "+resource)
	var view:Dictionary=owner.local_cache_view(site,b.lat,b.lon,day)
	var result:Dictionary=owner.transfer_local_cache({"api":1,"action":"cache_deposit","instance_id":site,"resource_id":resource,"units":units,"serial":view.next_serial},b.lat,b.lon,day)
	check(result.ok,"Real reserved whole cargo lot "+tag)
	return str(result.get("receipt",""))

func _day(owner,haul,careers,money,registry,budget:int=64,block_all:bool=false)->bool:
	var d:int=owner.current_day()+1
	if not advance(owner,d,budget,true):check(false,"Construction day settles");return false
	var blocked:Array=[] if not block_all else registry.workforce_residents().map(func(p):return p.entity_id)
	var workers:Array=careers.haul_candidates(d,blocked,registry,null,32)
	var result:Dictionary=haul.advance_day(d,workers)
	if not result.ok:check(false,"Actual regional day "+str(result));return false
	check(careers.advance_day(d,registry,null,null,null,haul).ok,"Actual named transport/assembly career proof")
	check(money.advance_day(d,registry,careers).ok and money.audit().valid,"Exact actual trade-only currency and historical balance conservation")
	registry.day=d
	return true

func _carrier(owner,stock,haul,id:int)->String:
	var spec:=Assets.vehicle(Assets.BARROW)
	for res in spec.materials:check(stock.credit_external(res,int(spec.materials[res]),"fixture:regional:carrier:%d:%s"%[id,res]),"Paid carrier material")
	var q:Dictionary=haul.assemble(source_id,Assets.BARROW,source_geo[0],source_geo[1],owner.current_day(),id,techs,"Neolithic")
	check(q.ok,"Actual paid two-worker barrow")
	return str(q.get("vehicle",{}).get("id",""))

func _first_difference(a,b,path:String="")->String:
	if typeof(a) in [TYPE_INT,TYPE_FLOAT] and typeof(b) in [TYPE_INT,TYPE_FLOAT]:
		if path.ends_with("/height_m") and absf(float(a)-float(b))<1e-9:return "" # Existing JSON floating-point altitude round-trip only.
		return "" if float(a)==float(b) else path+" numeric "+JSON.stringify(a,"",true,true)+" != "+JSON.stringify(b,"",true,true)
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):return path+"/"+str(k)+" missing"
			var diff:=_first_difference(a[k],b[k],path+"/"+str(k))
			if not diff.is_empty():return diff
		for k in b:
			if not a.has(k):return path+"/"+str(k)+" extra"
		return ""
	if a is Array and b is Array:
		if a.size()!=b.size():return path+" array sizes"
		for i in a.size():
			var diff:=_first_difference(a[i],b[i],path+"/"+str(i))
			if not diff.is_empty():return diff
		return ""
	return "" if a==b else path+" "+str(a)+" != "+str(b)
func _same(a:Dictionary,b:Dictionary,label:String)->bool:
	var diff:=_first_difference(a,b)
	if not diff.is_empty():printerr("DIFF ",label," ",diff)
	check(diff.is_empty(),label)
	return diff.is_empty()

func _state(owner,stock,haul,careers,money)->Dictionary:
	return {"production":stock.snapshot(),"construction":owner.snapshot(),"haul":haul.snapshot(),"careers":careers.snapshot(),"money":money.snapshot()}

func _peer(owner,stock,haul,careers,money,registry)->Dictionary:
	var p=Production.new(catalog)
	if not p.restore(_json(stock.snapshot())):check(false,"Exact regional stock JSON restore");return {}
	var o=make(real_world,p,0,16)
	if not o.restore(_json(owner.snapshot())):check(false,"Exact regional construction JSON restore");return {}
	var h=Haul.new(real_world,p,o,o._basket_storage)
	if not h.restore(_json(haul.snapshot()),owner.current_day()):check(false,"Exact regional haul schema/history restore");return {}
	var reg:=Registry.new();reg.people=registry.people.duplicate(true);reg.day=registry.day
	var c=Careers.new(real_world,o)
	if not c.restore(_json(careers.snapshot()),reg.day,reg,null,null,null,p,null,{},null,h):check(false,"Exact historical volunteer haul career restore");return {}
	var m=Money.new(real_world,o)
	if not m.restore(_json(money.snapshot()),reg.day,reg,c,null,null,h):check(false,"Exact regional freight money schema restore");return {}
	_same(_state(o,p,h,c,m),_state(owner,stock,haul,careers,money),"Full stock/building/haul/careers/money semantic numeric state round trip")
	return {"owner":o,"stock":p,"haul":h,"careers":c,"money":m,"registry":reg}

# Authentic component fixture emitted by the preceding actual freight test
# writer at commit 6fe72ff after paying the original two tolls. Preserve the
# old receipts and balance rather than synthesizing an old fee/tax ledger.
func _historical_paid_fixture()->void:
	const PATH:="res://tests/fixtures/regional_paid_pre_trade.json"
	check(FileAccess.get_sha256(PATH)=="3b2c17be06bdda60b7a8b9f61bf8849995d15d83966eb9123cc3cb73a55765f8","Authentic old actual writer fixture checksum")
	var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var d:Dictionary=fixture.state
	var p=Production.new(catalog)
	check(p.restore(d.production),"Restore genuine old stock and reservations")
	var o=make(real_world,p,0,16)
	check(o.restore(d.construction),"Restore genuine old regional construction")
	var h=Haul.new(real_world,p,o,o._basket_storage)
	var reg:=Registry.new();reg.people.assign(fixture.registry_people);reg.day=int(fixture.registry_day)
	check(h.restore(d.haul,reg.day),"Restore genuine paid queued cargo and returned spoilage")
	var c=Careers.new(real_world,o)
	check(c.restore(d.careers,reg.day,reg,null,null,null,p,null,{},null,h),"Restore actual former paid voluntary shifts")
	var m=Money.new(real_world,o)
	var migrated:bool=m.restore(d.money,reg.day,reg,c,null,null,h)
	check(migrated,"Actual former paid/taxed schema migrates without fabricating balances")
	if not migrated:return
	var a:Dictionary=m.audit()
	check(a.valid and a.freight_fees==2 and a.freight_spent==4 and a.tax_collected==6 and a.public_balance==2 and a.treasury==11818 and a.private_total==180 and a.total==12000 and m.tax_rate==0,"Exact paid history conserved; current tax policy retired")
	check(m.snapshot().schema==Money.TRADE_ONLY_SCHEMA and _first_difference(m.snapshot().regional_freight,d.money.regional_freight).is_empty(),"Old paid receipt identities/quantities remain exact in new schema")
	var bad:Dictionary=_json(m.snapshot());bad.regional_freight.fees.erase("HAUL-00000004")
	check(not m.restore(bad,reg.day,reg,c,null,null,h),"Missing actual historical fee proof rejected")
	bad=_json(m.snapshot());bad.regional_freight.fees["HAUL-00000004"].amount=1
	check(not m.restore(bad,reg.day,reg,c,null,null,h),"Forged actual historical fee quantity rejected")
	check(not m.restore(_json(m.snapshot()),reg.day,reg,c),"Historical fees cannot be proven without the actual haul owner")
	var old_currency:Dictionary=m.audit()
	for i in 12:
		if h.jobs["HAUL-00000004"].status=="delivered":break
		if not _day(o,h,c,m,reg,128):return
	check(h.jobs["HAUL-00000004"].status=="delivered" and p.audit().valid,"Former genuinely paid pending cargo completes under the new rules without changing its identity")
	check(m.audit().valid and m.audit().freight_spent==old_currency.freight_spent and m.audit().tax_collected==old_currency.tax_collected and m.public_balance==old_currency.public_balance,"No new fees or taxes while continuing genuine former paid work")
	var peer:=_peer(o,p,h,c,m,reg)
	check(not peer.is_empty(),"Migrated old paid route and retained historical currency round trip")

func _select(picker:OptionButton,id:String)->bool:
	for i in picker.item_count:
		if str(picker.get_item_metadata(i))==id:picker.select(i);return true
	return false

func run()->void:
	var started:=Time.get_ticks_msec()
	real_world=Virtual.new()
	check(real_world.configure_virtual(SEED),"Actual deterministic 1500km virtual world")
	catalog=Catalog.new()
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	var stock=Production.new(catalog);var owner=make(real_world,stock,0,16)
	var match_site:=find_corridor(owner)
	check(not match_site.is_empty(),"Actual dry bounded route survey between distinct real 10km regions")
	if match_site.is_empty():quit(1);return
	source_id=_build(owner,stock,Assets.LOADING,match_site.source)
	destination_id=_build(owner,stock,Assets.TERMINAL,match_site.destination)
	if source_id.is_empty() or destination_id.is_empty():quit(1);return
	check(advance(owner,20,128,true) and owner.is_operational(source_id) and owner.is_operational(destination_id),"Both real authored depot types now operational")
	var src:Dictionary=owner.get_instance(source_id);var dst:Dictionary=owner.get_instance(destination_id)
	source_geo=[src.lat,src.lon];destination_geo=[dst.lat,dst.lon]
	var geometry:=Route.corridor(real_world,src,dst)
	check(not geometry.is_empty() and int(geometry.distance_m)>10000 and int(geometry.source_region)!=int(geometry.destination_region),"Actual tile-snapped remote depots retain surveyed corridor")
	if geometry.is_empty():quit(1);return
	var haul=Haul.new(real_world,stock,owner,owner._basket_storage)
	var camp:=Camp.new();camp.populate(src.lat,src.lon)
	var survival:=Survival.new(real_world,stock,owner,camp)
	var registry:=Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	var careers:=Careers.new(real_world,owner);var money:=Money.new(real_world,owner)
	check(careers.restore(null,registry.day,registry) and money.restore(null,registry.day,registry,careers,null,null,haul),"Start actual named owners in barter without phantom work/coins")
	var carriers:Array=[]
	for n in range(1,4):carriers.append(_carrier(owner,stock,haul,n))
	if carriers.has(""):quit(1);return
	for i in 2:
		if not _day(owner,haul,careers,money,registry):quit(1);return
	check(carriers.all(func(id):return haul.vehicles[id].status=="ready"),"All three real paid carriers assembled by willing citizens")
	var food:=_load_lot(owner,stock,source_id,"dried_fruit",24,"perishable")
	var wood:=_load_lot(owner,stock,source_id,"oak_branch",24,"durable")
	var nuts:=_load_lot(owner,stock,source_id,"hazelnut",24,"third")
	var day:int=owner.current_day()
	var q:Dictionary=haul.haul_quote(source_id,destination_id,food,carriers[0],src.lat,src.lon,day,money)
	check(q.ok and q.has("regional") and q.regional.fee_amount==0 and q.required_shifts>=2 and q.regional.spoilage_rate>0,"Regional quote is real barter cargo with dated perishability and measured route days")
	if not q.ok:printerr(q);quit(1);return
	var first:Dictionary=haul.request(source_id,destination_id,food,carriers[0],src.lat,src.lon,day,1,money)
	var second:Dictionary=haul.request(source_id,destination_id,wood,carriers[1],src.lat,src.lon,day,2,money)
	check(first.ok and second.ok and haul.snapshot().schema==Haul.REGIONAL_SCHEMA,"Two actual in-kind regional jobs reserve specific existing lots")
	if not first.ok or not second.ok:quit(1);return
	var third:Dictionary=haul.request(source_id,destination_id,nuts,carriers[2],src.lat,src.lon,day,3,money)
	check(not third.ok and str(third.reason).contains("capacity") and not owner._basket_storage.haul_lot(source_id,nuts).is_empty(),"Regional pair capacity rejects third convoy without locking or spending its cargo")
	var remote:Array=haul.endpoint_views(src.lat,src.lon,day)
	check(remote.size()==2 and remote.any(func(r):return r.id==destination_id and float(r.distance_m)>10000 and r.lots.is_empty()),"Remote actual endpoint is selectable using bounded scalar summary, not loaded mesh or remote inventory access")
	check(owner._basket_storage.summary(destination_id,Assets.TERMINAL).incoming==48 and stock.reservation(food).status=="reserved","No material arrives at queue; real receiving capacity reserved")
	check(not owner.transfer_local_cache({"api":1,"action":"cache_retrieve","instance_id":source_id,"lot_id":food},src.lat,src.lon,day).ok,"Queued regional lot cannot be retrieved twice")
	var all_before:Dictionary=stock.inventory_snapshot()
	check(_day(owner,haul,careers,money,registry,64,true) and haul.jobs[first.job.id].status=="queued","No voluntary named workers means no dispatch or movement")
	var n:=0
	while haul.jobs[first.job.id].status=="queued" and n<30:
		if not _day(owner,haul,careers,money,registry):quit(1);return
		n+=1
	check(haul.jobs[first.job.id].status=="outbound" and int(haul.jobs[first.job.id].progress_m)>0 and int(haul.jobs[first.job.id].progress_m)<int(geometry.distance_m),"Actual elapsed regional travel before any delivery")
	if haul.jobs[first.job.id].status!="outbound":quit(1);return
	var moving:Dictionary=haul.jobs[first.job.id]
	var ratio:=float(moving.progress_m)/float(moving.distance_m)
	var moving_lat:=lerpf(float(src.lat),float(dst.lat),ratio);var moving_lon:=lerpf(float(src.lon),float(dst.lon),ratio)
	var nearby:=Presenter.projected_rows(real_world,haul,moving_lat,moving_lon,160)
	var far:=Presenter.projected_rows(real_world,haul,src.lat,src.lon,160)
	check(nearby.any(func(r):return r.id==carriers[0]) and not far.any(func(r):return r.id==carriers[0]),"Off-window convoy is math only; actual committed carrier renders solely near its current travel point")
	check(stock.inventory_snapshot()==all_before and stock.reservation("haul:cargo:00000001").status=="reserved","Cargo in transit is not usable by city crafting")
	var peer:=_peer(owner,stock,haul,careers,money,registry)
	if peer.is_empty():quit(1);return
	var corrupt:Dictionary=_json(haul.snapshot());corrupt.jobs[first.job.id].regional.speed_m+=1
	check(not peer.haul.restore(corrupt,owner.current_day()),"Forged authoritative regional movement speed rejected")
	corrupt=_json(haul.snapshot());corrupt.jobs[first.job.id].regional.destination_region+=1
	check(not peer.haul.restore(corrupt,owner.current_day()),"Forged destination region rejected")
	check(haul.cancel(first.job.id,src.lat,src.lon,owner.current_day()).return_required and peer.haul.cancel(first.job.id,src.lat,src.lon,peer.owner.current_day()).return_required,"Actual cancellation requires physical return, not teleportation")
	var iterations:=0
	while haul.jobs[first.job.id].status!="cancelled" or haul.jobs[second.job.id].status!="delivered":
		iterations+=1
		if iterations>60 or not _day(owner,haul,careers,money,registry,1) or not _day(peer.owner,peer.haul,peer.careers,peer.money,peer.registry,128):check(false,"Bounded regional settlement");quit(1);return
	_same(_state(owner,stock,haul,careers,money),_state(peer.owner,peer.stock,peer.haul,peer.careers,peer.money),"Deterministic regional cancellation and delivery across save/restore and 1 vs 128 construction budgets")
	var returned:Dictionary=haul.jobs[first.job.id]
	var delivered:Dictionary=haul.jobs[second.job.id]
	var lost:int=returned.regional.loss_units
	check(lost>0 and lost<24 and lost==Route.loss(24,int(returned.regional.spoilage_rate),int(returned.dispatch_day),int(returned.resolved_day)),"Actual food spoiled over elapsed return travel; exact deterministic quantity")
	check(stock.reservation("haul:loss:00000001").status=="consumed" and stock.reservation("haul:loss:00000001").requirements=={"dried_fruit":lost},"Immutable consumed spoilage receipt accounts for every lost unit")
	check(haul.regional_report(int(returned.resolved_day))[0].lost==lost and haul.regional_report(int(returned.resolved_day))==peer.haul.regional_report(int(returned.resolved_day)),"Derived daily regional journal event contains exact loss, replay stable")
	check(stock.reservation(returned.delivery_receipt).requirements=={"dried_fruit":24-lost} and haul.vehicles[carriers[0]].location==source_id,"Surviving physically returned food reaches original depot")
	check(delivered.regional.loss_units==0 and stock.reservation(delivered.delivery_receipt).requirements=={"oak_branch":24} and haul.vehicles[carriers[1]].location==destination_id,"Durable cargo delivered intact, carrier stays at real receiving depot")
	check(stock.audit().valid and stock.inventory_snapshot()==all_before,"Reserved and consumed goods conserve exact single ledger")
	check(not haul.request(source_id,destination_id,wood,carriers[1],src.lat,src.lon,owner.current_day(),3,money).ok,"Carrier cannot teleport to previous origin")
	# Actual money authority starts after old barter jobs; internal freight
	# remains free of OriginCoin regardless of the currency stage.
	day=owner.current_day()
	check(money.sync_currency(["research.currency_cloth"],registry,day,haul) and not money.set_tax_rate(100,day),"One finite OriginCoin issuance and retired tax command rejected")
	check(money.snapshot().schema==Money.TRADE_ONLY_SCHEMA and money.snapshot().regional_freight.activation_serial==2,"Historical barter job serial cutoff retained")
	q=haul.haul_quote(source_id,destination_id,nuts,carriers[2],src.lat,src.lon,day,money)
	check(q.ok and q.regional.fee_amount==0 and money.public_balance==0,"Internal freight remains available after currency with empty player balance")
	var fourth:=_carrier(owner,stock,haul,4)
	for i in 2:
		if not _day(owner,haul,careers,money,registry):quit(1);return
	check(haul.vehicles[fourth].status=="ready" and money.public_balance==0 and money.audit().tax_collected==0,"Real material and worker assembly without invented tax income")
	day=owner.current_day()
	var funds:int=money.public_balance;var treasury:int=money.treasury
	q=haul.haul_quote(source_id,destination_id,nuts,carriers[2],src.lat,src.lon,day,money)
	check(q.ok and int(q.regional.fee_amount)==0,"Actual distance-based route has no internal OriginCoin toll")
	if not q.ok:printerr(q);quit(1);return
	# Exercise actual existing touch panel selecting remote endpoint and
	# dispatching through the authoritative quote+command callback.
	var panel:=HaulPanel.new();root.add_child(panel)
	panel.bind(func():return {"ok":true,"haul":haul.view(owner.current_day()),"endpoints":haul.endpoint_views(src.lat,src.lon,owner.current_day())},func(raw):return haul.haul_quote(raw.get("source",""),raw.get("destination",""),raw.get("lot_id",""),raw.get("vehicle_id",""),src.lat,src.lon,owner.current_day(),money) if raw.get("action")=="haul_request_quote" else {"ok":false,"reason":"No assembly in this fixture"},func(cmd):return haul.request(cmd.source,cmd.destination,cmd.lot_id,cmd.vehicle_id,src.lat,src.lon,owner.current_day(),int(cmd.serial),money) if cmd.action=="haul_request" else {"ok":false,"reason":"Unsupported test dispatch"})
	check(_select(panel.carrier_picker,carriers[2]),"Touch panel selects actual idle carrier")
	panel._review_carrier()
	check(_select(panel.lot_picker,nuts) and _select(panel.destination_picker,destination_id),"Touch panel selects actual remote depot and reserved cargo")
	panel._review_request()
	check(not panel.request_button.disabled and panel.route_details.text.contains("Regional caravan") and panel.route_details.text.contains("No internal OriginCoin toll"),"Actual touch quote exposes distance, delay, spoilage and no currency toll")
	panel._request()
	check(haul.jobs.has("HAUL-00000003") and money.public_balance==funds and money.treasury==treasury and money.audit().valid,"Panel accepts real job without transferring any currency")
	check(haul.request(source_id,destination_id,nuts,carriers[2],src.lat,src.lon,day,3,money).replayed and money.public_balance==funds,"Exact repeated regional request neither duplicates cargo nor debits currency")
	check(haul.cancel("HAUL-00000003",src.lat,src.lon,day).ok and money.public_balance==funds and not owner._basket_storage.haul_lot(source_id,nuts).is_empty(),"Undispatched cancellation unlocks same cargo with no currency cost")
	check(haul.regional_report(day).any(func(r):return r.id=="HAUL-00000003" and not r.dispatched and r.fee==0),"Queued cancellation journal preserves exact zero fee and non-dispatched outcome")
	var reported_days:Array[int]=[]
	for job_id in [first.job.id,second.job.id,"HAUL-00000003"]:
		var resolved:=int(haul.jobs[job_id].resolved_day)
		if not reported_days.has(resolved):reported_days.append(resolved)
	reported_days.sort()
	check(haul.regional_report_days(-1,day+750)==reported_days and haul.regional_report_days(day,day+750).is_empty(),"Long journal catch-up enumerates exact existing regional completion days, not elapsed-day scans")
	check(haul.regional_report_days(day-1,day)==[day] and haul.regional_report_days(day,day).is_empty(),"Normal daily journal query stays indexed and excludes already observed outcomes")

	panel.queue_free()
	var fourth_request:Dictionary=haul.request(source_id,destination_id,nuts,carriers[2],src.lat,src.lon,day,4,money)
	check(fourth_request.ok and money.audit().freight_spent==0 and money.audit().freight_fees==0,"Second actual route reserves real cargo, never charges a fee")
	if not fourth_request.ok:printerr(fourth_request);quit(1);return
	var roundtrip:=_peer(owner,stock,haul,careers,money,registry)
	if roundtrip.is_empty():quit(1);return
	check(roundtrip.haul.regional_report_days(-1,day+750)==reported_days,"Validated restore rebuilds exact regional journal day index")

	var money_bad:Dictionary=_json(money.snapshot());money_bad.regional_freight.fees["HAUL-00000004"]={"day":day,"amount":2}
	check(not roundtrip.money.restore(money_bad,registry.day,roundtrip.registry,roundtrip.careers,null,null,roundtrip.haul),"Fabricated current freight fee proof is rejected")
	var wrong_route:Dictionary=_json(haul.snapshot());wrong_route.jobs["HAUL-00000004"].regional.fee_amount=2
	check(roundtrip.haul.restore(wrong_route,day),"Historical route reader accepts old distance-consistent fee shape")
	check(not roundtrip.money.restore(_json(money.snapshot()),registry.day,roundtrip.registry,roundtrip.careers,null,null,roundtrip.haul),"Trade-only currency rejects positive fee after retirement serial")
	check(roundtrip.haul.restore(_json(haul.snapshot()),day),"Restore actual no-fee cargo after tamper probe")
	check(not roundtrip.money.restore(_json(money.snapshot()),registry.day,roundtrip.registry,roundtrip.careers),"Cannot prove historical cutoff without matching haul owner")
	var steps:=0
	while haul.jobs[fourth_request.job.id].status!="delivered" and steps<60:
		if not _day(owner,haul,careers,money,registry,7) or not _day(roundtrip.owner,roundtrip.haul,roundtrip.careers,roundtrip.money,roundtrip.registry,128):quit(1);return
		steps+=1
	check(haul.jobs[fourth_request.job.id].status=="delivered" and money.audit().valid and stock.audit().valid,"Actual internal interregional journey completes with both conserved ledgers")
	_same(_state(owner,stock,haul,careers,money),_state(roundtrip.owner,roundtrip.stock,roundtrip.haul,roundtrip.careers,roundtrip.money),"Exact no-fee route deterministic save/resume and spoilage")
	var saved:=_peer(owner,stock,haul,careers,money,registry)
	check(not saved.is_empty(),"Completed regional history restores as exact verified state")
	if not saved.is_empty():
		corrupt=_json(haul.snapshot());corrupt.jobs[first.job.id].regional.loss_units=0
		check(not saved.haul.restore(corrupt,owner.current_day()),"Cannot hide consumed regional spoilage with a forged cargo history")
	_historical_paid_fixture()
	print("CITY_REGIONAL_HAUL_EVIDENCE ",JSON.stringify({"terrain_seed":SEED,"source_region":geometry.source_region,"destination_region":geometry.destination_region,"distance_m":geometry.distance_m,"route_roughness_permille":geometry.roughness_permille,"initial_cargo":24,"returned_food_lost":lost,"delivered_wood":24,"paid_freight":money.audit().freight_spent,"money_total":money.audit().total,"jobs":haul.jobs.size(),"authoritative_cargo_sha256":JSON.stringify(_json({"production":stock.snapshot(),"haul":haul.snapshot(),"careers":careers.snapshot(),"money":money.snapshot()}),"",true,true).sha256_text(),"return_dispatch_day":returned.dispatch_day,"return_settlement_day":returned.resolved_day,"delivery_dispatch_day":delivered.dispatch_day,"delivery_settlement_day":delivered.resolved_day,"final_dispatch_day":haul.jobs[fourth_request.job.id].dispatch_day,"final_settlement_day":haul.jobs[fourth_request.job.id].resolved_day,"money_audit":money.audit(),"elapsed_ms":Time.get_ticks_msec()-started}))
	print("CITY_REGIONAL_HAUL_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
