extends "res://game/tests/verify_v2_flora_revision10.gd"
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const TARGETS={"PLT-000155":"pine_resin","PLT-000166":"cork_bark"}
func _sites(w)->Dictionary:
 var result={"PLT-000155":[],"PLT-000166":[]}
 for z in range(1,100):
  for x in range(1,100):
   var p:Array=w.from_global_meters(x*15000.0,z*15000.0)
   var sample:Dictionary=w.sample(p[0],p[1],180)
   if sample.water!="none":continue
   var eligible:bool=result["PLT-000155"].size()<6 or (166 in w.habitat.expansion_flora_eligible(sample,p[0]) and result["PLT-000166"].size()<6)
   if not eligible:continue
   for row in _window(w,p).values():
    if TARGETS.has(row.asset) and result[row.asset].size()<6 and not bool(w.sample(row.lat,row.lon,180).climate.storm):result[row.asset].append(row)
   if result["PLT-000155"].size()>=6 and result["PLT-000166"].size()>=6:return result
 return result
func _test_source(w,site_rows:Array,asset:String)->int:
 var resource:String=TARGETS[asset]
 var s:=Session.new();var e:=Ecology.new()
 if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual independent living plant owner "+resource):return 0
 var source:Dictionary={}
 for row in site_rows:
  if s.gathering.register_candidate(row,row.lat,row.lon,true,true) and Botan.healthy(e.plants.view(row.id)):source=row;break
 if not ck(not source.is_empty(),"Actual mature healthy named plant "+resource):return 0
 ck(resource not in Loose.plant_resource_ids(asset,14) and resource in Loose.plant_resource_ids(asset,15) and Bind.for_revision(14)==Bind.for_revision(15),"Unchanged earlier plant gather bindings "+resource)
 var old:=W.new();old.configure_virtual(w.world_seed,Coordinates.SIDE_M,7,14)
 ck(_window(old,[source.lat,source.lon]).get(source.id)==source,"Identical earlier natural tree location "+resource)
 var old_s:=Session.new();var old_e:=Ecology.new()
 ck(old_s.configure(old) and old_e.initialize(old,Plants.new(old.world_seed),null,false) and old_s.ensure_gathering(old_e) and not old_s.gather_selected_loose(old_e,source,resource,source.lat,source.lon).ok,"Earlier revision cannot claim newly added raw stock "+resource)
 var before:Dictionary=e.plants.view(source.id).duplicate(true)
 var far:Array=w.geodesic(source.lat,source.lon,500,0)
 var wrong:="pine_resin" if resource=="cork_bark" else "cork_bark"
 ck(not s.gather_selected_loose(e,source,resource,far[0],far[1]).ok and not s.gather_selected_loose(e,source,wrong,source.lat,source.lon).ok,"No distant or substitute tree resource")
 s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float):return "occupied")
 ck(not s.gather_selected_loose(e,source,resource,source.lat,source.lon).ok,"Occupied tree rejected")
 s.loose.set_wild_seed_occupation_guard()
 var got:=s.gather_selected_loose(e,source,resource,source.lat,source.lon)
 if not ck(got.ok and got.resource_id==resource and int(got.units)>=2 and int(got.units)<=4,"Actual finite raw tree material "+resource):return 0
 var units:int=got.units;var id:String=got.source_id
 var after:Dictionary=e.plants.view(source.id)
 ck(before.edible==after.edible and before.wood==after.wood and before.nectar==after.nectar and after.stage=="mature","Entire living trunk/fruit stocks unaltered "+resource)
 ck(not s.gather_selected_loose(e,source,resource,source.lat,source.lon).ok and s.production.available(resource)==units,"No repeated raw stock credit before actual recovery")
 var supply:=Supply.new(s.catalog)
 ck(supply.source_routes(resource,14,true).is_empty() and supply.source_routes(resource,15,true)[0].asset_id==asset and supply.describe(resource,s.construction,s.production,{"city_v2":true,"flora_revision":15}).source_chain_witness,"Exact conditional resource guide "+resource)
 var interval:int=Botan.product(asset,15)[1]
 for day in range(1,121):
  if not ck(_progress(s,e,day),"Actual completed day "+resource):return 0
  var pool:Dictionary=s.loose.sites[id]
  ck(pool.regenerated<=day/interval and pool.remaining<=pool.definition.capacity and s.production.available(resource)==units,"Scheduled bounded recovery, never passive inventory "+resource)
 var recovered:int=s.loose.sites[id].regenerated
 ck(recovered<=120/interval and s.production.audit().valid,"Only possible chronological recovery "+resource)
 var saved:=s.snapshot(e);saved.view=_view(w,source,120)
 var forged:=saved.duplicate(true);forged.loose.sites[id].remaining+=3;forged.loose.sites[id].regenerated+=3
 ck(s.load_snapshot(forged).is_empty(),"Impossible recovery rejected "+resource)
 var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
 ck(not restored.is_empty() and s.loose.sites[id].regenerated==recovered and s.production.available(resource)==units,"Actual full save replay "+resource)
 return units
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var w:=W.new()
 if not ck(w.configure_virtual(20261230,Coordinates.SIDE_M,7,Bind.LATEST_REVISION),"Actual seeded flora15"):quit(1);return
 var sites:=_sites(w);var output:Dictionary={}
 for asset in TARGETS:
  if not ck(not sites[asset].is_empty(),"Actual exact tree identities "+asset):continue
  output[TARGETS[asset]]=_test_source(w,sites[asset],asset)
 print("TREE_RAW_MATERIAL_QA checks=",checks," failures=",failures," output=",output," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(int(failures>0))
