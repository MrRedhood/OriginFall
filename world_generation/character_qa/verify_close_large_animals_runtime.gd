extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const BINDINGS={"PAN-000023":"Horse","FAU-000001":"African_Elephant","FAU-000004":"Bengal_Tiger"}
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func snap(id:String,model:String,detail:String="near",stage:String="adult")->Dictionary:
 return {"id":id,"species_id":model,"life_stage":stage,"visual_detail":detail,"visual_in_motion":true}
func show(p:Node,id:String,model:String,detail:String="near",stage:String="adult",action:String="walk")->bool:
 return p.show_entity(snap(id,model,detail,stage),Vector3.ZERO,0.0,action)
func wait_close(p:Node,id:String,model:String)->bool:
 var deadline:=Time.get_ticks_msec()+15000
 while Time.get_ticks_msec()<deadline:
  if show(p,id,model) and p.get_entity_visual_state(id).get("close",false):return true
  await process_frame
 return false
func no_close(p:Node)->bool:
 var stats:Dictionary=p.get_visual_counts()
 return stats.close==0 and not stats.close_pack_cached and stats.close_triangles==0
func run()->void:
 var p:=Presenter.new()
 root.add_child(p)
 p.set_detail_limit(4)
 ck(p._close_bindings.size()==9 and BINDINGS.keys().all(func(id):return p._close_bindings.has(id)),"All nine approved adult bindings, new large fauna exact")
 for id in BINDINGS:
  ck(show(p,id,id),"Normal near actor "+id)
  ck(p.get_entity_visual_state(id).mesh_name==id+"_R0","Original near mesh "+id)
 ck(p.get_visual_counts().close_requests==0 and no_close(p),"Zero close loads for ordinary models")
 for id in BINDINGS:
  var original_actions:Dictionary={}
  for action in ["idle","walk","run","flee","eat","drink","rest","attack"]:
   ck(show(p,id,id,"near","adult",action),"Existing regular action "+action)
   var observed:Dictionary=p.get_entity_visual_state(id)
   original_actions[action]=[observed.resolved,observed.clip,observed.source]
  ck(show(p,id,id),"Original normal walk")
  var before:Dictionary=p.get_entity_visual_state(id)
  p.set_close_inspection(id)
  ck(show(p,id,id),"Promote checked selected "+id)
  var r:Dictionary=p.get_entity_visual_state(id)
  var stats:Dictionary=p.get_visual_counts()
  ck(r.close and r.mesh_name==id+"_R0C" and r.close_triangles==int(p._close_bindings[id].triangles) and r.close_triangles<=Presenter.CLOSE_MAX_TRIANGLES,"Actual exact R0C mesh and triangle limit")
  ck(stats.close==1 and stats.close_pack_cached and stats.near<=4 and stats.active<=3,"Exactly one optional representative")
  ck(r.resolved==before.resolved and r.clip==before.clip and r.source==before.source,"Same checked observed action and authored clip")
  ck(p._entities[id].model.find_children("*","MeshInstance3D",true,false).size()==1,"Only actual selected mesh in actor")
  var state:Dictionary=p._entities[id]
  var player:=state.animation as AnimationPlayer
  var sk:=state.skeleton as Skeleton3D
  player.seek(0.0,true)
  var start:Array[Quaternion]=[]
  for bone in sk.get_bone_count():start.append(sk.get_bone_pose_rotation(bone))
  var changed:=false
  for t in [.2,.4,.7]:
   player.seek(player.current_animation_length*t,true)
   for bone in sk.get_bone_count():
    if not start[bone].is_equal_approx(sk.get_bone_pose_rotation(bone)):changed=true
  ck(changed,"Actual R0C sampled bone motion "+id)
  for action in original_actions:
   ck(show(p,id,id,"near","adult",action),"Selected optional action "+action)
   var observed:Dictionary=p.get_entity_visual_state(id)
   ck(observed.close and [observed.resolved,observed.clip,observed.source]==original_actions[action],"Same exact existing resolved action/clip/source "+action)
  print("LARGE_ANIMAL_CLOSE_IMPORT ",id," triangles=",r.close_triangles," clip=",r.clip," bones=",sk.get_bone_count())
  var weak:WeakRef=weakref(state.wrapper)
  p.set_close_inspection("")
  await process_frame;await process_frame
  ck(weak.get_ref()==null and no_close(p),"Unselected optional rig and cache released")
  ck(show(p,id,id) and p.get_entity_visual_state(id).mesh_name==id+"_R0","Restore exact regular tier")
  ck(show(p,id,id,"far") and p.get_entity_visual_state(id).mesh_name==id+"_R1","Unchanged far static mesh")
  p.set_close_inspection(id);ck(show(p,id,id,"far") and no_close(p),"Far selection never loads R0C")
  ck(show(p,id,id,"near","juvenile") and no_close(p),"Juvenile selection never loads adult R0C")
  ck(show(p,id,id,"near","adult","dead") and no_close(p),"Dead selection never loads live close rig")
  p.set_close_inspection("")
  ck(show(p,id,id),"Restore ordinary actor")
 p.clear_entities();await process_frame;await process_frame
 ck(no_close(p) and p.get_visual_counts().active==0,"Clear all")
 # Async request races: original actor remains until selected close pack
 # is ready, cancellation consumes ticket and doesn't retain stale cache.
 p.async_pack_loading=true
 var a:="PAN-000023";var b:="FAU-000001"
 ck(show(p,a,a) and show(p,b,b),"Cached regular rigs ready for async tier swap")
 p.set_close_inspection(a)
 var old:int=p._entities[a].wrapper.get_instance_id()
 ck(show(p,a,a) and p._entities[a].wrapper.get_instance_id()==old and not p.get_entity_visual_state(a).close,"Original visible while optional async request pending")
 p.set_close_inspection(b)
 ck(show(p,b,b),"Request different actual selected ID")
 ck(await wait_close(p,b,b),"Actual async selected model ready")
 var deadline:=Time.get_ticks_msec()+15000
 while p.get_visual_counts().pending_packs>0 and Time.get_ticks_msec()<deadline:await process_frame
 ck(p.get_visual_counts().close==1 and p.get_visual_counts().pending_packs==0 and p.get_entity_visual_state(b).close and not p.get_entity_visual_state(a).close,"Single active close, stale request safely consumed")
 p.set_close_inspection("");await process_frame
 ck(no_close(p),"Optional cache and visible close rig released on deselection")
 # Same ID becoming non-eligible while a request is pending must also
 # consume without cached resurrection; regular far and dead stay normal.
 p.set_close_inspection(a)
 ck(show(p,a,a),"Begin second optional request")
 ck(show(p,a,a,"near","adult","dead"),"Same selected actual ID becomes ineligible")
 deadline=Time.get_ticks_msec()+15000
 while p.get_visual_counts().pending_packs>0 and Time.get_ticks_msec()<deadline:await process_frame
 ck(p.get_visual_counts().pending_packs==0 and no_close(p),"Ineligible pending close pack consumed without retained cache")
 p.clear_entities();p.queue_free();await process_frame
 print("CLOSE_LARGE_ANIMAL_RUNTIME checks=",checks," failures=",failures)
 quit(1 if failures else 0)
