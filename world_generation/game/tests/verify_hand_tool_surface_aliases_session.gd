extends "res://game/tests/verify_native_surface_rock_workers.gd"
## Actual finite surface source, original unchanged paid tool station, named
## collectors and normal owner/save evidence. Fresh V3 realm; no fixture mineral
## output. Ordinary site/ration/earned-research credit fixture remains labelled.
const Worksites=preload("res://game/scripts/city_forage_worksite_aliases.gd")
const LooseGeo=preload("res://game/scripts/loose_sources.gd")
const Groups:={
 "flint":["BLD-001741"],
 "obsidian":["BLD-001743"],
 "river_gravel":["BLD-001744"],
 "alluvial_clay":["BLD-001746"],
 "river_sand":["BLD-001748"],
 "pumice":["BLD-001710","BLD-001750"]
}
# Pre-witnessed fresh map river margin coordinates; other real fixtures are
# selected by bounded deterministic test-only geographical search.
const RiverHint:=[43795870,87571704]
const Fixtures:={
 "river_sand":{"ix":[43795865,87571696],"camp":[0.00024654814622409205,-0.00022556013419323037],"capacity":18},
 "river_gravel":{"ix":[43795866,87571701],"camp":[0.00024653430613574834,-0.00022534755795056274],"capacity":13},
 "alluvial_clay":{"ix":[43795867,87571697],"camp":[0.0002466198901115896,-0.00022552426224826036],"capacity":20},
 "flint":{"ix":[43795870,87571707],"camp":[0.00024667779391096545,-0.00022513232628118676],"capacity":6},
 "pumice":{"ix":[43796655,87583319],"camp":[0.0002748372697820578,0.0001914306351242777],"capacity":5},
 "obsidian":{"ix":[43796655,87583321],"camp":[0.0002748372697820578,0.0001915023790142177],"capacity":2},
}
var known:Dictionary={}
var total_units:=0
var total_sites:=0

func _camp_point(world,d:Dictionary)->Array:
 for distance in [48,56,64,72,80,88]:
  for ray in 16:
   var a:=TAU*ray/16.0
   var p:Array=world.geodesic(d.lat,d.lon,distance*cos(a),distance*sin(a))
   if not MineralCamp.site(world,p[0],p[1]).is_empty():continue
   if not LooseGeo.dry_pebble_route(world,p[0],p[1],d,0) or not LooseGeo.dry_pebble_route(world,p[0],p[1],d,34):continue
   return p
 return []

func _consider(world,ix:Array,seen:Dictionary,wanted:Array)->void:
 if seen.has(ix):return
 seen[ix]=true
 var d:=LooseGeo.geographic_source(world,ix[0],ix[1])
 var rid:String=str(d.get("resource_id",""))
 if rid not in wanted or known.has(rid) or not d.get("kind") in ["stone","surface_geology"] or int(d.get("interval",-1))!=0 or int(d.get("rate",-1))!=0:return
 if rid=="pumice" and int(d.capacity)<4:return
 for simulated_day in [0,34,35,36,37,38,39]:
  if not LooseGeo.WildSeedSites.accessible(world,d.lat,d.lon,simulated_day):return
 var camp:=_camp_point(world,d)
 if camp.is_empty():return
 known[rid]={"ix":ix,"camp":camp}
 print("HAND_TOOL_FIXTURE ",rid," ",ix," camp=",JSON.stringify(camp,"",true,true)," stock=",d.capacity)

func _volcanic(world,x:float,z:float)->bool:
 if x<0 or z<0 or x>=world.side_length_m or z>=world.side_length_m:return false
 var p:Array=world.from_global_meters(x,z)
 var base:Dictionary=world.sample_base(p[0],p[1],180)
 return base.water=="none" and int(base.biome)==10

