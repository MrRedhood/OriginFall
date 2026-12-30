extends "res://game/tests/verify_construction.gd"
const V=preload("res://game/scripts/virtual_world.gd")
const Eco=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Hunt=preload("res://game/scripts/citizen_hunting.gd")
const Research=preload("res://game/scripts/settlement_research.gd")

func seeded_game(w,e,day:int,species:String="")->Dictionary:
	# Find actual deterministic procedural wild game. This never inserts an
	# arbitrary entity, fabricates a death, or grants carcass stock.
	for iz in range(1,15):
		for ix in range(1,15):
			var p:Array=w.from_global_meters(ix*95000.0,iz*95000.0)
			var ids:Array=e.native_candidates(p[0],p[1])
			if not ids.has("FAU-000030") and not ids.has("FAU-000031"):continue
			var t:Vector2i=e.tile(p[0],p[1])
			for dx in range(-1,2):
				for dz in range(-1,2):
					var tile:=t+Vector2i(dx,dz)
					for a in e._planned_native_cohort(tile,e.key(tile)):
						if a.species_id not in Hunt.BASIC or (not species.is_empty() and a.species_id!=species) or a.get("life_stage")!="adult" or int(a.represented_count)!=1:continue
						var roll:=int(("%s:%s:%d:hunt"%[w.world_seed,a.id,day]).sha256_text().substr(0,8).hex_to_int()%100)
						if roll>=70:continue
						for bearing in [0.0,0.8,1.6,2.4,3.2,4.0,4.8,5.6]:
							var camp:Array=w.geodesic(a.lat,a.lon,16.0*cos(bearing),16.0*sin(bearing))
							if not Camp.site(w,camp[0],camp[1]).is_empty():continue
							if e._ensure_patch(tile,true):
								var live:Dictionary=e.entities[a.id]
								# The nearest eligible animal must match the roll.
								var found:=false
								for row in e._nearby({"id":"","lat":camp[0],"lon":camp[1]},Hunt.REACH_M):
									var target:Dictionary=e.entities[row.id]
									if Hunt._eligible(e,target) and Hunt._reachable(w,camp,target,day):
										found=row.id==a.id;break
								if found:return {"id":str(live.id),"point":camp}
	return {}

func advance_stock(stock,day:int)->bool:
	for i in 1000:
		if stock.advance_budget(day*24,1000).complete:return true
	return false

func check_advanced(w)->void:
	var day:=60
	var e:=Eco.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false),"Separate actual advanced ecology owner")
	e.tick=day*Eco.DAY_TICKS
	var selected:=seeded_game(w,e,day,"FAU-000030")
	check(not selected.is_empty(),"Actual eligible native deer for advanced processing")
	if selected.is_empty():return
	var camp:=Camp.new();camp.populate(selected.point[0],selected.point[1])
	var stock=Production.new(catalog);var owner=make(w,stock,0,2)
	owner.assign_camp(camp.point)
	var planned:Dictionary={}
	var d:Dictionary=owner.definition(Hunt.FAT_STATION)
	add_materials(stock,d,"specialist-station",8)
	for distance in [30.0,50.0,80.0]:
		for bearing in range(12):
			var angle:=float(bearing)*TAU/12
			var p:Array=w.geodesic(camp.point[0],camp.point[1],distance*cos(angle),distance*sin(angle))
			var assessment:Dictionary=owner.assess(Hunt.FAT_STATION,p[0],p[1],0,["stone_tools"],"Neolithic",0)
			if assessment.ok:
				planned=owner.place(Hunt.FAT_STATION,p[0],p[1],0,["stone_tools"],true,"Neolithic",0)
				if planned.ok:break
		if planned.get("ok",false):break
	check(planned.get("ok",false),"Actual Smoke-Curing Hut plan from real terrain and owned stage stock")
	if not planned.get("ok",false):return
	check(owner.set_crew(planned.instance.id,16).ok,"Actual assigned construction crew")
	check(advance(owner,day,1000,true) and owner.is_operational(planned.instance.id),"Actual material consumption and operational specialist facility")
	check(Hunt.advanced_ready(owner,stock,["stone_tools"],"Neolithic").is_empty(),"Station alone grants no specialist method")
	var research:=Research.new();research.bind(owner,catalog,["stone_tools"])
	# Test a legitimate already-earned schema-1 balance migrated by the real
	# research owner, then make the actual purchase at the completed day.
	var cost:int=int(research.nodes["animal_processing"].cost)
	check(cost>0,"Actual specialist research price")
	var prior:={"schema":1,"earned":cost,"spent":0,"last_day":day,"purchased":{},"legacy":[]}
	check(research.restore(prior,day,1,["stone_tools"]),"Migrate explicit existing research credit fixture")
	check(research.buy("animal_processing",1,day).ok and Hunt.METHOD in research.techs() and research.points()==0,"Actual specialist method purchase consumes central research points")
	check(Hunt.advanced_ready(owner,stock,research.techs(),"Neolithic").is_empty(),"Method and completed facility still require an owned tool blank")
	check(stock.credit_external("flint",1,"fixture:advanced-tool-blank"),"Explicit fixture tool blank")
	var r:Dictionary=e.advance_citizen_hunt(camp,owner,stock,research.techs(),"Neolithic",day)
	check(r.ok and r.advanced and r.resources.has("deer_fat") and r.resources.has("deer_bone") and r.resources.has("deer_sinew"),"Real specialized deer outputs unlocked by complete processing prerequisites")
	if not r.ok:printerr(r);return
	var tool_id:="hunt-tool:%s:%d"%[w.world_seed,day]
	var tool:Dictionary=stock.reservation(tool_id)
	check(tool.get("status")=="consumed" and tool.get("requirements")=={"flint":1} and stock.available("flint")==0,"Real owned specialist material consumed in one receipt")
	check(stock.audit().valid,"Advanced tool debits and byproduct credits conserve stock")
	var other:=Eco.new();check(other.initialize(w,Plants.new(w.world_seed),null,false) and other.restore(e.snapshot()),"Advanced hunt source and typed claims restore")
	var union:={"camp":camp.snapshot(),"construction":owner.snapshot(),"production":stock.snapshot(),"ecology":e.snapshot(),"research":research.snapshot()}
	var audit:=Hunt.cross_owner_tool_receipts(union)
	check(audit.ok and audit.receipts.has(tool_id),"Cross-owner validation reconciles exact actual station, research purchase and tool receipt")
	var bad:=union.duplicate(true);bad.production.reservations.erase(tool_id)
	check(not Hunt.cross_owner_tool_receipts(bad).ok,"Missing tool spend rejected on save restore")
	bad=union.duplicate(true);bad.research.purchased.clear()
	check(not Hunt.cross_owner_tool_receipts(bad).ok,"Unpurchased method rejected on save restore")

