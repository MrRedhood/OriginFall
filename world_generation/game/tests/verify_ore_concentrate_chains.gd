extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual named workers transform only explicitly labelled raw stocks.
## All intermediate concentrate and final stock comes from preceding real
## jobs, never fixture credited. Raw stocks are explicit bounded QA inputs;
## the separate ore weathering worker test verifies finite source owners.
const RAW:=["chalcopyrite_ore", "bornite_ore", "chalcocite_ore", "malachite_ore", "azurite_ore", "cassiterite_ore", "gypsum_ore", "kaolinite_ore", "magnetite_ore", "hematite_ore", "goethite_ore", "charcoal", "fireclay", "dry_firewood", "river_freshwater"]
var physicals:Dictionary={}
var jobs_done:=0
var shifts_done:=0
func setup(ids:Array)->bool:
 day=0;physicals={}
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261231) and s.configure(w) and s.catalog.compatibility_errors.is_empty() and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent compatible V2 workshop owners"):return false
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"ore-concentrate-homes") and s.production.credit_external("hazelnut",60000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",60000,"fixture:sewer-connected:water"),"Labelled base settlement material and ration stock only"):return false
 for i in 24:
  if request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty():return false
 if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0 and s.research.restore({"schema":1,"earned":400,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Actual paid homes and elapsed Industrial milestone"):return false
 for res in RAW:
  if not s.production.credit_external(res,240,"fixture:modern-import:ore-concentrate-raw:"+res):return false
 for i in ids.size():
  var id:String=ids[i]
  if not need(buy_gate(str(s.research.gates[id])) and seed_bill(id,1,"ore-concentrate-"+id),"Original research and actual site bill "+id):return false
  var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,4 if id=="BLD-000191" else 2)
  if not need(not inst.is_empty(),"Actual ore-concentrate site placement "+id):return false
  physicals[id]=inst
 for step in 120:
  if physicals.values().all(func(id):return s.construction.is_operational(id)):break
  if not step_with_ecology(day+1):return false
 if not need(physicals.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Every original site completed with actual paid named labor"):return false
 return true
func batch(site_type:String,rid:String,count:int=1)->bool:
 var inst:String=physicals[site_type]
 var recipe:Dictionary=s.catalog.recipe(rid)
 if not need(not recipe.is_empty() and ensure_method(str(recipe.tech)),"Exact paid method "+rid):return false
 var site:Dictionary=s.construction.get_instance(inst)
 var without_method:Array=s.current_techs().filter(func(t):return t!=recipe.tech)
 check(not s.construction.recipe_quote(inst,rid,without_method,s.current_era(),1).ready,"Missing exact method denied "+rid)
 check(not s.construction.recipe_quote(inst,rid,s.current_techs(),"Medieval",1).ready,"Earlier era denied "+rid)
 if site_type=="BLD-930004":
  var panel:=Desk.new();root.add_child(panel);panel.size=root.get_visible_rect().size
  if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),func(action):return s.command(action,day)),"Actual canonical commissioned recipe UI bind"):return false
  panel._switch_tab(2);panel.show()
  check(panel.select_building_instance(inst) and panel.select_recipe(rid) and not panel._start.disabled,"Actual canonical commissioned exact recipe picker "+rid)
  panel.queue_free()
 for n in count:
  var before:Dictionary=s.production.inventory_snapshot()
  var result:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
  if not result.ok:printerr("ORE_CONCENTRATE_BATCH ",site_type," ",rid," ",result);return false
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
  if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and s.production.audit().valid,"Actual elapsed named ore-concentrate job completed "+rid):return false
  for resource in recipe.inputs:
   if resource in RAW:continue # raw water/fuel may also support citizens
   check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact previously-produced intermediate consumed "+resource)
  for resource in recipe.outputs:check(s.production.available(resource)==int(before.get(resource,0))+int(recipe.outputs[resource]),"Exact produced stock credited "+resource)
  jobs_done+=1
 return true
func run():
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 if not setup(["BLD-000191","BLD-000201","BLD-000211","BLD-000202","BLD-000212","BLD-000204","BLD-930004","BLD-000268","BLD-000255"]):quit(1);return
 var chosen={"chalcopyrite":"BLD-000201","bornite":"BLD-000211","chalcocite":"BLD-000201","malachite":"BLD-000211","azurite":"BLD-000211","cassiterite":"BLD-000212","gypsum":"BLD-000268","kaolinite":"BLD-000255","magnetite":"BLD-000204","hematite":"BLD-930004","goethite":"BLD-930004"}
 var source_scope={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 var source:=Supply.new(s.catalog)
 for ore in chosen:
  var sort_id:="city_sort_"+str(ore)
  var refine_id:="domestic_refine_"+str(ore)+"_concentrate"
  check(source.recipe_source_chain(sort_id,s.construction,source_scope).input_chain_witness and source.recipe_source_chain(refine_id,s.construction,source_scope).input_chain_witness,"Exact actual acquisition route and existing sort-to-concentrate chain "+ore)
  if not batch("BLD-000191",sort_id) or not need(s.production.available(ore+"_concentrate")==6 and s.production.available(ore+"_tailings")==3,"Actual paid separate concentrate and tailings "+ore) or not batch(chosen[ore],refine_id):quit(1);return
  check(s.production.available(ore+"_concentrate")==0 and s.production.available(ore+"_tailings")==3,"Only actually produced concentrate consumed; distinct finite tailings not fictitiously recycled "+ore)
 # Exercise both actual paired tin workplaces on a second real sorting batch.
 if not batch("BLD-000191","city_sort_cassiterite") or not batch("BLD-000202","domestic_refine_cassiterite_concentrate"):quit(1);return
 var finals={"refined_copper":20,"tin_ingot":6,"wrought_iron":12,"gypsum_plaster_stock":4,"prepared_porcelain_clay":5}
 for id in finals:check(s.production.available(id)==finals[id],"Exact actual produced existing stock "+id)
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  check(not str(rec.resource).ends_with("_concentrate") and not str(rec.resource).ends_with("_tailings") and rec.resource not in ["gypsum_plaster_stock","prepared_porcelain_clay","refined_copper","tin_ingot","wrought_iron"],"No injected concentrates, tailings or finished stock")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and finals.keys().all(func(id):return s.production.available(id)==finals[id]),"Actual exact all-eleven ore sort/refine paid outputs survive complete save"):quit(1);return
 s.close_site_clearance()
 print("ORE_CONCENTRATE_CHAINS_QA checks=",checks," failures=",failures," jobs=",jobs_done," named_shifts=",shifts_done," finals=",finals)
 quit(int(failures>0))