func discover_fixtures()->bool:
 var world=World.new()
 if not world.configure_virtual(20261230,Coords.PLAY_SIDE_M,7,MineralBinding.LATEST_REVISION):return false
 var seen:Dictionary={}
 var river=["alluvial_clay","river_gravel","river_sand","flint"]
 for dr in range(-5,6):
  for dc in range(-8,9):
   _consider(world,[RiverHint[0]+dr,RiverHint[1]+dc],seen,river)
 if not river.all(func(id):return known.has(id)):
  for i in 5:
   for z in range(30000,470000,15000):
    var center:float=(float(i)+.5)*float(world.side_length_m)/5.0
    var bank:float=center+sin(float(z)*.000047+world.terrain.phase+i)*14500.0+sin(float(z)*.00011+world.terrain.phase*.7+i*2.0)*2500.0
    for dz in [-64,0,64]:
     for dx in range(-224,225,16):
      var p:Array=world.from_global_meters(bank+dx,float(z+dz))
      _consider(world,LooseGeo.source_indices(world,p[0],p[1]),seen,river)
      if river.all(func(id):return known.has(id)):break
     if river.all(func(id):return known.has(id)):break
    if river.all(func(id):return known.has(id)):break
   if river.all(func(id):return known.has(id)):break
 # True volcanic/non-volcanic transitions, not a manufactured geology record.
 var volcanic=["obsidian","pumice"]
 var spacing:=5000.0
 for j in range(1,100):
  for i in range(1,100):
   var x:=i*spacing;var z:=j*spacing
   if not _volcanic(world,x,z):continue
   for dir in [Vector2(1,0),Vector2(-1,0),Vector2(0,1),Vector2(0,-1)]:
    var a:=Vector2(x,z);var b:Vector2=a+Vector2(dir)*spacing
    if b.x<0 or b.y<0 or b.x>=world.side_length_m or b.y>=world.side_length_m or _volcanic(world,b.x,b.y):continue
    for step in 16:
     var mid:Vector2=(a+b)*.5
     if _volcanic(world,mid.x,mid.y):a=mid
     else:b=mid
    for dz in range(-5,6):
     for dx in range(-5,6):
      var p:Array=world.from_global_meters(b.x+dx*32.0,b.y+dz*32.0)
      _consider(world,LooseGeo.source_indices(world,p[0],p[1]),seen,volcanic)
      if volcanic.all(func(id):return known.has(id)):break
     if volcanic.all(func(id):return known.has(id)):break
    if volcanic.all(func(id):return known.has(id)):break
   if volcanic.all(func(id):return known.has(id)):break
  if volcanic.all(func(id):return known.has(id)):break
 return Groups.keys().all(func(id):return known.has(id))

func place_local_station(id:String,camp:Array,source:Dictionary,needs_source:bool)->String:
 var origin:Array=w.global_meters(camp[0],camp[1])
 for distance in [24,36,48,60,72,84]:
  for ray in 16:
   var a:=TAU*ray/16.0
   var x:float=origin[0]+distance*cos(a);var z:float=origin[1]+distance*sin(a)
   var p:Array=w.from_global_meters(x,z)
   var reach:float=w.distance_m(p[0],p[1],source.lat,source.lon)
   if reach<18 or reach>66:continue
   if needs_source and (not LooseGeo.dry_pebble_route(w,p[0],p[1],source,day) or not LooseGeo.dry_pebble_route(w,camp[0],camp[1],{"lat":p[0],"lon":p[1]},day)):continue
   var quote:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
   if not quote.get("ok",false):continue
   var made:=request(id,x,z,8)
   if not made.is_empty():return made
 return ""

