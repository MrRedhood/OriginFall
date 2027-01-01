extends "res://game/tests/verify_village_kiln_roof_tile.gd"
## Exact original two paid sites, no new recipe/definition IDs. Actual
## original riverbank and new finite fireclay supplies. Every input and
## ration is actual opening or gathered stock. Fuel is produced from
## owned opening branches through real existing paid jobs.
const Loose=preload("res://game/scripts/loose_sources.gd")
const BallClay=preload("res://game/scripts/ball_clay_margin_stock.gd")
const Fireclay=preload("res://game/scripts/fireclay_margin_stock.gd")
const Seeds=preload("res://game/scripts/wild_seed_sites.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
const Paid=preload("res://game/scripts/city_paid_kiln.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Reference=preload("res://game/scripts/recipe_reference_status.gd")
const COMPLEX:="BLD-000262"
const TILE:="BLD-000282"
const TARGETS:={"ball_clay":12,"fireclay":36,"alluvial_clay":80,"river_gravel":16,"limestone":24}
const FIRECLAY_SHA:="9efa166724cff50bd222b88f8c41d520eaeb97dcd6e34252d7ea9f8215c85fbd"
const SILICA_GEOGRAPHY_SHA:="842c982b6fc00c2cc0e560974b02703bd4d0e7376128668b887617ade5006f60"
const OUTCROP_GEOGRAPHY_SHA:="46d094e59f092ca6e946f3687a0f1f2cd9b8e29798853075fdd1d4c6e19b8cdc"
const OLD_GEOGRAPHY_SHA:="db45f2129f493bc88717482226e9d4f616666d422307da7595c55c5a8d1688ff"

# Pin the exact additive population separately so no old record can change,
# and no arbitrary future source can quietly leave the historical digest.
func exact_silica_additions(rows:Dictionary)->bool:
	return rows.size()==201 and rows.values().filter(func(r):return r.resource_id=="chert").size()==98 and rows.values().filter(func(r):return r.resource_id=="flint").size()==103 and JSON.stringify(rows,"",true,true).sha256_text()==SILICA_GEOGRAPHY_SHA

func collect_sources(w,s)->bool:
	var prior_unchanged:=true;var outcrops:Dictionary={};var seen:Dictionary={};var old:Dictionary={};var silica:Dictionary={};var historical_fireclay:Dictionary={};var totals:Dictionary={};var samples:=0;var ball_samples:=0;var first:Dictionary={};var first_ball:Dictionary={}
	for i in 5:
		for z in range(120000,1400000,60000):
			var center:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=center+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-160,161,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz))
					var ij:=Loose.source_indices(w,p[0],p[1]);var k:=str(ij)
					if seen.has(k):continue
					seen[k]=true
					var previous:=Loose.geographic_source(w,ij[0],ij[1],true,false)
					var source:=Loose.geographic_source(w,ij[0],ij[1])
					if Loose.MineralOutcrop.Ore.is_ore(source):
						ck(Loose.geographic_source(w,ij[0],ij[1],true,true,false).is_empty(),"New exact weathered ore did not replace earlier gypsum or geology")
						continue
					if not previous.is_empty() and previous!=source:prior_unchanged=false
					if previous.is_empty() and not source.is_empty():outcrops[k]=source
					if source.is_empty():continue
					var id:String=source.resource_id
					if id=="fireclay":
						samples+=1;historical_fireclay[k]=source
						if first.is_empty() and Seeds.accessible(w,source.lat,source.lon,0):
							first=source
							var far:Array=w.geodesic(first.lat,first.lon,400,0)
							ck(not s.loose.quote(source.id,far[0],far[1],"Stone Age",true).ready,"Remote denied before any depletion")
							s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied QA cell")
							ck(not s.loose.quote(source.id,source.lat,source.lon,"Stone Age",true).ready,"Occupied source denied")
							s.loose.set_wild_seed_occupation_guard(Callable(s.construction,"vegetation_occupation"))
							ck(s.loose.discover(source.lat,source.lon,"Stone Age",true).any(func(row):return row.id==source.id),"Actual Nearby exposes exact finite source")
					elif id=="ball_clay":
						ball_samples+=1
						if first_ball.is_empty() and Seeds.accessible(w,source.lat,source.lon,0):first_ball=source
					elif id in ["chert","flint"]:silica[k]=source
					elif id!="river_magnetite_sand" and not previous.is_empty():old[k]=previous
					if not TARGETS.has(id) or int(totals.get(id,0))>=int(TARGETS[id]) or not Seeds.accessible(w,source.lat,source.lon,0):continue
					var r:Dictionary=s.gather_loose(source.id,source.lat,source.lon,0)
					if r.ok:
						totals[id]=int(totals.get(id,0))+int(r.units)
						ck(s.loose.sites[source.id].remaining==source.capacity-r.units,"Actual finite source debit "+id)
						if id in ["fireclay","ball_clay"]:ck(r.units==3 and not s.gather_loose(source.id,source.lat,source.lon,0).ok,"Exact daily clay cap "+id)
	ck(prior_unchanged and seen.size()==3630 and old.size()==1337 and JSON.stringify(old,"",true,true).sha256_text()==OLD_GEOGRAPHY_SHA and exact_silica_additions(silica),"All 1337 historical source definitions unchanged, exact 201 additive silica sources in same 3630-cell audit")
	ck(outcrops.size()==128 and outcrops.values().all(func(row):return row.resource_id=="gypsum_rock") and JSON.stringify(outcrops,"",true,true).sha256_text()==OUTCROP_GEOGRAPHY_SHA,"Exact 128 gypsum-only new outcrops in this river transect; no copper, cassiterite or old source replacement")
	if not ck(not first.is_empty() and TARGETS.keys().all(func(k):return int(totals.get(k,0))>=int(TARGETS[k])),"Actual finite required mineral materials: "+str(totals)):return false
	ck(historical_fireclay.size()==226 and JSON.stringify(historical_fireclay,"",true,true).sha256_text()==FIRECLAY_SHA,"All previously authorized fireclay sources remain exact")
	if not ck(not first_ball.is_empty(),"Actual eligible ball clay margin"):return false
	var bix:=Loose.source_indices(w,first_ball.lat,first_ball.lon);var base:Dictionary=w.sample(first_ball.lat,first_ball.lon,180)
	ck(base.biome==11 and base.water=="none" and base.moisture>=.44 and Loose.has_nearby_original_clay(w,first_ball.lat,first_ball.lon) and first_ball.interval==0 and first_ball.rate==0,"Canonical moist wetland soil, verified existing clay and no regeneration")
	var old_map:=W.new();old_map.configure_virtual(w.world_seed,Coords.LEGACY_SIDE_M)
	ck(BallClay.candidate(old_map,bix[0],bix[1],first_ball.lat,first_ball.lon,base,Loose.has_nearby_original_clay).is_empty(),"No ball clay source in old V1 world")
	var fake:=base.duplicate(true);fake.water="river"
	ck(BallClay.candidate(w,bix[0],bix[1],first_ball.lat,first_ball.lon,fake,Loose.has_nearby_original_clay).is_empty(),"Submerged ball clay denied")
	var ix:=Loose.source_indices(w,first.lat,first.lon);var replay:=W.new();replay.configure_virtual(w.world_seed)
	ck(Loose.geographic_source(replay,bix[0],bix[1])==first_ball,"Exact deterministic same-seed ball clay identity")
	ck(Loose.geographic_source(replay,ix[0],ix[1])==first and Loose.has_nearby_original_clay(w,first.lat,first.lon) and first.interval==0 and first.rate==0,"Exact replay; verified original clay adjacency; no regeneration")
	var far:Array=w.geodesic(first.lat,first.lon,400,0)
	ck(not s.loose.quote(first.id,far[0],far[1],"Stone Age",true).ready,"No remote gathering")
	for key in s.production.snapshot().external:
		var row:Dictionary=s.production.snapshot().external[key]
		if TARGETS.has(row.resource):ck(str(key).begins_with("loose:"),"No artificial mineral credit")
	print("PAID_KILN_SOURCE actual=",totals," fireclay_candidates=",samples," ball_candidates=",ball_samples," previous_hash=",OLD_GEOGRAPHY_SHA)
	return true

