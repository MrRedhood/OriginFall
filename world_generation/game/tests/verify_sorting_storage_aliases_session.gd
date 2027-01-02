extends "res://game/tests/verify_native_surface_rock_workers.gd"
## Fresh real 500 km V3 terrain and origin citizens; exact paid historical
## stock custody, truthful material sorting, named cargo, source/lot/save proof.
## Labelled QA credits are ordinary site/ration/carrier inputs only. Actual
## transported clay, herbs and resin all come from existing real sources.
const Sorting=preload("res://game/scripts/city_sorting_storage_aliases.gd")
const Stores=preload("res://game/scripts/city_storage_catalog.gd")
const ArtProfiles=preload("res://game/scripts/asset_profiles.gd")
const Cargo=preload("res://game/scripts/city_haul_catalog.gd")
const MaterialSources={
 "alluvial_clay":[43795870,87571704],
 "ball_clay":[43795870,87571705],
 "fireclay":[43795870,87571698]
}
const PlantSources={
 "pine_resin":["PLT-000155","PLANT:20261230:87592366:175165339",0.00025782959595430473,0.00016814973649193786],
 "peppermint_leaf":["PLT-000056","PLANT:20261230:87587367:175150661",0.00016814973649193786,-9.52848506787648e-05],
 "sage_leaf":["PLT-000057","PLANT:20261230:87583301:175157530",9.52848506787648e-05,2.8024956081989645e-05]
}
const CampPoint=[0.00024667779391096545,-0.00022523994211654088]

func place_sorting_local(id:String,source_sites:Dictionary,crew:int=6)->String:
 var origin:Array=w.global_meters(CampPoint[0],CampPoint[1])
 for distance in [24,36,48,60,72,84]:
  for ray in 16:
   var a:=TAU*ray/16.0
   var x:float=origin[0]+distance*cos(a)
   var z:float=origin[1]+distance*sin(a)
   var p:Array=w.from_global_meters(x,z)
   if source_sites.values().any(func(r):return w.distance_m(p[0],p[1],r.lat,r.lon)<18):continue
   var quotation:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
   if not quotation.get("ok",false):continue
   var made:=request(id,x,z,crew)
   if not made.is_empty():return made
 return ""

func exact_plant(resource:String)->Dictionary:
 var f:Array=PlantSources[resource]
 var vw=w.render_snapshot()
 vw.set_anchor(f[2],f[3])
 for x in range(-1,2):
  for z in range(-1,2):
   for row in vw.natural_instances(Vector2i(x,z),180+day):
    if row.asset==f[0] and row.id==f[1]:return row
 return {}

func gather_real_sources(sites:Dictionary)->bool:
 for resource in MaterialSources:
  var site:Dictionary=sites[resource]
  var before:int=s.production.available(resource)
  var q:Dictionary=s.gather_loose(site.id,site.lat,site.lon,day)
  if not need(q.ok and q.resource_id==resource and int(q.units)>=2 and s.production.available(resource)==before+int(q.units),"Real exact finite geological material "+resource+" "+str(q)):return false
  check(s.loose.sites[site.id].remaining==site.capacity-int(q.units) and s.loose.sites[site.id].regenerated==0,"No regeneration or stock fabrication "+resource)
 for resource in PlantSources:
  var row:=exact_plant(resource)
  if not need(not row.is_empty(),"Actual same seeded named mature plant "+resource):return false
  var before:int=s.production.available(resource)
  var q:Dictionary=s.gather_selected_loose(e,row,resource,row.lat,row.lon)
  if not need(q.ok and q.resource_id==resource and q.units>=2 and s.production.available(resource)==before+q.units,"Actual harvested material without plant replacement "+resource+" "+str(q)):return false
  check(s.loose.sites[q.source_id].remaining==s.loose.sites[q.source_id].initial-q.units,"Finite existing living plant source pool "+resource)
 return true

func cache_action(id:String,action:String,extra:Dictionary={})->Dictionary:
 var row:Dictionary=s.construction.get_instance(id)
 var req:Dictionary={"api":1,"action":action,"instance_id":id}
 req.merge(extra)
 return s.command_local_cache(req,row.lat,row.lon,day)
func view_store(id:String)->Dictionary:
 var row:Dictionary=s.construction.get_instance(id)
 return s.construction.local_cache_view(id,row.lat,row.lon,day)

