extends "res://game/tests/verify_real_gather_feedback.gd"
const W=preload("res://planet_world.gd")
const SEED=1234567
const ROW=95296658
const COL=106690281
const ASSET="PLT-000008"
const SOURCE="PLANT:1234567:95296658:106690281"
func advance_actual(scene,day:int)->bool:
 var e=scene.living.ecology;var s=scene.workshop
 while int(e.tick)/21600<day or e.fast_day>0:
  var current:int=int(e.tick)/21600
  var next:=mini(day,current+1)
  while not s.synchronized(current):
   var a:Dictionary=s.advance(current,1000)
   if not a.ok:return false
  while int(e.tick)/21600<next or e.fast_day>0:
   var a:Dictionary=e.advance_days(next,20000)
   if int(a.work)==0:return false
  while not s.synchronized(next):
   var a:Dictionary=s.advance(next,1000)
   if not a.ok:return false
  if next%10==0:await process_frame
 return true
func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate();scene.set_requested_world(SEED,false);root.add_child(scene)
 ck(await boundary(scene),"Actual loaded generated world and owner");print("BERRY_UI loaded world")
 if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
 scene.living.game_speed=0
 var w=scene.world;var step:float=16.0/w.RADIUS_M
 var center:float=-PI/2+(ROW+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
 var lat:float=-PI/2+(ROW+.15+.7*w.plant_noise(ROW,COL,0,31))*step;var lon:float=(COL+.15+.7*w.plant_noise(ROW,COL,0,32))*TAU/columns-PI
 scene._jump(lat,lon);scene.zoom=35.0;scene._update_camera();await process_frame
 ck(await boundary(scene),"Actual source focus")
 var selected:Dictionary={};var deadline:=Time.get_ticks_msec()+120000
 while Time.get_ticks_msec()<deadline:
  var row:Dictionary=scene._natural_candidate(SOURCE)
  if not row.is_empty() and row.asset==ASSET:
   var meshes:=0
   for c in scene._inspect_candidates():
    if c.id!=SOURCE:continue
    meshes+=1
    var p:Vector3=c.transform*c.bounds.get_center()
    if scene.camera.is_position_behind(p):continue
    var screen:Vector2=scene.camera.unproject_position(p)
    if root.get_visible_rect().has_point(screen) and scene.inspect_screen(screen).get("instance_id","")==SOURCE:selected={"row":row,"screen":screen};break
   if meshes>0:
    if selected.is_empty():selected={"row":row}
    break
  await create_timer(.2).timeout
 ck(not selected.is_empty(),"Actual loaded natural strawberry mesh");print("BERRY_UI selected source")
 if selected.is_empty():scene.queue_free();quit(1);return
 var ray:bool=selected.has("screen")
 if ray:scene._tap_profile(selected.screen)
 else:select_streamed(scene,selected.row)
 var profile=scene.profile_panel;var action:=button_for(profile,"Collect Wild strawberry")
 ck(action!=null and profile.body.text.contains("Local Cultivation"),"Actual crop source profile and guide")
 if action==null:scene.queue_free();quit(1);return
 action.pressed.emit();ck(await wait_action(scene) and scene.workshop.production.available("wild_strawberry")==10,"Actual selected-source finite stock")
 var site:Array=w.geodesic(lat,lon,8,0)
 scene._jump(site[0],site[1]);await process_frame;ck(await boundary(scene),"Actual clear plot focus")
 scene.living.game_speed=0
 ck(scene._current_game_day()==0 and scene.workshop.cultivation._berry_site(ASSET,site[0],site[1],0).is_empty(),"Actual warm seeded sowing site day zero");print("BERRY_UI suitable day zero")
 scene._toggle_cultivation();var panel=scene.cultivation_panel
 var index:=-1
 for i in range(panel.crop_options.size()):
  if panel.crop_options[i].asset==ASSET:index=i
 ck(panel.visible and index>=0,"Actual player cultivation panel crop selector")
 if index<0:scene.queue_free();quit(1);return
 panel.crop_choices.select(index);panel.crop_choices.item_selected.emit(index)
 ck(not panel.plant_button.disabled,"Actual owned crop plant action")
 panel.plant_button.pressed.emit()
 ck(scene.workshop.cultivation.rows.size()==1 and scene.workshop.production.available("wild_strawberry")==9 and scene.workshop.production.audit().valid,"Actual menu spends one seed-bearing stock unit")
 var germ_day:=0
 while int(scene.workshop.cultivation.rows["PLOT-00001"].growth_days)<10 and germ_day<45:
  germ_day+=1
  if not await advance_actual(scene,germ_day):break
 ck(int(scene.workshop.cultivation.rows["PLOT-00001"].growth_days)==10,"Actual ten suitable growth days")
 print("BERRY_UI germination day=",germ_day)
 scene.cultivation_last_refresh=-1000;scene._refresh_cultivation_local(germ_day)
 var mesh_ok:=false
 deadline=Time.get_ticks_msec()+30000
 while Time.get_ticks_msec()<deadline:
  var node:Node3D=scene.cultivation_projection.visible_plots.get("PLOT-00001")
  if is_instance_valid(node):
   var art:=node.get_node("SpeciesArt") as MeshInstance3D
   var original:Mesh=scene._cultivation_species_mesh(ASSET,"seedling")
   if art.mesh!=null and art.mesh==original:mesh_ok=true;break
  await create_timer(.15).timeout
 ck(mesh_ok,"Actual original seedling art visible at growth boundary")
 panel.refresh()
 ck(panel.harvest_button.disabled and panel.current_rows[0].growth_days==10 and scene.workshop.production.available("wild_strawberry")==9,"Actual game-time growth in live crop picker; no instant harvest")
 print("BERRY_CULTIVATION_UI checks=",checks," failures=",failures," actual_ray=",ray," germination_day=",germ_day," stock=",scene.workshop.production.inventory_snapshot())
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