func _water(s)->int:
	var units:=0
	for id in s.survival._water_ids:units+=s.production.available(id)
	return units

func _stock_ready(s)->bool:
	return s.production.available("alluvial_clay")>=3 and s.production.available("river_gravel")>=8 and s.production.available("oak_log")>=50 and s.production.available("common_reed_culm")>=30 and s.production.available("common_reed_fiber")>=6 and s.survival.ration_food_available()>=1400 and _water(s)>=1400

func gather_other_stock(w,s,e)->bool:
	# Bounded deterministic river-bank and plant-source probes, adapted
	# from the normal regional freight QA. Every credit goes through the
	# same ordinary gathering APIs that validate source identities.
	var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
	var vw=w.render_snapshot();var seen:Dictionary={}
	var receipts:=0
	for z in range(800000,1400000,5000):
		for i in range(5):
			var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
			for dx in range(-128,129,16):
				var p:Array=w.from_global_meters(bank+dx,z);var ij:=Loose.source_indices(w,p[0],p[1]);var d:=Loose.geographic_source(w,ij[0],ij[1])
				if d.is_empty() or seen.has(d.id):continue
				seen[d.id]=true
				if (d.resource_id=="river_gravel" and s.production.available("river_gravel")<8) or (d.resource_id=="alluvial_clay" and s.production.available("alluvial_clay")<3) or (d.resource_id in ["river_freshwater","lake_freshwater"] and _water(s)<1400):
					for j in ceili(float(d.capacity)/10.0):
						var r:Dictionary=s.gather_loose(d.id,d.lat,d.lon,0)
						if not r.ok:break
						receipts+=1
			var dry:Array=w.from_global_meters(bank+100,z);vw.set_anchor(dry[0],dry[1])
			for x in range(-1,2):
				for zz in range(-1,2):
					for item in vw.natural_instances(Vector2i(x,zz),180):
						if seen.has(item.id):continue
						var res:=""
						if item.asset=="PLT-000171" and s.production.available("common_reed_fiber")<6:res="common_reed_fiber"
						elif item.asset=="PLT-000171" and s.production.available("common_reed_culm")<30:res="common_reed_culm"
						if not res.is_empty():
							var r:Dictionary=s.gather_selected_loose(e,item,res,item.lat,item.lon)
							if r.ok:receipts+=1;seen[item.id]=true
						elif s.gathering.bindings.has(item.asset):
							var mapping:Dictionary=s.gathering.bindings[item.asset].lanes
							var kind:=""
							if mapping.get("wood")=="oak_log" and s.production.available("oak_log")<50:kind="wood"
							elif mapping.get("edible","") in s.survival._food_ids and s.survival.ration_food_available()<1400:kind="edible"
							if not kind.is_empty():
								var r:Dictionary=s.gather_plant(e,item,kind,item.lat,item.lon)
								if r.ok:receipts+=1;seen[item.id]=true
			if _stock_ready(s):
				print("KILN_ACTUAL_INPUTS receipts=",receipts," food=",s.survival.ration_food_available()," water=",_water(s)," logs=",s.production.available("oak_log")," reed_culm=",s.production.available("common_reed_culm"))
				for id in s.production.snapshot().external:ck(str(id).begins_with("camp:") or str(id).begins_with("loose:") or str(id).begins_with("gather:"),"Proven actual initial or gathered source")
				return true
	print("KILN_STOCK_SHORT ",s.production.inventory_snapshot())
	return _stock_ready(s)

