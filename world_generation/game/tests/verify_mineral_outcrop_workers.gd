extends "res://game/tests/verify_city_sewer_connected_session.gd"
## Genuine procedural terrain, original named citizens and actual paid
## site builds/era milestones. Only house materials/rations and empty-site
## clearance use the existing labelled QA fixture; all mineral stock is
## obtained by actual UI-dispatched local named wilderness search.
const Mineral=preload("res://game/scripts/mineral_outcrop_stock.gd")
const MineralSupply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const MineralBinding=preload("res://game/scripts/gather_binding_catalog.gd")
const MineralUI=preload("res://game/scripts/cultivation_panel.gd")
const MineralCamp=preload("res://game/scripts/settler_camp.gd")
const MineralLoose=preload("res://game/scripts/loose_sources.gd")
const MineralSites={"gypsum_rock":[43808683,87559677],"native_copper":[43811965,87567608],"cassiterite":[43811967,87579010],"kaolin_clay":[43811498,87564487]}
func _camp_near(site:Dictionary,first_day:int)->Array:
 for distance in [48.0,64.0,80.0,96.0,128.0]:
  for i in 16:
   var angle:=float(i)*TAU/16.0
   var point:Array=w.geodesic(site.lat,site.lon,distance*cos(angle),distance*sin(angle))
   if not MineralCamp.site(w,point[0],point[1]).is_empty():continue
   var valid:=true
   for at in range(first_day,first_day+5):
    if not Mineral.route_accessible(w,point[0],point[1],site,at):valid=false;break
   if valid:return point
 return []
func _build_milestone(camp:Array,site:Dictionary,count:int)->bool:
 if not seed_bill("BLD-000001",count+2,"mineral-homes"):return false
 var meters:Array=w.global_meters(camp[0],camp[1]);var homes:Array=[]
 for dz in range(-6,7):
  for dx in range(-6,7):
   var x:float=meters[0]+dx*12.0;var z:float=meters[1]+dz*12.0
   var point:Array=w.from_global_meters(x,z)
   if w.distance_m(point[0],point[1],site.lat,site.lon)<16.0 or w.distance_m(point[0],point[1],camp[0],camp[1])<20.0:continue
   var plan:=place(s,"BLD-000001",x,z)
   if not plan.ok:continue
   var id:String=plan.instance.id
   if not s.command({"api":1,"action":"set_crew","instance_id":id,"workers":2},day).ok:return false
   homes.append(id)
   if homes.size()>=count:break
  if homes.size()>=count:break
 if homes.size()!=count:return false
 return step_with_ecology(MineralCamp.DAYS[2] if count==3 else MineralCamp.DAYS[3]) and homes.all(func(id):return paid(id))
func site_indices(resource:String)->Array:return MineralSites[resource]
func source_candidate(test_world,ix:Array,p:Array,base:Dictionary,resource:String)->Dictionary:
 if resource in Mineral.Ore.RESOURCES:return Mineral.Ore.candidate(test_world,ix[0],ix[1],p[0],p[1],base,MineralLoose.earlier_ore_witness)
 return Mineral.candidate(test_world,ix[0],ix[1],p[0],p[1],base,MineralLoose.has_nearby_limestone,MineralLoose.has_nearby_granite)
