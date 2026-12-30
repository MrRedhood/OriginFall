extends "res://game/tests/verify_city_crop_farms.gd"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Sites=preload("res://game/scripts/wild_seed_sites.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Visuals=preload("res://game/scripts/city_crop_visuals.gd")
class Field15World extends FieldWorld:
	var revision:=15
	func flora_revision()->int:return revision
	func sample(lat:float,lon:float,day:int)->Dictionary:
		var a:=super.sample(lat,lon,day);a["temp"]=23.0;return a

func run()->void:
	catalog=Catalog.new()
	if not catalog.valid:check(false,"Actual production catalog");quit(1);return
	var old:=VWorld.new();var now:=VWorld.new();var replay:=VWorld.new()
	if not old.configure_virtual(20261230,Coordinates.SIDE_M,0,14) or not now.configure_virtual(20261230,Coordinates.SIDE_M,0,15) or not replay.configure_virtual(20261230,Coordinates.SIDE_M,0,15):
		check(false,"Explicit old and new actual V2 geographic revisions");quit(1);return
	check(World.flora_contract(14)!="" and World.flora_contract(15)!=World.flora_contract(14),"Exact separate revision fingerprint and unchanged prior contract")
	check(not VWorld.new().configure_virtual(1,Coordinates.LEGACY_SIDE_M,0,15) and not World.new().new_world(1,15),"New field cohort V2 only")
	check(Farm.FIELD15_CROPS.size()==11 and Sites.FIELD15_STOCK.size()==11 and Farm.CROPS.size()-Farm.FIELD15_CROPS.size()==70,"Eleven exact additive field crop identities")
	var found:Dictionary={};var prior:Dictionary={};var positives:=0;var added:=0;var misses:=0;var preserved:=true;var correct:=true
	for z in 110:
		for x in 110:
			var pt:Array=now.from_global_meters(1016.0+x*13600+32*(z%7),1016.0+z*13600+32*(x%5))
			var id:=Sites.cell_id(now,pt[0],pt[1])
			var a:=Sites.definition(old,id);var b:=Sites.definition(now,id)
			if not a.is_empty():
				positives+=1
				if a!=b:preserved=false
				if prior.is_empty() and Sites.accessible(old,a.lat,a.lon,0):prior=a
			elif not b.is_empty():
				added+=1
				if b!=Sites.definition(replay,id) or not b.evidence.contains(Sites.FIELD15_POLICY) or b.capacity<1 or b.capacity>4 or b.interval!=0 or b.rate!=0 or b.resource_id not in Sites._field15_options(now.sample_base(b.lat,b.lon,180)):correct=false
				if not found.has(b.resource_id) and Sites.accessible(now,b.lat,b.lon,0):found[b.resource_id]=b
			else:misses+=1
	# Explicit actual seeded dry-bank witness outside the coarse uniform grid.
	var bank_witness:=0
	if not found.has("wild_rice_grain"):
		var id:="SEED:20261230:13803:21562"
		var bank:=Sites.definition(now,id)
		if Sites.definition(old,id).is_empty() and bank.get("resource_id")=="wild_rice_grain" and bank==Sites.definition(replay,id) and Sites.accessible(now,bank.lat,bank.lon,0):
			found[bank.resource_id]=bank;bank_witness=1
	check(found.has("wild_rice_grain"),"Actual dry freshwater bank propagation source")
	check(preserved and positives>200,"All previous real seed-positive cells unchanged")
	check(correct and added>100 and misses>5000 and found.size()==11,"All 11 new genuine finite habitat-matched crop propagules discovered")
	print("FIELD15_SOURCES previous=",positives," new=",added," misses=",misses," species=",found.size()," bank_witness=",bank_witness," ",found.keys())
	if found.size()!=11 or prior.is_empty():quit(1);return
	var s:=Session.new();var e:=Ecology.new()
	if not s.configure(now) or not e.initialize(now,Plants.new(now.world_seed),null,false) or not s.ensure_gathering(e):
		check(false,"Actual independent session and ecology");quit(1);return
	check(s.production.inventory_snapshot().is_empty(),"No seed stock before actual collection")
	for seed in Farm.FIELD15_CROPS:
		var q:Dictionary=found[seed]
		check(not s.gather_loose(q.id,prior.lat,prior.lon,0).ok,"Foreign source rejected "+seed)
		var r:=s.gather_loose(q.id,q.lat,q.lon,0)
		check(r.ok and r.resource_id==seed and r.units==q.capacity and s.production.available(seed)==q.capacity,"Real finite source transfer "+seed)
		check(not s.gather_loose(q.id,q.lat,q.lon,0).ok,"No duplicate seed transfer "+seed)
		check(not Farm.crop_supported_at_revision(seed,14) and Farm.crop_supported_at_revision(seed,15) and catalog.has_resource(seed) and catalog.has_resource(Farm.CROPS[seed].get("output",seed)),"Exact catalog and generation gating "+seed)
	var saved:=s.snapshot(e);var anchor:Dictionary=found["basil_seed"]
	var regions:=Regions.new();regions.configure(now.world_seed)
	var pt:Array=now.global_meters(anchor.lat,anchor.lon)
	saved.view={"lat":anchor.lat,"lon":anchor.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(pt[0],pt[1],now.side_length_m),"virtual_region_state":regions.snapshot()}
	var decoded:Dictionary=JSON.parse_string(JSON.stringify(saved,"",true,true))
	var loaded:=s.load_snapshot(decoded)
	check(not loaded.is_empty() and s.production.audit().valid,"Actual V2 rev15 full session restore with finite seed receipts")
	if loaded.is_empty():quit(1);return
	for seed in found:
		var q:Dictionary=found[seed]
		check(s.production.available(seed)==q.capacity and s.loose.sites[q.id].remaining==0,"No seed refill after restore "+str(seed))
	# Retain the exact source-collected input quantities in a real construction
	# and production-owner fixture with controlled weather, independently of
	# thousands of daily climate samples and unrelated citizens.
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=Field15World.new();var p:=Production.new(catalog)
	var day:=240
	check(prod_advance(p,day*24,10000),"Field owner clock")
	var c=make(w,p,day,16);var fields:Dictionary={}
	var index:=0
	for seed in Farm.FIELD15_CROPS:
		var area:int=found[seed].capacity
		check(p.credit_external(seed,area,"fixture:field15:"+seed),"Explicit actual discovery quantity fixture "+seed)
		var id:=_field(w,p,c,"PBL-000114" if seed=="wild_rice_grain" else "PBL-000115",750100+100*index,area,1,day)
		if id.is_empty():quit(1);return
		fields[seed]=id;index+=1
		check(c.set_crew(id,1).ok,"Named field construction capacity")
	day+=10
	check(advance(c,day,1000,true),"Complete actual 11 farm plots")
	for id in fields.values():
		check(c.is_operational(id),"Exact operational farm "+id)
		c.set_crew(id,0)
	var f:=Farm.new(w,p,c)
	check(f.valid,"Vegetable farm owner")
	w.revision=14
	check(not f.sow(fields.basil_seed,"basil_seed",day,["wood.basic"],"Neolithic").ok,"New crop denied on old world generation")
	w.revision=15
	var waiting:Dictionary={}
	var auth=["wood.basic","research.agriculture_specialized"]
	check(not f.sow(fields.basil_seed,"wild_rice_grain",day,auth,"Copper Age").ok,"Wild rice cannot use dryland farm")
	check(not f.sow(fields.wild_rice_grain,"basil_seed",day,auth,"Copper Age").ok,"Ordinary herb cannot use wild rice paddy")
	for seed in Farm.FIELD15_CROPS:
		var output:String=Farm.CROPS[seed].get("output",seed)
		if Farm.CROPS[seed].get("required_research","")=="agriculture_specialized":
			check(not f.sow(fields[seed],seed,day,["wood.basic"],"Copper Age").ok and not f.sow(fields[seed],seed,day,auth,"Neolithic").ok,"Industrial fibre requires actual paid specialist method and era "+seed)
		check(not f.sow(fields[seed],seed,day,["wood.basic"],"Stone Age").ok,"Research/era gating "+seed)
		if Calendar.season_slot(day) not in Farm.CROPS[seed].sow:
			waiting[seed]=true
			check(not f.sow(fields[seed],seed,day,auth,"Copper Age").ok,"Out-of-season sow rejected "+seed)
			continue
		check(f.sow(fields[seed],seed,day,auth,"Copper Age").ok and p.available(seed)==0,"Actual exact propagule debit "+seed)
		check(not f.harvest(fields[seed],day).ok and p.available(output)==0,"No premature crop output "+seed)
	var start:=day
	while day<start+1000 and (not f.active.is_empty() or not waiting.is_empty()):
		day+=1
		if not _day(c,f,day,3):check(false,"Daily bounded crop advancement");quit(1);return
		for seed in waiting.keys():
			if Calendar.season_slot(day) in Farm.CROPS[seed].sow and f.sow(fields[seed],seed,day,auth,"Copper Age").ok:
				check(p.available(seed)==0,"Exact seasonal delayed debit "+seed)
				waiting.erase(seed)
		if day==start+25:
			var peer:=Farm.new(w,p,c)
			if not peer.restore(JSON.parse_string(JSON.stringify(f.snapshot())),day,p.snapshot()):check(false,"Progressed vegetable field save");quit(1);return
			check(peer.snapshot()==f.snapshot(),"Exact mid-growth save/load")
			f=peer
			for id in fields.values():
				if not f.active.has(id):continue
				var state:=Visuals.from_owner(f,id)
				check(not state.is_empty() and Visuals.valid_state(state),"Authoritative growth visual state "+id)
		for id in fields.values():
			var cycle:Dictionary=f.rows.get(f.active.get(id,""),{})
			if not cycle.is_empty() and int(cycle.mature_day)>=0 and int(cycle.harvest_order_day)<0 and Calendar.season_slot(day) in Farm.CROPS[cycle.crop].harvest:
				check(f.harvest(id,day).ok,"Seasonal mature harvest "+cycle.crop)
	var total:=0
	check(waiting.is_empty(),"All crop orders reached a valid sow season")
	for seed in Farm.FIELD15_CROPS:
		var output:String=Farm.CROPS[seed].get("output",seed)
		var expected:int=found[seed].capacity*Farm.CROPS[seed].yield
		check(p.available(output)==expected,"Exact final crop harvest "+seed+" → "+output)
		if seed!=output:check(p.available(seed)==0,"No invented seed return for "+seed)
		total+=p.available(output)
	check(f.active.is_empty() and f.expected_external_ids().size()==11 and f.expected_reservation_ids().size()==11 and p.audit().valid,"All 11 actual field labor/seed/product receipts conserve")
	var restored:=Farm.new(w,p,c)
	check(restored.restore(f.snapshot(),day,p.snapshot()),"Completed crop history exact restore")
	var bad:Dictionary=p.snapshot();bad.external.erase(f.expected_external_ids()[0])
	check(not restored.restore(f.snapshot(),day,bad),"Missing crop product receipt rejected")
	var camp:=Camp.new();camp.populate(0,0);c.assign_camp(camp.point)
	var life:=Survival.new(w,p,c,camp)
	check(life.restore({},day,p.snapshot()),"Actual survival boundary")
	for seed in Farm.FIELD15_CROPS:
		var output:String=Farm.CROPS[seed].get("output",seed)
		check(seed not in life._food_ids and output not in life._food_ids,"Raw botanical industrial or unprocessed crop cannot become ready ration "+output)
	check(p.credit_external("rainwater",30,"fixture:field15:ration_water"),"Finite water fixture")
	check(advance(c,day+1,1000,true),"Next completed stock boundary")
	var ration:=life.advance_day(day+1)
	check(ration.ok and ration.food==0 and ration.water==30 and p.audit().valid,"Actual citizen survival refuses raw unprocessed crop and fibre stock")
	print("FIELD15_QA checks=",tested," failures=",failed," total_harvest=",total," day=",day)
	quit(1 if failed else 0)
