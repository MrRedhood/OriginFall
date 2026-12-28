extends "res://game/tests/verify_rainwater_bootstrap.gd"
const CULT=preload("res://game/scripts/cultivation.gd")
const Preview=preload("res://planet_preview.gd")
const Living=preload("res://game/scripts/living_world.gd")
const FarmPanel=preload("res://game/scripts/cultivation_panel.gd")
func remove_save(path:String)->void:
 for p in [path,path+".prev",path+".tmp",path+".prev.tmp"]:
  if FileAccess.file_exists(p):DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
func run()->void:
 var w=World.new();ck(w.new_world(1234567,World.FLORA_CURRENT),"Real seeded terrain")
 var p=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,p),"Actual ecology")
 var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e) and s.production.inventory_snapshot().is_empty(),"Actual empty independent inventory")
 harvest_rivers(w,s)
 for id in NEED:ck(s.production.available(id)>=NEED[id],"Genuine finite river materials "+id)
 var oak:=plant_at(w,45429356,21792871,"PLT-000026")
 ck(not oak.is_empty() and e.register_plant(oak,true),"Actual local oak source")
 if oak.is_empty():quit(1);return
 var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
 ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.production.available("oak_branch")>=4,"Actual finite oak branch stock")
 var first:=plant_at(w,30506885,161571591,"PLT-000171")
 ck(not first.is_empty(),"Actual seeded reed source")
 if first.is_empty():quit(1);return
 for item in reeds_near(w,first):
  if s.production.available("common_reed_fiber")>=2 and s.production.available("common_reed_culm")>=10:break
  if not e.register_plant(item,true):continue
  var res:="common_reed_fiber" if s.production.available("common_reed_fiber")<2 else "common_reed_culm"
  var d:Dictionary=s.loose._branch_definition(item.id,res,e.plant_locations)
  s.gather_loose(d.id,item.lat,item.lon,0)
 ck(s.production.available("common_reed_fiber")>=2 and s.production.available("common_reed_culm")>=10,"Actual finite reed materials")
 var source:=plant_at(w,45429358,21792888,"PLT-000008")
 ck(not source.is_empty() and s.gather_plant(e,source,"edible",source.lat,source.lon).ok and s.production.available("wild_strawberry")==10,"Actual finite raw seed-bearing strawberry")
 var hearth_site:=vacant(w,s,oak,"BLD-000031",0)
 ck(not hearth_site.is_empty(),"Actual cleared hearth location")
 if hearth_site.is_empty():quit(1);return
 var place:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000031","lat":hearth_site.lat,"lon":hearth_site.lon,"accept_conditional":true},0)
 ck(place.ok,"Ordinary hearth placement")
 if not place.ok:print(place);quit(1);return
 var hearth:String=place.instance.id;ck(s.command({"api":1,"action":"set_crew","instance_id":hearth,"workers":2},0).ok,"Ordinary manual labor")
 day_to(e,s,3)
 ck(s.construction.get_instance(hearth).status=="complete","Actual elapsed hearth stages")
 var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":hearth,"recipe_id":"reed_thatch_handbundle","workers":2},3)
 ck(job.ok and s.production.available("common_reed_thatch")==0,"Ordinary recipe, no instant output")
 if not job.ok:quit(1);return
 day_to(e,s,4)
 ck(s.production.available("common_reed_thatch")==10 and s.production.audit().valid,"Exact real elapsed thatch processing")
 var cell:=106070;var plot:Array=w.center(Vector2i(cell%World.WIDTH,cell/World.WIDTH))
 var basin_site:Array=w.geodesic(plot[0],plot[1],16.0,0.0)
 ck(s.cultivation._berry_site("PLT-000008",plot[0],plot[1],67).is_empty() and not s.cultivation._natural_obstruction(plot[0],plot[1]),"Actual clear future crop point")
 place=s.command({"api":1,"action":"place","definition_id":Water.BASIN_TYPE,"lat":basin_site[0],"lon":basin_site[1],"accept_conditional":true},4)
 ck(place.ok,"Actual nearby catchment from genuine gathered and processed stock")
 if not place.ok:print(place);quit(1);return
 var basin:String=place.instance.id
 ck(s.command({"api":1,"action":"set_crew","instance_id":basin,"workers":2},4).ok,"Actual catchment manual labor")
 day_to(e,s,7)
 ck(s.construction.get_instance(basin).status=="complete" and s.water_service.basins.has(basin) and s.production.available("rainwater")==0,"Completed catchment, no free inventory water")
 day_to(e,s,67)
 var crop:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000008"},plot[0],plot[1],67)
 ck(crop.ok and s.production.available("wild_strawberry")==9,"Actual owned crop sowing at suitable date")
 if not crop.ok:print(crop);quit(1);return
 var plot_id:String=crop.id
 # A second real moisture-limited plot in a distant eligible region tests
 # local provenance rather than relying only on the actor-distance gate.
 var remote_cell:=108074;var remote_plot:Array=w.center(Vector2i(remote_cell%World.WIDTH,remote_cell/World.WIDTH))
 ck(s.cultivation._berry_site("PLT-000008",remote_plot[0],remote_plot[1],67).is_empty() and not s.cultivation._natural_obstruction(remote_plot[0],remote_plot[1]),"Actual remote eligible plot")
 var remote:Dictionary=s.command_cultivation(e,{"api":1,"action":"plant_crop","asset":"PLT-000008"},remote_plot[0],remote_plot[1],67)
 ck(remote.ok and s.production.available("wild_strawberry")==8,"Second real owned propagation")
 if not remote.ok:quit(1);return
 day_to(e,s,83)
 var before_growth:int=s.cultivation.rows[plot_id].growth_days
 var ch:Dictionary=w.sample(plot[0],plot[1],180+84).climate
 var spec:Dictionary=s.cultivation.BERRY_CROPS["PLT-000008"]
 ck(before_growth==16 and not s.cultivation._growing_weather(spec,ch) and s.cultivation._growing_weather(spec,ch,true),"Actual day 84 moisture-only growth limitation")
 ck(s.water_service._local_land_route(basin_site,plot,83),"Actual nearby dry-land route 16m")
 ck(not s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":plot_id},plot[0],plot[1],83).ok and s.production.available("rainwater")==0,"No owned water, no benefit")
 var basin_stock:int=s.water_service.basins[basin].remaining
 ck(basin_stock>0 and s.water_service.basins[basin].captured>0,"Actual completed nearby basin captured rain")
 var collection:Dictionary=s.command_local_water({"api":1,"action":"collect_rainwater","instance_id":basin},basin_site[0],basin_site[1],83)
 ck(collection.ok and collection.units>=2 and s.production.available("rainwater")==collection.units and s.production.available("potable_water")==0,"Actual local non-potable basin stock collection")
 if not collection.ok or collection.units<2:print(collection);quit(1);return
 var owned:int=collection.units
 var remote_weather:Dictionary=w.sample(remote_plot[0],remote_plot[1],180+84).climate
 ck(not s.cultivation._growing_weather(spec,remote_weather) and s.cultivation._growing_weather(spec,remote_weather,true),"Actual distant plot also moisture-limited")
 var far_water:Dictionary=s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":remote.id},remote_plot[0],remote_plot[1],83)
 ck(not far_water.ok and far_water.reason.contains("nearby") and s.production.available("rainwater")==owned,"Owned basin stock cannot invent distant local water provenance")
 for receipt in s.production.snapshot().external:
  ck(str(receipt).begins_with("gather:") or str(receipt).begins_with("loose:") or str(receipt).begins_with("utility:rain:"),"Actual source receipt chain; no fixture credit")
 var unwatered=s.snapshot(e)
 ck(unwatered.cultivation.schema==CULT.MULTI_SCHEMA,"Original non-irrigated berry schema unchanged")
 var control=Session.new();ck(control.configure(w),"Actual unwatered paired owner")
 var prior:Dictionary=control.load_snapshot(JSON.parse_string(JSON.stringify(unwatered,"",true,true)))
 ck(not prior.is_empty(),"Exact genuine unwatered control state")
 if prior.is_empty():quit(1);return
 var q:Dictionary=s.cultivation.irrigation_quote(plot_id,plot[0],plot[1],83)
 ck(q.ok and q.benefit_day==84 and q.units==1 and q.collection_id==collection.request_id,"Actual one defined conditional growth day quoted")
 var preview:=Preview.new();preview.world=w;preview.workshop=s;preview.living=Living.new();preview.add_child(preview.living);preview.living.world=w;preview.living.ecology=e;preview.living.plants=e.plants;preview.living.ready_for_life=true
 w.set_anchor(plot[0],plot[1]);preview.target=Vector3.ZERO
 var panel:=FarmPanel.new();root.add_child(panel);panel.bind(preview._cultivation_view,preview._workshop_command)
 ck(panel.irrigation_button.visible and not panel.irrigation_button.disabled and panel.current_rows[0].id==plot_id,"Actual selected plot irrigation UI")
 preview.target=Vector3(500,0,0)
 ck(not preview._workshop_command({"api":1,"action":"irrigate_crop","id":plot_id,"lat":plot[0],"lon":plot[1],"units":999}).ok and s.production.available("rainwater")==owned,"Forged remote actor cannot debit water")
 preview.target=Vector3.ZERO
 panel.irrigation_button.pressed.emit()
 ck(s.production.available("rainwater")==owned-1 and s.production.audit().valid and panel.irrigation_button.disabled and panel.details.text.contains("Already watered"),"Actual UI debits exactly one owned raw unit; duplicate action disabled")
 ck(s.cultivation.rows[plot_id].growth_days==before_growth,"Watering is not instant growth")
 ck(not preview._workshop_command({"api":1,"action":"irrigate_crop","id":plot_id,"resource_id":"potable_water","units":99}).ok and s.production.available("rainwater")==owned-1,"Replay cannot debit again or substitute stock")
 var key:String=s.cultivation._water_key(plot_id,84);var debit:String=s.cultivation._water_debit(plot_id,84)
 ck(s.production.reservation(debit).requirements=={"rainwater":1} and s.production.reservation(debit).hour==83*24 and s.production.reservation(debit).status=="consumed","Exact consumed ledger receipt")
 var save:="user://hand_irrigation_qa.json";remove_save(save)
 ck(s.save(e,save,{"lat":plot[0],"lon":plot[1],"zoom":150}),"Actual pending watering disk save")
 var raw=s.snapshot(e)
 ck(raw.cultivation.schema==CULT.IRRIGATION_SCHEMA and raw.cultivation.irrigation.has(key),"Explicit versioned pending water witness")
 var fake:Dictionary=raw.duplicate(true);fake.cultivation.irrigation.erase(key)
 ck(s.load_snapshot(fake).is_empty(),"Orphan consumed water debit cannot be hidden")
 fake=raw.duplicate(true);fake.cultivation.irrigation[key].actor_lat_bits=s.water_service._hex(0.0);fake.cultivation.irrigation[key].actor_lon_bits=s.water_service._hex(0.0)
 ck(s.load_snapshot(fake).is_empty(),"Forged distant watering actor rejected")
 fake=raw.duplicate(true);fake.cultivation.irrigation[key].benefit_day=85
 ck(s.load_snapshot(fake).is_empty(),"Forged extra/different benefit day rejected")
 fake=raw.duplicate(true);fake.cultivation.irrigation[key].collection_id="manual:99999"
 ck(s.load_snapshot(fake).is_empty(),"Forged nonexistent local collection provenance rejected")
 var restore:Dictionary=s.restore_file(save)
 ck(not restore.is_empty() and s.cultivation.snapshot()==raw.cultivation and s.production.available("rainwater")==owned-1,"Pending water, exact receipt and owned stock restore")
 if not restore.is_empty() and s.cultivation.snapshot()!=raw.cultivation:print("IRRIGATION_ROUNDTRIP before=",raw.cultivation," after=",s.cultivation.snapshot())
 if restore.is_empty():quit(1);return
 e=restore.ecology;preview.living.ecology=e;preview.living.plants=e.plants
 ck(not s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":plot_id},plot[0],plot[1],83).ok,"Post-restore duplicate rejected")
 day_to(e,s,84);day_to(prior.ecology,control,84)
 ck(s.cultivation.rows[plot_id].growth_days==before_growth+1 and control.cultivation.rows[plot_id].growth_days==before_growth,"Real paired day receives exactly one extra suitable growth day")
 ck(s.production.available("rainwater")==owned-1 and control.production.available("rainwater")==owned,"Paired finite water debit")
 day_to(e,s,85);day_to(prior.ecology,control,85)
 ck(s.cultivation.rows[plot_id].growth_days-control.cultivation.rows[plot_id].growth_days==1 and s.production.available("rainwater")==owned-1,"No automatic carryover benefit or daily debit")
 var naturally_moist:=-1
 for next in range(86,103):
  var f:Dictionary=w.sample(plot[0],plot[1],180+next).climate
  if s.cultivation._growing_weather(spec,f):naturally_moist=next-1;break
 ck(naturally_moist>=85,"Actual naturally moist forecast exists")
 if naturally_moist>=85:
  day_to(e,s,naturally_moist)
  ck(not s.command_cultivation(e,{"api":1,"action":"irrigate_crop","id":plot_id},plot[0],plot[1],naturally_moist).ok and s.production.available("rainwater")==owned-1,"Naturally moist day never wastes water")
 var winter_denials:=0
 for d in range(365):
  var f:Dictionary=w.sample(plot[0],plot[1],180+d).climate
  if f.freeze or int(f.season_slot)==3 or f.storm:
   ck(not s.cultivation._growing_weather(spec,f,true),"Actual frost/winter/storm cannot be overridden by watering")
   winter_denials+=1
 ck(winter_denials>0,"Nonempty actual blocked season samples")
 ck(s.save(e,save,{"lat":plot[0],"lon":plot[1],"zoom":150}) and s.production.audit().valid and s.water_service.summary().conserved,"Actual progressed irrigation saves and conserved basin")
 restore=s.restore_file(save)
 ck(not restore.is_empty() and s.production.available("rainwater")==owned-1 and s.cultivation.irrigation_receipts.size()==1,"Post-benefit history and stock restore")
 panel.queue_free();preview.free();s.close_site_clearance();control.close_site_clearance()
 print("HAND_IRRIGATION_QA checks=",checks," failures=",failures," actual_basin_stock=",basin_stock," collected=",owned," actual_day=84 moisture=",ch.humidity," before_growth=",before_growth," winter_denials=",winter_denials)
 quit(1 if failures else 0)
