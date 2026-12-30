extends "res://game/tests/verify_construction.gd"
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Life=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Plot=preload("res://game/scripts/livestock_plot_catalog.gd")
const Managed=preload("res://game/scripts/managed_livestock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const TECHS:=["wood.basic"]
const KEEPERS:=["keeper-1","keeper-2","keeper-3","keeper-4","keeper-5","keeper-6"]
class LifetimeFixture:
	var residents:Array=[]
	func all_residents()->Array:return residents

func _json(value):return JSON.parse_string(JSON.stringify(value,"",true,true))

func _boundary(state:Dictionary,target:int,budget:int,workers:Array=KEEPERS)->bool:
	var life=state.life;var owner=state.owner;var stock=state.stock
	while int(life.tick)/Life.DAY_TICKS<target:
		var step:Dictionary=life.advance_days(target,budget)
		if step.work<=0 and step.busy:return false
	if not advance(owner,target,budget,true):return false
	return life.husbandry.prepare(target,life,owner,stock,workers,"Neolithic")

func _copy_state(w,base:Dictionary)->Dictionary:
	var p=Production.new(catalog)
	var ps:Dictionary=_json(base.stock.snapshot())
	check(p.restore(ps),"Production stock and receipts restore")
	var c=Construction.new()
	check(c.configure(w,p,def_data,0,16) and c.restore(_json(base.owner.snapshot())),"Real construction geometry and progress restore")
	var e=Life.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false) and e.restore(_json(base.life.snapshot())),"Animal registry, pen and pending ration restore")
	c.livestock_count=Callable(e,"pasture_count")
	c.livestock_status=Callable(e,"pasture_view")
	check(e.husbandry.validate_owners(c,e,ps,c.current_day()),"Restored pen, anchor, stock credits and consumption agree")
	return {"stock":p,"owner":c,"life":e}

func _place_plot(w,p,c,id:String,index:int)->Dictionary:
	var size:=20 if id==Plot.PASTURE else 10
	var depth:=20 if id=="PBL-000204" else size
	var d:Dictionary=Plot.definition(id,size,depth)
	add_materials(p,d,id)
	for n in range(500):
		var point:Array=w.from_global_meters(15016+32*((n*3739+index*173)%46870),15016+32*((n*2903+index*797)%46871))
		var quote:Dictionary=c.assess(id,point[0],point[1],0,TECHS,"Neolithic",0,"standard",size,depth)
		if not quote.get("ok",false):continue
		var result:Dictionary=c.place(id,point[0],point[1],0,TECHS,false,"Neolithic",0,"standard",size,depth)
		if result.ok:
			check(c.set_crew(result.instance.id,4 if id=="PBL-000204" else 2).ok,"Named plot construction labor · "+id)
			return result.instance
	check(false,"No valid real seeded building placement · "+id)
	return {}

# Measure just the changed membership phase on real six-plot reservations,
# after the full husbandry owner validation has passed. Includes index
# construction; no timing assertion or physical-device inference.
func _benchmark_owner_index(stock,owner_receipts:Array)->void:
	var ledger:Dictionary=stock.reservations_snapshot()
	var groups:Array=[[],[],[],[],owner_receipts]
	var keys:Array=ledger.keys()
	var before_hash:=JSON.stringify(ledger,"",true,true).sha256_text()
	var before_owner_hash:=JSON.stringify(owner_receipts).sha256_text()
	var legacy_times:Array[int]=[];var indexed_times:Array[int]=[]
	var legacy_hits:Array=[];var indexed_hits:Array=[]
	var index_bytes:=0
	# Alternate order to reduce systematic warm-cache bias.
	for sample in range(6):
		for method in ([0,1] if sample%2==0 else [1,0]):
			var started:=Time.get_ticks_usec()
			var hits:Array=[]
			if method==0:
				for id in keys:
					if id in groups[0] or id in groups[1] or id in groups[2] or id in groups[3] or id in groups[4]:hits.append(id)
				legacy_times.append(Time.get_ticks_usec()-started)
				legacy_hits=hits
			else:
				var memory_before:=OS.get_static_memory_usage()
				var index:=Session._reservation_owner_index(groups)
				index_bytes=maxi(index_bytes,OS.get_static_memory_usage()-memory_before)
				for id in keys:
					if index.has(id):hits.append(id)
				indexed_times.append(Time.get_ticks_usec()-started)
				indexed_hits=hits
		check(legacy_hits==indexed_hits and indexed_hits.size()==owner_receipts.size(),"Exact real owner membership agrees in paired scan "+str(sample))
	check(JSON.stringify(stock.reservations_snapshot(),"",true,true).sha256_text()==before_hash and JSON.stringify(owner_receipts).sha256_text()==before_owner_hash and stock.audit().valid,"Owner index is transient, leaves validated ledger and receipt sequence unchanged")
	var sorted_old:=legacy_times.duplicate();sorted_old.sort()
	var sorted_new:=indexed_times.duplicate();sorted_new.sort()
	print("RECEIPT_OWNER_INDEX_BENCHMARK ",JSON.stringify({"scope":"six real pens, actual validated owner membership scan only; includes index construction; host Godot not full-save time or Android FPS","pens":6,"days":600,"reservations":keys.size(),"array_owner_ids":owner_receipts.size(),"non_array_owner_reservations":keys.size()-indexed_hits.size(),"same_hits":legacy_hits==indexed_hits,"legacy_usec":legacy_times,"indexed_usec":indexed_times,"legacy_median_usec":(sorted_old[2]+sorted_old[3])/2.0,"indexed_median_usec":(sorted_new[2]+sorted_new[3])/2.0,"index_static_bytes_delta_max":index_bytes,"reservation_snapshot_sha256":before_hash,"owner_ids_sha256":before_owner_hash}))

