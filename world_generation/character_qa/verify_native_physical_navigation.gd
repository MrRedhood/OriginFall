extends SceneTree
## Uses actual window-relative physical mouse input through Godot's stretch
## transform, not direct button callbacks. Desktop test of the Android navigation
## path. Android runtime uses separate real ADB touch; this is not phone FPS.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,message:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(message)
func _initialize()->void:call_deferred("run")
func frames(n:int=12)->void:
 for i in n:await process_frame
func click(c:Control)->bool:
 if not is_instance_valid(c) or not c.is_visible_in_tree() or (c is Button and c.disabled):return false
 var p:=Geometry.point(c,c.size*0.5)
 if not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(p):return false
 for down in [true,false]:
  var event:=InputEventMouseButton.new()
  event.position=p;event.global_position=p;event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down
  root.push_input(event,false)
 await frames()
 return true
func button(n:Node,caption:String)->Button:
 if n is Button and n.text==caption:return n
 for c in n.get_children():
  var b:=button(c,caption)
  if b!=null:return b
 return null
func wait_day(world:Node,day:int)->bool:
 var deadline:=Time.get_ticks_msec()+20000
 while Time.get_ticks_msec()<deadline:
  if int(world.session.last_state.get("day",-1))==day and int(world.session.last_state.get("pending_days",-1))==0 and not world.terrain_nodes.is_empty() and world.terrain_stream.pending.is_empty():return true
  await process_frame
 return false
func run()->void:
 root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
 root.size=Vector2i(640,320)
 var main:=Menu.instantiate()
 root.add_child(main);await frames()
 ck(await click(main.menu.find_child("PlayButton",true,false)),"Physical Play button reachable")
 ck(main.menu.page==main.menu.Page.PLAY,"Physical Play opens world selection")
 ck(await click(main.menu.find_child("NativeSettlementButton",true,false)),"Physical native settlement button reachable")
 # Actual asynchronous native load follows the real physical button event.
 var loaded:bool=await main.await_world_instance(90000)
 var native_ready:bool=loaded and main.world!=null and not main.is_loading_world() and str(main.world.scene_file_path).ends_with("native_canonical_preview.tscn")
 ck(native_ready,"Real canonical native world opened after the loading curtain")
 if not native_ready:main.queue_free();quit(1);return
 var w:Node=main.world
 ck(await click(button(w,"New founders")),"Physical founder start reachable")
 ck(await wait_day(w,0) and int(w.session.last_state.get("humans",-1))==5,"Five real founders start day zero")
 ck(await click(button(w,"+1 day")),"Physical advance reachable")
 ck(await wait_day(w,1),"Native completed day one")
 var h:=str(w.session.last_state.get("hash",""))
 ck(h.length()==64,"Exact native day-one hash")
 ck(await click(button(w,"Save")),"Physical Save reachable")
 var receipt:Dictionary=w.last_checkpoint_receipt
 ck(receipt.get("hash","")==h and receipt.get("day",-1)==1 and str(receipt.get("generation","")).is_valid_int() and int(receipt.generation)>0,"Actual native save receipt is verified and structured")
 ck(await click(button(w,"+1 day")),"Physical second advance reachable")
 ck(await wait_day(w,2) and w.session.last_state.hash!=h,"Actual day two differs from day one")
 ck(await click(button(w,"Load")),"Physical Load reachable")
 ck(await wait_day(w,1) and w.session.last_state.hash==h,"Native checkpoint restores actual day-one hash")
 ck(await click(button(w,"Inspect")),"Physical Inspect reachable")
 ck(w.inspect_close and not w.selected_id.is_empty(),"Real resident close inspection enabled")
 ck(not w.marker_nodes.is_empty(),"Co-located resident label node retained")
 for marker in w.marker_nodes.values():
  ck(not marker.visible and not marker.get_meta("entity_ids",[]).is_empty(),"Close inspection hides world labels but preserves exact resident mapping")
 ck(await click(button(w,"Overview")),"Physical Overview returns to world view")
 ck(not w.inspect_close,"Overview exits close mode")
 for marker in w.marker_nodes.values():
  ck(marker.visible and marker.pixel_size>0 and marker.font_size==26 and marker.outline_size==3,"Overview marker uses bounded camera-scaled typography")
 print("NATIVE_PHYSICAL_NAVIGATION checks=",checks," failures=",failures," hash=",h," viewport=",root.size)
 main.queue_free();await frames();quit(1 if failures else 0)
