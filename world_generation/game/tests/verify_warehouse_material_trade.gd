extends "res://game/tests/verify_commissioned_wrought_iron.gd"
## Ordinary seeded, organically paid Classical warehouse. Every construction
## and recipe stock comes from actual opening or wilderness acquisition;
## inherited QA research points are explicitly accelerated, never currency.
const Trade=preload("res://game/scripts/city_player_material_trade.gd")
const Warehouse=preload("res://game/scripts/city_storage_catalog.gd")
const WH:="BLD-000030"
const QA_NEEDS:={"alluvial_clay":250,"limestone":125,"river_gravel":70,"river_sand":30,"river_pebble":100,"cobble":40,"granite":5}
var geology:Array[Dictionary]=[]

func probe_geology(w)->void:
	var seen:Dictionary={}
	for i in 5:
		for z in range(120000,1400000,60000):
			var midpoint:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=midpoint+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-160,161,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz));var ij:=Loose.source_indices(w,p[0],p[1]);var key:=str(ij)
					if seen.has(key):continue
					seen[key]=true
					var d:=Loose.geographic_source(w,ij[0],ij[1])
					if QA_NEEDS.has(d.get("resource_id")):geology.append(d)
	# Exact previously verified source neighbourhoods for harder to find
	# mountain granite and cobble/pebble deposits.
	for witness in [[43811966,87579011],[43811962,87578895],[43804466,87596256]]:
		for dx in range(-12,13):
			for dz in range(-12,13):
				var ij:Array=[int(witness[0])+dx,int(witness[1])+dz];var key:=str(ij)
				if seen.has(key):continue
				seen[key]=true
				var d:=Loose.geographic_source(w,ij[0],ij[1])
				if QA_NEEDS.has(d.get("resource_id")):geology.append(d)

func gather_geology(w,s,day:int)->bool:
	for d in geology:
		var id:String=d.resource_id
		if s.production.available(id)>=int(QA_NEEDS[id]) or not Seeds.accessible(w,d.lat,d.lon,day):continue
		for i in 5:
			var result:Dictionary=s.gather_loose(d.id,d.lat,d.lon,day)
			if not result.ok:break
			if s.production.available(id)>=int(QA_NEEDS[id]):break
	return QA_NEEDS.keys().all(func(id):return s.production.available(id)>=int(QA_NEEDS[id]))

func gather_extended(w,s,e,day:int)->bool:
	# Finite ordinary plant and water receipt APIs only. Need more stock
	# than a short starter scenario because this reaches Classical day 60.
	var target:={"oak_log":700,"oak_branch":100,"common_reed_fiber":50,"common_reed_culm":150}
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot();var seen:Dictionary={}
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			if _water(s)<3800:
				for dx in range(-128,129,16):
					var p:Array=w.from_global_meters(bank+dx,z);var ix:=Loose.source_indices(w,p[0],p[1]);var d:=Loose.geographic_source(w,ix[0],ix[1])
					if d.is_empty() or seen.has(d.id):continue
					seen[d.id]=true
					if d.resource_id not in ["river_freshwater","lake_freshwater"]:continue
					for n in ceili(float(d.capacity)/10.0):
						if not s.gather_loose(d.id,d.lat,d.lon,day).ok:break
						if _water(s)>=3800:break
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180+day):
						if seen.has(item.id):continue
						var loose_id:=""
						if item.asset=="PLT-000026" and s.production.available("oak_branch")<target.oak_branch:loose_id="oak_branch"
						elif item.asset=="PLT-000171" and s.production.available("common_reed_fiber")<target.common_reed_fiber:loose_id="common_reed_fiber"
						elif item.asset=="PLT-000171" and s.production.available("common_reed_culm")<target.common_reed_culm:loose_id="common_reed_culm"
						if not loose_id.is_empty():
							var r:Dictionary=s.gather_selected_loose(e,item,loose_id,item.lat,item.lon)
							if r.ok:seen[item.id]=true
						elif s.gathering.bindings.has(item.asset):
							var binding:Dictionary=s.gathering.bindings[item.asset].lanes;var kind:=""
							if binding.get("wood")=="oak_log" and s.production.available("oak_log")<target.oak_log:kind="wood"
							elif binding.get("edible","") in s.survival._food_ids and s.survival.ration_food_available()<3800:kind="edible"
							if not kind.is_empty():
								if s.gather_plant(e,item,kind,item.lat,item.lon).ok:seen[item.id]=true
			if target.keys().all(func(k):return s.production.available(k)>=int(target[k])) and _water(s)>=3800 and s.survival.ration_food_available()>=3800:
				print("WAREHOUSE_INPUTS stock=",s.production.inventory_snapshot()," food=",s.survival.ration_food_available()," water=",_water(s));return true
	print("WAREHOUSE_INPUTS SHORT stock=",s.production.inventory_snapshot()," food=",s.survival.ration_food_available()," water=",_water(s));return false