func _full_save_fixture(w,position:Dictionary,source:Dictionary)->void:
	# Explicit development fixture only; no human grants, no false
	# player-era entitlement. This exercises the complete combined save
	# validator, not only the livestock component's local snapshot method.
	var session=Session.new(true)
	var e=Life.new()
	if not session.configure(w) or not e.initialize(w,Plants.new(w.world_seed),null,false) or not session.ensure_gathering(e):
		check(false,"Full save fixture session setup");return
	var p=session.production;var owner=session.construction
	var d:=Plot.definition("PBL-000099",10,10)
	var req:Dictionary={}
	for stage in d.stages:
		for id in stage.materials:req[id]=int(req.get(id,0))+int(stage.materials[id])
	for id in req:
		check(p.credit_external(id,int(req[id])+100,"fixture:full-livestock:"+id),"Explicit finite full-save construction fixture "+id)
	# The isolated fixture already proved real terrain suitability in its
	# separately constructed enclosure. Bypass only the extra vegetation
	# stage; production receipts, tile occupation and construction are real.
	owner._site_clearance_required=false
	var placed:Dictionary=owner.place("PBL-000099",position.lat,position.lon,0,TECHS,false,"Neolithic",0,"standard",10,10)
	check(placed.ok,"Actual construction owner in full save fixture")
	if not placed.ok:return
	check(owner.set_crew(placed.instance.id,2).ok,"Actual full-save enclosure labor")
	var b:Dictionary=placed.instance
	var target:=30
	for day in range(1,target+1):
		while int(e.tick)/Life.DAY_TICKS<day:e.advance_days(day,128)
		var settled:=false
		for attempt in 200:
			var step:Dictionary=session.advance(day,1000)
			if not step.ok:check(false,"Full save calendar "+str(step));return
			if not step.pending:settled=true;break
		if not settled:check(false,"Full save fixture calendar failed");return
	check(owner.structurally_ready(b.id),"Full-save pen completed")
	b=owner.get_instance(b.id)
	check(e.admit_managed(source.receipt,source.model,b.lat,b.lon,1,0,b).size()==1,"Real seeded receipt assigned in complete session")
	check(p.credit_external("barley",100,"fixture:full-livestock:feed") and p.credit_external("river_freshwater",100,"fixture:full-livestock:water"),"Explicit finite full-save animal fixture supplies")
	check(e.husbandry.prepare(target,e,owner,p,["fixture-keeper"],"Neolithic"),"Actual finite livestock provisioning at full save day")
	target+=1
	while int(e.tick)/Life.DAY_TICKS<target:e.advance_days(target,128)
	for attempt in 200:
		var step:Dictionary=session.advance(target,1000)
		if not step.ok:check(false,"Full save fixture follow-up calendar");return
		if not step.pending:break
	check(e.husbandry.prepare(target,e,owner,p,["fixture-keeper"],"Neolithic"),"Actual consumed ration and output in complete save")
	var saved:Dictionary=session.snapshot(e)
	var region=Regions.new();region.configure(w.world_seed,int(w.side_length_m)/Coordinates.REGION_M);region.advance_to(target)
	var point:Array=w.global_meters(b.lat,b.lon)
	saved["view"]={"lat":b.lat,"lon":b.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(point[0],point[1],w.side_length_m),"virtual_region_state":region.snapshot()}
	var replacement=Session.new(true)
	check(replacement.configure(w),"Replacement complete independent session")
	var restored:Dictionary=replacement.load_snapshot(_json(saved))
	check(not restored.is_empty(),"Full independent session restores managed capture, paid supply and collected output")
	if not restored.is_empty():
		check(restored.ecology.husbandry.snapshot()==e.husbandry.snapshot() and replacement.production.snapshot()==p.snapshot(),"Full save retains exact managed ledger and production receipts")
		check(replacement.construction.is_operational(b.id),"Restored completed pen remains operational")
	# Test the actual final cross-owner orphan scan and independent external
	# collision guard on the real full-session fixture. The development
	# supply credit is legitimate only in this fixture; no new owner is made.
	var supplied_id:String=e.husbandry.external_ids()[0]
	check(session._cross_owner_valid(saved,session.water_service.snapshot(),session.cultivation,session.farms,null,null,owner.expected_demolition_external_ids(),null,null,session.raw_tanks,null,null,null,e.husbandry),"Final combined cross-owner scan accepts actual complete owner ledger")
	check(not session._cross_owner_valid(saved,session.water_service.snapshot(),session.cultivation,session.farms,null,null,[supplied_id],null,null,session.raw_tanks,null,null,null,e.husbandry),"Duplicate external ID across demolition and real livestock owner remains rejected")
	var orphan_stock=Production.new(catalog)
	check(orphan_stock.restore(_json(saved.production)),"Restore actual stock for balanced orphan tamper")
	var orphan_id:="fixture:orphan-reservation"
	check(orphan_stock.reserve_inputs({"barley":1},orphan_id) and orphan_stock.consume_reservation(orphan_id) and orphan_stock.audit().valid,"Orphan tamper is balanced, valid production stock with no corresponding owner")
	var poisoned:Dictionary=_json(saved)
	poisoned.production=orphan_stock.snapshot()
	check(not session._cross_owner_valid(poisoned,session.water_service.snapshot(),session.cultivation,session.farms,null,null,owner.expected_demolition_external_ids(),null,null,session.raw_tanks,null,null,null,e.husbandry),"Final indexed reconciliation rejects unowned balanced reservation")
	var live_before:Dictionary=replacement.production.snapshot()
	check(replacement.load_snapshot(poisoned).is_empty() and replacement.production.snapshot()==live_before,"Full restore rejects orphan without mutating currently loaded stock")
	poisoned=_json(saved)
	poisoned.ecology.erase("managed_livestock")
	check(replacement.load_snapshot(poisoned).is_empty(),"Complete session rejects disappeared livestock owner while receipt ledger remains")
	poisoned=_json(saved)
	var key:String=e.husbandry.external_ids()[0]
	poisoned.production.external[key].quantity+=1
	check(replacement.load_snapshot(poisoned).is_empty(),"Complete session rejects corrupted livestock output credit")
	# Forge a matching stock ledger and output history; pure production
	# conservation still balances, but a poultry pen can never milk cattle.
	poisoned=_json(saved)
	var old_receipt:String=e.husbandry.external_ids()[0]
	var old_id:String=poisoned.production.external[old_receipt].resource
	var units:int=poisoned.production.external[old_receipt].quantity
	var history_key:=old_receipt.trim_prefix("livestock:").trim_suffix(":output:"+old_id)
	var forged_receipt:=old_receipt.trim_suffix(old_id)+"cow_milk"
	poisoned.production.external.erase(old_receipt)
	poisoned.production.external[forged_receipt]={"resource":"cow_milk","quantity":units,"hour":target*24}
	var inv:Dictionary=poisoned.production.inventory
	inv[old_id]=int(inv[old_id])-units
	if inv[old_id]==0:inv.erase(old_id)
	inv["cow_milk"]=units
	var row:Dictionary=poisoned.ecology.managed_livestock.history[history_key]
	row.outputs.erase(old_id);row.outputs["cow_milk"]=units
	var pen:Dictionary=poisoned.ecology.managed_livestock.pens[b.id]
	pen.outputs.erase(old_id);pen.outputs["cow_milk"]=units
	var stock_only=Production.new(catalog)
	check(stock_only.restore(poisoned.production) and stock_only.audit().valid,"Forged product fixture has exactly balanced production stock")
	check(replacement.load_snapshot(poisoned).is_empty(),"Matching stock forgery rejected because poultry plot cannot yield cow milk")
	var people:=LifetimeFixture.new();people.residents=[{"entity_id":"fixture-keeper","alive":false}]
	check(e.husbandry.validate_owners(owner,e,p.snapshot(),target,people),"A historical deceased but genuine keeper ID remains valid")
	people.residents=[]
	check(not e.husbandry.validate_owners(owner,e,p.snapshot(),target,people),"Forged absent keeper identity rejected")