func check_named_hunt(w)->void:
	var day:=60
	var e:=Eco.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false),"Named hunt uses real ecology")
	e.tick=day*Eco.DAY_TICKS
	var selected:=seeded_game(w,e,day,"FAU-000030")
	check(not selected.is_empty(),"Real eligible seeded game for named hunt")
	if selected.is_empty():return
	var camp:=Camp.new();camp.populate(selected.point[0],selected.point[1])
	var stock=Production.new(catalog)
	check(advance_stock(stock,day-1),"Named hunt prior stock day")
	var owner=make(w,stock,day-1,2)
	owner.assign_camp(camp.point)
	var registry=preload("res://game/tests/verify_city_citizen_careers.gd").Registry.new()
	var survival=preload("res://game/scripts/city_citizen_survival.gd").new(w,stock,owner,camp)
	registry.people=survival.all_residents();registry.day=day-1
	var Career=preload("res://game/scripts/city_citizen_careers.gd")
	var career=Career.new(w,owner)
	check(career.restore({},day-1,registry),"Named hunt career starts prior day")
	check(career.prepare_workday(day,registry,stock) and advance(owner,day,128,true),"Actual named hunt day calendar")
	check(career.finish_base_work(day,stock) and career.authorize_hunt(day,e.hunting_state),"Two willing hunters selected before real trip")
	check(not career.record_hunt(day,true,e.hunting_state),"No invented hunt without actual attempt")
	var result:Dictionary=e.advance_citizen_hunt(camp,owner,stock,["stone_tools"],"Stone Age",day,0,2)
	check(result.ok,"Actual procedural hunt performed")
	check(career.record_hunt(day,true,e.hunting_state) and career.authorize_water(day,0).is_empty() and career.record_water(day,null) and career.advance_day(day,registry,null,null).ok,"Named actual hunting receipt recorded")
	registry.day=day
	check(career.view().current_counts.hunter==2 and stock.audit().valid,"Two actual distinct hunters; physical stock conserved")
	var saved:Dictionary=career.snapshot()
	var restored=Career.new(w,owner)
	check(restored.restore(JSON.parse_string(JSON.stringify(saved)),day,registry,null,null,null,stock,null,e.hunting_state),"Named hunt restored with actual prey claim receipt")
	var bad:Dictionary=saved.duplicate(true)
	bad.plan.hunt_evidence.claims=["forged"];bad.last_plan.hunt_evidence.claims=["forged"]
	check(not restored.restore(bad,day,registry,null,null,null,stock,null,e.hunting_state),"Forged hunt claim rejected")