func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,Coords.PLAY_SIDE_M,7,MineralBinding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual fresh V3 500 km world and independent owner setup"):quit(1);return
 var sources:Dictionary={}
 for resource in MaterialSources:
  var ix:Array=MaterialSources[resource]
  var d:Dictionary=MineralLoose.geographic_source(w,ix[0],ix[1])
  if not need(d.get("resource_id")==resource and d.interval==0 and d.rate==0,"Actual exact current V3 loose material "+resource):quit(1);return
  sources[resource]=d
 if not need(MineralCamp.site(w,CampPoint[0],CampPoint[1]).is_empty() and s.found_camp(CampPoint[0],CampPoint[1]) and s.living_population()==30,"Actual legal 30-citizen founding"):quit(1);return
 s.construction.require_site_clearance(_clear);s.set_site_async_generation(false)
 var supply:=MineralSupply.new(s.catalog)
 var scope:={"city_v2":true,"flora_revision":MineralBinding.LATEST_REVISION}
 var profiles:=ArtProfiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,e,s.production)
 for id in Sorting.IDS:
  var d:Dictionary=s.construction.definition(id)
  check(Stores.aux_guarded(id) and Stores.aux_matches(d) and d.role=="exterior" and Sorting.gate(id)==s.research.gates[id] and Classifier.building(d,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Exact unchanged original paid researched operation "+id)
  var p:Dictionary=profiles.inspect(id)
  check(p.gameplay_connection.kind=="build" and p.construction_requirements.role=="storage" and p.construction_requirements.capacity==Sorting.row(id)[4] and p.use.contains(Stores.aux_notes(id)),"Actual detailed field guide reports limited sorting custody "+id)
  var forged:=d.duplicate(true);forged.site_width_m+=1
  check(not Stores.aux_matches(forged),"Forged exterior footprint rejected "+id)
  for resource in Stores.aux_resources(id):check(s.catalog.has_resource(resource) and supply.describe(resource,s.construction,s.production,scope).source_chain_witness,"Exact real acquisition chain "+resource)
 check(not Stores.aux_has("BLD-001022") and not Stores.aux_has("BLD-001030") and not Stores.aux_has("BLD-001781") and not Stores.aux_allows("BLD-001029","kaolin_clay"),"Unverified fungi, marine algae, drying and V3-unwitnessed kaolin remain unadmitted")
 if not need(s.production.credit_external("hazelnut",40000,"fixture:sorting:food") and s.production.credit_external("spring_water",40000,"fixture:sorting:water") and seed_bill("BLD-000001",1,"sorting-home"),"Labelled ordinary site and ration fixture only"):quit(1);return
 # Actual V3 sources checked before site placement; raw cargo never credited
 # by the test. Alluvial clay is also a separate ordinary building input.
 if not need(gather_real_sources(sources),"Actual finite clay, herb and resin provenance"):quit(1);return
 var home:=place_sorting_local("BLD-000001",sources,6)
 if not need(not home.is_empty() and step_with_ecology(8) and paid(home) and s.current_era()=="Neolithic","Actual named builders complete original starter home and era milestone"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":100,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit research-point fixture, no arbitrary site grant"):quit(1);return
 var defs:Dictionary={}
 for id in Sorting.IDS+[Cargo.LOADING]:
  if not need(buy_gate(str(s.research.gates.get(id,""))) and seed_bill(id,1,"sorting:"+id),"Exact original researched materials and labor "+id):quit(1);return
  var inst:=place_sorting_local(id,sources,6)
  if not need(not inst.is_empty(),"Actual legal local placement "+id):quit(1);return
  defs[id]=inst
 if not need(step_with_ecology(day+30) and defs.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"All actual paid original sorting sites and loading buffer completed"):quit(1);return
 var target_loading:String=defs[Cargo.LOADING]
 var loading_record:Dictionary=s.construction.get_instance(target_loading)
 var totals:Dictionary={}
 var transferred:=0
 # The six exact goods are sorted into separate owned lots and actually
 # transferred by named local carriers, never simulated cargo credit.
 for id in Sorting.IDS:
  var target:String=defs[id]
  var r:Dictionary=s.construction.get_instance(target)
  var approved:Array=Stores.aux_resources(id)
  var v:=view_store(target)
  check(v.ready and v.used==0 and v.capacity==Sorting.row(id)[4] and not s.haul._site(target,false).is_empty(),"Actual empty exact custody endpoint "+id)
  check(not cache_action(target,"cache_deposit",{"resource_id":"acorn","units":1,"serial":v.next_serial}).ok,"Unrelated cargo denied "+id)
  var original:Dictionary={}
  for resource in approved:original[resource]=s.production.available(resource)
  var held:Dictionary={}
  for resource in approved:
   v=view_store(target)
   if not need(int(original[resource])>=2,"Sufficient actual witnessed owned stock "+resource):quit(1);return
   if not need(cache_action(target,"cache_filter",{"allowlist":[resource]}).ok,"Actual one-material incoming sorting filter "+resource):quit(1);return
   if approved.size()>1:
    var other:String=approved[1] if resource==approved[0] else approved[0]
    check(not cache_action(target,"cache_deposit",{"resource_id":other,"units":1,"serial":v.next_serial}).ok,"Incoming filter rejects other approved resource without changing existing lots")
   var deposited:=cache_action(target,"cache_deposit",{"resource_id":resource,"units":1,"serial":v.next_serial})
   if not need(deposited.ok and s.production.available(resource)==int(original[resource])-1,"Actual owned material separated into a lot "+resource):quit(1);return
   held[resource]=deposited.receipt
  v=view_store(target)
  check(v.used==approved.size() and v.lots.size()==approved.size() and v.lots.all(func(l):return held.get(l.resource)==l.id and l.units==1),"Distinct exact material lots preserved across moving filters "+id)
  for resource in approved:
   if not need(cache_action(target,"cache_retrieve",{"lot_id":held[resource]}).ok and s.production.available(resource)==int(original[resource]),"Exact owned lot retrieval, no duplication "+resource):quit(1);return
  if not need(cache_action(target,"cache_filter",{"allowlist":[]}).ok,"Clear incoming filter after sorting"):quit(1);return
  for resource in approved:
   for input in Cargo.vehicle(Cargo.SLEDGE).materials:
    if not need(s.production.credit_external(input,int(Cargo.vehicle(Cargo.SLEDGE).materials[input]),"fixture:sorting-carrier:"+resource+":"+input),"Actual finite transport assembly bill "+input):quit(1);return
   var carrier:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":target_loading,"type":Cargo.SLEDGE,"serial":s.haul.vehicle_serial+1},loading_record.lat,loading_record.lon,day)
   if not need(carrier.ok and step_with_ecology(day+2),"Actual paid local carrier assembly "+resource):quit(1);return
   var buffer:=view_store(target_loading)
   var lot:=cache_action(target_loading,"cache_deposit",{"resource_id":resource,"units":2,"serial":buffer.next_serial})
   if not need(lot.ok,"Actual exact loading stock for sorting station "+resource+" "+str(lot)):quit(1);return
   var cmd:Dictionary={"api":1,"action":"haul_request","source":target_loading,"destination":target,"lot_id":lot.receipt,"vehicle_id":carrier.vehicle.id,"serial":s.haul.job_serial+1}
   var job:Dictionary=s.command_haul(cmd,loading_record.lat,loading_record.lon,day)
   if not need(job.ok,"Actual local dry named haul "+resource+" "+str(job)):quit(1);return
   for n in 8:
    if s.haul.jobs[job.job.id].status=="delivered":break
    if not step_with_ecology(day+1):quit(1);return
   v=view_store(target)
   if not need(s.haul.jobs[job.job.id].status=="delivered" and v.lots.any(func(l):return l.resource==resource and l.units==2) and s.production.audit().valid,"Exact delivered owned material and conservation "+resource):quit(1);return
   totals[resource]=2;transferred+=2
 var saved:=checkpoint()
 var named:Array=s.haul.worker_history.filter(func(row):return row.action=="haul cargo" and row.entity_id is String and s.survival.states.has(row.entity_id))
 check(totals.size()==6 and transferred==12 and named.size()>=6,"Six actual resource types transported by named workers")
 for resource in totals:
  var receipts:Array=saved.loose.receipts.values().filter(func(row):return row.resource_id==resource and int(row.units)>=2)
  check(not receipts.is_empty(),"Real gathered resource receipt retained "+resource)
  if resource=="alluvial_clay":continue # also legitimate labelled construction input
  for token in saved.production.external:
   if saved.production.external[token].resource==resource:check(str(token).begins_with("loose:"),"No fixture cargo credit "+resource)
 var corrupt:=saved.duplicate(true)
 for row in corrupt.construction.buildings:
  if row.id==defs[Sorting.IDS[0]]:row.accepted_techs.erase("research."+Sorting.gate(Sorting.IDS[0]))
 check(s.load_snapshot(corrupt).is_empty() and checkpoint()==saved,"Unentitled historic exterior cannot claim working stock custody")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty(),"Actual full V3 world restored"):quit(1);return
 e=restored.ecology
 var after:=checkpoint()
 check(after.production==saved.production and after.construction==saved.construction and after.loose==saved.loose and after.local_haul==saved.local_haul and s.production.audit().valid,"Exact source, sorting lots, paid construction and named cargo receipts restored")
 print("SORTING_STORAGE_ALIASES_QA checks=",checks," failures=",failures," sites=3 resources=",totals.size()," cargo_units=",transferred," named_shifts=",named.size()," world_side=",w.side_length_m)
 s.close_site_clearance()
 quit(int(failures>0))