func _ledger_limit_fixtures(w,base:Dictionary,day:int)->void:
	var blocked:=_copy_state(w,base)
	var life=blocked.life;var stock=blocked.stock;var owner=blocked.owner
	while int(life.tick)/Life.DAY_TICKS<day:life.advance_days(day,128)
	check(advance(owner,day,128,true),"Actual next construction/stock boundary before livestock cap preflight")
	var ledger:Dictionary=stock.economy_index_snapshot()
	var needed:int=stock.MAX_RECEIPTS-ledger.external.size()-ledger.reservations.size()
	var filled:=0
	for n in needed:
		if not stock.credit_external("oak_branch",1,"fixture:livestock-receipt-cap:"+str(n)):break
		filled+=1
	check(filled==needed,"Real production receipt capacity filled by isolated fixture")
	var before_pens:Dictionary=life.husbandry.pens.duplicate(true)
	var before_inventory:Dictionary=stock.inventory_snapshot()
	check(not stock.credit_external("oak_branch",1,"fixture:over-receipt-cap") and stock.last_error.contains("receipt limit"),"Global external credit reports receipt exhaustion, not duplicate ID")
	check(stock.available("oak_branch")>0 and not stock.reserve_inputs({"oak_branch":1},"fixture:over-reservation-cap") and stock.last_error.contains("receipt limit"),"Stocked reservation reports receipt exhaustion, not missing stock")
	check(stock.inventory_snapshot()==before_inventory,"Both explicit receipt cap refusals preserve stock")
	var before_history:int=life.husbandry.history.size()
	var before_day:int=life.husbandry.last_day
	check(not life.husbandry.prepare(day,life,owner,stock,KEEPERS,"Neolithic") and life.husbandry.last_error.contains("receipt limit"),"Production receipt limit refuses the entire livestock day explicitly")
	check(life.husbandry.pens==before_pens and life.husbandry.history.size()==before_history and life.husbandry.last_day==before_day and stock.inventory_snapshot()==before_inventory,"Global receipt limit changes neither pen rations, clock, history nor stock")
	# Engineer only the local history capacity condition, not a fabricated
	# valid save. The prior actual pen state remains untouched on rejection.
	for n in range(Managed.MAX_HISTORY-before_history-2):life.husbandry.history["fixture:history-cap:"+str(n)]={}
	var capped:int=life.husbandry.history.size()
	check(not life.husbandry.prepare(day,life,owner,stock,KEEPERS,"Neolithic") and life.husbandry.last_error.contains("history limit"),"Per-livestock history limit refuses the complete daily transaction")
	check(life.husbandry.pens==before_pens and life.husbandry.history.size()==capped and life.husbandry.last_day==before_day and stock.inventory_snapshot()==before_inventory,"History capacity preflight changes neither old ration nor shared stock")
	var small=Production.new(catalog)
	check(small.credit_external("river_freshwater",1,"fixture:one-water"),"Single finite supply unit")
	var first:={"livestock:A:0:supply":{"river_freshwater":1}}
	var too_many:=first.duplicate(true);too_many["livestock:B:0:supply"]={"river_freshwater":1}
	check(not small.commit_livestock_day(too_many,{}) and small.available("river_freshwater")==1 and small.reservation("livestock:A:0:supply").is_empty(),"Two pens cannot spend the same last water unit")
	var goods:={"livestock:A:0:output:chicken_egg":{"resource":"chicken_egg","quantity":1}}
	check(small.commit_livestock_day(first,goods) and small.available("river_freshwater")==0 and small.available("chicken_egg")==1 and small.audit().valid,"Actual single atomic stock debit and product credit balance")
	check(not small.commit_livestock_day(first,goods) and small.available("chicken_egg")==1 and small.audit().valid,"Atomic day receipt replay cannot duplicate goods")

