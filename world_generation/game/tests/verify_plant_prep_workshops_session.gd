extends "res://game/tests/verify_native_surface_rock_workers.gd"
## Fresh 500 km V3 actual city, unchanged paid historic processing exteriors,
## exact existing recipe whitelist and named timed work. Raw crop/water/fuel
## inputs may be explicit labelled fixture stock only after real source-chain
## witness. Actual cork raw gathering and cork intermediate are never granted
## by a fixture. No output receipt, stock, or research bypass.
const Work=preload("res://game/scripts/city_manual_workshop_variants.gd")
const GuideProfiles=preload("res://game/scripts/asset_profiles.gd")
const Cork=preload("res://game/scripts/botanical_clipping.gd")
const CampPoint=[-0.00011209982432795858,-0.0002466196135215089]
const PlanIDs=["BLD-001662","BLD-001668","BLD-001774","BLD-001784","BLD-000487"]
const CorkFixtures:=[{"anchor":[7.846987702957101e-05,7.846987702957101e-05],"id":"PLANT:20261230:87582359:175160342","units":2},{"anchor":[7.846987702957101e-05,7.846987702957101e-05],"id":"PLANT:20261230:87582350:175160342","units":3},{"anchor":[7.846987702957101e-05,7.846987702957101e-05],"id":"PLANT:20261230:87582365:175160350","units":4}]
var cork_fixture:Array=CorkFixtures.duplicate(true)
var completed:=0
var named_shifts:=0
var generated:Dictionary={}
var checked_active:=false

func find_cork_sources(collectors,economy,probe_world)->Array:
 var seen:Dictionary={};var found:Array=[]
 var vw=probe_world.render_snapshot()
 for z in range(5000,495000,5000):
  for x in range(5000,495000,5000):
   var p:Array=probe_world.from_global_meters(x,z)
   var sample:Dictionary=probe_world.sample(p[0],p[1],180)
   if sample.water!="none" or 166 not in probe_world.habitat.expansion_flora_eligible(sample,p[0]):continue
   vw.set_anchor(p[0],p[1])
   for dx in range(-1,2):
    for dz in range(-1,2):
     for row in vw.natural_instances(Vector2i(dx,dz),180):
      if row.asset!=Cork.CORK_BARK_ASSET or seen.has(row.id):continue
      seen[row.id]=true
      var q:Dictionary=collectors.gather_selected_loose(economy,row,"cork_bark",row.lat,row.lon)
      if not q.ok:continue
      found.append({"anchor":p,"id":row.id,"units":q.units})
      print("CORK_FIXTURE ",row.id," anchor=",JSON.stringify(p,"",true,true)," units=",q.units)
      if collectors.production.available("cork_bark")>=6:return found
 return found

func probe_cork()->bool:
 var world=World.new();var owner=FixtureSession.new();var ecology=Ecology.new()
 if not world.configure_virtual(20261230,Coords.PLAY_SIDE_M,7,MineralBinding.LATEST_REVISION,"mild") or not owner.configure(world) or not ecology.initialize(world,Plants.new(world.world_seed)) or not owner.ensure_gathering(ecology):return false
 var found:=find_cork_sources(owner,ecology,world)
 print("CORK_PROBE ",JSON.stringify(found,"",true,true))
 return owner.production.available("cork_bark")>=6 and found.size()>=2

