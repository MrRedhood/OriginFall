extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual named workers transform only explicitly labelled raw stocks.
## Every fiber/yarn/cloth and finished trade product is newly produced by
## preceding real jobs, never fixture credited. Existing farms, clipping,
## livestock, forestry and water owners independently prove raw sources.
const WOOD_ROOTS:=["oak_log","pine_log","bamboo_culm","willow_branch","pine_resin","cork_bark","dry_firewood","river_freshwater","charcoal","linen_cloth"]
var physicals:Dictionary={}
var jobs_done:=0
var shifts_done:=0
func setup(ids:Array)->bool:
 day=0;physicals={}
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261231) and s.configure(w) and s.catalog.compatibility_errors.is_empty() and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent compatible V2 workshop owners"):return false
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"wood-paper-homes") and s.production.credit_external("hazelnut",60000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",60000,"fixture:sewer-connected:water"),"Labelled base settlement material and ration stock only"):return false
 for i in 24:
  if request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty():return false
 if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0 and s.research.restore({"schema":1,"earned":400,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual paid homes and elapsed Modern milestone"):return false
 for res in WOOD_ROOTS:
  if not s.production.credit_external(res,240,"fixture:modern-import:wood-paper-raw:"+res):return false
 for i in ids.size():
  var id:String=ids[i]
  if not need(buy_gate(str(s.research.gates[id])) and seed_bill(id,1,"wood-paper-"+id),"Original research and actual site bill "+id):return false
  var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,1)
  if not need(not inst.is_empty(),"Actual wood-paper site placement "+id):return false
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
  if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and s.production.audit().valid,"Actual elapsed named wood-paper job completed "+rid):return false
  for resource in recipe.inputs:
   if resource in WOOD_ROOTS:continue # raw water/fuel may also support citizens
   check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact previously-produced intermediate consumed "+resource)
  for resource in recipe.outputs:check(s.production.available(resource)==int(before.get(resource,0))+int(recipe.outputs[resource]),"Exact produced stock credited "+resource)
  jobs_done+=1
 return true
func run()->void:
 if not setup(["BLD-000471","BLD-000481","BLD-000474","BLD-000484","BLD-000478","BLD-000488","BLD-000147","BLD-000148","BLD-000459","BLD-000469","BLD-000479","BLD-000489","BLD-006061","BLD-006066","BLD-006501","BLD-006971"]):quit(1);return
 var plan=[
 ["BLD-000471","domestic_cut_oak_panel_stock",1],["BLD-000481","domestic_press_oak_panel_stock",1],
 ["BLD-000474","domestic_cut_bamboo_panel_stock",1],["BLD-000484","domestic_press_bamboo_panel_stock",1],
 ["BLD-000478","domestic_cut_willow_panel_stock",1],["BLD-000488","domestic_press_willow_panel_stock",1],
 ["BLD-000147","domestic_chip_oak_logs",3],["BLD-000148","domestic_pellet_chips",1],
 ["BLD-000459","domestic_sorted_cork_bark",1],["BLD-000469","domestic_seasoned_cork_bark",1],["BLD-000479","domestic_cork_sheet_stock",1],["BLD-000489","domestic_cork_panel_stock",1],
 ["BLD-006061","domestic_pulp_from_chips",2],["BLD-006066","domestic_form_paper_sheet",2],
 ["BLD-006501","domestic_recover_paper_pulp",1],["BLD-006501","domestic_form_recycled_paper",1],
 ["BLD-006971","domestic_make_print_ink",1],["BLD-006971","domestic_print_books_recycled_paper_stock",1]]
 for row in plan:
  if not batch(row[0],row[1],row[2]):quit(1);return
 var finals={"plywood":3,"bamboo_panel_stock":3,"willow_panel_stock":3,"wood_pellet_stock":4,"cork_panel_stock":2,"printed_book_stock":2}
 for id in finals:check(s.production.available(id)==finals[id],"Real newly manufactured output "+id)
 var new_ids:Dictionary={}
 for rid in Variants.WoodVariants.SPECS:
  if not str(rid).begins_with("domestic_"):continue
  for res in Variants.WoodVariants.SPECS[rid].outputs:new_ids[res]=true
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  check(not new_ids.has(rec.resource),"No injected intermediate or finished stock "+str(rec.resource))
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and finals.keys().all(func(id):return s.production.available(id)==finals[id]),"Actual full domestic timber/cork/paper chains survive save"):quit(1);return
 s.close_site_clearance()
 print("DOMESTIC_WOOD_PAPER_CHAIN_QA checks=",checks," failures=",failures," jobs=",jobs_done," named_shifts=",shifts_done," finals=",finals)
 quit(int(failures>0))