func job_day(s,e,instance:String,recipe:String,day:int,workers:int=2)->int:
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":instance,"recipe_id":recipe,"workers":workers},day)
	if not job.ok:printerr("JOB BLOCKED ",recipe," day ",day," ",job);return -1
	return completed_jobs(s,e,[job.job_id],day)

func trade_cmd(q:Dictionary)->Dictionary:
	return {"api":1,"action":"confirm_material_trade","instance_id":q.instance_id,"kind":q.kind,"resource":q.resource,"units":q.units,"amount":q.amount,"serial":q.serial,"day":q.day}

# Extension hook for the independent expanded commodity test. The default
# scenario is unchanged and continues with its original schema1 sale.
func verify_expansion(w,s,e,camp:Array,yard:Dictionary,hearth:Dictionary,split:Dictionary,dryer:Dictionary,day:int)->bool:return true

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Ordinary actual seeded V2 session"):quit(1);return
	s.set_site_async_generation(false)
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual mild location and 30 residents"):quit(1);return
	if not ck(gather_extended(w,s,e,0),"Finite ordinary raw flora and water supply for Classical scenario"):quit(1);return
	probe_geology(w);gather_geology(w,s,0)
	var items:Array=[]
	for id in ["BLD-000031","BLD-000031","BLD-000001","BLD-000001","BLD-000021","BLD-000133"]:
		var item:=paid_plan(w,s,id,camp,0,4)
		if not ck(not item.is_empty(),"Actual paid starter milestone building "+id):quit(1);return
		items.append(item)
	var hearth:Dictionary=items[0]
	var day:=0
	for at in range(1,10):
		day=at
		if not ck(day_to(e,s,day),"Actual elapsed initial workday"):quit(1);return
		gather_geology(w,s,day)
		if day>=3 and items.all(func(item):return s.construction.is_operational(item.id)):break
	if not ck(QA_NEEDS.keys().all(func(id):return s.production.available(id)>=int(QA_NEEDS[id])),"Exact actual finite geological stock for later construction: "+str(s.production.inventory_snapshot())):quit(1);return
	if not ck(s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id) and s.research.restore({"schema":1,"earned":mini(80,day*24),"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual elapsed era; explicit QA inherited point acceleration"):quit(1);return
	if not ck(buy_family(s,Trade.ID,day) and buy_family(s,"BLD-000040",day) and s.command({"api":1,"action":"research_unlock","research_id":"currency_cloth"},day).ok,"Actual ordered Neolithic and currency purchases"):quit(1);return
	var split:Dictionary=items[5];var kiln:=paid_plan(w,s,"BLD-000040",camp,day,4);var yard:=paid_plan(w,s,Trade.ID,camp,day,4)
	if not ck(not split.is_empty() and not kiln.is_empty() and not yard.is_empty(),"Actual paid construction of three real workshops and trade site"):quit(1);return
	# Home construction uses available volunteers and exact finite material.
	var homes:Array=[]
	for i in 6:
		var home:=paid_plan(w,s,"BLD-000002",camp,day,2)
		if not ck(not home.is_empty(),"Actual paid reed shelter "+str(i)):quit(1);return
		homes.append(home)
	# The kiln and later dryer use actual produced reed thatch.
	for i in 4:
		day=job_day(s,e,hearth.id,"reed_thatch_handbundle",day)
		if not ck(day>=0,"Actual thatch production labor"):quit(1);return
	var dryer:=paid_plan(w,s,"BLD-000132",camp,day,4)
	if not ck(not dryer.is_empty(),"Actual paid drying shelter"):quit(1);return
	for at in range(day+1,day+16):
		day=at
		if not ck(day_to(e,s,day),"Actual completed yard, housing and workshops"):quit(1);return
		if [split,kiln,yard,dryer].all(func(x):return s.construction.is_operational(x.id)):break
	if not ck([split,kiln,yard,dryer].all(func(x):return s.construction.is_operational(x.id)) and s.construction.finished_structures()>=12,"Actual completed Classical prerequisite building count"):quit(1);return
	# Real manufactured dry fuel. The independent thermal owner may consume
	# some on cold days; production below always checks actual available fuel.
	var need_dry:=56
	for i in 30:
		if s.production.available("green_firewood")<10:
			day=job_day(s,e,split.id,"split_oak_log",day)
			if not ck(day>=0,"Actual log to green fuel"):quit(1);return
			continue
		day=job_day(s,e,dryer.id,"dry_firewood",day)
		if not ck(day>=0,"Actual green fuel to dry fuel"):quit(1);return
		if s.production.available("dry_firewood")>=need_dry:break
	if not ck(s.production.available("dry_firewood")>=46,"Actual available kiln fuel before ceramic production"):quit(1);return
	for i in 13:
		day=job_day(s,e,kiln.id,"brick_from_clay",day)
		if not ck(day>=0,"Actual fired brick batch "+str(i)):quit(1);return
	for i in 8:
		day=job_day(s,e,kiln.id,"village_kiln_roof_tile",day)
		if not ck(day>=0,"Actual roof tile batch "+str(i)):quit(1);return
	if not ck(s.production.available("fired_brick")==104 and s.production.available("roof_tile")==64,"Exact actual kiln-made construction goods"):quit(1);return
	if day<60:
		if not ck(day_to(e,s,60),"Actual elapsed Classical milestone"):quit(1);return
		day=60
	if not ck(s.current_era()=="Classical" and buy_family(s,"BLD-000195",day) and buy_family(s,WH,day),"Actual Classical materials and warehouse entitlement"):quit(1);return
	var stone:=paid_plan(w,s,"BLD-000195",camp,day,12)
	if not ck(not stone.is_empty(),"Actual paid Classical stonecutting workshop"):quit(1);return
	for at in range(day+1,day+40):
		day=at
		if not ck(day_to(e,s,day),"Actual stonecutting workshop construction workday"):quit(1);return
		if s.construction.is_operational(stone.id):break
	if not ck(s.construction.is_operational(stone.id) and construction_bills(s,stone),"Exact paid stonecutting worksite"):quit(1);return
	for i in 4:
		day=job_day(s,e,stone.id,"limestone_block",day)
		if not ck(day>=0,"Actual cut limestone batch"):quit(1);return
	for i in 2:
		if s.production.available("dry_firewood")<2:
			for j in 2:
				day=job_day(s,e,split.id,"split_oak_log",day)
				if not ck(day>=0,"Actual additional green fuel"):quit(1);return
			day=job_day(s,e,dryer.id,"dry_firewood",day)
			if not ck(day>=0,"Actual additional drying"):quit(1);return
		day=job_day(s,e,kiln.id,"village_kiln_quicklime",day)
		if not ck(day>=0,"Actual abstract limestone processing batch"):quit(1);return
		day=job_day(s,e,stone.id,"stonework_slaked_lime",day)
		if not ck(day>=0,"Actual owned slaked base stock"):quit(1);return
	for i in 3:
		day=job_day(s,e,stone.id,"stonework_lime_mortar",day)
		if not ck(day>=0,"Actual owned mortar batch"):quit(1);return
	if not ck(s.production.available("cut_limestone_block")==32 and s.production.available("lime_mortar")==33 and s.production.available("fired_brick")==104 and s.production.available("roof_tile")==64 and s.production.available("oak_log")>=155,"Every warehouse material organically present"):quit(1);return
	var q:Dictionary=s.material_trade_quote(yard.id,"sale","oak_log",5,yard.lat,yard.lon,day)
	if not ck(q.ok and s.command_material_trade(trade_cmd(q),yard.lat,yard.lon,day).ok and s.money.public_balance==15,"Actual initial sale at genuine material yard only"):quit(1);return
	if not verify_expansion(w,s,e,camp,yard,hearth,split,dryer,day):quit(1);return
	var earlier:Dictionary=s.material_trade_view(yard.id,yard.lat,yard.lon,day)
	# Warehouse vendor access must not grant construction coin or another
	# merchant inventory. The historical 760-hour bill remains unchanged.
	var warehouse:=paid_plan(w,s,WH,camp,day,12)
	if not ck(not warehouse.is_empty() and s.money.public_balance==15,"Paid original warehouse blueprint; no OriginCoin charge"):quit(1);return
	for at in range(day+1,day+40):
		day=at
		if not ck(day_to(e,s,day),"Actual warehouse construction and named labor"):quit(1);return
		if s.construction.is_operational(warehouse.id):break
	if not ck(s.construction.is_operational(warehouse.id) and construction_bills(s,warehouse) and s.construction.definition(WH)==Warehouse.definition(WH) and s.money.public_balance==15,"Exact original 5000-capacity warehouse paid and completed; no automatic wealth"):quit(1);return
	var before:Dictionary=s.material_trade_view(warehouse.id,warehouse.lat,warehouse.lon,day)
	ck(before.ok and before.player_balance==earlier.player_balance and before.merchant_balance==earlier.merchant_balance and before.rows.filter(func(row):return row.id=="oak_log")[0].merchant==25,"Same finite counterpart inventory at both actual paid sites")
	var owned:int=s.production.available("cobble")
	if not ck(owned>=5 and owned<=500,"Exact available gathered stone remaining"):quit(1);return
	var cache:Dictionary=s.construction.local_cache_view(warehouse.id,warehouse.lat,warehouse.lon,day)
	if not ck(cache.capacity==5000,"Original local custody capacity preserved"):quit(1);return
	var deposit:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":warehouse.id,"resource_id":"cobble","units":owned,"serial":cache.next_serial},warehouse.lat,warehouse.lon,day)
	if not ck(deposit.ok and s.production.available("cobble")==0 and not s.material_trade_quote(warehouse.id,"sale","cobble",1,warehouse.lat,warehouse.lon,day).ok,"Held warehouse lot is not sellable available inventory"):quit(1);return
	var withdraw:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":warehouse.id,"lot_id":deposit.receipt},warehouse.lat,warehouse.lon,day)
	if not ck(withdraw.ok and s.production.available("cobble")==owned,"Actual same whole owned lot retrieved before sale"):quit(1);return
	q=s.material_trade_quote(warehouse.id,"sale","cobble",5,warehouse.lat,warehouse.lon,day)
	if not ck(q.ok and s.command_material_trade(trade_cmd(q),warehouse.lat,warehouse.lon,day).ok and s.money.public_balance==20 and s.production.available("cobble")==owned-5,"Actual retrieved five stone units sold at Classical warehouse"):quit(1);return
	var final:=checkpoint(w,s,e,camp);var hash:=JSON.stringify(final,"",true,true).sha256_text()
	ck(s.production.audit().valid and s.money.audit().valid and s.production.snapshot().external.keys().all(func(id):return str(id).begins_with("camp:") or str(id).begins_with("loose:") or str(id).begins_with("gather:")),"No fabricated construction or merchandise stock; both ledgers reconcile")
	var loaded:=s.load_snapshot(final)
	ck(not loaded.is_empty() and checkpoint(w,s,loaded.ecology,camp)==final,"Exact paid warehouse, local custody and shared trade history save")
	var forged:=final.duplicate(true);forged.player_material_trade.rows[1].instance_id=yard.id
	ck(s.load_snapshot(forged).is_empty(),"Shared merchant cannot switch receipt-bound warehouse sale to another paid yard")
	print("WAREHOUSE_MATERIAL_TRADE_QA checks=",checks," failures=",failures," day=",day," capacity=5000 player=20 state_sha256=",hash)
	s.close_site_clearance();quit(1 if failures else 0)