func collect_cork()->bool:
 # Actual seeded mature source identities established by the probe. A
 # normal run does not silently substitute fixture bark for missing trees.
 if cork_fixture.is_empty():
  cork_fixture=find_cork_sources(s,e,w)
  return s.production.available("cork_bark")>=6 and cork_fixture.size()>=2
 var vw=w.render_snapshot()
 for f in cork_fixture:
  vw.set_anchor(f.anchor[0],f.anchor[1])
  var plant:Dictionary={}
  for dx in range(-1,2):
   for dz in range(-1,2):
    for row in vw.natural_instances(Vector2i(dx,dz),180):
     if row.asset==Cork.CORK_BARK_ASSET and row.id==f.id:plant=row;break
  if not need(not plant.is_empty(),"Exact mature cork plant on fresh V3 geography"):return false
  var q:Dictionary=s.gather_selected_loose(e,plant,"cork_bark",plant.lat,plant.lon)
  if not need(q.ok and q.resource_id=="cork_bark" and q.units==f.units,"Actual finite raw bark from the named living tree"):return false
  check(s.loose.sites[q.source_id].remaining==s.loose.sites[q.source_id].initial-q.units,"Exact living raw bark source debited")
 return s.production.available("cork_bark")>=6

func build_homes(count:int)->bool:
 if not seed_bill("BLD-000001",count,"plant-prep-homes"):return false
 var origin:Array=w.global_meters(CampPoint[0],CampPoint[1])
 var built:Array=[]
 for radius in range(2,11):
  for dz in range(-radius,radius+1):
   for dx in range(-radius,radius+1):
    if maxi(absi(dx),absi(dz))!=radius:continue
    var x:float=origin[0]+dx*12.0;var z:float=origin[1]+dz*12.0
    var p:Array=w.from_global_meters(x,z)
    if not s.construction.assess("BLD-000001",p[0],p[1],day,s.current_techs(),s.current_era()).get("ok",false):continue
    var made:=request("BLD-000001",x,z,1)
    if not made.is_empty():built.append(made)
    if built.size()>=count:break
   if built.size()>=count:break
  if built.size()>=count:break
 return built.size()==count and step_with_ecology(20) and s.current_era()=="Bronze Age" and built.all(func(id):return paid(id))

func place_station(id:String)->String:
 var origin:Array=w.global_meters(CampPoint[0],CampPoint[1])
 for dist in [40,56,72,88,104,120,136,152,168]:
  for ray in 24:
   var a:=TAU*ray/24.0
   var x:float=origin[0]+dist*cos(a);var z:float=origin[1]+dist*sin(a)
   var p:Array=w.from_global_meters(x,z)
   if not s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era()).get("ok",false):continue
   var made:=request(id,x,z,4)
   if not made.is_empty():return made
 return ""

func ensure_method(tech:String)->bool:
 if tech in s.current_techs():return true
 var choices:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
 choices.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
 for row in choices:
  if buy_gate(str(row.id)) and tech in s.current_techs():return true
 return false

func same_amounts(a:Dictionary,b:Dictionary)->bool:
 return a.size()==b.size() and b.keys().all(func(k):return int(a.get(k,-1))==int(b[k]))

func raw_input(resource:String,n:int,rid:String)->bool:
 if resource in ["cork_bark","sorted_cork_bark"]:
  return s.production.available(resource)>=n
 var deficient:int=maxi(0,n-s.production.available(resource))
 if deficient==0:return true
 return s.production.credit_external(resource,deficient,"fixture:plant-prep-raw:"+rid+":"+resource)

