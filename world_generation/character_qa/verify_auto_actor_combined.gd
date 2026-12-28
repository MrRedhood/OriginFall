extends SceneTree
var failures:=0
var checks:=0
var now:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func feed(scene:Node,gap:int,seconds:float)->void:
	for _i in range(ceili(seconds*1000000.0/float(gap))):
		now+=gap;scene._observe_auto_quality(now,true)
func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	scene.set_graphics_preferences({"schema":2,"profile":"high","fps_cap":60,"auto_quality":true})
	root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"real native world")
	var deadline:=Time.get_ticks_msec()+20000
	while (scene.visual_nodes.is_empty() or not scene.visual_jobs.is_empty()) and Time.get_ticks_msec()<deadline:await process_frame
	ck(not scene.visual_nodes.is_empty() and scene.has_method("refresh_native_visual_quality"),"actual actor hook and imported representative")
	if scene.visual_nodes.is_empty():scene.queue_free();await process_frame;quit(1);return
	var id:String=str(scene.visual_nodes.keys()[0])
	var instance:int=scene.visual_nodes[id].get_instance_id()
	var before:Dictionary=scene.citizen_view.stats()
	var hash_before:String=scene.session.last_state.hash
	var camera_before:Vector3=scene._camera_focus
	scene.set_process(false);scene.auto_graphics.reset_observation()
	for spec in [[16667,22.0,"balanced"],[16667,27.0,"high"],[60000,10.0,"balanced"],[60000,10.0,"low"]]:
		feed(scene,int(spec[0]),float(spec[1]))
		var after:Dictionary=scene.citizen_view.stats()
		ck(scene.graphics_preferences.profile==spec[2],"actual automatic transition")
		ck(scene.visual_nodes.has(id) and scene.visual_nodes[id].get_instance_id()==instance,"retained actor identity through effective tier change")
		ck(after.reuses>before.reuses and after.builds==before.builds and after.walks==before.walks,"actual citizen reconcile hook reuses existing actor, no build/motion replay")
		before=after
	ck(scene.session.refresh_state().hash==hash_before and scene.session.last_state.day==0 and scene._camera_focus==camera_before,"no authoritative or camera mutation")
	print("AUTO_ACTOR_HOOK checks=",checks," failures=",failures," actual_actor_builds=",before.builds," actual_actor_reuses=",before.reuses)
	scene.queue_free();await process_frame;quit(1 if failures else 0)
