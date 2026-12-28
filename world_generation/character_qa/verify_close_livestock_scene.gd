extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func wait_ready(scene:Node,ms:int=150000)->bool:
 var deadline:=Time.get_ticks_msec()+ms
 while Time.get_ticks_msec()<deadline:
  if scene.living!=null and scene.living.ready_for_life and scene.living.focus_job==null and scene.living.requested.is_empty() and scene.living.placed_animals>0 and scene.chunks.size()==25 and scene.chunk_worker==null:return true
  await create_timer(.05).timeout
 return false
func wait_quiet(live:Node)->bool:
 var deadline:=Time.get_ticks_msec()+20000
 while Time.get_ticks_msec()<deadline:
  if live.focus_job==null and live.requested.is_empty() and live._at_boundary() and live.tick_target<=live.ecology.tick:return true
  await process_frame
 return false
func wait_optional(scene:Node,id:String,desired:bool)->bool:
 var deadline:=Time.get_ticks_msec()+15000
 while Time.get_ticks_msec()<deadline:
  if scene.living.presenter.get_entity_visual_state(id).get("close",false)==desired:return true
  await process_frame
 return false
func finish(scene:Node)->void:
 print("CLOSE_LIVESTOCK_SCENE checks=",checks," failures=",failures)
 scene.queue_free();await process_frame
 quit(1 if failures else 0)
