extends SceneTree
const View=preload("res://game/scripts/settler_view.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
class Ground extends RefCounted:
	var world_seed:=42
	var anchor_lat:=0.0
	var anchor_lon:=0.0
	var anchor_height:=0.0
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/892062058.076,lon+east/892062058.076]
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:return {"height":0.0,"water":"none"}
	func local_xy(lat:float,lon:float)->Array:return [lon*892062058.076,-lat*892062058.076]
	func local_sample(_x:float,_z:float,_day:int)->Dictionary:return {"height":0.0,"water":"none"}
class Owner extends RefCounted:
	func resident_sites()->Array:return []
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error("SETTLER_PAUSE_ARRIVAL "+why)
func _initialize()->void:call_deferred("_run")
func _actor(parent:Node)->Node3D:
	var actor:=Node3D.new()
	var motion:=AnimationPlayer.new();motion.name="CitizenMotion"
	var clips:=AnimationLibrary.new()
	for name in ["idle","walk"]:
		var clip:=Animation.new();clip.length=1.0;clip.loop_mode=Animation.LOOP_LINEAR
		clips.add_animation(name,clip)
	motion.add_animation_library("",clips);actor.add_child(motion)
	parent.add_child(actor)
	return actor
func _run()->void:
	var view:=View.new();root.add_child(view)
	# Isolated presentation fixture: actual camp registry/target allocation,
	# simple flat ground, no fake simulation mutation or claim of asset import.
	var w:=Ground.new();var owner:=Owner.new();var camp:=Camp.new();camp.populate(0,0)
	var before:=camp.snapshot()
	view.begin_arrival(w,camp,owner,Vector3.ZERO,38.0)
	ck(view._entering.size()==30 and view._arrival_started_camp_id==camp.get_instance_id(),"true new camp queues one introduction")
	var actor:=_actor(view);actor.position=view._targets[0].pos;view.actors[0]=actor
	view._start_walk(0,actor,{"idle":"idle","walk":"walk"})
	ck(view._arriving.has(0) and actor.position!=view._targets[0].pos,"opening approach has actually moved")
	view._advance_walks(.2)
	ck(view._arriving.has(0),"ordinary running intro advances without completing")
	view.refresh(w,camp,owner,Vector3.ZERO,38.0,true)
	ck(view._arriving.is_empty() and view._entering.is_empty(),"pause finishes all current and queued cosmetic introductions")
	var player:AnimationPlayer=actor.get_node("CitizenMotion")
	ck(actor.position==view._targets[0].pos and is_equal_approx(actor.rotation.y,float(view._targets[0].angle)),"pause snaps to actual settled projection")
	ck(player.current_animation=="idle" and player.speed_scale==0.0,"ordinary idle stays paused")
	var late:=_actor(view);late.position=view._targets[1].pos;view.actors[1]=late
	view._start_walk(1,late,{"idle":"idle","walk":"walk"})
	ck(view._arriving.is_empty() and late.position==view._targets[1].pos,"queued actor loaded during pause cannot restart walk")
	view.begin_arrival(w,camp,owner,Vector3.ZERO,38.0)
	ck(view._arriving.is_empty() and view._entering.is_empty() and view._paused,"repeated begin for same actual camp does not unpause or replay")
	view.refresh(w,camp,owner,Vector3.ZERO,38.0,false)
	ck(player.speed_scale==1.0 and view._arriving.is_empty() and view._entering.is_empty(),"ordinary unpause restores animation, not introduction")
	ck(camp.snapshot()==before,"render-only pause preserves exact camp population records")
	var start:=actor.position
	var order:Dictionary={camp.residents[0].entity_id:{"day":1,"point":w.geodesic(0,0,12,0),"via":w.geodesic(0,0,12,10)}}
	view._motion[0]={"walk":"walk","idle":"idle"}
	view.sync_search_walks(w,camp.residents,order)
	view._advance_search_walks(.2)
	ck(actor.position.distance_to(start)>.2 and player.current_animation=="walk","Real search actor starts walking")
	var held:=actor.position
	view.refresh(w,camp,owner,Vector3.ZERO,38.0,true,null,null,order)
	view._advance_search_walks(.25)
	ck(actor.position==held and player.speed_scale==0,"Pause holds current search position")
	view.refresh(w,camp,owner,Vector3.ZERO,38.0,false,null,null,order)
	var reached_pen:=false
	for step in 500:
		view._advance_search_walks(.1)
		if actor.position.distance_to(Vector3(12,0,-10))<.5:reached_pen=true
	ck(reached_pen and actor.position==start and player.current_animation=="idle","Escort visits pen then returns to original position")
	view.sync_search_walks(w,camp.residents,order)
	ck(view._travel.is_empty() and camp.snapshot()==before,"Repeated refresh never replays the shift or mutates citizens")
	var newcomer:=Camp.new();newcomer.populate(0,0)
	view.begin_arrival(w,newcomer,owner,Vector3.ZERO,38.0)
	ck(view._arrival_started_camp_id==newcomer.get_instance_id() and view._entering.size()==30,"only true new camp receives another introduction")
	view.free()
	print("SETTLER_PAUSE_ARRIVAL_QA checks=%d failures=%d"%[checks,failures])
	quit(1 if failures else 0)
