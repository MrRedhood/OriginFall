extends "res://game/tests/verify_tailor_workshop_session.gd"
## Real seeded marine source, named wilderness workers, actual paid coastal
## custody and save ownership. Fixture credits only ordinary site/ration stock.
const Coast=preload("res://game/scripts/coastal_debris_stock.gd")
const Depot=preload("res://game/scripts/city_coastal_debris_depots.gd")
const OLD_DEPOTS:=["BLD-001735","BLD-001828"]
const CoastUI=preload("res://game/scripts/cultivation_panel.gd")
const CoastLoose=preload("res://game/scripts/loose_sources.gd")
const CampSites=preload("res://game/scripts/settler_camp.gd")
const CachePanel=preload("res://game/scripts/local_basket_panel.gd")
const Freight=preload("res://game/scripts/city_haul_catalog.gd")
const CELLS={"coastal_driftwood":[43788681,87566632],"coastal_beach_pebble":[43788680,87566633]}
func local_camp(sites:Dictionary)->Array:
 var ref:Dictionary=sites[Coast.DRIFTWOOD]
 for distance in [48.0,64.0,80.0,96.0,112.0]:
  for ray in 16:
   var ang:=TAU*ray/16.0
   var pos:Array=w.geodesic(ref.lat,ref.lon,distance*cos(ang),distance*sin(ang))
   if not CampSites.site(w,pos[0],pos[1]).is_empty():continue
   var eligible:=true
   for site in sites.values():
    for d in range(5):
     if not Coast.route_accessible(w,pos[0],pos[1],site,d):eligible=false;break
   if eligible:return pos
 return []
