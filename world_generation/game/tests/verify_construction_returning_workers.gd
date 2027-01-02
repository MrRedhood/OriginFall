extends "res://game/tests/verify_automatic_construction_queue.gd"
## Actual finite opening supply, natural source receipts, constructed
## workplace and named duty completion; no fake worker/stock/jobs.
const WorkerHearth="BLD-000031"
func clear_site(w,s,definition:String,day:int)->Array:
 var camp:Array=s.camp.point
 for radius in [20.0,28.0,36.0,48.0,64.0,80.0,120.0]:
  for i in 16:
   var theta:=TAU*float(i)/16.0
   var point:Array=w.geodesic(camp[0],camp[1],radius*cos(theta),radius*sin(theta))
   var q:Dictionary=s.construction.assess(definition,point[0],point[1],day,s.current_techs(),s.current_era())
   if q.ok:return point
 return []
func acquire_clay(w,s,day:int,needed:int)->bool:
 var seen:Dictionary={}
 # First search the actual camp vicinity. Then use the same genuine
 # finite riverbank discovery as independent construction/surface tests.
 for z in range(-4,5):
  for x in range(-4,5):
   var point:Array=w.geodesic(s.camp.point[0],s.camp.point[1],float(x)*32,float(z)*32)
   var ix:Array=Loose.source_indices(w,point[0],point[1])
   var row:=Loose.geographic_source(w,ix[0],ix[1])
   if row.get("resource_id")!="alluvial_clay" or seen.has(row.id):continue
   seen[row.id]=true;s.gather_loose(row.id,row.lat,row.lon,day)
   if s.production.available("alluvial_clay")>=needed:return true
 var phase:=float(posmod(w.world_seed,1000003))*TAU/1000003.0
 for z in range(int(w.side_length_m*.4),int(w.side_length_m*.933),4000):
  for i in 5:
   var bank:float=(i+.5)*float(w.side_length_m)/5.0+sin(z*.000047+phase+i)*14500.0+sin(z*.00011+phase*.7+i*2.0)*2500.0
   for dx in range(-128,129,16):
    var p:Array=w.from_global_meters(bank+dx,z)
    var ix:=Loose.source_indices(w,p[0],p[1])
    var row:=Loose.geographic_source(w,ix[0],ix[1])
    if row.get("resource_id")!="alluvial_clay" or seen.has(row.id):continue
    seen[row.id]=true;s.gather_loose(row.id,row.lat,row.lon,day)
    if s.production.available("alluvial_clay")>=needed:return true
 return false
