extends "res://game/tests/verify_city_crop_farms.gd"
const VWorld=preload("res://game/scripts/virtual_world.gd")
const Sites=preload("res://game/scripts/wild_seed_sites.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
const Culture=preload("res://game/scripts/cultivation.gd")
const Orchards=preload("res://game/scripts/city_orchards.gd")
const Canopy=preload("res://game/scripts/city_orchard_visuals.gd")
const Projector=preload("res://game/scripts/cultivation_projection.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
class OrchardWorld extends FieldWorld:
 var environment_revision:=1
 func flora_revision()->int:return 14
 func valid_location(lat:float,lon:float)->bool:
  var p:Array=global_meters(lat,lon);return is_finite(lat) and is_finite(lon) and p[0]>=0 and p[1]>=0 and p[0]<side_length_m and p[1]<side_length_m
 func sample_base(lat:float,lon:float,_day:int)->Dictionary:
  var x:float=global_meters(lat,lon)[0]
  return {"height":10.0,"water":"none","ocean":0,"biome":2 if x<750190 else 5 if x<750240 else 1,"freshwater_distance_m":80.0,"temp":23.0,"moisture":.56}
 func sample(lat:float,lon:float,day:int)->Dictionary:
  var b:=sample_base(lat,lon,day);b.merge({"soil_fertility":.64,"soil_moisture":.56,"salinity":"none","climate":{"temperature_c":23.0}})
  return b
 func render_snapshot():return self
 func set_anchor(lat:float,lon:float)->void:anchor_lat=lat;anchor_lon=lon
 func natural_instances(_chunk:Vector2i,_day:int)->Array:return []
class EcFixture:
 var world
 func _init(w)->void:world=w
func _orchard_day(owner,culture,day:int)->bool:
 if not advance(owner,day,1000,true):return false
 for i in 32:
  if culture.advance_budget(day,3).complete:return true
 return false
func run()->void:
 catalog=Catalog.new()
 var old:=VWorld.new();var w:=VWorld.new();var repeat:=VWorld.new()
 if not catalog.valid or not old.configure_virtual(20261230,Coordinates.SIDE_M,0,13) or not w.configure_virtual(20261230,Coordinates.SIDE_M,0,14) or not repeat.configure_virtual(20261230,Coordinates.SIDE_M,0,14):
  check(false,"Actual V2 orchard14 world and production catalog");quit(1);return
 check(World.flora_contract(13)=="7f8219a409f960cbc97d2cee8cf75e38fc588a1e2d791f65cbd9cd15fe5c95a4" and World.flora_contract(14)!=World.flora_contract(13),"Exact prior generation fingerprint")
 check(not VWorld.new().configure_virtual(1,Coordinates.LEGACY_SIDE_M,0,14) and not World.new().new_world(1,14),"New orchard cohort V2 only")
 var found:Dictionary={};var previous:=0;var added:=0;var misses:=0;var preserved:=true;var canonical:=true
 for z in 110:
  for x in 110:
   var pt:Array=w.from_global_meters(1016.0+x*13600+32*(z%7),1016.0+z*13600+32*(x%5))
   var id:=Sites.cell_id(w,pt[0],pt[1]);var a:=Sites.definition(old,id);var b:=Sites.definition(w,id)
   if not a.is_empty():
    previous+=1
    if a!=b:preserved=false
   elif not b.is_empty():
    added+=1
    if b!=Sites.definition(repeat,id) or not b.evidence.contains(Sites.ORCHARD14_POLICY) or b.capacity<1 or b.capacity>4 or b.interval!=0 or b.rate!=0 or b.resource_id not in Sites._orchard14_options(w.sample_base(b.lat,b.lon,180)):canonical=false
    if not found.has(b.resource_id) and Sites.accessible(w,b.lat,b.lon,0):found[b.resource_id]=b
   else:misses+=1
 check(preserved and previous>1000,"All actual prior positive seed cache IDs exact")
 check(canonical and added>60 and found.size()==Orchards.SPECIES14.size(),"All nine exact new orchard propagules discovered")
 print("ORCHARD14_SOURCES previous=",previous," new=",added," misses=",misses," species=",found.size())
 if found.size()!=9:quit(1);return
 var s:=Session.new();var wildlife:=Ecology.new()
 if not s.configure(w) or not wildlife.initialize(w,Plants.new(w.world_seed),null,false) or not s.ensure_gathering(wildlife):
  check(false,"Actual V2 session and ecology");quit(1);return
 check(s.production.inventory_snapshot().is_empty(),"No seed or fruit stock before actual collection")
 for a in Orchards.SPECIES14:
  var d:Array=Orchards.SPECIES14[a];var q:Dictionary=found[d[0]]
  var received:=s.gather_loose(q.id,q.lat,q.lon,0)
  check(received.ok and received.resource_id==d[0] and received.units==q.capacity and s.production.available(d[0])==q.capacity,"Actual finite exact orchard propagule "+str(d[0]))
  check(not s.gather_loose(q.id,q.lat,q.lon,0).ok,"No duplicate orchard propagule "+str(d[0]))
  check(not s.command_cultivation(wildlife,{"api":1,"action":"plant_crop","asset":a},q.lat,q.lon,0).ok,"Real Stone Age session refuses unresearched orchard "+a)
 var original:=s.snapshot(wildlife);var anchor:Dictionary=found["avocado_seed"];var regions:=Regions.new();regions.configure(w.world_seed)
 var pt:Array=w.global_meters(anchor.lat,anchor.lon)
 original.view={"lat":anchor.lat,"lon":anchor.lon,"zoom":100.0,"render_window_km":12,"virtual_position":Coordinates.from_meters(pt[0],pt[1],w.side_length_m),"virtual_region_state":regions.snapshot()}
 var restored:=s.load_snapshot(JSON.parse_string(JSON.stringify(original,"",true,true)))
 check(not restored.is_empty() and s.production.audit().valid,"Actual revision14 source receipts survive full independent session restore")
 if restored.is_empty():quit(1);return
 for key in found:
  var q:Dictionary=found[key]
  check(s.production.available(key)==q.capacity and s.loose.sites[q.id].remaining==0,"Exact depleted finite cache after load "+key)
 # Actual generated terrain/site proof: explicit authorized-owner test
 # token is not a session purchase. The normal session must still reject a
 # snapshot which attempts to smuggle that owner-only tree past research.
 var actual_tree:=""
 for a in ["PLT-000206","CRP-000183","PLT-000132","PLT-000133"]:
  var d:Array=Orchards.SPECIES14[a];var source:Dictionary=found[d[0]]
  for distance in [0.0,12.0,24.0,48.0,72.0,96.0]:
   if not actual_tree.is_empty():break
   for angle in range(8):
    var point:Array=w.geodesic(source.lat,source.lon,float(distance)*cos(float(angle)*TAU/8),float(distance)*sin(float(angle)*TAU/8))
    var quote:String=s.cultivation.orchards._site(a,point[0],point[1],0)
    if not quote.is_empty() or not s.cultivation._orchard_clear(point[0],point[1],float(d[6]),0):continue
    var planted:Dictionary=s.cultivation.plant_crop(a,point[0],point[1],0,restored.ecology,"Neolithic",["research.agriculture_basic"])
    if planted.ok:actual_tree=planted.id;break
  if not actual_tree.is_empty():break
 check(not actual_tree.is_empty(),"Real geometric compatible dry orchard site and finite owner planting")
 if actual_tree.is_empty():quit(1);return
 var unauthorized:=s.snapshot(restored.ecology);unauthorized.view=original.view
 check(s.load_snapshot(JSON.parse_string(JSON.stringify(unauthorized,"",true,true))).is_empty(),"Full normal session rejects orchard without actual purchased research")
 # Controlled sterile, climate-stable site fixture for long-duration actual
 # Cultivation and shared construction/production owner replay. The input
 # units match measured previous actual source collections.
 def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
 var ground:=OrchardWorld.new();var p:=Production.new(catalog);var day:=240
 check(prod_advance(p,day*24,10000),"Exact starting construction/stock boundary")
 var c=make(ground,p,day,2);var culture:=Culture.new(ground,p,c);var eco:=EcFixture.new(ground)
 check(culture.valid and culture.orchards.valid,"Actual shared cultivation and orchard owner")
 var auth:Array=["wood.basic","research.agriculture_basic"]
 var trees:Dictionary={};var index:=0
 for a in Orchards.SPECIES14:
  var d:Array=Orchards.SPECIES14[a];var qty:int=found[d[0]].capacity;var loc:Array=ground.from_global_meters(750100+25*index,751000);index+=1
  check(p.credit_external(str(d[0]),qty,"fixture:orchard:propagule:"+str(d[0])),"Exact measured finite propagule fixture "+str(d[0]))
  check(not culture.plant_crop(a,loc[0],loc[1],day,eco,"Stone Age",auth).ok and not culture.plant_crop(a,loc[0],loc[1],day,eco,"Neolithic",[]).ok,"Orchard era and research required")
  var q:=culture.plant_crop(a,loc[0],loc[1],day,eco,"Neolithic",auth)
  if not q.ok:check(false,"Actual tree planting "+a+" "+str(q));quit(1);return
  trees[a]=q.id
  check(p.available(d[0])==qty-1 and p.available(d[1])==0,"Owned propagule debited; no premature fruit "+a)
  check(not culture.harvest(q.id,loc[0],loc[1],day).ok and culture.obstruction(loc[0],loc[1],.1,day)==q.id,"Juvenile immaturity and persistent occupation")
  check(not culture.plant_crop(a,loc[0],loc[1],day,eco,"Neolithic",auth).ok,"No duplicate occupied tree plot")
 var start:=day
 var projector:=Projector.new();root.add_child(projector)
 var prev_day:int=day
 var saved_mid:=false
 var complete:=false
 while day<start+10000:
  day+=1
  if not _orchard_day(c,culture,day):check(false,"Bounded orchard calendar");quit(1);return
  if day==start+100:
   var peer:=Culture.new(ground,p,c)
   var loaded:=peer.restore(JSON.parse_string(JSON.stringify(culture.snapshot(),"",true,true)),day,p.snapshot())
   if not loaded:check(false,"Mid-juvenile restore denied");quit(1);return
   check(JSON.stringify(peer.snapshot(),"",true,true)==JSON.stringify(culture.snapshot(),"",true,true),"Mid-juvenile exact combined cultivation save")
   culture=peer;saved_mid=true
   var first:Dictionary=culture.orchards.rows[trees["PLT-000116"]]
   var view:=culture.view(first.lat,first.lon,day,"Neolithic",auth)
   projector.refresh(ground,view.plots,day,Callable())
   check(projector.visible_plots.has(first.id),"Actual juvenile orchard canopy projected")
   var mesh:Mesh=projector.visible_plots[first.id].get_node("SpeciesArt").mesh
   check(mesh!=null and mesh.get_faces().size()/3<=200,"Bounded representative juvenile canopy")
  complete=true
  for a in trees:
   var id:String=trees[a];var row:Dictionary=culture.orchards.rows[id];var d:Array=Orchards.SPECIES14[a]
   if row.harvests.size()<2:
    complete=false
    if culture.orchards._ready(row,day,culture.orchards._weather_cache.get(id,culture.orchards._base(row.lat,row.lon))):
     var h:=culture.harvest(id,row.lat,row.lon,day)
     check(h.ok and h.resource_id==d[1] and h.units==Orchards.harvest_units(a) and int(row.mature_day)-start>=int(d[3]),"Actual mature seasonal fruit receipt "+a+" year "+str(Calendar.date(day).year))
     check(not culture.harvest(id,row.lat,row.lon,day).ok and culture.obstruction(row.lat,row.lon,.1,day)==id,"No duplicate same-year crop; living tree remains")
     if a=="PLT-000116" and row.harvests.size()==1:
      var view:=culture.view(row.lat,row.lon,day,"Neolithic",auth)
      projector.refresh(ground,view.plots,day,Callable())
      check(projector.visible_plots.has(id) and projector.visible_plots[id].get_node("SpeciesArt").mesh!=null,"Harvested mature tree still rendered")
  if complete:break
 check(saved_mid and complete,"All nine trees survive their genuine juvenile periods and two distinct seasonal harvests")
 if not complete:quit(1);return
 var ids:Array=culture.orchard_external_ids();var total:=0
 for a in trees:
  var d:Array=Orchards.SPECIES14[a];var row:Dictionary=culture.orchards.rows[trees[a]]
  check(row.harvests.size()==2 and row.harvests[1].year>row.harvests[0].year and p.available(d[1])==2*Orchards.harvest_units(a),"Persistent two-year exact raw output units "+a)
  total+=p.available(d[1])
  var proxy:=Canopy.mesh(a)
  check(proxy!=null and proxy.get_faces().size()/3<=200,"Exact species bounded canopy proxy "+a)
 check(ids.size()==18 and culture.orchard_reservation_ids().size()==9 and p.audit().valid,"Exactly 18 harvest receipts, nine consumed tree propagules")
 var raw:=culture.snapshot();var peer:=Culture.new(ground,p,c)
 var save_text:=JSON.stringify(raw,"",true,true);var begin:=Time.get_ticks_msec()
 check(peer.restore(JSON.parse_string(save_text),day,p.snapshot()) and peer.snapshot()==raw,"Full repeated mature orchard save/restore")
 print("ORCHARD14_PERSIST bytes=",save_text.to_utf8_buffer().size()," reload_ms=",Time.get_ticks_msec()-begin)
 var forged:=raw.duplicate(true);forged.orchards.rows[trees["PLT-000116"]].lat_bits="000000000000zzzz"
 check(not peer.restore(forged,day,p.snapshot()),"Malformed exact position bits refused")
 forged=raw.duplicate(true);forged.orchards.rows[trees["PLT-000116"]].fruit_days=999
 check(not peer.restore(forged,day,p.snapshot()),"Forged fruit maturity refused")
 forged=raw.duplicate(true);forged.orchards.rows[trees["PLT-000116"]].harvests[1].year=forged.orchards.rows[trees["PLT-000116"]].harvests[0].year
 check(not peer.restore(forged,day,p.snapshot()),"Forged duplicate calendar-year harvest refused")
 var missing:=p.snapshot();missing.external.erase(ids[0])
 check(not peer.restore(raw,day,missing) and not peer.restore({},day,p.snapshot()),"Missing receipt or omitted orchard state rejected")
 # Actual post-harvest ration boundary: only seven explicit ripe fruits
 # are ready food, never pits, planting seeds, lemon or lime ingredients.
 var camp:=Camp.new();camp.populate(0,0);c.assign_camp(camp.point)
 var life:=Survival.new(ground,p,c,camp)
 check(life.restore({},day,p.snapshot()),"Actual survival owner attaches at completed fixture day")
 for a in Orchards.SPECIES14:
  var d:Array=Orchards.SPECIES14[a]
  check(d[0] not in life._food_ids,"No orchard propagule accepted as food "+d[0])
  check((d[1] in life._food_ids)==(d[1] in Survival.RAW_ORCHARD14),"Exact ripe-fruit versus ingredient ration policy "+d[1])
 check(p.credit_external("rainwater",30,"fixture:orchard:ration_water"),"Finite water ration fixture")
 check(advance(c,day+1,1000,true),"Next actual survival boundary")
 var ration:=life.advance_day(day+1)
 check(ration.ok and ration.food==30 and ration.water==30 and p.audit().valid,"Actual harvested fruit consumed through shared citizen ration ledger")
 projector.queue_free();await process_frame
 print("ORCHARD14_QA checks=",tested," failures=",failed," harvests=",ids.size()," total_fruit=",total," simulated_day=",day)
 quit(1 if failed else 0)