func test_resource(resource:String)->bool:
 day=0
 w=World.new();s=FixtureSession.new();e=Ecology.new()
 if not need(w.configure_virtual(20261230,Coords.PLAY_SIDE_M,7,MineralBinding.LATEST_REVISION) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V3 500 km world and independent simulation "+resource):return false
 var fixture:Dictionary=known[resource]
 var ix:Array=fixture.ix
 var source:=LooseGeo.geographic_source(w,ix[0],ix[1])
 var camp:Array=fixture.camp
 if not need(source.resource_id==resource and source.capacity==fixture.capacity and source.interval==0 and source.rate==0 and MineralCamp.site(w,camp[0],camp[1]).is_empty() and s.found_camp(camp[0],camp[1]) and s.living_population()==30,"Real finite exact site and actual thirty citizens "+resource):return false
 s.construction.require_site_clearance(_clear);s.set_site_async_generation(false)
 if not need(s.production.credit_external("hazelnut",18000,"fixture:hand-tool-food") and s.production.credit_external("spring_water",18000,"fixture:hand-tool-water") and seed_bill("BLD-000001",1,"hand-tool-home"),"Explicit finite ordinary starter site and ration fixture"):return false
 var home:=place_local_station("BLD-000001",camp,source,false)
 if not need(not home.is_empty() and step_with_ecology(8) and paid(home) and s.current_era()=="Neolithic","Real paid housing and elapsed era milestone"):return false
 if not need(s.research.restore({"schema":1,"earned":100,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit inherited research points fixture"):return false
 var supply:=MineralSupply.new(s.catalog)
 check(supply.describe(resource,s.construction,s.production,{"city_v2":true,"flora_revision":MineralBinding.LATEST_REVISION}).source_chain_witness,"Exact verified natural source route "+resource)
 var sites:Dictionary={}
 for id in Groups[resource]:
  var d:Dictionary=s.construction.definition(id)
  check(Worksites.is_surface(id) and Worksites.matches(d) and d.role=="exterior" and Worksites.gate(id)==s.research.gates[id] and Classifier.building(d,s.catalog,s.construction).effects==["finite_surface_collection"],"Original exact researched tool station "+id)
  check(Worksites.supports(id,source,w) and Worksites.resources(id)==[resource],"Exclusive resource bound to actual finite source "+id)
  var bad:=source.duplicate(true);bad.resource_id="cobble"
  check(not Worksites.supports(id,bad,w),"Wrong loose resource rejected "+id)
  var fake:=d.duplicate(true);fake.site_width_m+=1
  check(not Worksites.matches(fake),"Altered definition not admitted "+id)
  if not need(buy_gate(Worksites.gate(id)) and seed_bill(id,1,"hand-tool:"+id),"Original ordered research and paid construction bill "+id):return false
  var station:=place_local_station(id,camp,source,true)
  if not need(not station.is_empty(),"Actual local dry valid tool station placement "+id):return false
  sites[id]=station
  check(s.surface_worksites.view(station,camp[0],camp[1],day,s.current_era()).is_empty(),"Unfinished original site cannot bind or produce "+id)
 if not need(step_with_ecology(day+26) and sites.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"Actual original paid sites and named physical construction complete "+resource):return false
 var before_total:int=s.production.available(resource)
 var collected:=0
 for id in Groups[resource]:
  var station:String=sites[id]
  var r:Dictionary=s.construction.get_instance(station)
  var v:Dictionary=s.surface_worksites.view(station,r.lat,r.lon,day,s.current_era())
  check(v.ready and v.kind=="surface_collection" and v.candidates.any(func(c):return c.id==source.id and c.bind_ready),"Actual visible exact nearby source choice "+id)
  check(not s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":station,"source_id":"SITE:fake"},r.lat,r.lon,day).ok,"Invented source rejected "+id)
  var before:int=s.production.available(resource)
  var q:Dictionary=s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":station,"source_id":source.id},r.lat,r.lon,day)
  if not need(q.ok and s.production.available(resource)==before,"Exact source binding alone grants nothing "+id+" "+str(q)):return false
  if not need(step_with_ecology(day+1),"Actual named daily local labor + source receipt "+id):return false
  var units:=0
  for duty in s.surface_worksites.daily_assignments(day):
   if duty.station!=station:continue
   check(duty.resource_id==resource and duty.source_id==source.id and s.loose.receipts.has(duty.request_id) and s.careers.profile(duty.entity_id).current_role==Worksites.profession(id),"Actual named specialty and exact immutable loose receipt "+id)
   units+=int(duty.units)
  if not need(units>0 and units<=4 and s.production.available(resource)==before+units,"Actual shared stock gains only collected finite units "+id):return false
  collected+=units;total_sites+=1
  if id!=Groups[resource][-1]:
   var second:String=sites[Groups[resource][-1]]
   var second_row:Dictionary=s.construction.get_instance(second)
   check(not s.command_surface_worksite({"api":1,"action":"surface_bind","instance_id":second,"source_id":source.id},second_row.lat,second_row.lon,day).ok,"Same finite source cannot service two stations simultaneously")
   if not need(s.command_surface_worksite({"api":1,"action":"surface_clear","instance_id":station},r.lat,r.lon,day).ok and step_with_ecology(day+1),"Unbind and advance source daily cap without resetting stock"):return false
 total_units+=collected
 check(s.production.available(resource)==before_total+collected and s.loose.sites[source.id].remaining==source.capacity-collected and s.loose.sites[source.id].regenerated==0 and s.production.audit().valid,"Exact depleted physical source and owned stock "+resource)
 var saved:=checkpoint()
 var forged:=saved.duplicate(true)
 forged.surface_worksites.history[0].units+=1
 check(s.load_snapshot(forged).is_empty() and checkpoint()==saved,"Forged named-work quantity rejected atomically "+resource)
 var last:String=sites[Groups[resource][-1]]
 forged=saved.duplicate(true)
 for row in forged.construction.buildings:
  if row.id==last:row.accepted_techs.erase("research."+Worksites.gate(Groups[resource][-1]))
 check(s.load_snapshot(forged).is_empty() and checkpoint()==saved,"Unentitled original exterior cannot own named work "+resource)
 var restored:Dictionary=s.load_snapshot(saved)
 if not need(not restored.is_empty(),"Actual V3 save restored "+resource):return false
 e=restored.ecology
 if not need(checkpoint().loose==saved.loose and normalized(s.surface_worksites.snapshot())==saved.surface_worksites and s.production.audit().valid,"Exact active binding, finite source and named receipt owner save "+resource):return false
 var resume_day:=day
 if not need(step_with_ecology(day+1),"Actual next-day continuation from saved active binding"):return false
 var target:=checkpoint()
 restored=s.load_snapshot(saved)
 if not need(not restored.is_empty(),"Actual complete checkpoint replay "+resource):return false
 e=restored.ecology;day=resume_day
 if not need(step_with_ecology(day+1) and checkpoint().loose==target.loose and checkpoint().surface_worksites==target.surface_worksites and checkpoint().production==target.production,"Deterministic finite source, owner and stock next-day replay "+resource):return false
 s.close_site_clearance()
 print("HAND_TOOL_RESOURCE ",resource," sites=",Groups[resource].size()," actual_units=",collected," remaining after replay=",s.loose.sites[source.id].remaining)
 return true

func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 if "--probe-only" in OS.get_cmdline_user_args():
  quit(0 if discover_fixtures() else 1);return
 # Normal CI pins the real discovered coordinates so a later geography
 # regression cannot silently choose a different resource/location.
 known=Fixtures.duplicate(true)
 if not need(Groups.keys().all(func(id):return known.has(id)),"All exact current fresh-world geological fixture identities"):quit(1);return
 for resource in Groups:
  if not test_resource(resource):quit(1);return
 print("HAND_TOOL_SURFACE_ALIASES_QA checks=",checks," failures=",failures," sites=",total_sites," actual_units=",total_units," world_side=",w.side_length_m)
 quit(int(failures>0))
