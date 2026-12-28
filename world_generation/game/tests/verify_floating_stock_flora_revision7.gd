extends "res://game/tests/verify_raw_stock_flora_revision6.gd"
const CONTRACT7="ff57f27cb417ad41251a7746581e43031ed599c1c4c0db7c2bcfcf7d2ea9a35c"
const BINDING7="84bbdbb732b83e4c0406e4c3948a10e8060cbedfb1efeb8ab2c3e8fde06e9550"
const FLOAT_LOCS={
1234567:[["PLT-000185",121394857,128799186,.606538434215469,-.329926230908300],["PLT-000186",61300855,17635626,-.471305902531030,-2.786575158859770]],
-1234567:[["PLT-000186",73490436,267109978,-.252673916856908,1.806395808805320],["PLT-000185",113851773,24190520,.471245883535006,-2.654635457981040]]
}
const FLOAT_RES={"PLT-000185":"duckweed_biomass","PLT-000186":"azolla_biomass"}
func run()->void:
 ck(World.flora_contract(6)==CONTRACT6 and World.flora_contract(7)==CONTRACT7 and not World.new().new_world(SEED_OLD,8),"Exact predecessor and explicit current revision")
 var legacy:Dictionary=BindingCatalog.for_revision(6);var newest:Dictionary=BindingCatalog.for_revision(7)
 ck(legacy.digest==CURRENT_BINDING_SHA and newest.digest==BINDING7 and newest.profiles.size()==legacy.profiles.size()+2,"Exact additive binding digests")
 for k in legacy.profiles:ck(newest.profiles[k]==legacy.profiles[k],"Immutable prior mapping")
 var prior_rows:=0;var rendered:=0
 var prior_world
 var w;var sources:Dictionary={}
 for seed in FLOAT_LOCS:
  var a=World.new();var b=World.new();ck(a.new_world(seed,6) and b.new_world(seed,7),"Signed seed worlds")
  ck(a.atlas_hash()==b.atlas_hash() and a.environment_hash()==b.environment_hash(),"Unchanged planetary geography")
  for spec:Array in FLOAT_LOCS[seed]:
   var id:="PLANT:%s:%s:%s"%[seed,spec[1],spec[2]]
   var x:=by_id(rows_at(a,spec[3],spec[4]));var y:=by_id(rows_at(b,spec[3],spec[4]))
   for k in x:
    ck(y.has(k) and x[k]==y[k],"Exact prior terrestrial source")
    prior_rows+=1
   ck(y.has(id) and not x.has(id),"Genuine additive aquatic source exact ID")
   if not y.has(id):quit(1);return
   var row:Dictionary=y[id];var f:Dictionary=b.sample(row.lat,row.lon,180)
   ck(row.asset==spec[0] and row.floating_stock and row.supplemental_revision==7 and f.water=="freshwater lake" and f.salinity=="fresh" and f.water_depth_m<=1.5,"Genuine eligible shallow freshwater")
   ck(b.aquatic_shore_access(row.lat,row.lon,spec[3],spec[4],0) and b.sample(spec[3],spec[4],180).water=="none","Actual bank and weather access")
   ck(not b.aquatic_shore_access(row.lat,row.lon,row.lat,row.lon,0),"Standing water cannot gather")
   for erroneous in [{"water":"ocean"},{"water":"river"},{"salinity":"marine"},{"water_depth_m":30.0},{"fictional_terrain":true},{"landform_id":0}]:
    var bad:=f.duplicate(true);bad.merge(erroneous,true)
    ck(b.habitat.floating_stock_flora_eligible(bad).is_empty(),"Reject unsuitable aquatic habitat "+str(erroneous))
   var view=b.render_snapshot();view.set_anchor(spec[3],spec[4])
   var pos:Array=view.local_xy(row.lat,row.lon);var chunk:=Vector2i(floori(pos[0]/128),floori(pos[1]/128))
   var prepared:Dictionary=view.prepare_chunk_data(chunk,180)
   var actual:Dictionary={}
   for item in prepared.natural:
    if item.id==id:actual=item;break
   ck(not actual.is_empty(),"Physical surface exists in actual terrain mesh")
   if actual.is_empty():quit(1);return
   ck(actual.floating_visual_positions.size()>0 and actual.floating_visual_positions.size()<=5,"Bounded floating visual instances")
   for vp:Vector3 in actual.floating_visual_positions:
    var surface:=INF
    for i in range(0,prepared.water_vertices.size(),3):
     var h:float=view._triangle_surface_y(Vector2(vp.x,vp.z),prepared.water_vertices[i],prepared.water_vertices[i+1],prepared.water_vertices[i+2])
     if is_finite(h):surface=h;break
    ck(is_finite(surface) and absf(vp.y-surface-.035)<.0001,"Actual floating visual geometry lies on water surface")
    rendered+=1
   if seed==SEED_OLD:
    row["actor"]=[spec[3],spec[4]];sources[row.asset]=row
  if seed==SEED_OLD:w=b;prior_world=a
 ck(prior_rows>0 and rendered>=4,"Nonempty predecessor and real rendered surface proof")
 var fixture:="res://tests/fixtures/flora_revision6_progressed.json"
 ck(FileAccess.get_sha256(fixture)=="bbf11b3bbf371df46ac9ab4fb4518fb0d1a53efd360f727bfae8c0388df1b1e7","Exact genuine progressed rev6 fixture")
 var old_session=Session.new();ck(old_session.configure(prior_world),"Actual prior session configure")
 var old_path:="user://floating7_prior.json";remove_file(old_path);remove_file(old_path+".prev")
 ck(DirAccess.copy_absolute(ProjectSettings.globalize_path(fixture),ProjectSettings.globalize_path(old_path))==OK,"Copy prior exact fixture")
 var old:Dictionary=old_session.restore_file(old_path)
 ck(not old.is_empty() and old_session.gathering.binding_digest==CURRENT_BINDING_SHA and old_session.production.available("sloe")==18 and old_session.production.available("cashew_nut")==36,"Prior actual acquired raw stock and digest unchanged")
 old_session.close_site_clearance()
 var p=Plants.new(w.world_seed);var e=Ecology.new();var s=Session.new()
 ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual independent empty-owner world")
 var old_auto=Ecology.new();ck(old_auto.initialize(prior_world,Plants.new(prior_world.world_seed)),"Actual paired prior ecology")
 for asset in FLOAT_RES:
  var row:Dictionary=sources[asset]
  var tile:Vector2i=e.tile(row.lat,row.lon)
  var key:String=e._tile_key(row.lat,row.lon)
  ck(old_auto._ensure_patch(tile,true) and e._ensure_patch(tile,true) and e.patches[key].plant_ids.size()<=e.MAX_PLANT_SOURCES+e.MAX_AUTOMATIC_FLOATING_SOURCES and e.plant_locations.has(row.id),"Real automatic bounded aquatic admission")
  var old_ids:Array=old_auto.patches[key].plant_ids
  ck(old_ids.size()==e.MAX_PLANT_SOURCES and e.patches[key].plant_ids.slice(0,old_ids.size())==old_ids,"Full prior land-cap prefix preserved before aquatic admission")
  ck(not s.gather_plant(e,row,"edible",row.lat,row.lon).ok,"Water actor rejected")
  var far:Array=w.geodesic(row.lat,row.lon,50,0)
  ck(not s.gather_plant(e,row,"edible",far[0],far[1]).ok,"Remote actor rejected")
  var result:Dictionary=s.gather_plant(e,row,"edible",row.actor[0],row.actor[1])
  ck(result.ok and result.resource_id==FLOAT_RES[asset] and result.units==10 and result.has("shore_actor"),"Real finite first shore receipt")
  if not result.ok:print("AQUATIC_GATHER_FAILURE ",result);quit(1);return
  result=s.gather_plant(e,row,"edible",row.actor[0],row.actor[1])
  ck(result.ok and result.units==2 and s.production.available(FLOAT_RES[asset])==12,"Exact remaining biomass transferred")
  ck(p.view(row.id).edible==0 and not s.gather_plant(e,row,"edible",row.actor[0],row.actor[1]).ok,"No repeated stock duplication")
  ck(not s.gather_plant(e,row,"wood",row.actor[0],row.actor[1]).ok,"No invented tree lane")
 day_to(e,s,1)
 for asset in FLOAT_RES:
  var row:Dictionary=sources[asset]
  ck(p.view(row.id).edible<=1 and s.production.available(FLOAT_RES[asset])==12,"Bounded daily regeneration without automatic stock")
 var save:="user://floating7_session.json";remove_file(save);remove_file(save+".prev")
 var anchor:Dictionary=sources["PLT-000185"]
 ck(s.save(e,save,{"lat":anchor.actor[0],"lon":anchor.actor[1],"zoom":35.0}) and metadata(save,w)==7 and s.production.audit().valid,"Actual conserved rev7 save")
 var saved:Dictionary=Session._read_verified_payload(save).data
 var forged:=saved.duplicate(true);forged.gathering.binding_digest=CURRENT_BINDING_SHA
 ck(s.load_snapshot(forged).is_empty(),"Older binding digest cannot authorize new source receipts")
 forged=saved.duplicate(true)
 var key=forged.gathering.receipts.keys()[0];var loc:Dictionary=forged.ecology.plant_locations[forged.gathering.receipts[key].source_id]
 forged.gathering.receipts[key].shore_actor={"lat":loc.lat,"lon":loc.lon}
 ck(s.load_snapshot(forged).is_empty(),"Forged water actor receipt rejected")
 var restored:Dictionary=s.restore_file(save)
 ck(not restored.is_empty() and restored.ecology.plants.snapshot()==p.snapshot() and s.production.audit().valid,"Exact restored biological and transaction state")
 for asset in FLOAT_RES:ck(s.production.available(FLOAT_RES[asset])==12,"Exact restored raw stock")
 if restored.is_empty():quit(1);return
 var growth=Plants.new(w.world_seed)
 ck(growth.restore(restored.ecology.plants.snapshot()),"Detach genuine restored biological records")
 for asset in FLOAT_RES:
  var item:Dictionary=sources[asset];var state:Dictionary=growth.view(item.id)
  ck(growth.update_habitat(item.id,{"temperature_c":state.home.temperature,"humidity":state.home.moisture,"water":"freshwater lake","growth_active":true}),"Held suitable home conditions for detached growth only")
 var death:=1005
 advance_plants(growth,death-1)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).stage=="mature","No instant lifecycle")
 advance_plants(growth,death)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).stage=="dead","Natural in-game lifespan")
 advance_plants(growth,death+7)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).stage=="seed","Local seed delay")
 advance_plants(growth,death+14)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).stage=="seedling","No premature harvest")
 advance_plants(growth,death+97)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).stage=="mature" and growth.view(sources[asset].id).edible==0,"Existing maturity days")
 advance_plants(growth,death+98)
 for asset in FLOAT_RES:ck(growth.view(sources[asset].id).edible==1,"Existing finite daily biomass recovery")
 var bindings:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vegetation_motion_bindings.json"))
 var bounds:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/site_vegetation_bounds.json")).models
 for asset in FLOAT_RES:
  var binding:Dictionary=bindings[asset];var filename:="res://natural_assets/"+str(binding.pack)
  var pack=ResourceLoader.load(filename)
  ck(pack is PackedScene and FileAccess.get_sha256(filename)==bounds[asset].pack_sha256,"Exact existing original aquatic pack")
  if not pack is PackedScene:continue
  var model=pack.instantiate();var mesh:=mesh_named(model,asset+"_R1")
  ck(mesh!=null and mesh.get_aabb().size.y>0,"Actual original floating art R1")
  for stage in binding.states:ck(mesh_named(model,asset+"_"+stage)!=null,"Actual lifecycle model")
  model.free()
 print("FLOATING7_QA checks=",checks," failures=",failures," old_rows=",prior_rows," rendered=",rendered," stock=",s.production.inventory_snapshot())
 s.close_site_clearance();quit(1 if failures else 0)
