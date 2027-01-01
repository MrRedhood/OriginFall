extends "res://game/tests/verify_manual_workshop_variants.gd"
## Actual seeded domestic metals -> paid refining -> original paid foundry
## stages -> exact fuel-accounted copper/bronze stocks. Only non-metal
## construction/food/fuel stock uses labelled QA fixtures. No imported,
## gifted or externally injected copper, tin, refined or cast metal.
const Metal=preload("res://game/scripts/city_paid_metallurgy.gd")
const Mineral=preload("res://game/scripts/mineral_outcrop_stock.gd")
const MineralLoose=preload("res://game/scripts/loose_sources.gd")
const RAW:={"native_copper":[[43811955,87567608],[43811957,87567608],[43811959,87567608],[43811960,87567608],[43811963,87567609],[43811965,87567608],[43811968,87567607],[43811970,87567606],[43811972,87567607],[43811976,87567607]],"cassiterite":[[43811955,87579022],[43811958,87579021],[43811958,87579022]]}
const PROTECTED:=["native_copper","cassiterite","refined_copper","tin_ingot","copper_ingot","bronze_ingot","cast_bronze"]
var total_jobs:=0
var named_shifts:=0
var metal_paid:Dictionary={}
func seed_without_metals(id:String,count:int)->bool:
 var d:Dictionary=s.construction.definition(id)
 var bills:Dictionary={}
 for stage in d.stages:
  for res in stage.materials:
   if res not in PROTECTED:bills[res]=int(bills.get(res,0))+int(stage.materials[res])*count
 for res in d.maintenance:
  if res not in PROTECTED:bills[res]=int(bills.get(res,0))+int(d.maintenance[res])*count
 for res in bills:
  if not s.production.credit_external(res,bills[res],"fixture:modern-import:metal-"+id+":"+res):return false
 return true
func place_real(id:String)->String:
 var m:Array=w.global_meters(s.camp.point[0],s.camp.point[1])
 for radius in range(2,19):
  for dz in range(-radius,radius+1):
   for dx in range(-radius,radius+1):
    if maxi(absi(dx),absi(dz))!=radius:continue
    var x:float=m[0]+dx*16.0;var z:float=m[1]+dz*16.0
    var p:Array=w.from_global_meters(x,z)
    if p.is_empty():continue
    # Keep the actual copper outcrop cluster untouched by homes/sites.
    if absf(x-418815.854616257)<52.0:continue
    var result:=place(s,id,x,z)
    if not result.ok:continue
    var inst:String=result.instance.id
    if not s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},day).ok:return ""
    return inst
 return ""
func collect_geology()->bool:
 for at in range(40,45):
  if not step_with_ecology(at):return false
  for resource in RAW:
   var goal:=60 if resource=="native_copper" else 12
   for row in RAW[resource]:
    if s.production.available(resource)>=goal:break
    var site:=MineralLoose.geographic_source(w,row[0],row[1])
    if not Mineral.is_outcrop(site) or site.resource_id!=resource:return false
    var q:Dictionary=s.loose.quote(site.id,site.lat,site.lon,s.current_era(),true)
    if not q.ready:continue
    var r:Dictionary=s.gather_loose(site.id,site.lat,site.lon,day)
    if not r.ok or r.resource_id!=resource or int(r.units)>3:return false
  if s.production.available("native_copper")>=60 and s.production.available("cassiterite")>=12:return true
 return false