func run()->void:
 var scene=load("res://planet_preview.tscn").instantiate()
 root.add_child(scene)
 ck(await wait_ready(scene),"Actual seeded planetary preview")
 if failures:await finish(scene);return
 var live:Node=scene.living
 live.game_speed=0.0
 ck(await wait_quiet(live),"Actual ecology reaches safe completed boundary")
 # Canonical worlds contain no spontaneously spawned domestic stock.
 # In this isolated fixture only, use the existing validated managed
 # admission API; the fixture receipt is NOT a player stock operation.
 var geo:Array[float]=scene.world.geodesic(live.focus_lat,live.focus_lon,11.0,-6.0)
 var admitted:Array[String]=live.ecology.admit_managed("QA-LIVESTOCK-CLOSE", "PAN-000026",geo[0],geo[1],1,0)
 ck(admitted.size()==1,"QA-only actual managed cattle admitted through existing boundary")
 if admitted.is_empty():await finish(scene);return
 live._publish()
 var original:Dictionary={}
 for row in live.actor_snapshots:
  if row.id==admitted[0] and row.life_stage=="adult":original=row;break
 ck(not original.is_empty(),"Actual admitted cattle projected by living view source")
 if original.is_empty():await finish(scene);return
 var selected:String=original.id
 var p:Node=live.presenter
 ck(p.get_visual_counts().close_requests==0,"Startup and normal strategic view requested no optional art")
 # Ordinary pan/zoom action to real published cattle, not relocation or
 # synthetic ecology entity. Pan may materialize genuine new terrain.
 scene.zoom=35.0;scene.target=original.render_position
 scene._update_camera();scene._schedule()
 ck(await wait_ready(scene),"Ordinary camera focus loads actual cattle area")
 ck(await wait_quiet(live),"New focus reaches completed boundary")
 var d:=Time.get_ticks_msec()+15000
 while (not p.get_entity_visual_state(selected).get("near",false)) and Time.get_ticks_msec()<d:await process_frame
 ck(p.get_entity_visual_state(selected).get("near",false),"Actual selected cattle has checked near R0")
 if not p._entities.has(selected):await finish(scene);return
 var mesh:=p._entities[selected].mesh as MeshInstance3D
 var point:Vector3=mesh.global_transform*mesh.get_aabb().get_center()
 var screen:Vector2=scene.camera.unproject_position(point)
 var inspection:Dictionary=scene.inspect_screen(screen)
 ck(str(inspection.get("instance_id",""))==selected,"Actual screen-ray selection hits same authoritative cattle")
 if str(inspection.get("instance_id",""))!=selected:
  print("Tap obstruction actual profile ",inspection.get("asset_id")," ",inspection.get("instance_id")," expected ",selected)
  await finish(scene);return
 scene._tap_profile(screen)
 ck(scene.profile_panel.visible and scene.profile_panel.current.instance_id==selected,"Actual tap opens matching profile")
 ck(p.get_visual_counts().close_requests==0,"Balanced profile never loads optional geometry")
 var paused_hash:String=live.ecology.state_hash()
 var projected:Array=live.actor_snapshots.duplicate(true)
 var began:int=Time.get_ticks_msec()
 scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
 ck(await wait_optional(scene,selected,true),"Explicit Detail and same real selected near cattle load R0C")
 var first_load_ms:int=Time.get_ticks_msec()-began
 var state:Dictionary=p.get_entity_visual_state(selected)
 var stats:Dictionary=p.get_visual_counts()
 ck(state.get("mesh_name","")=="PAN-000026_R0C" and state.get("close_triangles",0)==7494 and stats.close==1 and stats.near<=12 and stats.active<=24,"Actual exact high selected geometry with one bounded close actor")
 ck(state.get("visual_paused",false) and state.get("playback_speed",1.0)==0,"Actual paused biology remains frozen at selected tier")
 ck(live.ecology.state_hash()==paused_hash and projected==live.actor_snapshots,"Inspection tier does not mutate authoritative population or projection")
 scene.set_graphics_preferences({"schema":1,"profile":"balanced","fps_cap":60})
 ck(await wait_optional(scene,selected,false),"Quality downgrade releases close model")
 ck(p.get_visual_counts().close==0 and not p.get_visual_counts().close_pack_cached,"No optional resident cache after downgrade")
 scene.set_graphics_preferences({"schema":1,"profile":"high","fps_cap":60})
 ck(await wait_optional(scene,selected,true),"Explicit high reselects same real profile")
 # Designated inspection radius and zoom are rendering gates, not new
 # ecology commands. Ordinary camera zoom out retains the actual profile.
 scene.zoom=60.0;scene._update_camera()
 ck(await wait_optional(scene,selected,false),"Zoom-out releases selected close model")
 ck(p.get_visual_counts().close==0 and not p.get_visual_counts().close_pack_cached and scene.profile_panel.current.instance_id==selected,"Ordinary profile remains, optional cache released")
 scene.zoom=35.0;scene._update_camera()
 ck(await wait_optional(scene,selected,true),"Close zoom restores one eligible selected model")
 scene.profile_panel.close_profile()
 ck(await wait_optional(scene,selected,false),"Closing profile releases optional model")
 ck(p.get_visual_counts().close_requests==3,"Three actual optional requests only for eligible selected inspection")
 # Selection cleanup removes the old close actor immediately; allow the
 # ordinary published model to reconcile before the next screen tap.
 d=Time.get_ticks_msec()+15000
 while not p._entities.has(selected) and Time.get_ticks_msec()<d:await process_frame
 ck(p._entities.has(selected) and p.get_entity_visual_state(selected).get("mesh_name","")=="PAN-000026_R0","Ordinary model restored before next tap")
 if not p._entities.has(selected):await finish(scene);return
 mesh=p._entities[selected].mesh as MeshInstance3D
 screen=scene.camera.unproject_position(mesh.global_transform*mesh.get_aabb().get_center())
 await create_timer(.15).timeout
 ck(str(scene.inspect_screen(screen).get("instance_id",""))==selected,"Actual restored regular geometry still ray-selectable")
 scene._tap_profile(screen)
 ck(await wait_optional(scene,selected,true),"Reopen same actual profile")
 scene._toggle_map()
 ck(await wait_optional(scene,selected,false) and scene.map_open and not scene.profile_panel.visible,"Opening actual world map releases inspection close tier")
 ck(p.get_visual_counts().close_requests==4 and p.get_visual_counts().close==0 and not p.get_visual_counts().close_pack_cached,"Map closes profile, no extra close requests")
 ck(live.ecology.state_hash()==paused_hash,"Read-only quality transitions preserve native ecology hash")
 print("LIVESTOCK_CLOSE_ACTUAL ",selected," ",stats," hash=",paused_hash," host_first_load_ms=",first_load_ms)
 await finish(scene)
