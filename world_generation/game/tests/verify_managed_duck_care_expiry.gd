extends "res://game/tests/verify_stone_age_bootstrap.gd"
func run()->void:
 var w=World.new();ck(w.new_world(1234567,8),"Actual generated world")
 var e=Ecology.new();var p=Plants.new(w.world_seed);var s=Session.new()
 ck(e.initialize(w,p) and s.configure(w) and s.ensure_gathering(e),"Independent empty stock")
 var source:Dictionary=plant_at(w,121394857,128799186,"PLT-000185")
 var shore:Array=[.606538434215469,-.329926230908300]
 ck(not source.is_empty(),"Actual finite shore source")
 if source.is_empty():quit(1);return
 var g:Dictionary=s.gather_plant(e,source,"edible",shore[0],shore[1])
 ck(g.ok and g.resource_id=="duckweed_biomass" and g.units==10,"Actual acquired stock")
 var site:Array=[]
 for i in range(16):
  var point:Array=w.geodesic(shore[0],shore[1],2048*sin(i*TAU/16),2048*cos(i*TAU/16))
  if e._hand_feed_route(point[0],point[1],point[0],point[1],0) and not e.plant_locations.values().any(func(x):return e._tile_key(x.lat,x.lon)==e._tile_key(point[0],point[1])):
   site=point;break
 ck(not site.is_empty(),"Actual dry care site separate from gathered shore")
 if site.is_empty():quit(1);return
 var ids:Array=e.admit_managed("qa:expiry_local","PAN-000007",site[0],site[1],1,0)
 ck(ids.size()==1,"Explicit managed adapter fixture")
 if ids.size()!=1:quit(1);return
 var id:String=ids[0];var a:Dictionary=e.entities[id]
 ck(int(a.hunger)<320,"Actual seeded not-yet-hungry actor")
 var r:Dictionary=s.feed_managed_animal(e,id,site[0],site[1])
 ck(r.ok and s.production.available("duckweed_biomass")==9,"Serving offered without instant consumption")
 if not r.ok:quit(1);return
 # Only the simulation's ordinary detailed movement can take the duck
 # away. No position override and no hunger or health injection.
 var d:float=0.0
 while e.tick<256 and d<=Ecology.HAND_FEED_LOCAL:
  e.advance_to(e.tick+1,128)
  d=w.distance_m(a.lat,a.lon,site[0],site[1])
 ck(d>Ecology.HAND_FEED_LOCAL and a.hunger<320 and e.hand_feed_active.has(id),"Actual elapsed spatial movement leaves serving behind")
 print("MANAGED_DUCK_EXPIRY_SITE distance=",d," tick=",e.tick," hunger=",a.hunger," patch_plants=",e.patches[a.tile].plant_ids.size())
 day_to(e,s,1)
 var final:Dictionary=e.hand_feed_receipts[r.receipt_id]
 ck(final.state=="expired" and int(final.resolved_tick)==Ecology.DAY_TICKS and e.hand_feed_active.is_empty() and s.production.available("duckweed_biomass")==9,"Unconsumed site parcel expires at actual completed game-day boundary, no refund")
 var state:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(s.snapshot(e),"",true,true)))
 ck(not state.is_empty() and state.ecology.hand_feed_receipts[r.receipt_id].state=="expired" and s.production.audit().valid,"Expired receipt restore and conservation")
 print("MANAGED_DUCK_CARE_EXPIRY checks=",checks," failures=",failures," state=",final)
 s.close_site_clearance();quit(1 if failures else 0)
