extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const HistoricalLooseSource=preload("res://game/scripts/loose_sources.gd")
const Coast=preload("res://game/scripts/coastal_debris_stock.gd")
const R:="village_kiln_roof_tile"
const OLD_SHA:="a7932d9cd5bb77c3917d7569d28b43bbaecb914e76e4cb09fe4adadf418ed13d"
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
	return ok
func _initialize()->void:call_deferred("run")
func day_to(e,s,target:int)->bool:
	while int(e.tick)/E.DAY_TICKS<target:
		var day:int=int(e.tick)/E.DAY_TICKS+1;var loops:=0
		while int(e.tick)/E.DAY_TICKS<day and loops<2000:e.advance_days(day,128);loops+=1
		if loops>=2000:return false
		loops=0
		while not s.synchronized(day) and loops<2000:
			var result:Dictionary=s.advance(day,128)
			if not result.ok:printerr(result);return false
			loops+=1
		if loops>=2000:return false
	return s.synchronized(target)
func find_site(w,s,id:String,camp:Array,day:int)->Array:
	for distance in [20,30,40,50,70,90,110]:
		for direction in 16:
			var angle:=direction*TAU/16.0;var p:Array=w.geodesic(camp[0],camp[1],distance*cos(angle),distance*sin(angle))
			if s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era()).ok:return p
	return []
func find_camp(w)->Array:
	for z in range(650000,1450000,50000):
		for x in range(50000,1450000,50000):
			var p:Array=w.from_global_meters(float(x),float(z))
			if Camp.site(w,p[0],p[1]).is_empty():return p
	return []
func checkpoint(w,s,e,point:Array)->Dictionary:
	var data:Dictionary=s.snapshot(e);var p:Array=w.global_meters(point[0],point[1]);var regions:=Regions.new();regions.configure(w.world_seed);var camp_xy:Array=w.global_meters(s.camp.point[0],s.camp.point[1]);var region:=Coords.region(camp_xy[0],camp_xy[1]);regions.register_region(region,30);regions.claim_active(region);regions.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":100.0,"render_window_km":12,"virtual_position":Coords.from_meters(p[0],p[1],w.side_length_m),"virtual_region_state":regions.snapshot()}
	return JSON.parse_string(JSON.stringify(data,"",true,true))
func place_paid(w,s,id:String,camp:Array,day:int)->Dictionary:
	var site:=find_site(w,s,id,camp,day)
	if site.is_empty():return {}
	var d:Dictionary=s.construction.definition(id)
	for i in d.stages.size():
		for material in d.stages[i].materials:
			if not s.production.credit_external(material,int(d.stages[i].materials[material]),"fixture:build:"+id+":"+str(i)+":"+material):return {}
	var place:Dictionary=s.construction.place(id,site[0],site[1],day,s.current_techs(),true,s.current_era())
	if not place.ok or not s.construction.set_crew(place.instance.id,2).ok:return {}
	return place.instance
# Check the entire immutable 855 release against the live append-only
# successor, not a stale exact size assumption about later releases.
func exact_civilian_855_ancestry(current)->bool:
	var ancestor=Catalog.new("res://tests/fixtures/production_catalog_855.json")
	if not current.valid or not ancestor.valid or ancestor.digest!="b3894b159ebed372bee43085cc2d2f6202345199c6b165acd5a76c127794dc0f" or ancestor.list_recipes().size()!=855 or not current.accepts_save_digest(ancestor.digest):return false
	for recipe in ancestor.list_recipes():
		if current.recipe(recipe.id)!=recipe or not current.save_recipe_allowed(ancestor.digest,recipe.id):return false
	for resource in ancestor.resource_ids():
		if current.resource(resource)!=ancestor.resource(resource) or not current.save_resource_allowed(ancestor.digest,resource):return false
	return true