func run()->void:
	catalog=Catalog.new()
	var w=V.new()
	check(w.configure_virtual(2026122947) and catalog.valid,"Actual seeded V2 world and production catalog")
	var e:=Eco.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false),"Actual independent ecology")
	# Explicit completed-day test fixture; actual identity, terrain and stock
	# transactions below are still the ordinary owner code.
	e.tick=3*Eco.DAY_TICKS
	var selected:=seeded_game(w,e,3)
	check(not selected.is_empty(),"Actual nearby native deer/rabbit and legal camp")
	if selected.is_empty():quit(1);return
	var camp:=Camp.new();camp.populate(selected.point[0],selected.point[1])
	var stock=Production.new(catalog)
	check(advance_stock(stock,3),"Real completed production hours")
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var owner=make(w,stock,3,2)
	owner.assign_camp(camp.point)
	var original:Dictionary=e.snapshot()
	var before:Dictionary=stock.inventory_snapshot()
	var failed_hunt:Dictionary=e.advance_citizen_hunt(camp,owner,stock,["stone_tools"],"Stone Age",3,29)
	check(not failed_hunt.ok and e.entities[selected.id].alive and before==stock.inventory_snapshot(),"Farms already occupied free workers: no kill or stock")
	var restored:=Eco.new()
	check(restored.initialize(w,Plants.new(w.world_seed),null,false) and restored.restore(original),"Restore actual native source before independent scenario")
	e=restored
	var result:Dictionary=e.advance_citizen_hunt(camp,owner,stock,["stone_tools"],"Stone Age",3)
	check(result.ok and int(result.crew)==2 and result.source_id==selected.id,"Actual citizen group hunt consumes nearby wild animal")
	if not result.ok:printerr(result);quit(1);return
	var animal:Dictionary=e.entities[result.source_id]
	check(not animal.alive and animal.death_reason==Hunt.DEATH_REASON,"Wildlife authority recorded actual mortality")
	var claimed:=0
	for key in result.resources:claimed+=int(result.resources[key])
	check(animal.carcass_player_units==claimed and animal.carcass_created==animal.carcass_consumed+animal.carcass_remaining,"Meat and hide share one finite carcass pool")
	check(result.resources.has("deer_hide") or result.resources.has("rabbit_pelt"),"Basic raw hide/pelt actually yielded")
	check(not result.advanced and stock.available("deer_fat")==0 and stock.available("deer_bone")==0 and stock.available("rabbit_bone")==0,"No specialized byproducts before research")
	var after:Dictionary=stock.inventory_snapshot()
	check(not e.advance_citizen_hunt(camp,owner,stock,["stone_tools"],"Stone Age",3).ok and after==stock.inventory_snapshot(),"Same completed day never duplicates hunt")
	check(stock.audit().valid,"Production ledger conserves all credits")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(e.snapshot(),"",true,true))
	var other:=Eco.new();check(other.initialize(w,Plants.new(w.world_seed),null,false) and other.restore(saved),"Hunted wildlife, receipts and clock restore")
	var raw:=saved.duplicate(true);raw.citizen_hunting.records[result.source_id].crew=1
	check(not other.restore(raw),"Tampered crew record rejected")
	raw=saved.duplicate(true);raw.citizen_hunting.records.clear()
	check(not other.restore(raw),"Missing mortality provenance rejected")
	raw=saved.duplicate(true);raw.citizen_hunting.records[result.source_id].claim_ids.append("invented")
	check(not other.restore(raw),"Forged yield receipt denied")
	# Actual ordinary salvage remains finite for wildlife and players.
	var salvage:Dictionary=e.collect_carcass(result.source_id,animal.lat,animal.lon,stock,"Stone Age",true)
	check(salvage.ok and e.entities[result.source_id].carcass_player_units==claimed+int(salvage.units),"Ordinary scavenging uses the same remaining stock")
	var with_salvage:=Eco.new()
	check(with_salvage.initialize(w,Plants.new(w.world_seed),null,false) and with_salvage.restore(e.snapshot()),"Combined hunting/salvage restore")
	# Full basic camp cannot access specialist work just by providing knowledge
	# or a stone blank. It requires a real operational facility.
	check(stock.credit_external("flint",1,"fixture:tool-blank"),"Explicit test-only stock fixture")
	check(Hunt.advanced_ready(owner,stock,["stone_tools",Hunt.METHOD],"Neolithic").is_empty(),"Knowledge and blank alone cannot produce fat")
	check(not Hunt.feather_ready(owner,stock,["stone_tools",Hunt.METHOD],"Bronze Age"),"No specialist feather collection without workshop")
	check_advanced(w)
	check_named_hunt(w)
	print("CITIZEN_HUNTING_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
