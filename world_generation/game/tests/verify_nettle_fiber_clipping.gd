extends "res://game/tests/verify_v2_flora_revision10.gd"
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
func _nettle_sites(w)->Array:
 var found:Array=[]
 for z in range(1,15):
  for x in range(1,15):
   var p:Array=w.from_global_meters(x*95000.0,z*95000.0)
   var sample:Dictionary=w.sample(p[0],p[1],180)
   if sample.water!="none":continue
   for row in _window(w,p).values():
    if row.asset==Botan.NETTLE_ASSET and not bool(w.sample(row.lat,row.lon,180).climate.storm):
     found.append(row)
     if found.size()>=8:return found
 return found
func run()->void:
 if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
 var w:=W.new()
 if not ck(w.configure_virtual(20261230,Coordinates.SIDE_M,7,Bind.LATEST_REVISION),"Actual seeded V2 flora"):quit(1);return
 var sites:=_nettle_sites(w)
 if not ck(not sites.is_empty(),"Actual exact wild nettle identities"):quit(1);return
 var s:=Session.new();var e:=Ecology.new()
 if not ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual stock and living plant owners"):quit(1);return
 var source:Dictionary={}
 for row in sites:
  if s.gathering.register_candidate(row,row.lat,row.lon,true,true) and Botan.healthy(e.plants.view(row.id)):source=row;break
 if not ck(not source.is_empty(),"Actual mature healthy named nettle"):quit(1);return
 ck("nettle_fiber" not in Loose.plant_resource_ids(source.asset,14) and "nettle_fiber" in Loose.plant_resource_ids(source.asset,15) and Bind.for_revision(14)==Bind.for_revision(15),"New exact clipping lane does not rewrite original plant gather binding")
 var old:=W.new();old.configure_virtual(w.world_seed,Coordinates.SIDE_M,7,14)
 ck(_window(old,[source.lat,source.lon]).get(source.id)==source,"Actual older nettle identity unchanged")
 var old_s:=Session.new();var old_e:=Ecology.new()
 ck(old_s.configure(old) and old_e.initialize(old,Plants.new(old.world_seed),null,false) and old_s.ensure_gathering(old_e) and not old_s.gather_selected_loose(old_e,source,"nettle_fiber",source.lat,source.lon).ok,"Older revision no new stock grant")
 var far:Array=w.geodesic(source.lat,source.lon,500,0)
 ck(not s.gather_selected_loose(e,source,"nettle_fiber",far[0],far[1]).ok and not s.gather_selected_loose(e,source,"stinging_nettle_fiber",source.lat,source.lon).ok and s.production.available("nettle_fiber")==0,"No distant or substitute species material")
 s.loose.set_wild_seed_occupation_guard(func(_lat:float,_lon:float,_r:float):return "occupied")
 ck(not s.gather_selected_loose(e,source,"nettle_fiber",source.lat,source.lon).ok,"Covered living plant rejected")
 s.loose.set_wild_seed_occupation_guard()
 var before:Dictionary=e.plants.view(source.id).duplicate(true)
 var got:=s.gather_selected_loose(e,source,"nettle_fiber",source.lat,source.lon)
 if not ck(got.ok and got.resource_id=="nettle_fiber" and int(got.units)>=2 and int(got.units)<=4,"Actual finite raw nettle stem clipping"):quit(1);return
 var initial:int=got.units;var site_id:String=got.source_id
 var after:Dictionary=e.plants.view(source.id)
 ck(before.edible==after.edible and before.nectar==after.nectar and before.wood==after.wood and after.stage=="mature","Actual edible-stock and healthy plant separate from clipping")
 ck(not s.gather_selected_loose(e,source,"nettle_fiber",source.lat,source.lon).ok and s.production.available("nettle_fiber")==initial,"Cannot repeat finite stock before recovery")
 var supply:=Supply.new(s.catalog)
 ck(supply.source_routes("nettle_fiber",14,true).is_empty() and supply.source_routes("nettle_fiber",15,true)[0].asset_id==Botan.NETTLE_ASSET and supply.describe("nettle_fiber",s.construction,s.production,{"city_v2":true,"flora_revision":15}).source_chain_witness,"Actual exact resource guide and source witness")
 for day in range(1,121):
  if not ck(_progress(s,e,day),"Actual completed day "+str(day)):quit(1);return
  var pool:Dictionary=s.loose.sites[site_id]
  ck(pool.regenerated<=day/60 and pool.remaining<=pool.definition.capacity and s.production.available("nettle_fiber")==initial,"Bounded growth-only recovery, no passive inventory credit")
 var recovered:int=s.loose.sites[site_id].regenerated
 ck(recovered<=2 and s.production.audit().valid,"Finite stock ledger and scheduled recovery")
 var saved:=s.snapshot(e);saved.view=_view(w,source,120)
 var forged:=saved.duplicate(true);forged.loose.sites[site_id].remaining+=3;forged.loose.sites[site_id].regenerated+=3
 ck(s.load_snapshot(forged).is_empty(),"Impossible regenerated nettle stock rejects")
 var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
 ck(not restored.is_empty() and s.loose.sites[site_id].regenerated==recovered and s.production.available("nettle_fiber")==initial,"Full historical stock and plant save replay")
 print("NETTLE_FIBER_QA checks=",checks," failures=",failures," raw=",initial," recovered=",recovered," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))
 quit(int(failures>0))
