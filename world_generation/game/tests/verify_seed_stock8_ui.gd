extends "res://game/tests/verify_berry_cultivation_ui.gd"
# Day-zero wet-season source is genuinely generated on seed 1234567.
const SEED_ROW=87689491
const SEED_COL=4028585
const SEED_ASSET="PLT-000042"
const SEED_SOURCE="PLANT:1234567:87689491:4028585"
func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate();scene.set_requested_world(SEED,false);root.add_child(scene)
 ck(await boundary(scene),"Actual loaded revision8 generated world")
 if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
 scene.living.game_speed=0
 var w=scene.world;var step:float=16.0/w.RADIUS_M
 var center:float=-PI/2+(SEED_ROW+.5)*step;var columns:=maxi(1,roundi(TAU*w.RADIUS_M*cos(center)/16.0))
 var lat:float=-PI/2+(SEED_ROW+.15+.7*w.plant_noise(SEED_ROW,SEED_COL,0,31))*step;var lon:float=(SEED_COL+.15+.7*w.plant_noise(SEED_ROW,SEED_COL,0,32))*TAU/columns-PI
 scene._jump(lat,lon);scene.zoom=35;scene._update_camera();await process_frame
 ck(await boundary(scene),"Actual warm seed source focus")
 var selected:Dictionary={};var deadline:=Time.get_ticks_msec()+120000
 while Time.get_ticks_msec()<deadline:
  var row:Dictionary=scene._natural_candidate(SEED_SOURCE)
  if not row.is_empty() and row.asset==SEED_ASSET:
   var meshes:=0
   for c in scene._inspect_candidates():
    if c.id!=SEED_SOURCE:continue
    meshes+=1
    var p:Vector3=c.transform*c.bounds.get_center()
    if scene.camera.is_position_behind(p):continue
    var screen:Vector2=scene.camera.unproject_position(p)
    if root.get_visible_rect().has_point(screen) and scene.inspect_screen(screen).get("instance_id","")==SEED_SOURCE:selected={"row":row,"screen":screen};break
   if meshes>0:
    if selected.is_empty():selected={"row":row}
    break
  await create_timer(.2).timeout
 ck(not selected.is_empty(),"Actual instantiated mature nettle source")
 if selected.is_empty():scene.queue_free();quit(1);return
 var ray:bool=selected.has("screen")
 if ray:scene._tap_profile(selected.screen)
 else:select_streamed(scene,selected.row)
 var profile=scene.profile_panel;var seed_button:=button_for(profile,"Collect Nettle seed");var leaf_button:=button_for(profile,"Collect Nettle leaf")
 ck(seed_button!=null and leaf_button!=null and profile.body.text.contains("revision 8") and profile.body.text.contains("season"),"Actual source profile distinct seed and leaf actions")
 if seed_button==null:scene.queue_free();quit(1);return
 seed_button.pressed.emit()
 ck(await wait_action(scene) and scene.workshop.production.available("nettle_seed")==1 and scene.workshop.production.available("nettle_leaf")==0 and scene.workshop.production.audit().valid,"Actual player seed button exact finite seed, no leaf duplication")
 ck(profile.body.text.contains("Remaining seed units (observed biology, not inventory)") and profile.body.text.contains("Seed harvest season"),"Actual observed seed biology and current season reflected")
 seed_button.pressed.emit()
 ck(await wait_action(scene) and profile.action_feedback.text.contains("Gathering blocked") and scene.workshop.production.available("nettle_seed")==1,"Actual repeated seed button blocked")
 var site:Array=w.geodesic(lat,lon,8,0)
 scene._jump(site[0],site[1]);await process_frame;ck(await boundary(scene),"Actual clear seed plot focus")
 scene.living.game_speed=0
 ck(scene._current_game_day()==0 and scene.workshop.cultivation._seed_crop_site(SEED_ASSET,site[0],site[1],0).is_empty(),"Actual suitable seed sowing")
 scene._toggle_cultivation();var panel=scene.cultivation_panel
 var index:=-1
 for i in range(panel.crop_options.size()):
  if panel.crop_options[i].asset==SEED_ASSET:index=i
 ck(panel.visible and index>=0,"Actual player menu exact seed crop option")
 if index<0:scene.queue_free();quit(1);return
 panel.crop_choices.select(index);panel.crop_choices.item_selected.emit(index)
 ck(not panel.plant_button.disabled and panel.plant_button.text.contains("nettle seed") and panel.overview.text.contains("not harvested leaves"),"Actual exact-owned-seed menu guidance")
 panel.plant_button.pressed.emit()
 ck(scene.workshop.cultivation.rows.size()==1 and scene.workshop.production.available("nettle_seed")==0 and scene.workshop.production.available("nettle_leaf")==0,"Actual seed debit, no instant leaf gain")
 var germ_day:=0
 while int(scene.workshop.cultivation.rows["PLOT-00001"].growth_days)<10 and germ_day<45:
  germ_day+=1
  if not await advance_actual(scene,germ_day):break
 ck(int(scene.workshop.cultivation.rows["PLOT-00001"].growth_days)==10,"Actual ten suitable game days from seed")
 scene.cultivation_last_refresh=-1000;scene._refresh_cultivation_local(germ_day)
 var mesh_ok:=false;deadline=Time.get_ticks_msec()+30000
 while Time.get_ticks_msec()<deadline:
  var node:Node3D=scene.cultivation_projection.visible_plots.get("PLOT-00001")
  if is_instance_valid(node):
   var art:=node.get_node("SpeciesArt") as MeshInstance3D;var original:Mesh=scene._cultivation_species_mesh(SEED_ASSET,"seedling")
   if art.mesh!=null and art.mesh==original:mesh_ok=true;break
  await create_timer(.15).timeout
 ck(mesh_ok,"Actual imported existing nettle seedling art")
 panel.refresh()
 ck(panel.harvest_button.disabled and panel.irrigation_button.disabled and scene.workshop.production.available("nettle_leaf")==0,"No instant herb leaf crop or unauthorized irrigation")
 print("SEED_STOCK8_UI checks=",checks," failures=",failures," actual_ray=",ray," germination_day=",germ_day)
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