func run_batch(original:String,inst:String,rid:String)->bool:
 var recipe:Dictionary=s.catalog.recipe(rid)
 if not need(not recipe.is_empty() and Work.accepts(original,recipe) and ensure_method(str(recipe.tech)),"Actual paid exact recipe research "+rid):return false
 for resource in recipe.inputs:
  if not need(raw_input(resource,int(recipe.inputs[resource]),rid),"Finite owned exact material "+resource+" for "+rid):return false
 var before:Dictionary=s.production.inventory_snapshot()
 check(not s.construction.recipe_quote(inst,"split_oak_log",s.current_techs(),s.current_era(),1).ready,"Unrelated recipe cannot use this physical site "+original)
 check(not s.construction.recipe_quote(inst,rid,[recipe.tech],s.current_era(),1).ready,"Original paid site gate needed separately "+rid)
 var result:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
 if not need(result.ok and result.has("job_id"),"Actual valid owned named work dispatch "+rid+" "+str(result)):return false
 var jid:String=result.job_id;var held:Dictionary=s.production.reservation("production:"+jid);var j:Dictionary=s.production.job(jid)
 check(held.status=="reserved" and same_amounts(held.requirements,recipe.inputs) and j.station_type==Work.station(original) and j.station_instance==inst,"Exact finite escrow and paid physical site, no alternate stock path "+rid)
 for resource in recipe.inputs:
  check(s.production.available(resource)==int(before.get(resource,0))-int(recipe.inputs[resource]),"Exact initial ingredient reservation "+resource)
 if not checked_active:
  var active:=checkpoint();var restored:Dictionary=s.load_snapshot(active)
  if not need(not restored.is_empty(),"Actual active named recipe save restored"):return false
  e=restored.ecology
  check(checkpoint()==active,"Exact active recipe normalized save")
  var invalid:=active.duplicate(true)
  for row in invalid.construction.buildings:
   if row.id==inst:row.accepted_techs.erase("research."+Work.gate(original))
  check(s.load_snapshot(invalid).is_empty() and checkpoint()==active,"Unentitled historic workshop cannot claim active named recipe")
  checked_active=true
 var start_day:=day;var old_completed:int=s.production.audit().completed_jobs;var named:=0
 for n in 12:
  if s.production.job(jid).status=="completed":break
  if not step_with_ecology(day+1):return false
  for citizen in s.careers.view().actual_shifts:
   var shift:Dictionary=s.careers.view().actual_shifts[citizen]
   if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
   named+=1
   var specialty:Dictionary=s.careers.workplace_specialty(citizen,s.production)
   check(specialty.get("specialty_title")==Work.profession(original) and specialty.get("recipe_id")==rid and specialty.get("station_id")==inst,"Actual named exact original specialist workplace "+rid)
 if not need(s.production.job(jid).status=="completed" and int(s.production.job(jid).labor_done)==int(recipe.labor_hours) and day>start_day and s.production.reservation("production:"+jid).status=="consumed" and int(s.production.audit().completed_jobs)==old_completed+1 and s.production.audit().valid and named>0,"Actual named elapsed labor and conserved production receipt "+rid):return false
 named_shifts+=named;completed+=1
 for output in recipe.outputs:
  generated[output]=int(generated.get(output,0))+int(recipe.outputs[output])
  check(s.production.available(output)==int(before.get(output,0))+int(recipe.outputs[output]),"Exact completed canonical stock output "+output)
 return true