func find_camp(w)->Array:
	for z in range(250000,1450000,50000):
		for x in range(100000,1400000,50000):
			var p:Array=w.from_global_meters(x,z)
			var sample:Dictionary=w.sample(p[0],p[1],3)
			if sample.water!="none" or sample.moisture>.48:continue
			if Camp.site(w,p[0],p[1]).is_empty() and float(w.assess_site(p[0],p[1],18,3).slope_degrees)<=6.0:return p
	return []

func checkpoint(w,s,e,point:Array)->Dictionary:
	var data:Dictionary=s.snapshot(e);var p:Array=w.global_meters(point[0],point[1]);var regions:=Regions.new();regions.configure(w.world_seed)
	var camp_xy:Array=w.global_meters(s.camp.point[0],s.camp.point[1]);var region:=Coords.region(camp_xy[0],camp_xy[1]);regions.register_region(region,s.survival.living_count());regions.claim_active(region);regions.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":100.0,"render_window_km":12,"virtual_position":Coords.from_meters(p[0],p[1],w.side_length_m),"virtual_region_state":regions.snapshot()}
	return JSON.parse_string(JSON.stringify(data,"",true,true))

func build_paid(w,s,id:String,camp:Array,day:int)->Dictionary:
	var site:=find_site(w,s,id,camp,day)
	if site.is_empty():
		var probe:Array=w.geodesic(camp[0],camp[1],40,0)
		print("NO SITE ",id," day=",day," techs=",s.current_techs()," probe=",s.construction.assess(id,probe[0],probe[1],day,s.current_techs(),s.current_era()))
		return {}
	var r:Dictionary=s.construction.place(id,site[0],site[1],day,s.current_techs(),true,s.current_era())
	if not r.ok:print("PLACE ERROR ",id,r);return {}
	var crew:Dictionary=s.construction.set_crew(r.instance.id,8)
	if not crew.ok:print("CREW ERROR ",id,crew);return {}
	return r.instance