func unlock_actual_methods()->bool:
 if not s.research.restore({"schema":1,"earned":400,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter):return false
 for id in Metal.ALIASES.keys()+Metal.BASE.keys():
  var gate:String=s.research.gates[id]
  if not buy_gate(gate):return false
  for rid in (Metal.BASE[id].recipes if Metal.has(id) else Metal.ALIASES[id][8]):
   if not ensure_method(str(s.catalog.recipe(rid).tech)):return false
 return true
func batch(inst:String,rid:String,through_ui:bool=false)->bool:
 var recipe:Dictionary=s.catalog.recipe(rid)
 var before:Dictionary=s.production.inventory_snapshot()
 var q:Dictionary=s.construction.recipe_quote(inst,rid,s.current_techs(),s.current_era(),2)
 if not q.ready:printerr("BATCH_QUOTE ",inst," ",rid," ",q);return false
 var result:Dictionary={}
 if through_ui:
  var site:Dictionary=s.construction.get_instance(inst)
  var panel:=Desk.new();root.add_child(panel);panel.size=root.get_visible_rect().size
  var fired:Array[Dictionary]=[]
  if not panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),func(cmd):var out:Dictionary=s.command(cmd,day);fired.append(out);return out):return false
  panel._switch_tab(2);panel.show();panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
  if not (panel.select_building_instance(inst) and panel.select_recipe(rid) and not panel._start.disabled):return false
  panel._recipe_workers.value=2;await frames();panel._tab_scroll.ensure_control_visible(panel._start);await frames()
  var bounds:=Rect2(Geo.point(panel._start,Vector2.ZERO),Geo.point(panel._start,panel._start.size)-Geo.point(panel._start,Vector2.ZERO))
  if not need(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Reachable physical foundry recipe dispatch"):return false
  await physical(panel._start);panel.queue_free();await frames()
  if fired.size()!=1:return false
  result=fired[0]
 else:result=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
 if not result.ok:return false
 var job:String=result.job_id
 var escrow:Dictionary=s.production.reservation("production:"+job)
 if not need(escrow.status=="reserved" and Tailor._amounts(escrow.requirements,recipe.inputs),"Exact metals + real finite fuel and fireclay escrow "+rid):return false
 for step in 30:
  if s.production.job(job).status=="completed":break
  if not step_with_ecology(day+1):return false
  for citizen in s.careers.view().actual_shifts:
   var shift:Dictionary=s.careers.view().actual_shifts[citizen]
   if shift.get("role")=="craftsman" and shift.get("station")==job:
    named_shifts+=1
    var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
    check(specialty.get("station_id")==inst and specialty.get("recipe_id")==rid and not str(specialty.get("specialty_title","")).is_empty(),"Named exact paid metal-work specialty "+rid)
 if s.production.job(job).status!="completed":print("METAL_STALLED ",s.production.job(job)," day ",day," site ",s.construction.get_instance(inst)," living ",s.living_population()," shifts ",s.careers.view().actual_shifts)
 if not need(s.production.job(job).status=="completed" and s.production.reservation("production:"+job).status=="consumed" and s.production.audit().valid,"Timed paid named stock production "+rid):return false
 for resource in recipe.inputs:check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact input loss "+resource+" "+rid)
 for resource in recipe.outputs:check(s.production.available(resource)==int(before.get(resource,0))+int(recipe.outputs[resource]),"Exact owned output "+resource+" "+rid)
 total_jobs+=1
 return true
func run():
 root.size=Vector2i(640,320);await frames()
 w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and s.catalog.compatibility_errors.is_empty() and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual world and compatible additive production catalog"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var camp:Array=w.from_global_meters(630128,1020128)
 if not need(s.found_camp(camp[0],camp[1]) and seed_without_metals("BLD-000001",8) and s.production.credit_external("hazelnut",60000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",60000,"fixture:sewer-connected:water") and s.production.credit_external("charcoal",800,"fixture:modern-import:fuel") and s.production.credit_external("fireclay",800,"fixture:modern-import:lining"),"Actual named settlement, finite non-metal QA supplies only"):quit(1);return
 var homes:Array=[]
 for i in 8:
  var inst:=place_real("BLD-000001")
  if not need(not inst.is_empty(),"Actual original home "+str(i)):quit(1);return
  homes.append(inst)
 if not need(step_with_ecology(35) and homes.all(func(id):return paid(id)) and s.current_era()=="Iron Age","Actual completed housing and elapsed Iron Age milestone"):quit(1);return
 if not need(unlock_actual_methods(),"Paid original metal site and exact method research ordering"):quit(1);return
 var supplies:=Supply.new(s.catalog);var scope={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 var physicals:Dictionary={}
 for id in Metal.ALIASES:
  var d:Dictionary=s.construction.definition(id);var proof:=Classifier.building(d,s.catalog,s.construction)
  check(Variants.matches(d) and proof.effects==["manual_recipe"] and proof.recipe_ids==Variants.recipe_ids(id) and Metal.ALIASES[id][8].all(func(rid):return rid in proof.recipe_ids),"Exact historical metal site role "+id)
  for rid in proof.recipe_ids:check(supplies.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Actual source-chain witness "+rid)
  if not need(seed_without_metals(id,1),"Exact paid nonmetal site bill "+id):quit(1);return
  var inst:=place_real(id)
  if not need(not inst.is_empty(),"Actual site placement "+id):quit(1);return
  physicals[id]=inst
 if not need(collect_geology() and s.production.available("native_copper")>=60 and s.production.available("cassiterite")>=12,"Actual seeded ore collection through the shared finite geography owner, no gifted ore"):quit(1);return
 if not need(step_with_ecology(maxi(day,48)) and physicals.values().all(func(id):return paid(id)),"Actual named-worker site construction completed"):quit(1);return
 for index in 10:
  var id:String="BLD-000211" if index<7 else "BLD-000201"
  if not await batch(physicals[id],"domestic_native_copper_refined_stock"):quit(1);return
 if not await batch(physicals["BLD-000212"],"domestic_cassiterite_tin_stock") or not await batch(physicals["BLD-000202"],"domestic_cassiterite_tin_stock"):quit(1);return
 if not need(s.production.available("refined_copper")==40 and s.production.available("tin_ingot")==6,"Domestic refined copper and tin stocks made from actual gathered native minerals"):quit(1);return
 # The original foundry bills include the metal stock that was just made.
 for id in ["BLD-000221","BLD-000223"]:
  var d:Dictionary=s.construction.definition(id)
  check(Metal.matches(d) and Classifier.building(d,s.catalog,s.construction).effects==["manual_recipe"],"Only exact original casting foundry role "+id)
  for rid in Metal.recipe_ids(id):
   var r:Dictionary=s.catalog.recipe(rid);var forged:=r.duplicate(true);forged.inputs.charcoal+=1
   check(Metal.accepts(d,r,true) and not Metal.accepts(d,forged,true) and supplies.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Exact paid foundry formula/source witness "+rid)
  if not need(seed_without_metals(id,1),"Original nonmetal foundry bill, actual produced metal stock only "+id):quit(1);return
  var inst:=place_real(id)
  if not need(not inst.is_empty() and not s.construction.recipe_quote(inst,Metal.recipe_ids(id)[0],s.current_techs(),s.current_era(),2).ready,"Actual unfinished foundry cannot run "+id):quit(1);return
  physicals[id]=inst
  for elapsed in 60:
   if s.construction.is_operational(inst):break
   if not step_with_ecology(day+1):quit(1);return
  if not need(s.construction.is_operational(inst) and paid(inst),"Original full paid stages completed "+id):quit(1);return
  var final_stage:Dictionary=s.production.reservation("build:"+inst+":stage:2")
  var needed:Dictionary={"refined_copper":8} if id=="BLD-000221" else {"copper_ingot":10}
  for res in needed:check(int(final_stage.requirements.get(res,0))==int(needed[res]),"Original genuine metal consumed in foundry construction "+res)
  var old_recipe:String="copper_ingot" if id=="BLD-000221" else "bronze_stock"
  check(not s.construction.recipe_quote(inst,old_recipe,s.current_techs(),s.current_era(),2).ready,"Unaccounted original recipe remains blocked "+id)
  if id=="BLD-000221":
   for n in 5:
    if not await batch(inst,"domestic_paid_copper_ingot",n==0):quit(1);return
  else:
   for n in 2:
    if not await batch(inst,"domestic_paid_bronze_ingot"):quit(1);return
   if not await batch(inst,"domestic_paid_cast_bronze"):quit(1);return
 if not await batch(physicals["BLD-000203"],"domestic_paid_bronze_ingot"):quit(1);return
 check(s.production.available("refined_copper")==2 and s.production.available("copper_ingot")==3 and s.production.available("tin_ingot")==3 and s.production.available("bronze_ingot")==8 and s.production.available("cast_bronze")==3,"Exact final stocks after both original foundry bills and all paid jobs")
 var saved:=checkpoint()
 for rec in saved.production.external.values():
  if rec.resource in PROTECTED:
   check(rec.resource in RAW and saved.loose.receipts.values().any(func(r):return r.receipt_id in saved.production.external and r.resource_id==rec.resource and int(r.units)==int(rec.quantity)),"Only actual seeded raw mineral receipt may externally credit metal "+rec.resource)
 var forged:=saved.duplicate(true)
 for record in forged.construction.buildings:
  if record.id==physicals["BLD-000221"]:record.accepted_techs.erase("research."+Metal.gate("BLD-000221"))
 check(s.load_snapshot(forged).is_empty(),"Historic foundry research entitlement cannot be erased while retaining paid output")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty() and s.production.audit().valid and s.production.available("cast_bronze")==3 and s.production.available("copper_ingot")==3,"Full actual geology, construction and production save reload"):quit(1);return
 check(total_jobs==21 and named_shifts>0,"All named metal roles completed and all finite batches verified")
 print("DOMESTIC_METALLURGY_QA checks=",checks," failures=",failures," sites=",physicals.size()," jobs=",total_jobs," named_shifts=",named_shifts," cast_bronze=",s.production.available("cast_bronze"))
 quit(int(failures>0))
