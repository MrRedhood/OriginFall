extends "res://game/tests/verify_opening_provision_policy.gd"
## Actual quick-start seed reported by the rendered mobile HUD regression.
## No stock, worker, terrain, vegetation or completion injection.
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
const Site=preload("res://game/scripts/site_vegetation_assessment.gd")
const ViewSource=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
func default_camp(w)->Array:
 # Exact scene quick-start selection from planet_preview._initial_focus:
 # seeded fixed spiral, real dry wooded habitat, legal camp required.
 var fallback:Array=[]
 var vegetation:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
 for radius in range(0,46):
  for phase in range(24 if radius>0 else 1):
   var angle:=phase*TAU/24.0
   var x:float=float(w.side_length_m)*.5+float(radius)*10000*cos(angle)
   var z:float=float(w.side_length_m)*.5+float(radius)*10000*sin(angle)
   var p:Array=w.from_global_meters(x,z)
   var sample:Dictionary=w.sample(p[0],p[1],180)
   if sample.water!="none" or w.assess_site(p[0],p[1],14.0,180).result!="suitable":continue
   if fallback.is_empty() and Camp.site(w,p[0],p[1]).is_empty():fallback=p
   if sample.biome not in [2,3] or sample.moisture<.38:continue
   var eligible:Array=w.habitat.flora_eligible(sample.vegetation_pool,sample,p[0])
   for plant_id in eligible:
    if vegetation.get("PLT-%06d"%int(plant_id),{}).get("can_fell",false) and Camp.site(w,p[0],p[1]).is_empty():return p
 return fallback
func await_cache(adapter)->bool:
 for i in range(2000):
  if adapter.poll():return true
  await create_timer(.005).timeout
 return false
func exact_expected(adapter,w,lat:float,lon:float,half:float)->Array:
 # Independent over-covering oracle, not the production chunk-range math.
 var view=w.render_snapshot()
 view.set_anchor(lat,lon)
 var hits:Dictionary={}
 for z in range(-2,3):
  for x in range(-2,3):
   for row in view.natural_instances(Vector2i(x,z),180):
    if not adapter._models.has(row.asset):continue
    var state:Dictionary=adapter._actual_stage(row,adapter._models[row.asset])
    if not state.get("ok",false) or not state.get("standing",false):continue
    var dx:float=absf(float(row.lon)-lon)*Coords.COMPAT_RADIUS
    var dz:float=absf(float(row.lat)-lat)*Coords.COMPAT_RADIUS
    var rx:=maxf(0,dx-half);var rz:=maxf(0,dz-half)
    if rx*rx+rz*rz<=pow(float(state.clearance_radius_m),2):hits[row.id]=true
 var ids:Array=hits.keys();ids.sort();return ids
func actual_cross_edge(adapter,w,p:Array)->Dictionary:
 var view=w.render_snapshot();view.set_anchor(p[0],p[1])
 for z in range(-2,3):
  for x in range(-2,3):
   for item in view.natural_instances(Vector2i(x,z),180):
    if not adapter._models.has(item.asset):continue
    var state:Dictionary=adapter._actual_stage(item,adapter._models[item.asset])
    if not state.get("ok",false) or not state.get("standing",false):continue
    var xy:Array=w.global_meters(item.lat,item.lon)
    var edge:=fposmod(float(xy[0]),128.0)
    if edge>.25 and edge+1.0<float(state.clearance_radius_m):
     # The site is definitely in the previous chunk; tree remains across
     # the boundary and intersects the real measured standing radius.
     var point:Array=w.from_global_meters(float(xy[0])-edge-1.0,float(xy[1]))
     if w.valid_location(point[0],point[1]):return {"point":point,"id":item.id}
 return {}
func projected(source,point:Array,id:String)->Dictionary:
 for i in 4:
  var snapshot:Dictionary=source.render_snapshot(point[0],point[1],125.0,48)
  if not snapshot.get("ok",false):return {}
  for row in snapshot.rows:
   if row.id==id:return row
 return {}
