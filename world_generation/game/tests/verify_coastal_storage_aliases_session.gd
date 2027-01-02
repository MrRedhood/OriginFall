extends "res://game/tests/verify_coastal_debris_session.gd"
## Exact coast storage aliases. Fixture credit covers ordinary bills/food,
## never cargo: all halite, driftwood and reed culms are actual finite source
## receipts. Existing real citizen labor, paid carrier and custody owners.
const SaltCoast=preload("res://game/scripts/halite_coast_stock.gd")
const ExtraDepots=["BLD-001827","BLD-001817","BLD-001818","BLD-001819"]
const CargoFor={"BLD-001827":"halite","BLD-001817":"halite","BLD-001818":"coastal_driftwood","BLD-001819":"common_reed_culm"}
const SaltCell=[43785556,87574333]

func actual_reed_stock(wanted:int)->bool:
 var vw=w.render_snapshot()
 var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
 var seen:Dictionary={}
 for z in range(800000,1400000,5000):
  for i in 5:
   var bank:float=(i+.5)*float(w.side_length_m)/5+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
   var p:Array=w.from_global_meters(bank+100,z);vw.set_anchor(p[0],p[1])
   for x in range(-1,2):
    for zz in range(-1,2):
     for item in vw.natural_instances(Vector2i(x,zz),180+day):
      if seen.has(item.id) or item.asset!="PLT-000171":continue
      seen[item.id]=true
      var result:Dictionary=s.gather_selected_loose(e,item,"common_reed_culm",item.lat,item.lon)
      if result.ok:check(result.units>0,"Actual canonical living common reed culm receipt")
      if s.production.available("common_reed_culm")>=wanted:return true
 return false