func run()->void:
	var current=Catalog.new();var old=Catalog.new("res://tests/fixtures/production_catalog_842.json")
	if not ck(current.valid and old.valid and old.digest==OLD_SHA and old.list_recipes().size()==842 and exact_civilian_855_ancestry(current) and current.accepts_save_digest(old.digest) and current.compatibility_errors.is_empty(),"Pinned exact predecessor and new additive catalog"):quit(1);return
	var recipe:Dictionary=current.recipe(R);var original:Dictionary=old.recipe("roof_tile");var brick:Dictionary=old.recipe("brick_from_clay")
	ck(current.recipe("roof_tile")==original and current.recipe("brick_from_clay")==brick and old.recipe(R).is_empty() and not current.save_recipe_allowed(old.digest,R),"Historical recipes unchanged; new ID unavailable in historical save")
	var match_fields:=["inputs","outputs","loss_units","era","tech","min_hours","labor_hours","max_workers"]
	ck(match_fields.all(func(k):return recipe[k]==original[k]) and recipe.workstation=="BLD-000040" and original.workstation=="BLD-000282","Only alternate operational station; same finite input/output/labor/time gate")
	var w:=W.new();var e:=E.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false),"Actual seeded V2"):quit(1);return
	# Real non-fixture research tree: the existing family gates the building
	# and reveals the actual new recipe. No free research grant in production.
	var normal:=Session.new()
	if not ck(normal.configure(w),"Actual normal current game catalog"):quit(1);return
	var gate:String=normal.research.gates.get("BLD-000040","")
	ck(gate=="family_1_industry" and normal.research.locked_building("BLD-000040")==normal.research.nodes[gate].name and normal.research.nodes[gate].rank==1 and "ceramic.basic" in normal.research.nodes[gate].grants and normal.research.nodes[gate].recipes.any(func(q):return q.id==R and q.playability=="playable"),"Normal research gate grants exact recipe knowledge only when purchased")
	ck(not normal.research.buy(gate,1,0).ok and "ceramic.basic" not in normal.current_techs(),"Normal family rejects purchase without real points")
	normal.research.earned=1 # Deliberately accelerated QA point; not a player grant.
	ck(normal.research.buy(gate,1,0).ok and normal.research.points()==0 and "ceramic.basic" in normal.current_techs() and normal.research.locked_building("BLD-000040").is_empty(),"Actual family purchase spends one point and grants kiln/recipe knowledge")
	var supply:=Supply.new(current)
	var report:=supply.describe("roof_tile",normal.construction,null,{"city_v2":true})
	ck(report.producers.any(func(q):return q.id==R and q.connected) and report.producers.any(func(q):return q.id=="roof_tile" and q.connected),"Guide exposes both exact paid tile routes in V2 only")
	normal.close_site_clearance();normal=null
	# Controlled finite, visibly marked QA build/recipe materials. No
	# production grant of roof tile; real construction stages and stock owner.
	var s:=Session.new(true)
	if not ck(s.configure(w,old) and s.ensure_gathering(e),"Exact predecessor session with explicit finite QA-only materials"):quit(1);return
	# This exact predecessor predates both current coastal resources.
	# The newer geographic layer is additive only in otherwise-empty cells.
	var coastal:Dictionary={}
	var coastal_cells:={"coastal_driftwood":[43788681,87566632],"coastal_beach_pebble":[43788680,87566633]}
	for resource in Coast.RESOURCES:
		var ix:Array=coastal_cells[resource]
		var source:=HistoricalLooseSource.geographic_source(w,ix[0],ix[1])
		if not ck(source.get("resource_id")==resource and HistoricalLooseSource.geographic_source(w,ix[0],ix[1],true,true,true,false).is_empty(),"Exact later coast source has no predecessor source: "+resource):quit(1);return
		coastal[resource]=source
		ck(not old.has_resource(resource) and not current.save_resource_allowed(old.digest,resource) and s.loose._site_definition(ix[0],ix[1]).is_empty() and s.loose._definition(source.id,e.plant_locations).is_empty() and s.loose.exact_area_source(resource,source.lat,source.lon).is_empty() and not s.production.credit_external(resource,1,"fixture:forged_coast:"+resource),"Historical authority cannot expose or credit later coastal resource: "+resource)
	s.set_site_async_generation(false)
	var camp:=find_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Real thirty-person camp"):quit(1);return
	var hearth:=place_paid(w,s,"BLD-000031",camp,0)
	if not ck(not hearth.is_empty() and day_to(e,s,20) and s.construction.is_operational(hearth.id) and s.current_era()=="Neolithic","Real paid hearth advances era"):quit(1);return
	var kiln:=place_paid(w,s,"BLD-000040",camp,20)
	if not ck(not kiln.is_empty() and day_to(e,s,40) and s.construction.is_operational(kiln.id) and s.production.audit().valid,"Actual paid kiln completes ordinary stages"):quit(1);return
	ck(s.production.credit_external("alluvial_clay",20,"fixture:kiln:owned_clay") and s.production.credit_external("dry_firewood",4,"fixture:kiln:owned_fuel"),"Finite owned kiln feedstock")
	var start:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":kiln.id,"recipe_id":"brick_from_clay","workers":1},40)
	if not ck(start.ok and s.production.available("roof_tile")==0,"Actual historical pending brick job; no tile credit"):quit(1);return
	var saved:=checkpoint(w,s,e,camp)
	var next:=Session.new(true)
	if not ck(next.configure(w) and next.catalog.digest==current.digest,"Current runtime authority"):quit(1);return
	var migrated:Dictionary=next.load_snapshot(saved)
	if not ck(not migrated.is_empty(),"Full exact 842-digest save restores pending kiln job"):quit(1);return
	e=migrated.ecology
	for resource in Coast.RESOURCES:
		var ix:Array=coastal_cells[resource]
		ck(next.loose._site_definition(ix[0],ix[1])==coastal[resource] and next.production.available(resource)==0,"Current owner exposes exact finite coastal geography after migration, no stock credit: "+resource)
	# The baseline dev-fixture ecology already initializes the empty
	# citizen-hunting owner on restore. Prove the new catalog does exactly
	# the same canonicalizing migration, then compare every persisted key.
	var legacy_reloaded:=s.load_snapshot(saved)
	if not ck(not legacy_reloaded.is_empty(),"Exact predecessor can restore its own save"):quit(1);return
	var canonical_old:=checkpoint(w,s,legacy_reloaded.ecology,camp)
	var empty_hunt:Dictionary=canonical_old.ecology.get("citizen_hunting",{})
	var baseline:=saved.duplicate(true)
	if not baseline.ecology.has("citizen_hunting"):
		ck(empty_hunt.get("attempts")==0 and empty_hunt.get("records",{}).is_empty() and int(empty_hunt.get("last_day",-1))==40,"Existing predecessor migration initializes only empty hunting owner at saved day")
		baseline.ecology["citizen_hunting"]=empty_hunt
	ck(JSON.stringify(canonical_old,"",true,true)==JSON.stringify(baseline,"",true,true),"Baseline old-to-old restore preserves every other persisted field")
	var migrated_saved:=checkpoint(w,next,e,camp);var promoted:=canonical_old.duplicate(true);promoted.production.catalog_digest=current.digest
	ck(JSON.stringify(migrated_saved,"",true,true)==JSON.stringify(promoted,"",true,true),"New migration reproduces exact predecessor restore except promoted catalog digest")
	s.close_site_clearance()
	if not ck(day_to(e,next,41) and next.production.job(start.job_id).status=="completed" and next.production.available("fired_brick")==8,"Historical brick job completes unchanged after migration"):quit(1);return
	var available_clay:int=next.production.available("alluvial_clay");var available_fuel:int=next.production.available("dry_firewood")
	var forbidden:Dictionary=next.construction.recipe_quote(kiln.id,R,[],"Neolithic",1)
	ck(not forbidden.ready and not next.construction.recipe_quote(kiln.id,R,next.current_techs(),"Stone Age",1).ready,"Actual recipe denies missing technology and era")
	ck(not next.construction.recipe_quote(kiln.id,"roof_tile",next.current_techs(),"Neolithic",1).ready,"Old specialty recipe cannot be dispatched at wrong workplace")
	var started:Dictionary=next.command({"api":1,"action":"start_recipe","instance_id":kiln.id,"recipe_id":R,"workers":1},41)
	if not ck(started.ok and next.production.available("alluvial_clay")==available_clay-10 and next.production.available("dry_firewood")==available_fuel-2 and next.production.available("roof_tile")==0,"Real command reserves exact finite inputs; no premature tile output"):quit(1);return
	var pending:=checkpoint(w,next,e,camp)
	var counterfeit:=pending.duplicate(true);counterfeit.production.catalog_digest=OLD_SHA
	ck(next.load_snapshot(counterfeit).is_empty(),"New recipe cannot impersonate a 842-digest historical job")
	ck(next.production.job(started.job_id).status!="completed","Failed historical forge preserves live job")
	var pending_loaded:=next.load_snapshot(pending)
	if not ck(not pending_loaded.is_empty() and JSON.stringify(checkpoint(w,next,pending_loaded.ecology,camp),"",true,true)==JSON.stringify(pending,"",true,true),"Current pending tile job checkpoint exact"):quit(1);return
	e=pending_loaded.ecology
	if not ck(day_to(e,next,42) and next.production.job(started.job_id).status=="completed" and next.production.available("roof_tile")==8 and next.production.audit().valid,"Completed tile job yields exactly eight units; conserved material loss"):quit(1);return
	var completed:=checkpoint(w,next,e,camp);var h:=JSON.stringify(completed,"",true,true).sha256_text()
	var loaded:=next.load_snapshot(completed)
	if not ck(not loaded.is_empty() and JSON.stringify(checkpoint(w,next,loaded.ecology,camp),"",true,true).sha256_text()==h,"Completed paid roof tiles exact save/load"):quit(1);return
	ck(not next.construction.recipe_quote(kiln.id,R,next.current_techs(),next.current_era(),1).ready,"Finite inputs exhausted; cannot repeat free output")
	print("VILLAGE_KILN_ROOF_QA checks=",checks," failures=",failures," kiln=",kiln.id," output=",next.production.available("roof_tile")," checkpoint_sha256=",h)
	next.close_site_clearance();quit(1 if failures else 0)