func run()->void:
 if "--probe-only" in OS.get_cmdline_user_args():
  quit(0 if probe_cork() else 1);return
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 day=0;w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,Coords.PLAY_SIDE_M,7,MineralBinding.LATEST_REVISION,"mild") and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual fresh 500 km V3 normal world owners"):quit(1);return
 if not need(MineralCamp.site(w,CampPoint[0],CampPoint[1]).is_empty() and s.found_camp(CampPoint[0],CampPoint[1]) and s.living_population()==30,"Actual founding with thirty citizens"):quit(1);return
 s.construction.require_site_clearance(_clear);s.set_site_async_generation(false)
 var supply:=MineralSupply.new(s.catalog);var scope:={"city_v2":true,"flora_revision":MineralBinding.LATEST_REVISION}
 var profiles:=GuideProfiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
 var fingerprint:String=s.construction.catalog_fingerprint()
 for id in PlanIDs:
  var d:Dictionary=s.construction.definition(id);var proof:=Classifier.building(d,s.catalog,s.construction)
  check(Work.matches(d) and d.role=="exterior" and s.research.gates[id]==Work.gate(id) and proof.effects==["manual_recipe"] and proof.recipe_ids.size()==Work.recipe_ids(id).size(),"Exact original paid exterior, gate and manual role "+id)
  var profile:Dictionary=profiles.inspect(id)
  check(profile.gameplay_connection.kind=="build" and profile.construction_requirements.role=="processing" and profile.use==Work.notes(id) and profile.recipes.size()==Work.recipe_ids(id).size(),"Actual player-facing guide exposes exact limited recipes "+id)
  var bad:=d.duplicate(true);bad.site_width_m+=1
  check(not Work.matches(bad),"Forged plan footprint refused "+id)
  for rid in Work.recipe_ids(id):
   var recipe:Dictionary=s.catalog.recipe(rid)
   var changed:=recipe.duplicate(true);changed.inputs[recipe.inputs.keys()[0]]+=1
   check(Work.accepts(id,recipe) and not Work.accepts(id,changed) and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Exact existing recipe contract and verified real source chain "+id+" "+rid)
 # Actual natural bark is gathered before the town advances to winter.
 if not need(collect_cork(),"Real finite living cork bark stock from fresh world trees"):quit(1);return
 if not need(s.production.credit_external("hazelnut",80000,"fixture:plant-prep-food") and s.production.credit_external("spring_water",80000,"fixture:plant-prep-water") and build_homes(24),"Actual paid named starter housing and elapsed Bronze milestone, labelled ration/site input fixture"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research points fixture only"):quit(1);return
 var sites:Dictionary={}
 for id in PlanIDs:
  if not need(buy_gate(Work.gate(id)) and seed_bill(id,1,"plant-prep-site:"+id),"Exact original family and paid finite materials "+id):quit(1);return
  var made:=place_station(id)
  if not need(not made.is_empty(),"Actual legal paid original site placement "+id):quit(1);return
  sites[id]=made
 if not need(step_with_ecology(day+20) and sites.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"All five original workshops actually constructed with named crews"):quit(1);return
 var cork_site:String=sites["BLD-001774"]
 var premature:Dictionary=s.construction.recipe_quote(cork_site,"domestic_sorted_cork_bark",s.current_techs(),s.current_era(),1)
 check(not premature.ready and premature.reasons.has("Requires Industrial"),"Early historic shell does not skip the later Industrial recipe requirement")
 var milestone_ok:=step_with_ecology(140)
 print("PLANT_PREP_MILESTONE day=",day," era=",s.current_era()," surviving=",s.living_population()," buildings=",s.camp.completed," calendar=",s.construction.current_day()," synchronized=",s.synchronized(day)," ecology=",e.tick)
 if not need(milestone_ok and s.current_era()=="Industrial" and s.living_population()>0,"Actual elapsed researched Industrial-era prerequisite"):quit(1);return
 for id in PlanIDs:
  var inst:String=sites[id]
  check(s.construction.workstations().any(func(row):return row.id==inst and row.definition_id==Work.station(id) and row.visual_definition_id==id and row.recipe_ids==Work.recipe_ids(id)),"Exact physical original station is a real workplace "+id)
  for recipe in Work.recipe_ids(id):
   if not run_batch(id,inst,recipe):quit(1);return
 check(completed==8 and named_shifts>0 and generated.get("sorted_cork_bark")==5 and generated.get("seasoned_cork_bark")==4 and s.production.available("sorted_cork_bark")==0 and s.production.available("seasoned_cork_bark")==4,"Actual bark sorting then timed drying consumes upstream real intermediate")
 var saved:=checkpoint()
 for token in saved.production.external:
  var raw:Dictionary=saved.production.external[token]
  if raw.resource=="cork_bark":check(str(token).begins_with("loose:"),"Raw bark originates only from actual finite living source")
  check(not raw.resource in generated,"No external receipt for any product of these real jobs")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty(),"Actual complete world workshop history restored"):quit(1);return
 e=restored.ecology
 check(checkpoint()==saved and s.construction.catalog_fingerprint()==fingerprint and s.production.audit().valid,"Exact original paid catalog and full stock/named work save replay")
 print("PLANT_PREP_WORKSHOPS_QA checks=",checks," failures=",failures," sites=",sites.size()," jobs=",completed," named_shifts=",named_shifts," outputs=",generated," world_side=",w.side_length_m)
 s.close_site_clearance()
 quit(int(failures>0))
