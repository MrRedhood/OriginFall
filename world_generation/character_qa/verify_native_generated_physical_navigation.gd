extends SceneTree
## Real 640x320 desktop physical control events through viewport stretching.
## Separate actual ADB runtime test verifies Android; no direct pressed emits.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const SOURCE="8d3d80e8672477444fe194bed26a236bfee59fea4589ac1e47b364cea4b73691"
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func frames(n:int=12)->void:
 for i in n:await process_frame
func click(c:Control)->bool:
 if not is_instance_valid(c) or not c.is_visible_in_tree() or (c is Button and c.disabled):return false
 var p:=Geometry.point(c,c.size*0.5)
 if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(p):return false
 for d in [true,false]:
  var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=d;root.push_input(e,false)
 await frames()
 return true
func scroll_toward(scroll:ScrollContainer,button:Button)->void:
 var upper:=Geometry.point(scroll,Vector2(scroll.size.x*0.5,scroll.size.y*0.24))
 var lower:=Geometry.point(scroll,Vector2(scroll.size.x*0.5,scroll.size.y*0.80))
 var middle:=(upper.y+lower.y)*0.5
 var delta:=Geometry.point(button,button.size*0.5).y-middle
 var distance:=clampf(absf(delta)*0.5,20.0,lower.y-upper.y)
 var direction:=1.0 if delta>=0 else -1.0
 var a:=Vector2(lower.x,middle+direction*distance*0.5)
 var z:=Vector2(lower.x,middle-direction*distance*0.5)
 var touch:=InputEventScreenTouch.new();touch.position=a;touch.index=0;touch.pressed=true;root.push_input(touch,false)
 for j in range(1,11):
  var pos:=a.lerp(z,float(j)/10.0)
  var drag:=InputEventScreenDrag.new();drag.position=pos;drag.relative=pos-a.lerp(z,float(j-1)/10.0);drag.index=0;root.push_input(drag,false)
  await create_timer(0.035).timeout
 touch=InputEventScreenTouch.new();touch.position=z;touch.index=0;touch.pressed=false;root.push_input(touch,false)
 await create_timer(0.7).timeout
func key(k:int,u:int=0)->void:
 for d in [true,false]:
  var e:=InputEventKey.new();e.keycode=k;e.physical_keycode=k;e.unicode=u if d else 0;e.pressed=d;root.push_input(e,false)
 await process_frame
func ready(world:Node,day:int,seconds:int=150)->bool:
 var deadline:=Time.get_ticks_msec()+seconds*1000
 while Time.get_ticks_msec()<deadline:
  if world._geo_worker==null and int(world.session.last_state.get("day",-1))==day and int(world.session.last_state.get("pending_days",-1))==0 and not world.terrain_nodes.is_empty() and world.terrain_stream.pending.is_empty() and world.geographic_binding.is_bound():return true
  await process_frame
 return false
func relief_receipt(w:Node)->Dictionary:
 var relief:RefCounted=w._presentation_relief()
 if relief==null or not relief.is_bound():return {}
 var r:Dictionary=relief.snapshot()
 var n:=0
 var tris:=0
 for tile in w.terrain_nodes.values():
  if tile is MeshInstance3D and tile.mesh is ArrayMesh and tile.mesh.get_surface_count()==1:
   var indices:PackedInt32Array=tile.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
   n+=1;tris+=int(indices.size()/3)
 if n!=w.terrain_nodes.size() or tris!=512*n:return {}
 return r
func run()->void:
 root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND;root.size=Vector2i(640,320)
 var m:=Menu.instantiate();root.add_child(m);current_scene=m;await frames()
 ck(await click(m.menu.find_child("PlayButton",true,false)),"Physical Play opens world selection")
 var b:Button=m.menu.find_child("SeededNativeSettlementButton",true,false)
 for i in 8:
  if m.menu.scroll.get_global_rect().has_point(b.get_global_rect().get_center()):break
  await scroll_toward(m.menu.scroll,b)
 ck(m.menu.scroll.get_global_rect().has_point(b.get_global_rect().get_center()),"Actual touch scrolling reaches generated mode without programmatic scroll assignment")
 ck(await click(b),"Physical seed-selected native mode button reachable")
 # The physical click starts the real asynchronous scene request. Wait for
 # its actual world instance/curtain boundary, never synthesize a second click.
 var loaded:bool=await m.await_world_instance(90000)
 var generated_ready:bool=loaded and m.world!=null and not m.is_loading_world() and str(m.world.scene_file_path).ends_with("native_generated_geographic_preview.tscn")
 ck(generated_ready,"Actual generated native scene after the loading curtain")
 if not generated_ready:m.queue_free();quit(1);return
 var w:Node=m.world
 ck(await click(w._seed),"Seed line edit reachable")
 await key(KEY_END)
 for i in 20:await key(KEY_BACKSPACE)
 for ch in "42891":await key(ch.unicode_at(0),ch.unicode_at(0))
 ck(w._seed.text=="42891","Actual physical seed typing exact, not direct text assignment")
 ck(await click(w._new_founders),"Physical generate control reachable")
 ck(await ready(w,0),"Trusted worker generates actual mapped native world")
 if w.session.last_state.is_empty():m.queue_free();quit(1);return
 ck(w.session.last_state.humans==5 and w.geographic_binding.metadata.source_digest==SOURCE and w.geographic_binding.allowed.size()==9,"Five exact founders, exact generated source and nine chunks")
 var initial_relief:=relief_receipt(w)
 ck(initial_relief.get("sample_count")==2401 and initial_relief.get("source_digest")==SOURCE and initial_relief.get("min_m",0.0)<initial_relief.get("max_m",0.0),"Actual bounded nonflat geographic mesh and source")
 ck(await click(w._advance),"Physical day advance reachable")
 ck(await ready(w,1),"Actual native day1 completed")
 var hash1:=str(w.session.last_state.hash)
 ck(await click(w._save),"Physical save control reachable")
 ck(w.last_checkpoint_receipt.get("day",-1)==1 and w.last_checkpoint_receipt.get("hash")==hash1 and w.last_checkpoint_receipt.get("source_digest")==SOURCE,"Native and geographic checkpoint receipt exact")
 ck(await click(w._advance),"Physical day2 advance reachable")
 ck(await ready(w,2) and w.session.last_state.hash!=hash1,"Day2 actual native hash differs")
 # The genuine Load button requests fresh geographic verification.
 var load_button:Button
 for candidate in w.find_children("*","Button",true,false):
  if candidate.text=="Load" and candidate.is_visible_in_tree():load_button=candidate;break
 ck(await click(load_button),"Physical Load reachable")
 ck(await ready(w,1) and w.session.last_state.hash==hash1 and w.geographic_binding.metadata.source_digest==SOURCE,"Revalidated source restores exact native checkpoint")
 ck(relief_receipt(w)==initial_relief and not initial_relief.is_empty(),"Actual relief grid and source preserved across restore")
 print("NATIVE_GENERATED_PHYSICAL checks=",checks," failures=",failures," day1_hash=",hash1)
 m.queue_free();await frames();quit(1 if failures else 0)