func test_start(seed:int,climate:String,suggested:bool,check_edge:bool)->Dictionary:
 var w:=V.new()
 ck(w.configure_virtual(seed,Coords.PLAY_SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,climate),"Actual 500 km map "+str(seed))
 var p:Array=Starts.point(w) if suggested else default_camp(w)
 ck(p.size()==2 and Camp.site(w,p[0],p[1]).is_empty(),"Actual legal default camp "+str(seed))
 if p.size()!=2:return {}
 if check_edge:
  var meters:Array=w.global_meters(p[0],p[1])
  ck(is_equal_approx(meters[0],258660.254037844) and is_equal_approx(meters[1],245000),"Exact reported quick-start geography")
 var s:=Session.new();var e:=Ecology.new()
 ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(p[0],p[1],"normal",true),"Actual new camp policy "+str(seed))
 if s.camp==null:return {}
 var initial:Dictionary=s.production.snapshot();var anchor:=[w.anchor_lat,w.anchor_lon,w.anchor_height]
 ck(s.construction.instance_count()==0 and s.construction.starter_yard_id.is_empty(),"No instantaneous free yard")
 s.set_site_async_generation(true)
 if check_edge:
  var first:Array=w.geodesic(p[0],p[1],float(s.STARTER_YARD_RINGS[0]),0)
  var q:Dictionary=s._starter_yard_quote(first,0,6)
  ck(s._starter_yard_pending_quote(q),"Reported first candidate waits for actual async vegetation proof")
  ck(await await_cache(s.site_clearance),"Async foliage cache actually completed")
  q=s._starter_yard_quote(first,0,6)
  ck(q.get("vegetation",{}).get("ok",false) and s.site_clearance.generation_calls==1 and s.site_clearance._worker==null,"First async candidate now reuses exact completed proof; no endless regeneration")
  var offset:Array=s.site_clearance._cache_view.local_xy(q.lat,q.lon)
  ck(offset[0]>100 and s.site_clearance._cache_bounds[1]>=256,"Chunk-edge offset and east adjacent chunk are covered")
  var expected:=exact_expected(s.site_clearance,w,q.lat,q.lon,3.0)
  ck(q.vegetation.obstructions.map(func(row):return row.id)==expected,"Complete first candidate obstructions equal independent over-covering oracle")
  var edge:=actual_cross_edge(s.site_clearance,w,p)
  ck(not edge.is_empty(),"Actual neighboring-chunk standing tree intersects narrow site")
  if not edge.is_empty():
   var pt:Array=edge.point;var separate:=Site.new()
   ck(separate.bind(w,e,s.gathering),"Separate exact vegetation adapter")
   var assessed:=separate.assess(pt[0],pt[1],2.0,2.0,0)
   var oracle:=exact_expected(separate,w,pt[0],pt[1],1.0)
   ck(assessed.ok and edge.id in oracle and assessed.obstructions.map(func(row):return row.id)==oracle,"Synchronous vegetation cannot silently omit actual neighboring-chunk tree")
   separate.set_async_generation(true)
   var again:=separate.assess(pt[0],pt[1],2.0,2.0,0)
   ck(again.ok and again.cache_hit and again.obstructions==assessed.obstructions,"Exact bounded cache reused at cross-chunk footprint")
   separate.close()
  ck(same(initial,s.production.snapshot()) and s.construction.instance_count()==0 and [w.anchor_lat,w.anchor_lon,w.anchor_height]==anchor,"Read-only proofs neither grant stock, build, clear nor move live camera")
 var actual_day:=0;var placed_day:=-1
 for day in range(0,17):
  for i in range(200):
   s.poll_site_clearance()
   if not s.construction.starter_yard_id.is_empty() or not s.clearance_order.is_empty():break
   await create_timer(.005).timeout
  if not s.construction.starter_yard_id.is_empty() and placed_day<0:placed_day=day
  if not s.construction.starter_yard_id.is_empty() and s.construction.is_operational(s.construction.starter_yard_id) and not s.construction.starter_storage_groups().is_empty():break
  if day==16:break
  ck(day_to(e,s,day+1),"Actual elapsed settled work day "+str(day+1))
  actual_day=day+1
 var id:String=s.construction.starter_yard_id
 var groups:Array=s.construction.starter_storage_groups()
 ck(not id.is_empty() and s.construction.is_operational(id) and not groups.is_empty(),"Actual paid automatic yard and visible owned stock by day16 "+str(seed))
 if id.is_empty() or groups.is_empty():s.close_site_clearance();return {}
 ck(s.production.audit().valid and s.survival.living_count()==30,"All 30 citizens alive, legitimate conserved owned stock")
 var row:Dictionary=s.construction.get_instance(id)
 var definition:=Yard.definition(Yard.STORAGE_YARD,int(row.plot_width),int(row.plot_depth))
 var receipt:Dictionary=s.production.reservation("build:"+id+":stage:0")
 ck(receipt.status=="consumed" and same(receipt.requirements,definition.stages[0].materials),"Actual finite construction bill consumed, no free starter structure")
 ck(s.careers.profile(s.survival.living_residents()[0].entity_id).has("work_history") and s.survival.living_residents().any(func(person):return int(s.careers.profile(person.entity_id).get("work_history",{}).get("builder",{}).get("days",0))>0),"At least one actual named builder")
 var source:=ViewSource.new()
 ck(source.configure(w,s.construction),"Actual rendered storage projection bound")
 var projected_row:=projected(source,[row.lat,row.lon],id)
 ck(projected_row.get("storage_groups",[])==groups.map(func(g):return {"resource":g.resource,"units":g.units}),"Exact visible storage projection uses actual owned lot groups")
 if check_edge:
  var presenter:=Presenter.new();root.add_child(presenter)
  ck(presenter.bind(w,s.construction),"Actual normal presenter bound to complete construction owner")
  var result:Dictionary={}
  for attempt in 8:
   result=presenter.refresh(row.lat,row.lon,125.0)
   if presenter._visible_nodes.has(id):break
   await process_frame
  var node:MeshInstance3D=presenter._visible_nodes.get(id)
  var piles:MeshInstance3D=node.get_node_or_null("StarterSupplyPiles") if node!=null else null
  ck(result.get("ok",false) and node!=null and node.visible and piles!=null and piles.visible and piles.mesh!=null and piles.get_meta("groups",[])==projected_row.storage_groups,"Normal live presenter renders actual owner-backed completed yard and stock")
  if piles!=null:
   var slots:Array=piles.get_meta("pallet_layout",[])
   var visible_groups:Dictionary={}
   for slot in slots:visible_groups[str(slot.resource)]=int(visible_groups.get(str(slot.resource),0))+int(slot.units)
   ck(visible_groups.size()==groups.size() and groups.all(func(g):return visible_groups.get(g.resource,0)>0 and visible_groups.get(g.resource,0)<=g.units),"Every visible material group derives from actual owned units, never synthetic or duplicated")
  presenter.queue_free();await process_frame
 var saved:=checkpoint(w,s,e);var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
 ck(not restored.is_empty() and s.construction.is_operational(id) and s.production.audit().valid and same(s.construction.starter_storage_groups(),groups),"Actual completed yard and all held stock survive full save/reload")
 s.close_site_clearance()
 var units:=0
 for g in groups:units+=int(g.units)
 return {"seed":seed,"placed_day":placed_day,"operational_day":actual_day,"stock_groups":groups.size(),"units":units}
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var results:Array=[]
 for params in [[20261227,"temperate",false,true],[20270101,"mild",true,false]]:
  results.append(await test_start(params[0],params[1],params[2],params[3]))
 print("STARTER_YARD_ASYNC_V3_QA checks=",checks," failures=",failures," results=",results)
 quit(int(failures>0))