func run()->void:
	# Fixture represents a mature Neolithic workforce and stock. Each
	# enclosure is actually built; captured animals use genuine seeded
	# model/receipt identity via the existing delivery boundary, not test actors.
	var w:=Virtual.new()
	if not w.configure_virtual(20261230):check(false,"V2 world");quit(1);return
	catalog=Catalog.new()
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var p=Production.new(catalog)
	var c=make(w,p,0,16)
	var e=Life.new()
	if not e.initialize(w,Plants.new(w.world_seed),null,false):check(false,"Ecology initialized");quit(1);return
	c.livestock_count=Callable(e,"pasture_count");c.livestock_status=Callable(e,"pasture_view")
	check(e.v1_fauna_policy().restricted,"Actual V2 managed births run under bounded V1 fauna policy")
	var plots:Dictionary={}
	for i in Plot.LIVESTOCK_IDS.size():
		var id:String=Plot.LIVESTOCK_IDS[i]
		var b:=_place_plot(w,p,c,id,i)
		if b.is_empty():quit(1);return
		plots[id]=str(b.id)
	var arrival:=30
	check(advance(c,arrival,10000,true),"Six genuine enclosure constructions complete")
	while int(e.tick)/Life.DAY_TICKS<arrival:e.advance_days(arrival,300)
	for id in plots:
		check(c.structurally_ready(plots[id]) and not c.is_operational(plots[id]),"Empty real pen is structurally ready but not operational · "+id)
	check(p.credit_external("barley",100000,"fixture:livestock:feed") and p.credit_external("river_freshwater",100000,"fixture:livestock:water"),"Finite fixture-owned feed and water")
	# Collect genuine stable discoverable source identities from the same world.
	var wanted:Dictionary={"PAN-000051":2,"PAN-000026":3,"PAN-000004":1,"PAN-000005":1,"PAN-000020":2,"PAN-000001":1,"PAN-000002":1,"PAN-000023":1}
	var assigned:Dictionary={"PAN-000051":Plot.PASTURE,"PAN-000026":Plot.BARN,"PAN-000004":"PBL-000093","PAN-000005":"PBL-000093","PAN-000020":"PBL-000098","PAN-000001":"PBL-000099","PAN-000002":"PBL-000099","PAN-000023":"PBL-000204"}
	var discovered:Dictionary={}
	var used:Dictionary={}
	for n in range(24000):
		if wanted.values().all(func(q):return int(q)==0):break
		var pt:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
		if site.is_empty() or not wanted.has(site.model) or wanted[site.model]<=0 or used.has(site.receipt):continue
		var record:Dictionary=c.get_instance(plots[assigned[site.model]])
		var receipt:String=site.receipt
		var ids:Array=e.admit_managed(receipt,site.model,record.lat,record.lon,1,0,record)
		check(ids.size()==1,"Seeded source delivered once to compatible constructed pen · "+site.model)
		if ids.size()!=1:quit(1);return
		check(e.admit_managed(receipt,site.model,record.lat,record.lon,1,0,record).is_empty(),"One capture receipt cannot create a duplicate animal")
		discovered[ids[0]]=receipt;used[receipt]=true;wanted[site.model]-=1
	check(wanted.values().all(func(q):return int(q)==0),"All six plot fixtures acquired actual compatible animals")
	if not wanted.values().all(func(q):return int(q)==0):quit(1);return
	# Preserve the first twelve deterministic capture IDs and add the
	# extra search-only donkey cohort afterwards; never edit biological sex.
	var donkey_sexes:Dictionary={}
	var donkey_count:=0
	var draft:Dictionary=c.get_instance(plots["PBL-000204"])
	for n in range(24000):
		if donkey_count>=3 and donkey_sexes.size()==2:break
		if donkey_count>=5:break
		var pt:Array=w.from_global_meters(16+32*((n*3739)%46870),16+32*((n*2903)%46871))
		var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
		if site.get("model")!="PAN-000024" or used.has(site.receipt):continue
		var ids:Array=e.admit_managed(site.receipt,site.model,draft.lat,draft.lon,1,0,draft)
		check(ids.size()==1,"Search-only adult donkey received valid built draft pen")
		if ids.size()!=1:quit(1);return
		discovered[ids[0]]=site.receipt;used[site.receipt]=true
		donkey_sexes[e.entities[ids[0]].sex]=true;donkey_count+=1
	check(donkey_count>=3 and donkey_sexes.size()==2,"Actual deterministic donkey cohort contains both sexes")
	for id in plots:
		var b:Dictionary=c.get_instance(plots[id])
		check(c.is_operational(b.id) and int(e.pasture_count(b))>0,"Actual managed herd activates each of six plots · "+id)
		check(c.progress(b.id).get("livestock",{}).capacity==int(b.plot_width*b.plot_depth/20),"Tile-area capacity is used by live building presentation")
	var first:String=discovered.keys()[0]
	var parent:Dictionary=e.entities[first]
	var first_pen:Dictionary=c.get_instance(e.husbandry.pen_for(parent.owner))
	var wrong:Dictionary=c.get_instance(plots["PBL-000093"] if first_pen.id!=plots["PBL-000093"] else plots[Plot.BARN])
	check(not e.husbandry.can_assign(wrong,parent.species_key,"stray:SEED:fake",1),"Incompatible plot admission refused")
	var unfinished:Dictionary=first_pen.duplicate(true);unfinished.status="planned"
	check(not e.husbandry.can_assign(unfinished,parent.species_key,"stray:SEED:unfinished",1),"Unfinished pen cannot admit managed animals")
	check(e.admit_managed("stray:SEED:"+str(w.world_seed)+":0:0",parent.species_id,first_pen.lat,first_pen.lon,1,0,first_pen).is_empty(),"Forged wilderness source cannot mint managed population")
	var far:Array=w.geodesic(parent.home_lat,parent.home_lon,200,0)
	check(not e.husbandry.contains_destination(parent,far[0],far[1],w),"Managed enclosure rejects external roaming")
	var base:={"stock":p,"owner":c,"life":e}
	check(_boundary(base,arrival,64),"Initial finite keeper provisioning")
	var initial_stock:int=p.available("river_freshwater")
	check(initial_stock<100000 and e.husbandry.last_day==arrival,"Provisioning really debits the owned water ledger")
	var initial_state:Dictionary=e.husbandry.snapshot()
	check(e.husbandry.prepare(arrival,e,c,p,KEEPERS,"Neolithic") and e.husbandry.snapshot()==initial_state and p.available("river_freshwater")==initial_stock,"Same completed day is idempotent")
	var peer:=_copy_state(w,base)
	var births:=0
	var first_milk_day:=-1
	var poultry_max:=0
	var capacity_ok:=true
	var start_time:=Time.get_ticks_usec()
	for day in range(arrival+1,arrival+601):
		if day==arrival+50:
			peer.life.advance_days(day,1)
			var partial_hash:String=peer.life.state_hash()
			check(peer.life.fast_day==day,"One-work-unit partial livestock day is actually in progress")
			peer=_copy_state(w,peer)
			check(peer.life.state_hash()==partial_hash,"Mid-day save preserves pending animal work and partly consumed rations")
		if not _boundary(base,day,64) or not _boundary(peer,day,7):check(false,"Daily bounded ecology, construction and stock boundary · "+str(day));quit(1);return
		births=int(e.event_counts.births)
		if first_milk_day<0 and p.available("cow_milk")>0:first_milk_day=day
		poultry_max=maxi(poultry_max,int(e.pasture_count(c.get_instance(plots["PBL-000099"]))))
		for id in plots:
			var b:Dictionary=c.get_instance(plots[id])
			if int(e.pasture_count(b))>int(b.plot_width*b.plot_depth/20):capacity_ok=false
		if day in [arrival+30,arrival+90,arrival+180,arrival+300,arrival+600]:
			check(e.state_hash()==peer.life.state_hash() and p.snapshot()==peer.stock.snapshot(),"Deterministic 64-vs-7 work budget replay · day "+str(day))
			peer=_copy_state(w,peer)
	check(capacity_ok,"No pen exceeds its capacity through births or catch-up")
	check(poultry_max==5,"Ten-by-ten poultry plot reaches, but does not exceed, five-animal capacity")
	check(first_milk_day>=arrival+283,"No milk before actual cattle gestation and calving")
	var regenerated:=0;var grazed:=0
	for row in e.husbandry.history.values():regenerated+=int(row.forage_growth);grazed+=int(row.forage_used)
	check(regenerated>0 and grazed>0 and grazed<=regenerated,"Finite seasonal managed forage capacity regenerates and is actually consumed")
	check(births>0 and e.birth_events.size()>0,"Real gestation/incubation elapsed and produced unique juvenile identities")
	var juveniles:=0
	var donkey_births:=0
	for a in e.entities.values():
		if str(a.id).begins_with("B:"):
			juveniles+=1
			if a.species_key=="donkey":donkey_births+=1
			check(e.husbandry.pen_for(a.owner)!="" and e.husbandry.pen_for(a.owner)==e.husbandry.pen_for(e.entity_record(a.mother_id).get("owner","")),"Offspring inherits original managed acquisition receipt and pen")
	check(juveniles>0,"Managed lifecycle yielded retained real juvenile actors")
	check(donkey_births>0,"Actual search-only donkey lifecycle admits its checked foal overlay")
	check(p.available("chicken_egg")>0 and p.available("domestic_turkey_eggs")>0 and p.available("sheep_wool")>0 and p.available("cow_milk")>0,"Fed adult layers, shear cycle and actual lactation yield eggs, wool and milk")
	check(p.available("horse_manure")>0 and p.available("domestic_ostrich_manure")>0,"Draft barn and ostrich plot provide catalog outputs")
	check(p.audit().valid,"Actual production ledger conserves all finite inventory")
	check(e.husbandry.validate_owners(c,e,p.snapshot(),c.current_day()),"All husbandry receipt histories reconcile with actual ledger")
	var raw:Dictionary=e.snapshot()
	var invalid:Dictionary=raw.duplicate(true)
	var raw_pen:String=invalid.managed_livestock.pens.keys()[0]
	invalid.managed_livestock.pens[raw_pen].forage+=1
	var badlife=Life.new();badlife.initialize(w,Plants.new(w.world_seed),null,false)
	check(not badlife.restore(invalid),"Tampered managed grass stock rejects load")
	var missing_stock:Dictionary=p.snapshot()
	var receipts:Array=e.husbandry.supply_ids()
	check(not receipts.is_empty(),"Supply audit exposes actual consumed receipts")
	_benchmark_owner_index(p,receipts)
	missing_stock.reservations.erase(receipts[0])
	check(not e.husbandry.validate_owners(c,e,missing_stock,c.current_day()),"Missing husbandry supply reservation rejects owner reconciliation")
	missing_stock=p.snapshot()
	var produced:Array=e.husbandry.external_ids()
	check(not produced.is_empty(),"Output audit exposes actual credit receipts")
	missing_stock.external[produced[0]].quantity+=1
	check(not e.husbandry.validate_owners(c,e,missing_stock,c.current_day()),"Tampered product quantity rejects owner reconciliation")
	var chicken_source:Dictionary={}
	for actor in discovered:
		if e.entities[actor].species_id=="PAN-000001":chicken_source=e.discovery_for_receipt(discovered[actor]);break
	check(not chicken_source.is_empty(),"Actual adult chicken source for complete session save")
	if not chicken_source.is_empty():_full_save_fixture(w,c.get_instance(plots["PBL-000099"]),chicken_source)
	var deprived:=_copy_state(w,base)
	var prior_deaths:int=deprived.life.event_counts.deaths
	var goods_before:int=deprived.stock.available("chicken_egg")
	# No idle keepers, so no collected products or new water/stock rations.
	for day in range(arrival+601,arrival+615):
		if not _boundary(deprived,day,64,[]):check(false,"Deprived herd day");quit(1);return
	check(deprived.stock.available("chicken_egg")==goods_before,"No worker does not fabricate collected goods")
	check(int(deprived.life.event_counts.deaths)>prior_deaths,"Deprived animals suffer existing mortality rather than immortal herd stock")
	_ledger_limit_fixtures(w,base,arrival+601)
	print("LIVESTOCK_ECONOMY_QA checks=",tested," failures=",failed," days=600 pens=",plots.size()," initial_animals=",discovered.size()," births=",births," milk=",p.available("cow_milk")," eggs=",p.available("chicken_egg")," wool=",p.available("sheep_wool")," receipts=",receipts.size()+produced.size()," forage_grown=",regenerated," grazed=",grazed," milk_day=",first_milk_day," runtime_ms=",(Time.get_ticks_usec()-start_time)/1000," ecology_hash=",e.state_hash())
	quit(1 if failed else 0)
