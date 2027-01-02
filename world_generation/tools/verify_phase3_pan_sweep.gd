extends SceneTree
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Camp=preload("res://tests/fixtures/confirm_camp.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL: "+label)
func wait_for(p:Callable,ms:int)->bool:
 var deadline:=Time.get_ticks_msec()+ms
 while not p.call() and Time.get_ticks_msec()<deadline:await create_timer(.05).timeout
 return p.call()
func settled_visible(scene)->bool:
 var m:Dictionary=scene.settler_view.v1_metrics()
 if m.visible_total!=30 or m.fallback_instances!=0 or not scene.settler_view._arriving.is_empty():return false
 return m.individual_actors==scene.settler_view.V1_PERFORMANCE_ANIMATED_LIMIT and m.crowd_instances==30-m.individual_actors if m.v1_enabled else m.individual_actors==30

func _initialize()->void:call_deferred("run")
func run()->void:
 root.size=Vector2i(960,600)
 var controller=Menu.instantiate()
 root.add_child(controller)
 current_scene=controller
 await process_frame
 controller.menu.show_play()
 controller.menu.seed_editor.text="20261227"
 if controller.storage.save_exists(20261227):quit(1);return
 controller.menu._start_new()
 ck(await controller.await_world_instance(120000),"actual async world scene instance")
 var scene=controller.world
 if scene==null:quit(1);return
 ck(await wait_for(func():return scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null,60000),"world ready")
 ck(scene.world.side_length_m==C.PLAY_SIDE_M and scene.world.virtual_contract()==C.PLAY_CONTRACT and scene.virtual_regions.region_count==C.PLAY_REGION_COUNT,"actual 500 km world and 2500 region domain")
 if failures:quit(1);return
 scene.set_graphics_preferences({"schema":2,"profile":"low","fps_cap":60,"auto_quality":false})
 ck(await Camp.place(self,scene),"actual camp setup")
 scene.living.game_speed=0.0
 ck(await wait_for(func():return scene._benchmark_context().ready and settled_visible(scene),90000),"actual settled citizens")
 if failures:quit(1);return
 var home:Array=scene.workshop.camp.point
 var stock:Dictionary=scene.workshop.production.inventory_snapshot()
 var roster:Dictionary=scene.workshop.survival.snapshot()
 var day:int=scene._current_game_day()
 var stops:Array=[[100,100],[499900,100],[499900,499900],[100,499900],[250000,250000],[100000,233333],[300000,400000],[10000,10000],[166666,416666],[400000,133333],[66666,466666],[416666,166666]]
 var records:Array=[]
 for i in stops.size()+1:
  var geo:Array=home if i==stops.size() else C.to_geo(stops[i][0],stops[i][1],scene.world.side_length_m)
  var width:int=12 if i==stops.size() else [8,10,12][i%3]
  scene.set_render_window_km(width)
  scene._jump(geo[0],geo[1])
  scene.zoom=38.0 if i==stops.size() else [5.0,420.0,1000.0][i%3]
  scene._camera_input_dirty=true;scene._flush_camera_input()
  var t:=Time.get_ticks_msec()
  var expected:int=(width/2)*(width/2)
  ck(await wait_for(func():return scene.worker==null and scene.living.focus_job==null and scene.virtual_horizon.resident.size()==expected and scene.virtual_horizon.pending.is_empty() and scene.chunks.size()==scene.needed_cells.size(),60000),"stream settles at "+str(i))
  var m:Dictionary=scene.snapshot_metrics()
  ck(m.detailed_chunks<=25 and m.coarse_loaded==expected,"bounded geometry "+str(i))
  var world_x:float=scene.world.origin_chunk.x*128.0+scene.target.x
  var world_z:float=scene.world.origin_chunk.y*128.0+scene.target.z
  var intended:Array=scene.world.global_meters(geo[0],geo[1])
  ck(C.inside(world_x,world_z,C.PLAY_SIDE_M) and absf(world_x-float(intended[0]))<.01 and absf(world_z-float(intended[1]))<.01,"actual requested bounded world coordinate "+str(i))
  ck(absf(scene.target.x)<128.0 and absf(scene.target.z)<128.0,"local rebase "+str(i))
  ck(scene.workshop.production.inventory_snapshot()==stock and scene.workshop.survival.snapshot()==roster and scene._current_game_day()==day,"paused travel conserved ownership "+str(i))
  records.append({"stop":i,"window_km":width,"settled_ms":Time.get_ticks_msec()-t,"detailed":m.detailed_chunks,"coarse":m.coarse_loaded,"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)})
 ck(await wait_for(func():return settled_visible(scene),30000),"30 citizens rehydrated at home")
 print("PHASE3_PAN_SWEEP checks=",checks," failures=",failures," records=",JSON.stringify(records))
 current_scene=null;controller.queue_free();await process_frame;await process_frame
 quit(1 if failures else 0)
