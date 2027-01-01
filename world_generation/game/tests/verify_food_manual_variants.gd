extends "res://game/tests/verify_tailor_workshop_session.gd"
## Real independent city: exact historic eligible shells, paid research,
## complete named-worker construction, all exact recipe station jobs and
## full producer ledger replay. No fake stock/output or automatic machinery.
const Variants=preload("res://game/scripts/city_manual_workshop_variants.gd")
func ensure_method(tech:String)->bool:
 if tech in s.current_techs():return true
 var nodes:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
 nodes.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
 for row in nodes:
  if buy_gate(str(row.id)) and tech in s.current_techs():return true
 printerr("MISSING METHOD ",tech);return false
func run_chain_job(inst:String,rid:String,external_allowed:Array)->Dictionary:
 var recipe:Dictionary=s.catalog.recipe(rid)
 var before:Dictionary={}
 for id in recipe.inputs:
  if id in external_allowed:
   if not need(s.production.credit_external(id,int(recipe.inputs[id]),"fixture:food-chain:"+rid+":"+id),"Finite QA source stock "+rid+"/"+id):return {}
  if not need(s.production.available(id)>=int(recipe.inputs[id]),"Already-owned chain intermediate "+rid+"/"+id):return {}
  before[id]=s.production.available(id)
 var q:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
 if not need(q.ok and q.has("job_id"),"Actual chained recipe dispatch "+rid):return {}
 var jid:String=q.job_id
 check(Tailor._amounts(s.production.reservation("production:"+jid).requirements,recipe.inputs),"Exact chained recipe escrow "+rid)
 var named:=0
 for n in 8:
  if s.production.job(jid).status=="completed":break
  if not step_with_ecology(day+1):return {}
  for shift in s.careers.view().actual_shifts.values():
   if shift.get("role")=="craftsman" and shift.get("station")==jid:named+=1
 if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed" and named>0 and s.production.audit().valid,"Actual completed chained job with named craft shift "+rid):return {}
 return {"outputs":recipe.outputs,"shifts":named}