func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 root.size=Vector2i(640,320);await frames()
 w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,1500000,7,Binding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 map and normal owners"):quit(1);return
 var source_sites:Dictionary={}
 for res in CELLS:
  var ix:Array=CELLS[res];var d:=CoastLoose.geographic_source(w,ix[0],ix[1])
  if not need(Coast.is_debris(d) and d.resource_id==res,"Real marine debris source "+res):quit(1);return
  source_sites[res]=d
 var salt:=CoastLoose.geographic_source(w,SaltCell[0],SaltCell[1])
 if not need(SaltCoast.is_crust(salt) and salt.capacity>=6,"Real nonrenewable coastal salt crust"):quit(1);return
 var camp:=local_camp(source_sites)
 if not need(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.living_population()==30,"Actual reachable legal coast camp"):quit(1);return
 s.construction.require_site_clearance(_clear)
 s.set_site_async_generation(false)
 if not need(s.production.credit_external("hazelnut",40000,"fixture:coast-alias:food") and s.production.credit_external("spring_water",40000,"fixture:coast-alias:water") and seed_bill("BLD-000001",3,"coast-alias-houses"),"Finite ordinary QA bills and food only"):quit(1);return
 for i in 3:
  if not need(not place_local("BLD-000001",camp,source_sites,false,4).is_empty(),"Actual paid coastal starter house "+str(i)):quit(1);return
 var salt_receipt:Dictionary=s.gather_loose(salt.id,salt.lat,salt.lon,day)
 if not need(salt_receipt.ok and salt_receipt.units==3 and s.production.available("halite")==3,"Actual finite manual halite source"):quit(1);return
 var drift:Dictionary=source_sites[Coast.DRIFTWOOD];var meters:Array=w.global_meters(drift.lat,drift.lon)
 var center:Array=w.from_global_meters(floori(meters[0]/32)*32+16,floori(meters[1]/32)*32+16)
 if not need(s.queue_area(Coast.DRIFTWOOD,center[0],center[1],1,1,day).ok and step_with_ecology(1) and s.production.available(Coast.DRIFTWOOD)==3,"Actual named wilderness collection of exact marine driftwood"):quit(1);return
 var drift_proof:Array=s.loose.receipts.values().filter(func(r):return r.resource_id==Coast.DRIFTWOOD and r.worker_id is String and s.survival.states.has(r.worker_id))
 check(drift_proof.size()==1,"Actual named driftwood collection receipt")
 if not need(s.gather_loose(salt.id,salt.lat,salt.lon,day).ok and s.production.available("halite")==6 and actual_reed_stock(2),"Real later halite and reed stock, never manufactured fixtures"):quit(1);return
 if not need(step_with_ecology(14) and s.current_era() in ["Copper Age","Bronze Age"],"Three paid sites and elapsed Copper Age milestone"):quit(1);return
 if not need(s.research.restore({"schema":1,"earned":200,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit earned research point fixture"):quit(1);return
 if not need(buy_gate(str(s.research.gates.get(Freight.LOADING,""))) and seed_bill(Freight.LOADING,1,"coast-alias-loading"),"Original required researched loading buffer bill"):quit(1);return
 var loading:=place_local(Freight.LOADING,camp,source_sites,false,6)
 if not need(not loading.is_empty(),"Actual legal paid loading buffer"):quit(1);return
 var depots:Dictionary={}
 for id in ExtraDepots:
  var d:Dictionary=s.construction.definition(id)
  check(id in Depot.IDS and Shops.aux_matches(d) and d.role=="exterior" and s.research.gates[id]==Depot.gate(id) and Classifier.building(d,s.catalog,s.construction).effects==["owned_storage","local_cargo_transfer"],"Exact unchanged paid coastal role "+id)
  var inside:Array=w.from_global_meters(750000,750000)
  if not need(buy_gate(Depot.gate(id)) and seed_bill(id,1,"coast-alias:"+id),"Exact original era/research purchase and finite bill "+id):quit(1);return
  var inland:Dictionary=s.construction.assess(id,inside[0],inside[1],day,s.current_techs(),s.current_era())
  check(not inland.ok and inland.blockers.any(func(b):return str(b).contains("actual dry marine shore")),"Inland placement is blocked "+id)
  var site:=place_local(id,camp,source_sites,true,6)
  if not need(not site.is_empty(),"Actual legal dry shore placement "+id):quit(1);return
  depots[id]=site
 if not need(step_with_ecology(day+35) and paid(loading) and depots.values().all(func(id):return s.construction.is_operational(id) and paid(id)),"Actual full original paid buildings complete"):quit(1);return
 var source_record:Dictionary=s.construction.get_instance(loading)
 var spec:=Freight.vehicle(Freight.SLEDGE)
 var total:=0
 for id in ExtraDepots:
  var target:String=depots[id]
  var r:Dictionary=s.construction.get_instance(target)
  var cargo:String=CargoFor[id]
  var v:Dictionary=s.construction.local_cache_view(target,r.lat,r.lon,day)
  check(v.ready and v.used==0 and v.capacity==Depot.row(id)[4] and not s.haul._site(target,false).is_empty(),"Actual empty owned cargo-ready store "+id)
  var bad:Dictionary={"api":1,"action":"cache_deposit","instance_id":target,"resource_id":"acorn","units":1,"serial":v.next_serial}
  check(not s.command_local_cache(bad,r.lat,r.lon,day).ok,"Store rejects unrelated cargo "+id)
  var before:int=s.production.available(cargo)
  var own:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":target,"resource_id":cargo,"units":2,"serial":v.next_serial},r.lat,r.lon,day)
  if not need(own.ok and s.production.available(cargo)==before-2,"Actual owned cargo custody "+id):quit(1);return
  var back:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":target,"lot_id":own.receipt},r.lat,r.lon,day)
  if not need(back.ok and s.production.available(cargo)==before,"Exact retrieval and no duplicated stock "+id):quit(1);return
  for input in spec.materials:
   if not need(s.production.credit_external(input,int(spec.materials[input]),"fixture:coast-alias-carrier:"+id+":"+input),"Actual finite carrier assembly bill "+input):quit(1);return
  var carrier:Dictionary=s.command_haul({"api":1,"action":"haul_assemble","depot":loading,"type":Freight.SLEDGE,"serial":s.haul.vehicle_serial+1},source_record.lat,source_record.lon,day)
  if not need(carrier.ok and step_with_ecology(day+2),"Paid carrier assembled by named labor "+id):quit(1);return
  var buffer:Dictionary=s.construction.local_cache_view(loading,source_record.lat,source_record.lon,day)
  var lot:Dictionary=s.command_local_cache({"api":1,"action":"cache_deposit","instance_id":loading,"resource_id":cargo,"units":2,"serial":buffer.next_serial},source_record.lat,source_record.lon,day)
  if not need(lot.ok,"Real cargo owned and accepted in loading buffer "+id+" "+str(lot)):quit(1);return
  var cmd:Dictionary={"api":1,"action":"haul_request","source":loading,"destination":target,"lot_id":lot.receipt,"vehicle_id":carrier.vehicle.id,"serial":s.haul.job_serial+1}
  var job:Dictionary=s.command_haul(cmd,source_record.lat,source_record.lon,day)
  if not need(job.ok,"Actual dry local carrier route "+id+" "+str(job)):quit(1);return
  for i in 8:
   if s.haul.jobs[job.job.id].status=="delivered":break
   if not step_with_ecology(day+1):quit(1);return
  if not need(s.haul.jobs[job.job.id].status=="delivered" and s.construction.local_cache_view(target,r.lat,r.lon,day).used==2 and s.production.audit().valid,"Real named cargo delivery to exact store "+id):quit(1);return
  total+=2
 var saved:=checkpoint()
 var named:Array=s.haul.worker_history.filter(func(r):return r.action=="haul cargo" and r.entity_id is String and s.survival.states.has(r.entity_id))
 check(total==8 and named.size()>=4,"Eight owned units hauled by real named workers")
 for token in saved.production.external:
  var row:Dictionary=saved.production.external[token]
  if row.resource in CargoFor.values():check(str(token).begins_with("loose:"),"Only genuine gathered cargo owner, never fixture credit "+str(row.resource))
 var invalid:=saved.duplicate(true)
 for row in invalid.construction.buildings:
  if row.id==depots[ExtraDepots[0]]:row.accepted_techs.erase("research."+Depot.gate(ExtraDepots[0]))
 check(s.load_snapshot(invalid).is_empty() and checkpoint()==saved,"Unentitled historical shell cannot hold a coastal lot")
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty(),"Actual full save restoration owns coastal lots and delivery proofs"):quit(1);return
 e=restored.ecology
 check(checkpoint().production==saved.production and checkpoint().construction==saved.construction and checkpoint().local_haul==saved.local_haul and s.production.audit().valid,"Exact conservation and owned cargo receipts after reload")
 print("COASTAL_STORAGE_ALIASES_QA checks=",checks," failures=",failures," depots=4 cargo_units=",total," named_shifts=",named.size())
 s.close_site_clearance()
 quit(int(failures>0))
