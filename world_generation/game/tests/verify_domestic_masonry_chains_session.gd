extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual named workers transform only explicitly labelled raw stocks.
## Every fiber/yarn/cloth and finished trade product is newly produced by
## preceding real jobs, never fixture credited. Existing farms, clipping,
## livestock, forestry and water owners independently prove raw sources.
const RAW:=["alluvial_clay","ball_clay","kaolin_clay","gypsum_rock","fireclay","dry_firewood","river_freshwater","limestone","river_sand","river_gravel","charcoal","common_reed_fiber","native_copper","river_magnetite_sand"]
var physicals:Dictionary={}
var jobs_done:=0
var shifts_done:=0
func setup(ids:Array)->bool:
 day=0;physicals={}
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261231) and s.configure(w) and s.catalog.compatibility_errors.is_empty() and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent compatible V2 workshop owners"):return false
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"masonry-homes") and s.production.credit_external("hazelnut",60000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",60000,"fixture:sewer-connected:water"),"Labelled base settlement material and ration stock only"):return false
 for i in 24:
  if request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty():return false
 if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0 and s.research.restore({"schema":1,"earned":400,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual paid homes and elapsed Modern milestone"):return false
 for res in RAW:
  if not s.production.credit_external(res,240,"fixture:modern-import:masonry-raw:"+res):return false
 for i in ids.size():
  var id:String=ids[i]
  if not need(buy_gate(str(s.research.gates[id])) and seed_bill(id,1,"masonry-"+id),"Original research and actual site bill "+id):return false
  var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,1)
  if not need(not inst.is_empty(),"Actual masonry site placement "+id):return false
  physicals[id]=inst
 for step in 130:
  if physicals.values().all(func(id):return s.construction.is_operational(id)):break
  if not step_with_ecology(day+1):return false
 if not need(physicals.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Every original site completed with actual paid named labor"):return false
 return true
func batch(site_type:String,rid:String,count:int=1)->bool:
 var inst:String=physicals[site_type]
 var recipe:Dictionary=s.catalog.recipe(rid)
 if not need(not recipe.is_empty() and ensure_method(str(recipe.tech)),"Exact paid method "+rid):return false
 for n in count:
  var before:Dictionary=s.production.inventory_snapshot()
  var result:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
  if not result.ok:printerr("MASONRY_BATCH ",site_type," ",rid," ",result);return false
  var job:String=result.job_id
  var escrow:Dictionary=s.production.reservation("production:"+job)
  check(escrow.status=="reserved" and Tailor._amounts(escrow.requirements,recipe.inputs),"Exact owned intermediate escrow "+rid)
  for step in 16:
   if s.production.job(job).status=="completed":break
   if not step_with_ecology(day+1):return false
   for citizen in s.careers.view().actual_shifts:
    var shift:Dictionary=s.careers.view().actual_shifts[citizen]
    if shift.get("role")!="craftsman" or shift.get("station")!=job:continue
    shifts_done+=1
    var workplace:Dictionary=s.careers.workplace_specialty(citizen,s.production)
    check(workplace.get("station_id")==inst and workplace.get("recipe_id")==rid,"Actual named workshop activity "+rid)
  if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and s.production.audit().valid,"Actual elapsed named masonry job completed "+rid):return false
  for resource in recipe.inputs:
   if resource in RAW:continue # raw water/fuel may also support citizens
   check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact previously-produced intermediate consumed "+resource)
  for resource in recipe.outputs:check(s.production.available(resource)==int(before.get(resource,0))+int(recipe.outputs[resource]),"Exact produced stock credited "+resource)
  jobs_done+=1
 return true
const PaidMaterials=preload("res://game/scripts/city_paid_civilian_materials.gd")
func execute_plan(plan:Array)->bool:
 for row in plan:
  if not batch(row[0],row[1],row[2]):printerr("MASONRY PLAN FAILED ",row);return false
 return true
func verify_final(finals:Dictionary)->bool:
 for id in finals:check(s.production.available(id)==finals[id],"Actual completed distinct finished stock "+id)
 var new_ids:Dictionary={}
 for q in s.catalog.list_recipes():
  if str(q.id).begins_with("domestic_"):
   for res in q.outputs:
    if s.catalog.resource(res).get("source_document")=="docs/assets/originfall_domestic_masonry_chains.md":new_ids[res]=true
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  check(not new_ids.has(rec.resource),"No injected new specialty or intermediate output "+str(rec.resource))
 for id in physicals:
  if not PaidMaterials.has(id):continue
  var d:Dictionary=s.construction.definition(id)
  var rid:String=PaidMaterials.recipe_ids(id)[0]
  var recipe:Dictionary=s.catalog.recipe(rid)
  var forged:=d.duplicate(true);forged.site_depth_m+=1
  check(PaidMaterials.matches(d) and not PaidMaterials.matches(forged),"Exact original historical fixture, no forged footprint "+id)
  check(not s.construction.recipe_quote(physicals[id],rid,[recipe.tech],s.current_era(),1).ready,"Original paid family gate enforced at actual base "+id)
  var manipulated:=saved.duplicate(true)
  for building in manipulated.construction.buildings:
   if building.id==physicals[id]:building.accepted_techs.erase("research."+PaidMaterials.gate(id))
  check(s.load_snapshot(manipulated).is_empty() and checkpoint()==saved,"Forged old base gate in completed job refuses atomically "+id)
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and finals.keys().all(func(id):return s.production.available(id)==finals[id]),"Actual completed multi-stage stock chain and full receipt replay"):return false
 s.close_site_clearance();return true
func run():
 if not setup(["BLD-000252","BLD-000253","BLD-000040","BLD-000254","BLD-000264","BLD-000255","BLD-000265","BLD-000256","BLD-000266","BLD-000257","BLD-000277","BLD-000287","BLD-000258","BLD-000268","BLD-000278","BLD-000288","BLD-000298","BLD-000251","BLD-000281","BLD-000195"]):quit(1);return
 if not execute_plan([
 ["BLD-000252","domestic_prepare_fired_clay",1],["BLD-000040","domestic_fire_prepared_fired_brick",1],
 ["BLD-000253","domestic_prepare_terracotta_clay",2],["BLD-000040","domestic_fire_prepared_terracotta_brick",1],["BLD-000040","domestic_fire_prepared_terracotta_roof_tile",1],
 ["BLD-000254","domestic_prepare_stoneware_clay",2],["BLD-000264","domestic_fire_stoneware_brick",1],["BLD-000264","domestic_fire_stoneware_tile",1],
 ["BLD-000255","domestic_prepare_porcelain_clay",2],["BLD-000265","domestic_fire_porcelain_brick",1],["BLD-000265","domestic_fire_porcelain_tile",1],
 ["BLD-000256","domestic_prepare_refractory_clay",2],["BLD-000266","domestic_fire_refractory_brick",1],["BLD-000266","domestic_fire_refractory_tile",1],
 ["BLD-000040","village_kiln_quicklime",1],["BLD-000195","stonework_slaked_lime",1],["BLD-000257","domestic_prepare_lime_clay_mix",2],["BLD-000277","domestic_cure_lime_brick",1],["BLD-000287","domestic_cure_lime_tile",1],
 ["BLD-000258","domestic_grade_gypsum_rock",4],["BLD-000268","domestic_fire_gypsum_plaster",4],["BLD-000278","domestic_form_gypsum_block",2],["BLD-000288","domestic_form_gypsum_tile",1],["BLD-000298","domestic_form_gypsum_wall_panel",1],
 ["BLD-000251","prepare_adobe_mix",1],["BLD-000281","domestic_cure_adobe_tile",1]]):quit(1);return
 if not verify_final({"stoneware_brick_stock":5,"stoneware_tile_stock":5,"porcelain_brick_stock":5,"porcelain_tile_stock":5,"refractory_brick_stock":5,"refractory_tile_stock":5,"lime_stabilized_brick_stock":7,"lime_stabilized_tile_stock":7,"gypsum_block_stock":4,"gypsum_tile_stock":4,"gypsum_wall_panel_stock":3,"adobe_tile_stock":6}):quit(1);return
 if not setup(["BLD-000259","BLD-000269","BLD-005771","BLD-000299","PBL-000156","BLD-000279","BLD-000289","BLD-005786","BLD-005796","PBL-000154","BLD-006496","BLD-000040","BLD-000211","BLD-000241","PBL-000152","BLD-930004"]):quit(1);return
 if not execute_plan([
 ["BLD-000259","domestic_grade_concrete_aggregate",3],["BLD-000269","domestic_fire_cement_clinker",4],["BLD-005771","domestic_grind_cement_clinker",4],
 ["BLD-000299","concrete",1],["BLD-000299","domestic_mix_graded_concrete",3],
 ["BLD-930004","bloomery_wrought_iron_stock",2],["BLD-930004","civilian_yard_steel_stock",1],["BLD-930004","civilian_yard_steel_rebar",1],["PBL-000156","reinforced_concrete_beam",1],
 ["BLD-000279","domestic_form_concrete_brick",4],["BLD-000289","domestic_form_concrete_tile",1],["BLD-005786","domestic_form_concrete_pipe",1],
 ["BLD-005796","domestic_recover_concrete_brick",3],["BLD-000299","domestic_mix_reclaimed_concrete",1],
 ["BLD-000040","village_kiln_quicklime",1],["BLD-000040","civilian_kiln_potash_flux",4],["PBL-000154","domestic_form_glass_bottles",4],["BLD-006496","domestic_recover_glass_bottles",2],["PBL-000154","domestic_form_recovered_glass_bottles",1],
 ["BLD-000211","domestic_native_copper_refined_stock",6],["BLD-000241","copper_wire",1],["PBL-000152","copper_wire",1]]):quit(1);return
 if not verify_final({"concrete_brick_stock":6,"concrete_tile_stock":6,"concrete_pipe_stock":6,"recycled_concrete_component_stock":16,"glass_bottle_stock":4,"recycled_glass_bottle_stock":3,"copper_wire":18}):quit(1);return
 check(s.production.available("portland_cement")>0 and s.production.available("reinforced_concrete_beam")==18,"Existing construction-grade outputs genuinely made and retained")
 print("DOMESTIC_MASONRY_CHAINS_QA checks=",checks," failures=",failures," jobs=",jobs_done," named_shifts=",shifts_done)
 quit(int(failures>0))