func retrieve(s,id:String,resource:String,amount:int,day:int)->bool:
 var pos:Dictionary=s.construction.get_instance(id)
 var rows:Dictionary=s.construction._basket_storage.active.get(id,{})
 for token in rows.keys():
  if s.production.available(resource)>=amount:break
  if str(rows[token].resource)!=resource:continue
  var r:Dictionary=s.command_local_cache({"api":1,"action":"cache_retrieve","instance_id":id,"lot_id":token},pos.lat,pos.lon,day)
  if not r.ok:return false
 return s.production.available(resource)>=amount
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var w:=V.new();ck(w.configure_virtual(20261227,Coords.PLAY_SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,"temperate"),"Actual current V3 terrain")
 var point:Array=w.from_global_meters(258660.254037844,245000)
 var s:=Session.new();var e:=Ecology.new()
 ck(Camp.site(w,point[0],point[1]).is_empty() and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(point[0],point[1],"easy",true),"Actual suggested settlement with finite Easy opening supplies")
 if s.camp==null:quit(1);return
 s.set_site_async_generation(false)
 for i in 40:
  s.poll_site_clearance()
  if not s.construction.starter_yard_id.is_empty():break
 var starter:String=s.construction.starter_yard_id
 ck(not starter.is_empty() and day_to(e,s,2) and s.construction.is_operational(starter),"Actual paid automatic starter yard completed")
 if starter.is_empty() or not s.construction.is_operational(starter):quit(1);return
 ck(acquire_clay(w,s,2,3),"Actual finite natural clay for communal hearth, no fixture material")
 var at:=clear_site(w,s,WorkerHearth,2)
 ck(not at.is_empty(),"Actual clear site for working hearth")
 if at.is_empty():quit(1);return
 var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":WorkerHearth,"lat":at[0],"lon":at[1],"accept_conditional":true},2)
 ck(placed.ok,"Actually placed ordinary construction")
 if not placed.ok:quit(1);return
 var hearth:String=placed.instance.id
 var day:=2
 for i in 8:
  if s.construction.is_operational(hearth):break
  if not day_to(e,s,day+1):quit(1);return
  day+=1
 ck(s.construction.is_operational(hearth),"Named material carrying and hammering completes hearth")
 if not s.construction.is_operational(hearth):quit(1);return
 ck(retrieve(s,starter,"willow_twig",10,day),"Existing actual owned yard stock retrieved for paid craft")
 var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"starter_hand_split_willow_twig","workers":1},day)
 ck(job.ok,"Actual paid one-person starter craft")
 if not job.ok:quit(1);return
 var jid:String=job.job_id
 ck(day_to(e,s,day+1),"Named craft day")
 day+=1
 ck(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed","Exact craft duty completed and consumed input once")
 var returned:=""
 for id in s.careers.view().actual_shifts:
  var current:Dictionary=s.careers.view().actual_shifts[id]
  if current.role=="craftsman" and current.station==jid:returned=str(id);break
 ck(not returned.is_empty() and s.careers.willing(returned,"builder"),"Actual former craftsman is also a willing builder; no new identity")
 if returned.is_empty():quit(1);return
 ck(s.careers._automatic_idle_role(returned,s.production,s.farms,false),"Completed exact craft worker is now eligible as ordinary idle labor")
 var new_job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"starter_hand_split_willow_twig","workers":1},day)
 ck(new_job.ok and not s.careers._automatic_idle_role(returned,s.production,s.farms,true),"Active requested craft duty remains protected; no reassignment")
 if not new_job.ok:quit(1);return
 ck(s.command({"api":1,"action":"cancel_recipe","job_id":new_job.job_id},day).ok and s.production.job(new_job.job_id).status=="cancelled","Actual cancelled craft returns its finite escrow, no fake work")
 var sites:Array=[]
 for i in 25:
  var where:=actual_site(w,s,day,2)
  if where.is_empty():break
  var q:=place(s,where,2,day)
  if not q.ok:break
  sites.append(str(q.instance.id))
 ck(sites.size()>=22,"Multiple actually placed funded material projects")
 if sites.size()<22:quit(1);return
 var paused:String=sites[-1];var priority:String=sites[-2]
 ck(toggle(s,paused,false,day).ok,"Explicit pause preserved")
 var pq:Dictionary=s.construction.work_priority_quote(priority)
 ck(pq.ok and s.command({"api":1,"action":"set_work_priority","work_id":priority,"day":day,"expected_priority":pq.priority,"priority":2},day).ok,"Actual high priority retained")
 ck(day_to(e,s,day+1),"Actual parallel material delivery workday")
 day+=1
 var assigned:Dictionary=s.careers.construction_visual_assignments(day)
 var carrier:Dictionary=assigned.get(returned,{})
 ck(carrier.get("action")=="collect" and not carrier.get("storage_delivery",false),"Yesterday's completed worker actually returns as visible named construction carrier")
 if not carrier.is_empty():print("RETURNED_CARRIER id=",returned," routes=",carrier.get("routes",[]))
 var carried:=0
 for id in sites:
  var progress:Dictionary=s.construction.progress(id)
  carried+=int(progress.material_done)
  ck(progress.labor_done==0,"Delivery before hammer work "+id)
 ck(pickup_units(assigned)==carried and carried>0,"Actual distinct named material routes equal exact finite delivered quantities")
 ck(assigned.values().any(func(row):return row.get("routes",[]).any(func(leg):return leg.site_id==starter)),"Actual visible carrier collects from genuine completed store")
 ck(s.construction.progress(paused).material_done==0 and s.construction.progress(priority).material_done>0,"No paused delivery; actual high priority receives material")
 var saved:=checkpoint(w,s,e)
 var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
 ck(not restored.is_empty(),"Actual full save of named returned carrier and exact partial deliveries")
 if restored.is_empty():quit(1);return
 e=restored.ecology
 var after_routes:Dictionary=s.careers.construction_visual_assignments(day)
 var after_carrier:Dictionary=after_routes.get(returned,{})
 ck(not after_carrier.is_empty() and after_carrier.get("action")=="collect" and after_carrier.get("routes",[]).size()==carrier.get("routes",[]).size(),"Reload preserves returned named carrier action and exact source legs")
 if not after_carrier.is_empty() and after_carrier.get("routes",[]).size()==carrier.get("routes",[]).size():
  for i in carrier.routes.size():
   var a:Dictionary=carrier.routes[i];var b:Dictionary=after_carrier.routes[i]
   ck(a.site_id==b.site_id and a.resource==b.resource and a.units==b.units and w.distance_m(a.source[0],a.source[1],b.source[0],b.source[1])<.00001,"Reload conserves exact named carrier source identity and units")
 ck(day_to(e,s,day+1),"Actual subsequent hammer work")
 day+=1
 ck(s.construction.is_operational(priority) and s.construction.progress(paused).material_done==0 and s.production.audit().valid and s.survival.living_count()==30,"Priority construction completes; paused site unchanged and citizens/ledger conserved")
 ck(s.production.snapshot().external.keys().all(func(token):return not str(token).begins_with("fixture:")),"No fixture-produced goods or token credit")
 s.close_site_clearance()
 print("CONSTRUCTION_RETURNING_WORKERS_QA checks=",checks," failures=",failures," actual_sites=",sites.size()," returned=",returned," delivered_units=",carried)
 quit(int(failures>0))