func test_site(resource:String)->int:
 day=0;w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,1500000,7,MineralBinding.LATEST_REVISION),"Actual V2 world"):return 0
 var ix:Array=site_indices(resource)
 var site:=MineralLoose.geographic_source(w,ix[0],ix[1])
 if not need(Mineral.is_outcrop(site) and site.resource_id==resource and site.interval==0 and site.rate==0,"Exact actual seeded finite source "+resource):return 0
 var p:Array=MineralLoose.source_point(w,ix[0],ix[1])
 var base:Dictionary=w.sample_base(p[0],p[1],180)
 check(base.water=="none" and MineralLoose.geographic_source(w,ix[0],ix[1],true,false).is_empty(),"Previously-empty source identity, all old policies retained "+resource)
 check(site==source_candidate(w,ix,p,base,resource),"Exact deterministic procedural candidate "+resource)
 if resource in Mineral.Ore.RESOURCES:
  check(MineralLoose.geographic_source(w,ix[0],ix[1],true,true,false).is_empty() and MineralLoose.earlier_ore_witness(w,ix[0],ix[1],site.lat,site.lon,Mineral.Ore.PRECURSOR[resource]),"Exact actual earlier geology adjacency, no raw identity substitution or replacement "+resource)
 var fake:=base.duplicate(true);fake.water="river"
 check(source_candidate(w,ix,p,fake,resource).is_empty(),"No submerged mineral "+resource)
 var legacy:=World.new();legacy.configure_virtual(w.world_seed,Coords.LEGACY_SIDE_M)
 check(source_candidate(legacy,ix,p,base,resource).is_empty(),"No new source in legacy world "+resource)
 var first_day:int=0 if not Mineral.METAL_MIN_RANK.has(resource) else MineralCamp.DAYS[Mineral.METAL_MIN_RANK[resource]]
 var camp:=_camp_near(site,first_day)
 if not need(not camp.is_empty(),"Actual reachable dry camp "+resource):return 0
 if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(camp[0],camp[1]) and s.survival.living_count()==30,"Actual independent settlement and thirty named citizens "+resource):return 0
 s.construction.require_site_clearance(_clear)
 if not need(s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water"),"Labelled rations only, no mineral credits"):return 0
 var scope={"city_v2":true,"flora_revision":MineralBinding.LATEST_REVISION}
 var supply:=MineralSupply.new(s.catalog)
 var route:=supply.describe(resource,s.construction,s.production,scope)
 check(route.source_chain_witness and route.can_search_nearby and route.available_units==0 and supply.source_routes(resource,0,false).is_empty(),"Resource guide exact conditional route, no initial stock and no legacy route "+resource)
 var meters:Array=w.global_meters(site.lat,site.lon)
 var center:Array=w.from_global_meters(floori(meters[0]/32)*32+16,floori(meters[1]/32)*32+16)
 check(s.loose.exact_area_source(resource,center[0],center[1])==site,"Exact selected planar source cell "+resource)
 var far:Array=w.geodesic(camp[0],camp[1],500,0)
 check(not s.queue_area(resource,far[0],far[1],1,1,day).ok,"Far named collection rejected "+resource)
 if Mineral.METAL_MIN_RANK.has(resource):
  check(not s.queue_area(resource,center[0],center[1],1,1,0).ok and not s.gather_loose(site.id,site.lat,site.lon,0).ok,"Exact earlier resource-era gate "+resource)
  if not need(_build_milestone(camp,site,3 if resource=="native_copper" else 5),"Real paid structures and calendar unlock mineral era "+resource):return 0
  check(s.current_era()==str(s.catalog.resource(resource).era),"Actual resource era reached "+resource)
 s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float)->String:return "occupied test")
 check(not s.loose.quote(site.id,camp[0],camp[1],s.current_era(),true).ready,"Covered ground rejected "+resource)
 s.loose.set_wild_seed_occupation_guard()
 # Existing construction occupancy authority is restored before real work.
 s.loose.set_wild_seed_occupation_guard(s.construction.vegetation_occupation)
 var start:=day
 var panel:=MineralUI.new();root.add_child(panel);panel.bind(func():return s.cultivation_view(camp[0],camp[1],day),func(_cmd):return {})
 panel.area_control=func(action:String,task:String):
  return s.queue_area(task,center[0],center[1],1,1,day) if action=="send" else {"ok":true,"reason":"Choose exact terrain"}
 var selection:int=MineralUI.AREA_ACTIONS.find(resource)
 check(selection>=8 and panel.area_task.item_count==MineralUI.AREA_ACTIONS.size() and panel.area_task.is_item_disabled(MineralUI.AREA_ACTIONS.find("soapstone")),"Actual named resource UI "+resource)
 panel.area_task.select(selection);panel.area_selection(1,1);panel.area_send.pressed.emit()
 check(s.pending_area_count()==1 and s.production.available(resource)==0,"No instant stock from named UI order "+resource)
 panel.free()
 if not need(step_with_ecology(start+1),"Actual named workday "+resource):return 0
 var first:=checkpoint()
 if Mineral.METAL_MIN_RANK.has(resource):
  var early:Dictionary=first.loose.receipts.duplicate(true)
  early["manual:1"].production_hour=0
  check(not Mineral.validate_era_history(early,s.construction,s.production,s.camp,MineralCamp.DAYS,MineralCamp.TARGETS),"No claimed early stock before paid historical milestones "+resource)
 var receipt:Dictionary=first.loose.receipts.get("manual:1",{})
 var worker:String=str(receipt.get("worker_id",""))
 check(not worker.is_empty() and receipt.get("source_id")==site.id and receipt.get("resource_id")==resource and int(receipt.get("units",0))==3 and first.production.external.get(receipt.get("receipt_id",""),{}).get("quantity")==3,"Exact named citizen, stock receipt and daily cap "+resource)
 check(s.survival.states.has(worker) and s.survival.families.adult(worker,day) and not s.careers.view().actual_shifts.has(worker),"Actual adult no double work "+resource)
 check(s.search_walks.get(worker,{}).get("point")==[site.lat,site.lon] and s.search_walks[worker].task==resource,"Worker goes to exact mineral location "+resource)
 if not need(s.loose.sites.has(site.id) and s.loose.sites[site.id].remaining==site.capacity-3 and s.production.available(resource)==3 and not s.gather_loose(site.id,camp[0],camp[1],day).ok,"Finite stock and shared manual/named cap "+resource):return 0
 var forged:=first.duplicate(true);forged.loose.sites[site.id].remaining+=1
 check(s.load_snapshot(forged).is_empty() and checkpoint()==first,"Over-credit rejects atomically "+resource)
 forged=first.duplicate(true);forged.loose.receipts["manual:1"].worker_id="forged-worker"
 check(s.load_snapshot(forged).is_empty() and checkpoint()==first,"Fake worker rejects atomically "+resource)
 var restored:Dictionary=s.load_snapshot(first)
 if not need(not restored.is_empty() and normalized(s.loose.receipts)==first.loose.receipts and s.loose.sites[site.id].remaining==site.capacity-3 and s.loose.sites[site.id].consumed==3 and s.loose.sites[site.id].daily_taken==3 and s.production.available(resource)==3,"Exact receipt, finite stock and cap replay "+resource):return 0
 e=restored.ecology
 while s.loose.sites[site.id].remaining>0 and day<start+5:
  var before:int=s.loose.sites[site.id].remaining
  if not need(s.queue_area(resource,center[0],center[1],1,1,day).ok and step_with_ecology(day+1),"Later bounded named mining day "+resource):return 0
  check(s.loose.sites[site.id].remaining==before-mini(3,before),"Only remaining finite mineral credited "+resource)
 check(s.loose.sites[site.id].remaining==0 and s.loose.sites[site.id].regenerated==0 and s.production.available(resource)==site.capacity and s.production.audit().valid,"Exhausted mineral stock cannot regenerate "+resource)
 var done:=checkpoint()
 check(not s.load_snapshot(done).is_empty() and s.loose.sites[site.id].remaining==0 and not s.gather_loose(site.id,camp[0],camp[1],day).ok,"Exhaustion survives full save "+resource)
 s.close_site_clearance()
 return int(site.capacity)
func run():
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var output:Dictionary={}
 for resource in Mineral.RESOURCES:output[resource]=test_site(resource)
 print("MINERAL_OUTCROP_WORKERS_QA checks=",checks," failures=",failures," output=",output," compact=","--compact" in OS.get_cmdline_user_args())
 quit(int(failures>0))