func heating_spent(s,first:int,last:int)->int:
	var units:=0
	for d in range(first+1,last+1):units+=s.survival.thermal.fuel_on_day(d)
	return units

func run()->void:
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual normal V2 owner"):quit(1);return
	s.set_site_async_generation(false)
	var catalog_sha:String=s.catalog.digest;var fingerprint:String=s.construction.catalog_fingerprint()
	ck((fingerprint=="70df2c9d518092d6fd03c3b17bc29145c6dcd058b32b388d69482edc1d6af54b" or s.construction._predecessor_definition_ids("70df2c9d518092d6fd03c3b17bc29145c6dcd058b32b388d69482edc1d6af54b").has(COMPLEX)) and exact_civilian_855_ancestry(s.catalog),"No changed historical building definitions or recipes")
	for id in [COMPLEX,TILE]:
		var d:Dictionary=s.construction.definition(id);var p:=Playability.building(d,s.catalog,s.construction);var recipe_id:String=Paid.SPECS[id][0]
		var expected:Array=[recipe_id] if id==TILE else ["brick_from_ball_clay","ceramic_pipe"]
		ck(p.status=="playable" and p.recipe_ids==expected and Reference.describe(s.catalog.recipe(recipe_id),s.construction).begins_with("Conditional paid kiln service:"),"Exact one eligible recipe per site")
		ck(not Paid.accepts(d,s.catalog.recipe(recipe_id),false),"Not granted to legacy modes")
		var fake:Dictionary=s.catalog.recipe(recipe_id);fake.inputs.erase("dry_firewood");ck(not Paid.accepts(d,fake,true),"No broad operation bypass for unfueled recipe")
	ck(Paid.accepts(s.construction.definition(COMPLEX),s.catalog.recipe("brick_from_ball_clay"),true) and not Paid.accepts(s.construction.definition(TILE),s.catalog.recipe("brick_from_ball_clay"),true),"Only exact complex admits canonical ball-clay recipe")
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
	for id in [COMPLEX,TILE]:
		var p:=profiles.definition(id);ck(p.use.contains("Exact finite owned clay and fuel") and p.use.contains("remain blocked") and profiles.connection_kind(id)=="build","Actual playable build card and truthful limited use "+id)
	var guide:=Supply.new(s.catalog)
	ck(guide.source_routes("fireclay",9,true).size()==1 and guide.source_routes("fireclay",9,false,false).is_empty() and guide.source_routes("ball_clay",9,true).size()==1 and guide.source_routes("ball_clay",9,false,false).is_empty(),"Exact V2-only source guides")
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Actual normal thirty citizen camp"):quit(1);return
	# Historical source save before new source stock; only actual prior
	# terrain and opening shipment, no invented migrated state.
	var prior:=Loose.geographic_source(w,43811966,87579011)
	if not ck(prior.resource_id=="granite" and s.gather_loose(prior.id,prior.lat,prior.lon,0).ok,"Previously verified unchanged granite receipt"):quit(1);return
	var old_state:=checkpoint(w,s,e,camp);var restored:=s.load_snapshot(old_state)
	if not ck(not restored.is_empty() and checkpoint(w,s,restored.ecology,camp)==old_state,"Old-format normal source save exact, no new source stock materialized"):quit(1);return
	e=restored.ecology
	if not collect_sources(w,s):quit(1);return
	var mineral_state:=checkpoint(w,s,e,camp)
	for site_id in mineral_state.loose.sites:
		if mineral_state.loose.sites[site_id].definition.resource_id!="ball_clay":continue
		var forged:=mineral_state.duplicate(true);forged.loose.sites[site_id].remaining+=1
		ck(s.load_snapshot(forged).is_empty(),"Forged finite source stock rejected")
		forged=mineral_state.duplicate(true);forged.loose.sites[site_id].definition.evidence="forged"
		ck(s.load_snapshot(forged).is_empty(),"Forged source provenance rejected")
		ck(not s.gather_loose(site_id,mineral_state.loose.sites[site_id].definition.lat,mineral_state.loose.sites[site_id].definition.lon,0).ok,"Daily cap remains after rejected restores")
		break
	var loaded:=s.load_snapshot(mineral_state)
	if not ck(not loaded.is_empty() and checkpoint(w,s,loaded.ecology,camp)==mineral_state,"Current new finite fireclay stock+receipt restore exact"):quit(1);return
	e=loaded.ecology
	if not ck(gather_other_stock(w,s,e),"Actual finite woods, reeds and food/water, no fixture credits"):quit(1);return
	var starter:=build_paid(w,s,"BLD-000031",camp,0)
	if not ck(not starter.is_empty(),"Actual initial paid site"):quit(1);return
	var day:=0
	for i in range(1,25):
		day=i
		if not ck(day_to(e,s,day),"Elapsed normal day"):quit(1);return
		if s.current_era()=="Neolithic":break
	if not ck(s.current_era()=="Neolithic","Actual normal era reached through elapsed days and paid building"):quit(1);return
	var gate:String=s.research.gates.get(COMPLEX,"")
	ck(gate==s.research.gates.get(TILE,"") and s.research.nodes[gate].grants.has("ceramic.basic"),"Existing family unlocks both exact sites and recipe technology")
	ck(not s.research.buy(gate,1,day).ok,"No research without points")
	ck(s.research.restore({"schema":1,"earned":int(s.research.nodes[gate].cost),"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited legal QA balance, canonicalized into current schema")
	if not ck(s.research.buy(gate,1,day).ok and s.research.points()==0,"Actual ordered family purchase spends controlled QA points"):quit(1);return
	for j in 3:
		var thatch:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":starter.id,"recipe_id":"reed_thatch_handbundle","workers":2},day)
		if not ck(thatch.ok,"Actual owned reed inputs to thatch"):quit(1);return
		day+=1
		if not ck(day_to(e,s,day) and s.production.job(thatch.job_id).status=="completed","Actual elapsed paid roof-bundle work"):quit(1);return
	ck(s.production.available("common_reed_thatch")==30,"Thirty actual produced thatch units")
	var before_fire:int=s.production.available("fireclay")
	var complex:=build_paid(w,s,COMPLEX,camp,day);var tile:=build_paid(w,s,TILE,camp,day)
	if not ck(not complex.is_empty() and not tile.is_empty(),"Two genuine authored sites placed"):quit(1);return
	ck(not s.construction.recipe_quote(complex.id,"ceramic_pipe",s.current_techs(),s.current_era(),1).ready,"No production before completion")
	for i in range(day+1,day+60):
		day=i
		if not ck(day_to(e,s,day),"Elapsed normal build day"):quit(1);return
		if s.construction.is_operational(complex.id) and s.construction.is_operational(tile.id):break
	if not ck(s.construction.is_operational(complex.id) and s.construction.is_operational(tile.id) and s.production.available("fireclay")==before_fire-17,"Both original paid construction sites consumed exact 17 real fireclay units"):quit(1);return
	for item in [complex,tile]:
		var d:Dictionary=s.construction.definition(item.definition_id)
		for i in d.stages.size():
			var bill:Dictionary=s.production.reservation("build:"+item.id+":stage:"+str(i))
			ck(bill.status=="consumed" and d.stages[i].materials.keys().all(func(k):return int(bill.requirements.get(k,0))==int(d.stages[i].materials[k])),"Exact original stage spent "+item.id)
	ck(not s.construction.recipe_quote(complex.id,"ceramic_pipe",[],s.current_era(),1).ready and not s.construction.recipe_quote(tile.id,"brick_from_ball_clay",s.current_techs(),s.current_era(),1).ready,"Exact missing technique and wrong station denied")
	ck(not s.construction.recipe_quote(complex.id,"ceramic_pipe",s.current_techs(),s.current_era(),1).ready,"Cannot operate without actual fuel")
	# The ordinary earlier unlocked splitting yard and already completed
	# communal hearth transform opening owned branches into actual fuel.
	var split:=build_paid(w,s,"BLD-000133",camp,day)
	if not ck(not split.is_empty(),"Actual paid earlier wood-splitting yard"):quit(1);return
	for i in range(day+1,day+12):
		day=i
		if not ck(day_to(e,s,day),"Actual splitting yard construction day"):quit(1);return
		if s.construction.is_operational(split.id):break
	if not ck(s.construction.is_operational(split.id) and s.production.available("dry_firewood")==0,"No free fuel from yard"):quit(1);return
	for batch in 2:
		var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":split.id,"recipe_id":"split_oak_branch","workers":1},day)
		if not ck(job.ok,"Paid actual opening-branch splitting"):quit(1);return
		day+=1
		if not ck(day_to(e,s,day) and s.production.job(job.job_id).status=="completed","Actual named labor and elapsed splitting"):quit(1);return
	ck(s.production.available("green_firewood")==16,"Two actual paid green-fuel batches")
	var dry_start:=day
	var dry:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":starter.id,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
	if not ck(dry.ok,"Actual paid communal hearth drying job"):quit(1);return
	for i in range(day+1,day+6):
		day=i
		if not ck(day_to(e,s,day),"Actual fuel drying day"):quit(1);return
		if s.production.job(dry.job_id).status=="completed":break
	var available_fuel:=5-heating_spent(s,dry_start,day)
	if not ck(s.production.job(dry.job_id).status=="completed" and s.production.available("dry_firewood")==available_fuel and available_fuel>=4,"Five actual produced fuel units less exact separate thermal receipt; no external fuel credit"):quit(1);return
	ck(s.production.snapshot().external.values().all(func(row):return row.resource not in ["green_firewood","dry_firewood"]),"No synthetic fuel receipt")
	var clay:int=s.production.available("alluvial_clay")
	var pipe:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":complex.id,"recipe_id":"ceramic_pipe","workers":1},day)
	var roof:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":tile.id,"recipe_id":"roof_tile","workers":1},day)
	if not ck(pipe.ok and roof.ok and s.production.available("alluvial_clay")==clay-20 and s.production.available("dry_firewood")==available_fuel-4 and s.production.available("ceramic_pipe")==0 and s.production.available("roof_tile")==0,"Both actual approved manual jobs reserve finite inputs before output"):quit(1);return
	var pending:=checkpoint(w,s,e,camp);var again:=s.load_snapshot(pending)
	if not ck(not again.is_empty() and checkpoint(w,s,again.ecology,camp)==pending,"Old definitions + actual new pending jobs restore exact"):quit(1);return
	e=again.ecology
	for i in range(day+1,day+8):
		day=i
		if not ck(day_to(e,s,day),"Actual staffed paid kiln day"):quit(1);return
		if s.production.job(pipe.job_id).status=="completed" and s.production.job(roof.job_id).status=="completed":break
	ck(s.production.available("ceramic_pipe")==8 and s.production.available("roof_tile")==8 and s.production.audit().valid,"Exact 16 output units with loss and no free production")
	ck(not s.construction.recipe_quote(tile.id,"roof_tile",s.current_techs(),s.current_era(),1).ready,"Finite fuel exhausted")
	var complete:=checkpoint(w,s,e,camp);var h:=JSON.stringify(complete,"",true,true).sha256_text();var result:=s.load_snapshot(complete)
	ck(not result.is_empty() and checkpoint(w,s,result.ecology,camp)==complete and s.catalog.digest==catalog_sha and s.construction.catalog_fingerprint()==fingerprint,"Exact current completed save and unchanged fingerprints")
	if not ck(not result.is_empty(),"Previous two paid kiln outputs complete in actual current save"):quit(1);return
	e=result.ecology
	# Distinct exact original recipe; new finite ball clay never
	# substitutes for alluvial clay. Existing paid fuel chain replenishes
	# the kiln before an ordinary third job can be admitted.
	var more_split:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":split.id,"recipe_id":"split_oak_branch","workers":1},day)
	if not ck(more_split.ok,"Actual remaining opening wood to green fuel"):quit(1);return
	day+=1
	if not ck(day_to(e,s,day) and s.production.job(more_split.job_id).status=="completed","Actual elapsed third chopping batch"):quit(1);return
	var before_dry_fuel:int=s.production.available("dry_firewood");var more_dry_start:=day
	var more_dry:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":starter.id,"recipe_id":"dry_firewood_hearth_small","workers":1},day)
	if not ck(more_dry.ok,"Actual paid second drying batch"):quit(1);return
	for i in range(day+1,day+6):
		day=i
		if not ck(day_to(e,s,day),"Actual elapsed drying"):quit(1);return
		if s.production.job(more_dry.job_id).status=="completed":break
	var next_fuel:=before_dry_fuel+5-heating_spent(s,more_dry_start,day)
	if not ck(s.production.job(more_dry.job_id).status=="completed" and s.production.available("dry_firewood")==next_fuel and next_fuel>=2,"Actual available new fuel less exact heating; no free recipe service"):quit(1);return
	var before_ball:int=s.production.available("ball_clay");var before_alluvial:int=s.production.available("alluvial_clay");var before_bricks:int=s.production.available("fired_brick")
	var brick:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":complex.id,"recipe_id":"brick_from_ball_clay","workers":1},day)
	if not ck(brick.ok and s.production.available("ball_clay")==before_ball-10 and s.production.available("dry_firewood")==next_fuel-2 and s.production.available("alluvial_clay")==before_alluvial and s.production.available("fired_brick")==before_bricks,"Exact paid ball-clay inputs, no alluvial substitution or early output"):quit(1);return
	var ball_pending:=checkpoint(w,s,e,camp);var ball_load:=s.load_snapshot(ball_pending)
	if not ck(not ball_load.is_empty() and checkpoint(w,s,ball_load.ecology,camp)==ball_pending,"Actual pending ball-clay job and finite source receipt restore exactly"):quit(1);return
	e=ball_load.ecology
	for i in range(day+1,day+6):
		day=i
		if not ck(day_to(e,s,day),"Actual elapsed paid fired-brick work"):quit(1);return
		if s.production.job(brick.job_id).status=="completed":break
	ck(s.production.job(brick.job_id).status=="completed" and s.production.available("fired_brick")==before_bricks+8 and s.production.available("ceramic_pipe")==8 and s.production.available("roof_tile")==8 and s.production.audit().valid,"All three exact conserved paid products")
	ck(not s.construction.recipe_quote(complex.id,"brick_from_ball_clay",s.current_techs(),s.current_era(),1).ready,"Actual finite ball clay exhausted below next batch; no free production")
	var final:=checkpoint(w,s,e,camp);h=JSON.stringify(final,"",true,true).sha256_text();var final_load:=s.load_snapshot(final)
	ck(not final_load.is_empty() and checkpoint(w,s,final_load.ecology,camp)==final,"Exact completed new ball-clay owner save; unchanged previous products")

	print("PAID_KILN_SITES_QA checks=",checks," failures=",failures," day=",day," pipes=",s.production.available("ceramic_pipe")," roof=",s.production.available("roof_tile")," brick=",s.production.available("fired_brick")," state_sha256=",h)
	s.close_site_clearance();quit(1 if failures else 0)