func place_local(id:String,camp:Array,source_sites:Dictionary,marine:bool,crew:int=2)->String:
 var center:Array=w.global_meters(camp[0],camp[1])
 for rr in [22,32,44,56,70,84,96,110,126]:
  for i in 16:
   var angle:=TAU*i/16.0;var x:float=center[0]+rr*cos(angle);var z:float=center[1]+rr*sin(angle)
   var point:Array=w.from_global_meters(x,z)
   if not w.valid_location(point[0],point[1]):continue
   if source_sites.values().any(func(d):return w.distance_m(point[0],point[1],d.lat,d.lon)<15):continue
   if marine and not Coast.shore_access(w,point[0],point[1],160):continue
   var p:=place(s,id,x,z)
   if not p.ok:continue
   if not s.command({"api":1,"action":"set_crew","instance_id":p.instance.id,"workers":crew},day).ok:return ""
   return str(p.instance.id)
 return ""
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 world, game owners and catalog"):quit(1);return
 var sites:Dictionary={};var centers:Dictionary={}
 for res in CELLS:
  var ix:Array=CELLS[res];var site:=CoastLoose.geographic_source(w,ix[0],ix[1]);var point:=CoastLoose.source_point(w,ix[0],ix[1])
  if not need(Coast.is_debris(site) and site.resource_id==res and site==Coast.candidate(w,ix[0],ix[1],point[0],point[1],w.sample_base(point[0],point[1],180)) and CoastLoose.geographic_source(w,ix[0],ix[1],true,true,true,false).is_empty() and site.interval==0 and site.rate==0,"Exact seeded previously-empty marine debris source "+res):quit(1);return
  var base:Dictionary=w.sample_base(point[0],point[1],180);var bad:=base.duplicate(true);bad.water="ocean"
  check(Coast.candidate(w,ix[0],ix[1],point[0],point[1],bad).is_empty(),"No underwater source "+res)
  bad=base.duplicate(true);bad.freshwater_distance_m=1
  check(Coast.candidate(w,ix[0],ix[1],point[0],point[1],bad).is_empty(),"No river/freshwater margin proxy "+res)
  sites[res]=site;var meters:Array=w.global_meters(site.lat,site.lon)
  centers[res]=w.from_global_meters(floori(meters[0]/32)*32+16,floori(meters[1]/32)*32+16)
  check(s.loose.exact_area_source(res,centers[res][0],centers[res][1])==site,"Exact selected planar cell "+res)
 var camp:=local_camp(sites)
 if not need(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.living_population()==30,"Actual reachable safe coastal settlement and 30 citizens"):quit(1);return
 s.construction.require_site_clearance(_clear)
 if not need(s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water"),"Labelled ordinary ration stock, never coastal debris"):quit(1);return
 var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
 var supply:=Supply.new(s.catalog)
 for res in Coast.RESOURCES:
  check(supply.describe(res,s.construction,s.production,scope).source_chain_witness and supply.source_routes(res,0,false).is_empty() and s.production.available(res)==0,"Conditional source guide, no legacy proxy/initial stock "+res)
  var p:Array=centers[res]
  var panel:=CoastUI.new();root.add_child(panel);panel.bind(func():return s.cultivation_view(camp[0],camp[1],day),func(_cmd):return {})
  panel.area_control=func(action:String,task:String):return s.queue_area(task,p[0],p[1],1,1,day) if action=="send" else {"ok":true,"reason":"Choose exact coastal cell"}
  var selection:int=CoastUI.AREA_ACTIONS.find(res)
  check(selection>=23 and panel.area_task.item_count==25,"Live exact coastal search action "+res)
  panel.area_task.select(selection);panel.area_selection(1,1);panel.area_send.pressed.emit();panel.free()
 check(s.pending_area_count()==2 and Coast.RESOURCES.all(func(r):return s.production.available(r)==0),"Two distinct queued area orders do not mint resources")
 if not need(step_with_ecology(1),"Actual first named coastal collection day"):quit(1);return
 var first:=checkpoint()
 var workers:Dictionary={}
 for receipt in first.loose.receipts.values():
  if receipt.resource_id not in Coast.RESOURCES:continue
  check(receipt.worker_id is String and s.survival.states.has(receipt.worker_id) and not workers.has(receipt.worker_id) and receipt.units==3 and receipt.source_id==sites[receipt.resource_id].id,"Actual distinct named workers and exact capped stock receipts")
  workers[receipt.worker_id]=true
 if not need(workers.size()==2 and Coast.RESOURCES.all(func(r):return s.production.available(r)==3),"Two real named coastal stocks") :quit(1);return
 for res in Coast.RESOURCES:
  check(s.loose.sites[sites[res].id].daily_taken==3 and not s.gather_loose(sites[res].id,camp[0],camp[1],day).ok,"Shared manual/named daily cap "+res)
 var forged:=first.duplicate(true);forged.loose.sites[sites[Coast.PEBBLE].id].regenerated=1
 check(s.load_snapshot(forged).is_empty() and checkpoint()==first,"Forged coastal regeneration rejected atomically")
 check(s.loose.validate_snapshot(first.loose,s.production.validation_external_snapshot("loose:"),e.source_validation_snapshot(false)),"Exact loose owner validates combined source and worker receipts")
 var restored:Dictionary=s.load_snapshot(first)
 if not need(not restored.is_empty(),"Actual complete coastal session restore"):quit(1);return
 e=restored.ecology
 if checkpoint()!=first:
  var after:=checkpoint();print("COAST_RESTORE_DIFF ",first.keys().filter(func(k):return after.get(k)!=first[k]))
 check(normalized(s.loose.receipts)==first.loose.receipts and Coast.RESOURCES.all(func(r):return s.production.available(r)==3),"Exact source receipt and named-worker state roundtrip")
 s.construction.require_site_clearance(_clear)
 for turn in 3:
  for res in Coast.RESOURCES:
   if s.loose.sites[sites[res].id].remaining==0:continue
   var p:Array=centers[res]
   if not need(s.queue_area(res,p[0],p[1],1,1,day).ok,"Later exact named search "+res):quit(1);return
  if not step_with_ecology(day+1):quit(1);return
 for res in Coast.RESOURCES:check(s.loose.sites[sites[res].id].remaining==0 and s.loose.sites[sites[res].id].regenerated==0 and s.production.available(res)==sites[res].capacity,"Finite exhausted coastal stock "+res)
 if not need(seed_bill("BLD-000001",2,"coastal-home"),"Actual ordinary home site bill"):quit(1);return
 var home:=place_local("BLD-000001",camp,sites,false,3)
 if not need(not home.is_empty() and step_with_ecology(day+8) and paid(home) and s.current_era()!="Stone Age","Actual paid shelter and Neolithic milestone"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":100,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research-point fixture only"):quit(1);return
 var depots:Dictionary={}
 for id in OLD_DEPOTS:
  var def:Dictionary=s.construction.definition(id)
  check(Shops.aux_matches(def) and s.research.gates[id]==Depot.gate(id) and Classifier.building(def,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Exact paid historical coastal custody role "+id)
  if not need(buy_gate(Depot.gate(id)) and seed_bill(id,1,"coastal-store:"+id),"Original coastal depot research and finite bill "+id):quit(1);return
  var inland:Array=w.from_global_meters(750000,750000);var distant:Dictionary=s.construction.assess(id,inland[0],inland[1],day,s.current_techs(),s.current_era())
  check(not distant.ok and distant.blockers.any(func(b):return str(b).contains("actual dry marine shore")),"Reject inland depot placement "+id)
  var inst:=place_local(id,camp,sites,true,2)
  if not need(not inst.is_empty(),"Actual dry marine depot placement "+id):quit(1);return
  depots[id]=inst
 if not need(step_with_ecology(day+20) and depots.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Two actual completed paid coastal depots"):quit(1);return
 var lots:Dictionary={}
 for id in depots:
  var inst:String=depots[id];var loc:Dictionary=s.construction.get_instance(inst);var res:String=Depot.row(id)[6][0]
  var v:Dictionary=s.construction.local_cache_view(inst,loc.lat,loc.lon,day)
  if not need(v.ready and v.used==0 and v.capacity==Depot.row(id)[4] and not s.haul._site(inst,false).is_empty(),"Actual empty exact coastal custody and haul endpoint "+id):quit(1);return
  var other:String=Coast.DRIFTWOOD if res==Coast.PEBBLE else Coast.PEBBLE
  var bad:Dictionary={"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":other,"units":2,"serial":v.next_serial}
  check(not s.command_local_cache(bad,loc.lat,loc.lon,day).ok,"Reject other exact coastal material "+id)
  var q:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":inst,"resource_id":res,"units":2,"serial":v.next_serial},loc.lat,loc.lon,day)
  if not need(q.ok and s.production.available(res)==sites[res].capacity-2 and s.construction.local_cache_view(inst,loc.lat,loc.lon,day).used==2,"Actual previously collected stock deposited, no fixture output "+id):quit(1);return
  lots[id]=q.receipt
 var final:=checkpoint()
 for receipt_id in final.production.external:
  if final.production.external[receipt_id].resource in Coast.RESOURCES:check(str(receipt_id).begins_with("loose:"),"Only actual loose collection receipts, no injected coastal goods")
 var final_restore:Dictionary=s.load_snapshot(final)
 if not need(not final_restore.is_empty(),"Actual full depot and source session restore"):quit(1);return
 e=final_restore.ecology
 var final_after:=checkpoint()
 if final_after!=final:print("COAST_FINAL_RESTORE_DIFF ",final.keys().filter(func(k):return final_after.get(k)!=final[k]))
 check(s.production.audit().valid and final_after.production==final.production and final_after.construction==final.construction and final_after.loose==final.loose,"Exact owner, depot receipt and source depletion save roundtrip")
 var invalid:=final.duplicate(true)
 for record in invalid.construction.buildings:
  if record.id==depots[OLD_DEPOTS[0]]:record.accepted_techs.erase("research."+Depot.gate(OLD_DEPOTS[0]))
 check(s.load_snapshot(invalid).is_empty(),"Old unproven shell cannot own real coastal receipt")
 for id in depots:
  var inst:String=depots[id];var loc:Dictionary=s.construction.get_instance(inst);var res:String=Depot.row(id)[6][0]
  var q:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":inst,"lot_id":lots[id]},loc.lat,loc.lon,day)
  var exhausted:Dictionary=s.gather_loose(sites[res].id,camp[0],camp[1],day)
  if not q.ok or s.production.available(res)!=sites[res].capacity or exhausted.ok:print("COAST_RETRIEVE ",id,q," stock=",s.production.available(res)," expected=",sites[res].capacity," exhausted=",exhausted)
  check(q.ok and s.production.available(res)==sites[res].capacity and not exhausted.ok,"Exact retrieval and no exhausted source regeneration "+id)
 if not need(buy_gate(str(s.research.gates.get(Freight.LOADING,""))) and seed_bill(Freight.LOADING,1,"coastal-loading"),"Actual researched local loading buffer bill"):quit(1);return
 s.construction.require_site_clearance(_clear)
 var loading:=place_local(Freight.LOADING,camp,sites,false,3)
 if not need(not loading.is_empty() and step_with_ecology(day+15) and paid(loading),"Actual paid local loading buffer completed"):quit(1);return
 var location:Dictionary=s.construction.get_instance(loading)
 var spec:=Freight.vehicle(Freight.SLEDGE)
 var moved:=0
 for id in depots:
  var inst:String=depots[id];var dest:Dictionary=s.construction.get_instance(inst);var res:String=Depot.row(id)[6][0]
  # A real carrier stays at its delivered destination. Assemble the next
  # carrier at source rather than assuming free teleport/repositioning.
  for input in spec.materials:
   if not need(s.production.credit_external(input,int(spec.materials[input]),"fixture:modern-import:coastal-carrier:"+id+":"+input),"Ordinary carrier assembly inputs only"):quit(1);return
  var vehicle:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":loading,"type":Freight.SLEDGE,"serial":s.haul.vehicle_serial+1},location.lat,location.lon,day)
  if not need(vehicle.ok and step_with_ecology(day+2),"Actual paid local sledge assembly "+id):quit(1);return
  var buffer:Dictionary=s.construction.local_cache_view(loading,location.lat,location.lon,day)
  var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":loading,"resource_id":res,"units":2,"serial":buffer.next_serial},location.lat,location.lon,day)
  if not need(lot.ok,"Actual previously gathered coastal stock in exact loading buffer "+res):quit(1);return
  var cmd:={"api":1,"action":"haul_request","source":loading,"destination":inst,"lot_id":lot.receipt,"vehicle_id":vehicle.vehicle.id,"serial":s.haul.job_serial+1}
  var opposite:String=OLD_DEPOTS[1] if id==OLD_DEPOTS[0] else OLD_DEPOTS[0]
  var bad:=cmd.duplicate(true);bad.destination=depots[opposite]
  check(not s.command_haul(bad,location.lat,location.lon,day).ok,"Other coastal depot rejects wrong cargo "+res)
  var job:Dictionary=s.command_haul(cmd,location.lat,location.lon,day)
  if not need(job.ok,"Actual surveyed dry local haul "+res+" "+str(job)):quit(1);return
  var jid:String=job.job.id
  for _step in 8:
   if s.haul.jobs[jid].status=="delivered":break
   if not step_with_ecology(day+1):quit(1);return
  if not need(s.haul.jobs[jid].status=="delivered" and s.construction.local_cache_view(inst,dest.lat,dest.lon,day).used==2 and s.production.audit().valid,"Actual named carrier delivered exact coastal lot "+res):quit(1);return
  moved+=2
 check(moved==4 and s.haul.worker_history.filter(func(row):return row.action=="haul cargo" and not str(row.entity_id).is_empty()).size()>=2,"Four exact coastal units moved by named local carriers")
 var cargo_save:=checkpoint();var cargo_restore:Dictionary=s.load_snapshot(cargo_save)
 if not need(not cargo_restore.is_empty(),"Actual delivered cargo and exhausted sources restore together"):quit(1);return
 e=cargo_restore.ecology
 check(checkpoint().local_haul==cargo_save.local_haul and s.production.audit().valid,"Exact local coastal cargo receipts survive restore")
 check(s.production.audit().valid,"Actual total stock conserved")
 print("COASTAL_DEBRIS_SESSION_QA checks=",checks," failures=",failures," sources=2 stock=",sites[Coast.PEBBLE].capacity+sites[Coast.DRIFTWOOD].capacity," depots=2 cargo_units=",moved," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(int(failures>0))
