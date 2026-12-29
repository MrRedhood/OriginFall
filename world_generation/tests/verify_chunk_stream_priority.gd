extends SceneTree
const Preview=preload("res://planet_preview.gd")
var checks:=0
var failures:=0
var max_waited_run:=0
var observed_deferrals:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func settled(s:Node)->bool:
	return s.worker==null and s.chunk_worker==null and s.chunks.size()==25 and s.pending.is_empty() and s.living.ready_for_life and s.living.focus_job==null and s.living.requested.is_empty() and s.decoration_queue.is_empty() and s.pack_requests.is_empty() and s.dirty_chunks.is_empty() and s._flora_lod_swaps.is_empty() and s.workshop!=null and s.workshop.ready
func wait_settle(s:Node)->bool:
	var waited_run:=0
	var last_deferrals:int=s.chunk_publish_deferrals
	var deadline:=Time.get_ticks_msec()+180000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		waited_run=waited_run+1 if s._chunk_publish_waited else 0
		max_waited_run=maxi(max_waited_run,waited_run)
		if s.chunk_publish_deferrals>last_deferrals:
			observed_deferrals+=s.chunk_publish_deferrals-last_deferrals;last_deferrals=s.chunk_publish_deferrals
		if settled(s):return true
	return false
func visible_identity(s:Node)->void:
	var expected:Dictionary={};var actual:Dictionary={}
	ck(s.chunks.size()==25 and s.needed_cells.size()==25 and s.pack_failures.is_empty(),"Exactly bounded loaded chunks and pack success")
	for cell in s.chunks:
		ck(cell in s.needed_cells,"No stale chunk after camera move")
		for item in s.chunk_natural.get(cell,[]):
			ck(s.plant_chunks.get(item.id)==cell,"Stable natural ID index")
			if s.living.vegetation_visual(item.id,item.asset).visible:expected[str(item.id)]=true
		for node in s.chunks[cell].get_children():
			if not node is MultiMeshInstance3D or not node.has_meta("inspect_items") or node.is_queued_for_deletion():continue
			var items:Array=node.get_meta("inspect_items")
			ck(node.multimesh.instance_count==items.size(),"Exact mesh instance count")
			for item in items:
				ck(not actual.has(str(item.id)),"No duplicate natural object")
				actual[str(item.id)]=true
	ck(actual.size()==expected.size() and expected.keys().all(func(id):return actual.has(id)),"All visible natural IDs published")
	ck(s.wind_cache.size()<=64 and s.meshes.size()<=48 and s.pack_cache.size()<=8 and s.pack_requests.size()<=2,"All existing cache bounds")
func touch(p:Vector2,pressed:bool)->void:
	var event:=InputEventScreenTouch.new();event.index=0;event.position=p;event.pressed=pressed;root.push_input(event,false)
func drag()->void:
	var start:=Vector2(720,310);var end:=Vector2(300,310)
	touch(start,true)
	for i in range(1,7):
		var d:=InputEventScreenDrag.new();d.index=0;d.position=start.lerp(end,float(i)/6);d.relative=(end-start)/6;root.push_input(d,false);await process_frame
	touch(end,false);await process_frame
func run()->void:
	root.size=Vector2i(960,600)
	var scene:=Preview.new();scene.set_requested_world(20261227,false)
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	root.add_child(scene);scene.living.game_speed=0
	ck(await wait_settle(scene),"Actual reference world startup drains all queues")
	if failures>0:scene.queue_free();quit(1);return
	visible_identity(scene)
	var atlas:String=scene.world.atlas_hash();var environment:String=scene.world.environment_hash()
	var stock:Dictionary=scene.workshop.production.snapshot();var start_focus:Vector3=scene.target
	# A new camp starts close enough to see the residents. Verify the full
	# 128 m streaming crossing at a regional zoom using actual input.
	for i in 24:
		if scene.zoom>=250:break
		var wheel:=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_WHEEL_DOWN
		wheel.position=Vector2(480,310)
		wheel.global_position=wheel.position
		wheel.pressed=true
		root.push_input(wheel,false)
		await process_frame
	ck(scene.zoom>=250 and scene.target.is_equal_approx(start_focus),"Regional zoom preserves camera target")
	await drag()
	ck(scene.target.distance_to(start_focus)>128,"Real physical pan crosses chunk boundary")
	ck(await wait_settle(scene),"Pan drains cold/warm queues without starvation")
	visible_identity(scene)
	ck(scene.world.atlas_hash()==atlas and scene.world.environment_hash()==environment and scene.workshop.production.snapshot()==stock and scene.living.ecology.tick==0,"No geography, time or resource-stock mutation by visual scheduling")
	ck(max_waited_run<=1,"Completed chunk can be deferred at most one consecutive frame")
	scene._toggle_map()
	ck(scene.map_open and scene.map.texture!=null,"Existing actual planet map opens")
	scene._toggle_map()
	ck(not scene.map_open,"Map closes normally")
	print("CHUNK_STREAM_PRIORITY checks=",checks," failures=",failures," observed_deferrals=",observed_deferrals," max_waited_run=",max_waited_run)
	scene.queue_free();await process_frame;quit(1 if failures else 0)
