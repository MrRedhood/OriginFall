extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual named workers transform only explicitly labelled raw stocks.
## Every fiber/yarn/cloth and finished trade product is newly produced by
## preceding real jobs, never fixture credited. Existing farms, clipping,
## livestock, forestry and water owners independently prove raw sources.
const BASt_ROOTS:=["hemp_stalk","jute_stalk","ramie_stalk","nettle_fiber","bamboo_culm","flax_stalk","sheep_wool","oak_bark","river_freshwater","dry_firewood"]
var physicals:Dictionary={}
var jobs_done:=0
var shifts_done:=0
func setup(ids:Array)->bool:
 day=0;physicals={}
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261231) and s.configure(w) and s.catalog.compatibility_errors.is_empty() and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent compatible V2 workshop owners"):return false
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"textile-homes") and s.production.credit_external("hazelnut",60000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",60000,"fixture:sewer-connected:water"),"Labelled base settlement material and ration stock only"):return false
 for i in 24:
  if request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty():return false
 if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0 and s.research.restore({"schema":1,"earned":400,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual paid homes and elapsed Industrial milestone"):return false
 for res in BASt_ROOTS:
  if not s.production.credit_external(res,240,"fixture:modern-import:textile-raw:"+res):return false
 for i in ids.size():
  var id:String=ids[i]
  if not need(buy_gate(str(s.research.gates[id])) and seed_bill(id,1,"textile-"+id),"Original research and actual site bill "+id):return false
  var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,1)
  if not need(not inst.is_empty(),"Actual textile site placement "+id):return false
  physicals[id]=inst
 for step in 80:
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
  if not result.ok:printerr("TEXTILE_BATCH ",site_type," ",rid," ",result);return false
  var job:String=result.job_id
  var escrow:Dictionary=s.production.reservation("production:"+job)
  check(escrow.status=="reserved" and Tailor._amounts(escrow.requirements,recipe.inputs),"Exact owned intermediate escrow "+rid)
  for step in 8:
   if s.production.job(job).status=="completed":break
   if not step_with_ecology(day+1):return false
   for citizen in s.careers.view().actual_shifts:
    var shift:Dictionary=s.careers.view().actual_shifts[citizen]
    if shift.get("role")!="craftsman" or shift.get("station")!=job:continue
    shifts_done+=1
    var workplace:Dictionary=s.careers.workplace_specialty(citizen,s.production)
    check(workplace.get("station_id")==inst and workplace.get("recipe_id")==rid,"Actual named workshop activity "+rid)
  if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and s.production.audit().valid,"Actual elapsed named textile job completed "+rid):return false
  for resource in recipe.inputs:
   if resource in BASt_ROOTS:continue # raw water/fuel may also support citizens
   check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact previously-produced intermediate consumed "+resource)
  for resource in recipe.outputs:check(s.production.available(resource)==int(before.get(resource,0))+int(recipe.outputs[resource]),"Exact produced stock credited "+resource)
  jobs_done+=1
 return true
func _run_bast()->bool:
 if not setup(["BLD-000402","BLD-000412","BLD-000422","BLD-000432","BLD-000442","BLD-000112","BLD-000416","BLD-000426","BLD-000436","BLD-000417","BLD-000427","BLD-000447","BLD-000408","BLD-000418","BLD-000428","BLD-000438","BLD-000409","BLD-000419","BLD-000429","BLD-000449"]):return false
 if not batch("BLD-000402","domestic_prepare_hemp_fiber",3) or not batch("BLD-000412","domestic_spin_hemp_yarn",3) or not batch("BLD-000422","domestic_weave_hemp_cloth",2) or not batch("BLD-000432","domestic_bark_dye_hemp") or not batch("BLD-000442","domestic_finish_hemp_cloth"):return false
 if not batch("BLD-000112","fiber_jute_stalk",2) or not batch("BLD-000416","domestic_spin_jute_yarn",2) or not batch("BLD-000426","domestic_weave_jute_cloth") or not batch("BLD-000436","domestic_bark_dye_jute"):return false
 if not batch("BLD-000112","fiber_ramie_stalk",2) or not batch("BLD-000417","domestic_spin_ramie_yarn",2) or not batch("BLD-000427","domestic_weave_ramie_cloth") or not batch("BLD-000447","domestic_finish_ramie_cloth"):return false
 if not batch("BLD-000408","domestic_prepare_nettle_fiber",2) or not batch("BLD-000418","domestic_spin_nettle_yarn",2) or not batch("BLD-000428","domestic_weave_nettle_cloth") or not batch("BLD-000438","domestic_bark_dye_nettle"):return false
 if not batch("BLD-000409","domestic_prepare_bamboo_fiber",2) or not batch("BLD-000419","domestic_spin_bamboo_yarn",2) or not batch("BLD-000429","domestic_weave_bamboo_cloth") or not batch("BLD-000449","domestic_finish_bamboo_cloth"):return false
 var finals=["bark_dyed_hemp_cloth","finished_hemp_cloth","bark_dyed_jute_cloth","finished_ramie_cloth","bark_dyed_nettle_cloth","finished_bamboo_cloth"]
 for id in finals:check(s.production.available(id)==2,"Actual downstream produced-only final textile stock "+id)
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  check(rec.resource not in finals and rec.resource not in ["hemp_fiber","hemp_yarn","hemp_cloth","jute_fiber","jute_yarn","jute_cloth","ramie_fiber","ramie_yarn","ramie_cloth","prepared_nettle_fiber","nettle_yarn","nettle_cloth","bamboo_fiber","bamboo_yarn","bamboo_cloth"],"No injected processed textile or final stock")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and finals.all(func(id):return s.production.available(id)==2),"Actual multi-stage domestic textile chain survives full save"):return false
 s.close_site_clearance()
 return true
func _run_wool()->bool:
 if not setup(["BLD-000097","BLD-000098","BLD-000404","BLD-000414","BLD-000111","BLD-000411","PBL-000091"]):return false
 if not batch("BLD-000097","domestic_wash_wool",4) or not batch("BLD-000098","domestic_card_wool",2) or not batch("BLD-000404","domestic_card_wool",2) or not batch("BLD-000414","domestic_spin_carded_wool",4):return false
 if not batch("BLD-000111","domestic_ret_flax_fiber",3) or not batch("BLD-000411","flax_yarn") or not batch("PBL-000091","domestic_weave_wool_rug"):return false
 check(s.production.available("wool_yarn")==2 and s.production.available("flax_yarn")==6 and s.production.available("woven_wool_rug")==1,"Actually prepared wool and retted flax become one produced woven rug")
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  check(rec.resource not in ["washed_wool","carded_wool","wool_yarn","flax_fiber","flax_yarn","woven_wool_rug"],"No injected wool/flax intermediate or rug")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and s.production.available("woven_wool_rug")==1,"Actual wool/flax/rug chain survives save"):return false
 s.close_site_clearance();return true
func run()->void:
 if not _run_bast() or not _run_wool():quit(1);return
 check(jobs_done>30 and shifts_done>0,"Every documented downstream family supported by actual timed named labor")
 print("DOMESTIC_TEXTILE_CHAIN_QA checks=",checks," failures=",failures," jobs=",jobs_done," named_shifts=",shifts_done)
 quit(int(failures>0))
