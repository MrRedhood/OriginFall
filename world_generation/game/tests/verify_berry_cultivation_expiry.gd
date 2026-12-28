extends "res://tests/verify_cultivation.gd"
func run()->void:
 var w:=World.new();ck(w.new_world(SEED,World.FLORA_CURRENT),"Actual seeded world")
 var s:=Session.new();var e:=Ecology.new()
 ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual owners")
 var p:=point(w,45429358,21792888);var view=w.render_snapshot();view.set_anchor(p[0],p[1])
 var source:Dictionary={}
 for z in range(-1,1):
  for x in range(-1,1):
   for row in view.natural_instances(Vector2i(x,z),180):
    if row.id=="PLANT:1234567:45429358:21792888":source=row
 ck(not source.is_empty() and source.asset=="PLT-000008" and s.gather_plant(e,source,"edible",source.lat,source.lon).ok,"Actual finite raw fruit stock")
 if source.is_empty():quit(1);return
 var site:Array=w.geodesic(source.lat,source.lon,8,0)
 ck(advance(e,s,105) and s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000008"},site[0],site[1],105).ok,"Actual crop sowing")
 ck(advance(e,s,234) and s.cultivation.view(site[0],site[1],234).plots[0].state=="ready","Last actual harvest window day ready")
 ck(advance(e,s,235) and s.cultivation.view(site[0],site[1],235).plots[0].state=="expired","Actual next day crop expired")
 ck(not s.command_cultivation(e,{"api":1,"action":"harvest_plot","id":"PLOT-00001"},site[0],site[1],235).ok and s.production.available("wild_strawberry")==9 and s.production.audit().valid,"No expired crop inventory grant")
 var d=s.snapshot(e)
 var r=s.load_snapshot(JSON.parse_string(JSON.stringify(d,"",true,true)))
 ck(not r.is_empty() and s.cultivation.view(site[0],site[1],235).plots[0].state=="expired" and s.production.available("wild_strawberry")==9,"Expiry preserved across actual mixed save restore")
 s.close_site_clearance();print("BERRY_CULTIVATION_EXPIRY checks=",checks," failures=",failures);quit(1 if failures else 0)
