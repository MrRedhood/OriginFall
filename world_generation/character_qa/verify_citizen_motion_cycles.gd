extends SceneTree
## Verify actual extracted native motion keeps advancing beyond one full cycle.
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:
	call_deferred("_run")
func _bones(actor:Node)->Array:
	var result:Array=[]
	var stack:Array[Node]=[actor]
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		if n is Skeleton3D:
			for bone in n.get_bone_count():result.append(n.get_bone_pose(bone))
		for child in n.get_children():stack.append(child)
	return result
func _same(a:Array,b:Array)->bool:
	if a.size()!=b.size() or a.is_empty():return false
	for i in a.size():
		var p:Transform3D=a[i]
		var q:Transform3D=b[i]
		if p.origin.distance_to(q.origin)>0.0002 or not p.basis.is_equal_approx(q.basis):return false
	return true
func _negative_and_positive_guards()->void:
	var clip:=Animation.new()
	clip.length=1.0
	var idx:=clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(idx,NodePath("Bone"))
	clip.position_track_insert_key(idx,0.0,Vector3.ZERO)
	clip.position_track_insert_key(idx,0.5,Vector3(0.2,0,0))
	clip.position_track_insert_key(idx,1.0,Vector3.ZERO)
	ck(Presenter._verified_motion_cycle("idle",clip),"Valid cyclic idle endpoints")
	ck(not Presenter._verified_motion_cycle("interaction",clip),"Unknown one-shot name cannot loop")
	clip.track_set_key_value(idx,2,Vector3(1,0,0))
	ck(not Presenter._verified_motion_cycle("walk",clip),"Recognized but noncyclic transform cannot loop")
	clip.track_set_key_value(idx,2,Vector3.ZERO)
	idx=clip.add_track(Animation.TYPE_ROTATION_3D)
	clip.track_set_path(idx,NodePath("AnotherBone"))
	clip.rotation_track_insert_key(idx,0.0,Quaternion.IDENTITY)
	clip.rotation_track_insert_key(idx,1.0,Quaternion(0,0,0,-1))
	ck(Presenter._verified_motion_cycle("SomeSpecies__Walk",clip),"Equivalent quaternion sign is cyclic")
	clip.track_set_key_value(idx,1,Quaternion(Vector3.UP,0.3))
	ck(not Presenter._verified_motion_cycle("walk",clip),"Noncyclic rotation cannot loop")
	clip.track_set_key_value(idx,1,Quaternion.IDENTITY)
	idx=clip.add_track(Animation.TYPE_METHOD)
	ck(not Presenter._verified_motion_cycle("idle",clip),"Unknown method tracks never enabled for looping")
	ck(not Presenter._verified_motion_cycle("idle",Animation.new()),"Empty clip rejected")

func _run()->void:
	var r:=Resolver.new()
	ck(r.load_catalog(),"Actual checked registry loads")
	if not r.valid:quit(1);return
	_negative_and_positive_guards()
	var presenter:=Presenter.new()
	var sampled:=0;var distinct:Dictionary={};var tiers:=0;var static_tiers:=0;var rest_only:=0
	for key in r.rows:
		var row:Dictionary=r.rows[key]
		for tier in row.lods:
			var lod:Dictionary=row.lods[tier]
			var recipe:Dictionary={"ok":true,"asset_id":key,"tier":tier,"entity_id":"QA:"+key,"display_name":"Provided QA name","visual_signature":"qa","lod":lod,"cloth_materials":[],"cloth_tint":Color.WHITE,"scale":Vector3.ONE}
			ck(presenter.request(recipe).ok,"request "+key+" "+tier)
			while presenter.pending!="":
				await process_frame
				if not presenter.poll().ok:break
			var source_pack:Node=presenter.packs[lod.path].instantiate()
			var source_players:=presenter._find_players(source_pack)
			var source_loop_before:Dictionary={}
			for original_name in lod.animations:
				for q in source_players:
					if q.has_animation(original_name):source_loop_before[original_name]=q.get_animation(original_name).loop_mode
			var built:=presenter.instantiate_ready(recipe)
			ck(built.ok,"extract "+key+" "+tier+" "+str(built.get("reason","")))
			if not built.ok:source_pack.free();continue
			tiers+=1
			var actor:Node3D=built.actor
			root.add_child(actor)
			var player:AnimationPlayer=actor.get_node_or_null("CitizenMotion")
			if lod.animations.is_empty():
				ck(player==null,"Static tier remains static")
				static_tiers+=1
			else:
				ck(player!=null,"Extracted local player "+key)
				player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				for raw_name in lod.animations:
					var local_name:String=built.animation_map.get(raw_name,"")
					ck(player.has_animation(local_name),"Actual mapped clip "+str(raw_name))
					var clip:Animation=player.get_animation(local_name)
					var original:Animation=null
					for q in source_players:
						if q.has_animation(raw_name):original=q.get_animation(raw_name)
					ck(original!=null and original!=clip,"Pack-owned source remains separate")
					var source_loop:int=source_loop_before[raw_name]
					ck(original.loop_mode==source_loop,"Shared import unchanged at extraction")
					ck(clip.loop_mode==Animation.LOOP_LINEAR,"Local cyclic clip loops "+str(raw_name))
					ck(original.loop_mode==source_loop,"Do not mutate underlying imported pack")
					player.play(local_name)
					player.seek(clip.length*.31,true)
					player.advance(0.0)
					var expected:=_bones(actor)
					player.advance(clip.length*.22)
					var moved:=_bones(actor)
					ck(not _same(expected,moved),"Actual animated bones continue in first cycle "+str(raw_name))
					player.advance(clip.length*.78)
					ck(player.is_playing() and abs(player.current_animation_position-clip.length*.31)<.0002,"Actual wrap after one full cycle")
					ck(_same(expected,_bones(actor)),"Bone pose matches repeated cycle "+str(raw_name))
					player.advance(clip.length)
					ck(player.is_playing() and abs(player.current_animation_position-clip.length*.31)<.0002,"Continues beyond two cycles")
					ck(_same(expected,_bones(actor)),"Bone pose matches after second cycle "+str(raw_name))
					ck(original.loop_mode==source_loop,"Shared source import untouched")
					sampled+=1;distinct[lod.path+"|"+raw_name]=true
					if str(raw_name).ends_with("idle_rest_breathing"):rest_only+=1
					player.stop()
			actor.free();source_pack.free()
			ck(presenter.packs.size()<=Presenter.MAX_PACKS,"Bounded loaded packs")
	presenter.clear_cache()
	print("CITIZEN_MOTION_CYCLE_QA checks=",checks," failures=",failures," tiers=",tiers," static_tiers=",static_tiers," sampled_clips=",sampled," unique_pack_clips=",distinct.size()," infant_rest_clips=",rest_only)
	quit(1 if failures else 0)