func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 game owners"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var fingerprint:String=s.construction.catalog_fingerprint()
 var supply:=Supply.new(s.catalog);var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 var p:=Profiles.new(s.catalog);p.construction_catalog=s.construction;p.bind_gameplay_scope(w,null,s.production)
 var ids:=["BLD-000105", "PBL-000025", "BLD-000633", "BLD-000634", "BLD-000357", "BLD-000355", "PBL-000007", "PBL-000013", "PBL-000069", "PBL-000067", "PBL-000070", "PBL-000022", "PBL-000028"];var total_recipes:=0
 for id in ids:
  var d:Dictionary=s.construction.definition(id)
  var evidence:=Classifier.building(d,s.catalog,s.construction)
  check(Variants.matches(d) and Exteriors.matches(d) and d.role=="exterior" and s.research.gates[id]==Variants.gate(id),"Unchanged historical shell and gate "+id)
  check(evidence.effects==["manual_recipe"] and evidence.recipe_ids.size()==Variants.recipe_ids(id).size() and Classifier.executable_recipes(d,s.catalog,null).is_empty(),"Only exact real recipe station with live owner "+id)
  var alternate:=d.duplicate(true);alternate.role="processing"
  check(Classifier.building(alternate,s.catalog,s.construction).status=="reference_only" and not Variants.matches(alternate),"Forged effective role rejected "+id)
  alternate=d.duplicate(true);alternate.site_depth_m+=1
  check(Classifier.building(alternate,s.catalog,s.construction).status=="reference_only","Forged footprint rejected "+id)
  for rid in Variants.recipe_ids(id):
   var recipe:Dictionary=s.catalog.recipe(rid);var bad:=recipe.duplicate(true);var input_id:String=recipe.inputs.keys()[0];bad.inputs[input_id]+=1
   check(Variants.accepts(id,recipe) and not Variants.accepts(id,bad) and Industry.station(id)==Variants.station(id) and Industry.supports_recipe(id,rid) and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Exact existing recipe and witnessed acquisition "+id+"/"+rid)
   total_recipes+=1
  for stage in d.stages:
   for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Existing construction source "+id+"/"+resource)
  var info:Dictionary=p.inspect(id)
  check(info.gameplay_connection.kind=="build" and info.construction_requirements.role=="processing" and info.recipes.size()==Variants.recipe_ids(id).size() and info.use==Variants.notes(id),"Exact guide role/recipe notes "+id)
  check(Art.picture(id)!=null,"Actual build-card picture "+id)
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"manual-housing") and s.production.credit_external("hazelnut",60000,"fixture:manual:food") and s.production.credit_external("spring_water",60000,"fixture:manual:water"),"Finite explicit QA inputs and actual initial settlement"):quit(1);return
 var container:=Control.new();root.add_child(container);container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var desk:=Desk.new();container.add_child(desk)
 if not need(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual construction and build menu owner"):quit(1);return
 var browser:=BuildMenu.new();browser.configure(container,desk);desk.catalog=browser
 browser.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):return s.research.locked_playable_building_family(id)==family)
 if not Cobbler.enabled():check(browser.set_v1_mode(true),"Actual compact build roster")
 browser.open();await frames()
 browser.all_plans.set_pressed_no_signal(true);browser._refresh_access(true)
 for id in ids:
  browser.group=Art.category(s.construction.definition(id));browser.search.text=id;browser._populate();await frames()
  var found:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(found>=0,"Actual exact original card "+id):quit(1);return
  browser._select(found);await frames()
  check(browser.preview.disabled and browser.research_shortcut.visible and browser._shortcut_family==Variants.gate(id) and browser.info.text.contains(Variants.notes(id)),"Locked card names real effect and original gate "+id)
 var homes:Array=[]
 for i in 24:
  var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
  if not need(not home.is_empty(),"Paid real initial home"):quit(1);return
  homes.append(home)
 if not need(step_with_ecology(20) and s.current_era()=="Bronze Age" and homes.all(func(id):return paid(id)),"Actual earned Bronze milestone and named-worker housing"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research-points fixture only"):quit(1);return
 if not need(step_with_ecology(140) and s.current_era()=="Industrial" and s.living_population()>0,"Actual elapsed Industrial milestone"):quit(1);return
 var invalid_point:Array=w.from_global_meters(750105,750100)
 var before:=checkpoint()
 check(not s.command({"api":1,"action":"place","definition_id":"BLD-000141","lat":invalid_point[0],"lon":invalid_point[1],"accept_conditional":true,"techs":["research.family_7_industry"],"era":"Industrial"},day).ok and checkpoint()==before,"Forged client family cannot bypass actual gate")
 for id in ids:
  if not need(buy_gate(Variants.gate(id)),"Actual paid original ordered family "+id):quit(1);return
  for rid in Variants.recipe_ids(id):
   if not need(ensure_method(str(s.catalog.recipe(rid).tech)),"Actual distinct recipe technology "+rid):quit(1);return
 browser.all_plans.set_pressed_no_signal(false);browser._refresh_access(true)
 for id in ids:
  browser.group=Art.category(s.construction.definition(id));browser.search.text=id;browser._populate();await frames()
  var found:int=browser.matches.map(func(row):return row.id).find(id)
  if not need(found>=0,"Actual unlocked exact card "+id):quit(1);return
  browser._select(found);await frames()
  check(not browser.preview.disabled and not browser.research_shortcut.visible,"Original family unlocks only after paid research "+id)
 container.queue_free();await frames()
 for food_id in ["dish_jaggery_rice_porridge","dish_vegetable_steamed_dumplings","dish_cooked_fish_sushi","dish_venison_kebab","potato_crisps_stock"]:
  check(food_id in s.survival._food_ids,"New prepared product participates in finite survival ration "+food_id)
 for ingredient_id in ["cane_juice_raw","jaggery_stock","tea_leaf_dried_stock","dish_black_tea"]:
  check(ingredient_id not in s.survival._food_ids and ingredient_id not in s.survival._water_ids,"Ingredient/beverage cannot replace survival food or water "+ingredient_id)
 var physicals:Dictionary={};var i:=0
 for id in ids:
  if not need(seed_bill(id,1,"manual-site-"+id),"Finite exact historical construction materials "+id):quit(1);return
  var inst:=request(id,750108+(i%4)*24,750100+floori(float(i)/4.)*24,2)
  if not need(not inst.is_empty(),"Actual paid site placement "+id):quit(1);return
  physicals[id]=inst;i+=1
  check(not s.construction.recipe_quote(inst,Variants.recipe_ids(id)[0],s.current_techs(),s.current_era(),1).ready,"Unfinished shell has no operation "+id)
 if not need(step_with_ecology(175) and physicals.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"All actual paid named-worker completed sites"):quit(1);return
 for id in ids:
  var inst:String=physicals[id]
  check(s.construction.workstations().any(func(row):return row.id==inst and row.definition_id==Variants.station(id) and row.visual_definition_id==id and row.recipe_ids==Variants.recipe_ids(id)),"Exact physical paid station in actual owner projection "+id)
 var verified:=checkpoint();var old:=verified.duplicate(true)
 for row in old.construction.buildings:
  if row.id==physicals[ids[0]]:row.accepted_techs.erase("research."+Variants.gate(ids[0]))
 var loaded:Dictionary=s.load_snapshot(old)
 if not need(not loaded.is_empty(),"Old empty food exterior preserves old save"):quit(1);return
 e=loaded.ecology
 check(not s.construction.recipe_quote(physicals[ids[0]],Variants.recipe_ids(ids[0])[0],s.current_techs(),s.current_era(),1).ready and not s.construction.workstations().any(func(row):return row.id==physicals[ids[0]]),"Unentitled old shell remains inert in job quote and station picker")
 loaded=s.load_snapshot(verified)
 if not need(not loaded.is_empty(),"Restore verified paid sites"):quit(1);return
 e=loaded.ecology
 var first:=true;var completed:=0;var shifts:=0;var outputs:Dictionary={};var downstream_jobs:=0
 for id in ids:
  var inst:String=physicals[id];var site:Dictionary=s.construction.get_instance(inst)
  check(not s.construction.recipe_quote(inst,"split_oak_log",s.current_techs(),s.current_era(),1).ready,"Unrelated recipe cannot run "+id)
  for rid in Variants.recipe_ids(id):
   var recipe:Dictionary=s.catalog.recipe(rid)
   check(not s.construction.recipe_quote(inst,rid,[recipe.tech],s.current_era(),1).ready,"Independent paid site gate required "+rid)
   if rid=="foodlane_boil_jaggery":
    check(s.production.available("cane_juice_raw")==5,"One actual cane press already produced five juice units")
    var extra:=run_chain_job(physicals["PBL-000007"],"foodlane_press_sugarcane_juice",["sugarcane_stalk"])
    if extra.is_empty():quit(1);return
    downstream_jobs+=1;shifts+=int(extra.shifts)
    for product in extra.outputs:outputs[product]=int(outputs.get(product,0))+int(extra.outputs[product])
   for res in recipe.inputs:
    if rid=="foodlane_boil_jaggery" and res=="cane_juice_raw":
     check(s.production.available(res)==int(recipe.inputs[res]),"Jaggery uses exactly ten genuinely pressed juice units; no synthetic juice credits")
     continue
    check(s.production.credit_external(res,int(recipe.inputs[res]),"fixture:manual:job:"+id+":"+rid+":"+res),"Finite owned exact input "+id+"/"+rid+"/"+res)
   var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
   var results:Array[Dictionary]=[]
   var dispatch:=func(action:Dictionary):
    var result:Dictionary=s.command(action,day);results.append(result);return result
   if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual recipe UI command owner"):quit(1);return
   panel._switch_tab(2);panel.show();panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
   if not need(panel.select_building_instance(inst) and panel.select_recipe(rid) and panel._recipes.size()==Variants.recipe_ids(id).size() and not panel._start.disabled,"Actual exact supported recipe selector "+id+"/"+rid):quit(1);return
   panel._recipe_workers.value=2;await frames();panel._tab_scroll.ensure_control_visible(panel._start);await frames()
   var bounds:=Rect2(Geo.point(panel._start,Vector2.ZERO),Geo.point(panel._start,panel._start.size)-Geo.point(panel._start,Vector2.ZERO))
   check(bounds.size.y>=47.5 and Rect2(Vector2.ZERO,Vector2(root.size)).grow(1).encloses(bounds),"Reachable physical production action "+id+"/"+rid)
   await physical(panel._start)
   if not need(results.size()==1 and results[0].ok and results[0].has("job_id"),"One genuine physical dispatch reserves exact inputs "+id+"/"+rid):quit(1);return
   var jid:String=results[0].job_id;var held:Dictionary=s.production.reservation("production:"+jid)
   check(held.status=="reserved" and Tailor._amounts(held.requirements,recipe.inputs) and s.production.job(jid).station_type==Variants.station(id) and s.production.job(jid).station_instance==inst,"Exact canonical escrow and original physical site "+id+"/"+rid)
   panel.queue_free();await frames()
   if first:
    var active:=checkpoint();loaded=s.load_snapshot(active)
    if not need(not loaded.is_empty(),"Actual active named job save replay"):quit(1);return
    e=loaded.ecology;check(checkpoint()==active,"Exact active normalized save")
    var bad:=active.duplicate(true)
    for row in bad.construction.buildings:
     if row.id==inst:row.accepted_techs.erase("research."+Variants.gate(id))
    check(s.load_snapshot(bad).is_empty() and checkpoint()==active,"Actual new job without historical research rejected atomically")
    first=false
   var start:=day;var prior_jobs:int=s.production.audit().completed_jobs
   for j in 8:
    if s.production.job(jid).status=="completed":break
    if not step_with_ecology(day+1):quit(1);return
    for citizen in s.careers.view().actual_shifts:
     var shift:Dictionary=s.careers.view().actual_shifts[citizen]
     if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
     shifts+=1;var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
     check(specialty.get("specialty_title")==Variants.profession(id) and specialty.get("recipe_id")==rid and specialty.get("station_id")==inst,"Actual worker displays exact workplace role")
   if not need(s.production.job(jid).status=="completed" and day>start and s.production.reservation("production:"+jid).status=="consumed" and s.production.audit().valid and int(s.production.audit().completed_jobs)==prior_jobs+1,"Actual named timed job credits exact canonical output and reconciles inventory "+id+"/"+rid):quit(1);return
   completed+=1
   for output in recipe.outputs:outputs[output]=int(outputs.get(output,0))+int(recipe.outputs[output])
 check(completed==total_recipes and shifts>0,"Every actual exact station recipe completed with named worker evidence")
 if not need(seed_bill("BLD-000031",1,"food-chain-hearth"),"Explicit finite existing communal hearth build cost"):quit(1);return
 var hearth:=""
 s.set_site_async_generation(false)
 for z in range(750172,750250,6):
  for x in range(750100,750250,6):
   var p2:Array=w.from_global_meters(x,z)
   var assessed:Dictionary=s.construction.assess("BLD-000031",p2[0],p2[1],day,s.current_techs(),s.current_era())
   if assessed.ok and bool(assessed.get("vegetation",{}).get("clear",false)):
    hearth=request("BLD-000031",x,z,2)
    if not hearth.is_empty():
     print("FOOD_CHAIN_ACTUAL_CLEAR_HEARTH x=",x," z=",z)
     break
  if not hearth.is_empty():break
 if not need(not hearth.is_empty() and step_with_ecology(day+3) and paid(hearth),"Actual built hearth for downstream ingredient uses"):quit(1);return
 for plan in [["foodlane_jaggery_rice_porridge",["rice","river_freshwater","dry_firewood"],"jaggery_stock"],["foodlane_prepare_dried_black_tea",["river_freshwater","dry_firewood"],"tea_leaf_dried_stock"]]:
  check(s.production.available(plan[2])>0,"Actual previously made downstream ingredient "+plan[2])
  var chained:=run_chain_job(hearth,plan[0],plan[1])
  if chained.is_empty():quit(1);return
  downstream_jobs+=1;shifts+=int(chained.shifts)
  for product in chained.outputs:outputs[product]=int(outputs.get(product,0))+int(chained.outputs[product])
 var finished:=checkpoint();loaded=s.load_snapshot(finished)
 if not need(not loaded.is_empty(),"Full completed workshop history saved and restored"):quit(1);return
 e=loaded.ecology;check(checkpoint()==finished and s.construction.catalog_fingerprint()==fingerprint,"Exact unchanged historical catalog fingerprint and complete stock/work replay")
 s.close_site_clearance();await frames()
 print("FOOD_MANUAL_VARIANTS_QA checks=",checks," failures=",failures," sites=",physicals.size()," completed_jobs=",completed," downstream_jobs=",downstream_jobs," actual_craft_shifts=",shifts," outputs=",outputs," compact=",not Cobbler.enabled())
 quit(int(failures>0))
