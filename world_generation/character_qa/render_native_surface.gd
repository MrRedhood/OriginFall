extends SceneTree
const Stream=preload("res://game/scripts/native_chunk_stream.gd")
const DetailTexture=preload("res://game/assets/terrain_detail.png")
var output:=""
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
 if not ok:failures+=1;push_error(label)
func capture(view:Viewport,name:String)->void:
 for i in 5:await process_frame
 await RenderingServer.frame_post_draw
 var image:=view.get_texture().get_image()
 ck(image!=null and not image.is_empty(),"Actual rendered viewport "+name)
 if image!=null and not image.is_empty():
  ck(image.save_png(output.path_join(name+".png"))==OK,"Save actual render "+name)
func lights(node:Node)->void:
 var environment:=WorldEnvironment.new()
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR;env.background_color=Color("#23313a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("#e3edf3");env.ambient_light_energy=0.8
 environment.environment=env;node.add_child(environment)
 var light:=DirectionalLight3D.new();light.rotation_degrees=Vector3(-60,-30,0);light.light_energy=1.0;node.add_child(light)
func gallery(profile:String,span:float,label:String)->void:
 var view:=SubViewport.new();view.size=Vector2i(900,900);view.own_world_3d=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 lights(view)
 var stream:=Stream.new()
 var image:=DetailTexture.get_image()
 if not image.has_mipmaps():image.generate_mipmaps()
 stream._detail=ImageTexture.create_from_image(image)
 if stream.has_method("set_quality"):stream.call("set_quality",profile)
 var mesh:=PlaneMesh.new();mesh.size=Vector2(span,span)
 var gap:=span*0.025
 for i in 9:
  var t:=MeshInstance3D.new();t.mesh=mesh
  @warning_ignore("integer_division")
  var x:float=float(i%3-1)*(span+gap);var z:float=float(i/3-1)*(span+gap)
  t.position=Vector3(x,0,z);t.material_override=stream._material(i+1,Vector2i(0,0));view.add_child(t)
 var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=3*(span+gap)+span*.02;cam.far=12000.0
 view.add_child(cam);cam.position=Vector3(0,span*1.5,0);cam.look_at(Vector3.ZERO,Vector3.FORWARD);cam.current=true
 await capture(view,label)
 view.queue_free();await process_frame
func settle(scene:Node)->bool:
 var end:=Time.get_ticks_msec()+20000
 while Time.get_ticks_msec()<end:
  await process_frame
  var cover:Dictionary=scene.decorative_cover.view_snapshot()
  if not scene._camera_view_dirty and scene.terrain_stream.pending.is_empty() and cover.pending==0 and scene.visual_jobs.is_empty() and scene.presenter.pending.is_empty():return true
 return false
func run()->void:
 output=OS.get_environment("ORIGINFALL_NATIVE_SURFACE_RENDER")
 ck(not output.is_empty(),"Output path required")
 if output.is_empty():quit(1);return
 DirAccess.make_dir_recursive_absolute(output)
 print("NATIVE_SURFACE_RENDER ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_video_adapter_api_version())
 await gallery("balanced",220.0,"classes_strategy_balanced")
 await gallery("high",8.0,"classes_close_high")
 await gallery("low",220.0,"classes_strategy_low")
 await gallery("high",1800.0,"classes_wide_high")
 var scene:Node=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
 ck(scene.start_world("20261227",false).ok,"Actual canonical native seed")
 ck(await settle(scene),"Real initial native terrain + decorative cover")
 var saved_hash:String=scene.session.last_state.hash
 for c in scene.get_children():
  if c is CanvasLayer:c.hide()
 await capture(root,"native_arrival")
 print("SURFACE_NATIVE_ARRIVAL ",scene.decorative_cover.view_snapshot().instances," chunks=",scene.terrain_nodes.size()," hash=",saved_hash)
 scene._camera.size=220.0
 ck(scene.focus_native_cell(Vector2i(0,-33)) and await settle(scene),"Actual desert native focus")
 await capture(root,"native_desert")
 ck(scene.session.refresh_state().hash==saved_hash,"Real native render-only camera hashes unchanged")
 scene.queue_free();await process_frame;await process_frame
 print("NATIVE_SURFACE_CAPTURE failures=",failures)
 quit(1 if failures else 0)
