extends "res://game/tests/verify_real_gather_feedback.gd"
const SEED=1234567
const SOURCE="PLANT:1234567:121394857:128799186"
func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate();scene.set_requested_world(SEED,false);root.add_child(scene)
 ck(await boundary(scene),"Actual generated preview ready")
 if scene.workshop==null or not scene.workshop.ready:scene.queue_free();quit(1);return
 scene.living.game_speed=0
 var e=scene.living.ecology;var w=scene.world
 var shore:Array=[.606538434215469,-.329926230908300]
 scene._jump(shore[0],shore[1]);scene.zoom=35.0;scene._update_camera();await process_frame
 ck(await boundary(scene),"Actual freshwater source focus")
 scene.living.game_speed=0
 ck(e.managed_receipts.is_empty() and scene.workshop.production.inventory_snapshot().is_empty(),"Ordinary world no admitted animals or stock")
 var wild_seen:=0
 for a in scene.living.actor_snapshots:
  var p:Dictionary=scene.profile_catalog.inspect(a.species_id,a.id,scene.living.inspect_observed("animal",a.id))
  ck(not scene._gather_actions(p).any(func(action):return action.kind=="managed_feed"),"No care action for wild animal")
  wild_seen+=1
 var item:Dictionary={};var deadline:=Time.get_ticks_msec()+120000
 while Time.get_ticks_msec()<deadline:
  item=scene._natural_candidate(SOURCE)
  if not item.is_empty():break
  await create_timer(.1).timeout
 ck(not item.is_empty(),"Actual floating resource streamed")
 if item.is_empty():scene.queue_free();quit(1);return
 select_streamed(scene,item)
 var collect:=button_for(scene.profile_panel,"Collect Duckweed biomass")
 ck(collect!=null,"Actual selected floating resource action")
 if collect==null:scene.queue_free();quit(1);return
 collect.pressed.emit()
 ck(await wait_action(scene) and scene.workshop.production.available("duckweed_biomass")==10,"Actual collected owned stock")
 var actor:Array=w.geodesic(shore[0],shore[1],0,8)
 ck(e._hand_feed_route(actor[0],actor[1],actor[0],actor[1],0),"Actual dry care location")
 scene.profile_panel.close_profile();scene._jump(actor[0],actor[1]);await process_frame
 ck(await boundary(scene),"Actual care-location focus")
 scene.living.game_speed=0
 var context:Dictionary=scene._workshop_context()
 var ids:Array=e.admit_managed("qa:explicit_managed_preview","PAN-000007",context.lat,context.lon,1,0)
 ck(ids.size()==1,"Explicit existing adapter test receipt (not player acquisition)")
 if ids.size()!=1:scene.queue_free();quit(1);return
 var id:String=ids[0]
 scene.living.last_published=-1
 var found:Dictionary={};var ray:=false;deadline=Time.get_ticks_msec()+120000
 while Time.get_ticks_msec()<deadline:
  var observed:Dictionary=scene.living.inspect_observed("animal",id)
  if not observed.is_empty():
   for candidate in scene._inspect_candidates():
    if candidate.id!=id or candidate.kind!="animal":continue
    var pos:Vector3=candidate.transform*candidate.bounds.get_center()
    if not scene.camera.is_position_behind(pos):
     var screen:Vector2=scene.camera.unproject_position(pos)
     if root.get_visible_rect().has_point(screen) and scene.inspect_screen(screen).get("instance_id","")==id:
      scene._tap_profile(screen);ray=true
    found=scene.profile_catalog.inspect(candidate.asset,id,observed);break
  if not found.is_empty():break
  await create_timer(.15).timeout
 ck(not found.is_empty(),"Actual admitted actor observed and instantiated exterior")
 if found.is_empty():scene.queue_free();quit(1);return
 if not ray:
  scene.selected_natural_id=id
  scene.profile_panel.open_profile(found,scene._gather_actions(found),scene._queue_selected_gather)
 var panel=scene.profile_panel;var button:=button_for(panel,"Offer 1 owned duckweed stock unit (12 m)")
 ck(button!=null and panel.current.instance_id==id,"Actual managed-only care profile action")
 if button==null:scene.queue_free();quit(1);return
 var before:int=e.entities[id].hunger
 button.pressed.emit()
 ck(await wait_action(scene),"Actual selected profile action dispatched")
 ck(scene.workshop.production.available("duckweed_biomass")==9 and e.hand_feed_active.has(id) and e.entities[id].hunger==before and scene.workshop.production.audit().valid,"Actual one debit, pending care, no instant relief")
 ck(panel.action_feedback.text.contains("Offered") and panel.current.observed.get("Managed duck feed eligible")==false,"Actual inline pending state")
 button.pressed.emit();await process_frame
 ck(scene.pending_gather.is_empty() and scene.workshop.production.available("duckweed_biomass")==9,"Repeated profile action rejected")
 print("MANAGED_DUCK_CARE_UI checks=",checks," failures=",failures," wild_seen=",wild_seen," ray=",ray," stock=",scene.workshop.production.available("duckweed_biomass"))
 scene.queue_free();await process_frame;await process_frame;quit(1 if failures else 0)
