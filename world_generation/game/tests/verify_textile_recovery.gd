extends "res://game/tests/verify_tailor_workshop_session.gd"
## Exact reclaimed textile products, not virgin fiber or phantom apparel.
## No direct output credit: every new unit comes from a paid named recipe.
const TextileCatalog=preload("res://production_catalog.gd")
const Textile=preload("res://game/scripts/city_textile_recovery.gd")
const Workshop=preload("res://game/scripts/city_manual_workshop_variants.gd")
const ID:="PBL-000038"
const PATCH:="reclaimed_textile_patch"
const WRAP:="reclaimed_patch_foot_wrap"
const TECH:="fiber.reclaim_textile"
const GATE:="family_8_industry"
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal V2 game state"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var old_path="res://tests/fixtures/production_catalog_864.json"
 var release_path="res://tests/fixtures/production_catalog_952.json"
 var old=TextileCatalog.new(old_path)
 var release=TextileCatalog.new(release_path)
 var prior_path="res://tests/fixtures/production_catalog_1058.json"
 var prior=TextileCatalog.new(prior_path)
 var predecessor_path="res://tests/fixtures/production_catalog_1069.json"
 var predecessor=TextileCatalog.new(predecessor_path)
 check(FileAccess.get_sha256(old_path)=="c61973d130c8f44b9660befe1f9aca4cf007c2b7954318fda6e1d921fa6d907b" and FileAccess.get_sha256(release_path)=="17513d27c4ba396ff8134fef4262f8b120b357ae5118d64db037bee487259496" and old.valid and old.list_recipes().size()==864 and old.resource_count()==2591 and release.valid and release.list_recipes().size()==952 and release.resource_count()==2652 and FileAccess.get_sha256(prior_path)=="366c7257b9f133ec35e399c80b21238e450ccccace72f2d89c0ee48522fb5164" and prior.valid and prior.list_recipes().size()==1058 and prior.resource_count()==2728 and s.catalog.accepts_save_digest(prior.digest) and FileAccess.get_sha256(predecessor_path)=="0ddaeee5b32b01e4e364865390304fa986790c6f2cb40b9543d50bf8ec4fed1c" and predecessor.valid and predecessor.list_recipes().size()==1069 and predecessor.resource_count()==2728 and s.catalog.accepts_save_digest(predecessor.digest) and s.catalog.list_recipes().size()==1075 and s.catalog.resource_count()==2729 and s.catalog.accepts_save_digest(old.digest) and s.catalog.accepts_save_digest(release.digest) and s.catalog.compatibility_errors.is_empty(),"Exact pinned 864/952/1058/1069 archives and current 1075/2729 additive compatibility")
 check(release.list_recipes().all(func(q):return s.catalog.save_recipe_allowed(release.digest,q.id) and s.catalog.recipe(q.id)==q) and release.resource_ids().all(func(id):return s.catalog.save_resource_allowed(release.digest,id) and s.catalog.resource(id)==release.resource(id)),"Every released 952 recipe and 2652 resource remains exact and historically admitted")
 check(not s.catalog.save_resource_allowed(old.digest,PATCH) and not s.catalog.save_resource_allowed(old.digest,WRAP) and not s.catalog.save_recipe_allowed(old.digest,"craft_reclaimed_patch_foot_wrap"),"New material and recipe unavailable to old saved digest")
 var d:Dictionary=s.construction.definition(ID)
 check(Workshop.matches(d) and Workshop.gate(ID)==GATE and s.research.gates[ID]==GATE and TECH in s.research.nodes[GATE].grants and Classifier.building(d,s.catalog,s.construction).effects==["manual_recipe"],"Original exact paid Modern workshop, related genuine technology and only exact process")
 var supply:=Supply.new(s.catalog);var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 for rid in Workshop.recipe_ids(ID):
  var recipe:Dictionary=s.catalog.recipe(rid)
  check(Workshop.accepts(ID,recipe) and recipe==Textile.SPECS[rid] and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Exact acyclic recipe and actual acquisition chain "+rid)
  var forged:=recipe.duplicate(true);forged.loss_units+=1
  check(not Workshop.accepts(ID,forged),"Altered recipe loss rejected "+rid)
 for rid in [PATCH,WRAP]:check(supply.describe(rid,s.construction,s.production,scope).source_chain_witness and s.production.available(rid)==0,"Exact new producible stock, none granted by catalog "+rid)
 var p:=Profiles.new(s.catalog);p.construction_catalog=s.construction;p.bind_gameplay_scope(w,e,s.production)
 var profile:Dictionary=p.inspect(ID)
 check(profile.gameplay_connection.kind=="build" and profile.recipes.size()==3 and profile.use==Workshop.notes(ID),"Honest exact asset guide, no leather recovery/equipment effect")
 var camp:Array=w.from_global_meters(750000,750000)
 if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"textile-homes") and s.production.credit_external("hazelnut",33000,"fixture:textile:food") and s.production.credit_external("spring_water",33000,"fixture:textile:water"),"Real original founders and explicit finite QA inputs"):quit(1);return
 var homes:Array=[]
 for i in 24:
  var home:=request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.)*9)
  if not need(not home.is_empty(),"Exact paid home"):quit(1);return
  homes.append(home)
 if not need(step_with_ecology(20) and homes.all(func(id):return paid(id)),"Actual housing construction by named citizens"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research points only"):quit(1);return
 if not need(step_with_ecology(210) and s.current_era()=="Modern" and s.living_population()>0,"Actual elapsed Modern milestone"):quit(1);return
 check(TECH not in s.current_techs(),"Recovered design method not unlocked for free")
 if not need(buy_gate(GATE) and TECH in s.current_techs() and seed_bill(ID,1,"textile-workshop"),"Paid ordered Modern research and exact materials"):quit(1);return
 var inst:=request(ID,750108,750100,4)
 if not need(not inst.is_empty() and step_with_ecology(day+18) and paid(inst) and s.construction.is_operational(inst),"Actual completed researched reclaimed-textile site"):quit(1);return
 check(s.construction.workstations().any(func(r):return r.id==inst and r.definition_id==ID and r.recipe_ids==Workshop.recipe_ids(ID)),"Exact live named station, no ordinary leather workshop claim")
 var site:Dictionary=s.construction.get_instance(inst)
 var original:=checkpoint()
 var invalid:=original.duplicate(true)
 for row in invalid.construction.buildings:
  if row.id==inst:row.accepted_techs.erase("research."+GATE)
 var prev:Dictionary=s.load_snapshot(invalid)
 if not need(not prev.is_empty(),"Historical empty recycling shell preserved"):quit(1);return
 e=prev.ecology
 check(not s.construction.recipe_quote(inst,"reclaim_owned_cotton_tunics",s.current_techs(),s.current_era(),1).ready,"Historical unproven shell cannot execute new process")
 prev=s.load_snapshot(original)
 if not need(not prev.is_empty(),"Restore verified owner"):quit(1);return
 e=prev.ecology
 check(not s.construction.recipe_quote(inst,"craft_reclaimed_patch_foot_wrap",s.current_techs(),s.current_era(),1).ready,"New crafted output unavailable until actual reclaimed stock exists")
 for resource in {"apparel_cotton_tunic":3,"apparel_early_woven_loincloth":3,"hemp_rope":2}:
  check(s.production.credit_external(resource,3 if resource!="hemp_rope" else 2,"fixture:textile:owned:"+resource),"Explicit real pre-existing input only "+resource)
 var jobs:=0;var shifts:=0;var spent:=0;var produced:=0
 var sequence:=["reclaim_owned_cotton_tunics","reclaim_owned_linen_loincloths","craft_reclaimed_patch_foot_wrap","craft_reclaimed_patch_foot_wrap"]
 for rid in sequence:
  var recipe:Dictionary=s.catalog.recipe(rid)
  check(not s.construction.recipe_quote(inst,rid,[TECH],s.current_era(),1).ready and not s.construction.recipe_quote(inst,rid,s.current_techs(),"Neolithic",1).ready,"Independent actual site research and era required "+rid)
  var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
  var results:Array[Dictionary]=[]
  var dispatch:=func(raw:Dictionary):
   var result:Dictionary=s.command(raw,day);results.append(result);return result
  if not need(panel.bind(s.construction,s.production,func():return s.context(site.lat,site.lon),dispatch),"Actual player recipe panel"):quit(1);return
  panel._switch_tab(2);panel.show();panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
  if not need(panel.select_building_instance(inst) and panel.select_recipe(rid) and panel._recipes.size()==3 and not panel._start.disabled,"Exact usable recipe control "+rid):quit(1);return
  panel._recipe_workers.value=2;await frames();panel._tab_scroll.ensure_control_visible(panel._start);await frames()
  await physical(panel._start)
  if not need(results.size()==1 and results[0].ok and results[0].has("job_id"),"Actual physical paid dispatch "+rid):quit(1);return
  var jid:String=results[0].job_id
  var held:Dictionary=s.production.reservation("production:"+jid)
  check(held.status=="reserved" and Tailor._amounts(held.requirements,recipe.inputs) and s.production.job(jid).station_type==ID and s.production.job(jid).station_instance==inst,"Canonical exact owned input reservation "+rid)
  panel.queue_free();await frames()
  if jobs==0:
   var active:=checkpoint();prev=s.load_snapshot(active)
   if not need(not prev.is_empty(),"Active textile production save exact"):quit(1);return
   e=prev.ecology
  for i in 8:
   if s.production.job(jid).status=="completed":break
   if not step_with_ecology(day+1):quit(1);return
   for citizen in s.careers.view().actual_shifts:
    var shift:Dictionary=s.careers.view().actual_shifts[citizen]
    if shift.get("role")=="craftsman" and shift.get("station")==jid:
     shifts+=1
     var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
     check(specialty.get("specialty_title")==Workshop.profession(ID) and specialty.get("recipe_id")==rid and specialty.get("station_id")==inst,"Actual named textile recovery craftsman")
  var job:Dictionary=s.production.job(jid)
  if not need(job.status=="completed" and s.production.reservation("production:"+jid).status=="consumed","Actual completed paid conservation recipe "+rid):quit(1);return
  for amount in recipe.inputs.values():spent+=int(amount)
  for amount in recipe.outputs.values():produced+=int(amount)
  jobs+=1
 check(s.production.available(PATCH)==0 and s.production.available(WRAP)==2 and s.production.available("apparel_cotton_tunic")==0 and s.production.available("apparel_early_woven_loincloth")==0 and s.production.audit().valid and spent==12 and produced==6 and shifts>0,"Exact two reclaimed foot-wraps, all input stock consumed, no raw fiber returned or equipment bonus")
 var finished:=checkpoint();prev=s.load_snapshot(finished)
 if not need(not prev.is_empty(),"All exact new stock and job receipts roundtrip"):quit(1);return
 e=prev.ecology
 check(checkpoint()==finished,"Exact verified current save unchanged")
 print("TEXTILE_RECOVERY_QA checks=",checks," failures=",failures," jobs=",jobs," named_shifts=",shifts," spent=",spent," produced=",produced," wraps=",s.production.available(WRAP)," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(1 if failures else 0)
