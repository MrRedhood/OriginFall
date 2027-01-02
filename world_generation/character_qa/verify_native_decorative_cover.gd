extends SceneTree
const Cover=preload("res://game/scripts/native_decorative_cover.gd")
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func settle(scene:Node)->Dictionary:
	var deadline:=Time.get_ticks_msec()+12000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		OS.delay_msec(2)
		var snapshot:Dictionary=scene.decorative_cover.view_snapshot()
		if not scene._camera_view_dirty and scene.terrain_stream.pending.is_empty() and snapshot.pending==0:return snapshot
	ck(false,"native cover did not settle")
	return scene.decorative_cover.view_snapshot()

func fingerprint(snapshot:Dictionary)->Array:
	var rows:Array=[]
	for r in snapshot.rows:
		rows.append("%d:%d:%d:%s:%s:%s:%s"%[r.cell.x,r.cell.y,r.terrain,r.kind,str(r.offset),str(r.scale),str(r.yaw)])
	rows.sort()
	return rows

func validate_rows(snapshot:Dictionary,terrain:Dictionary,origin:Vector2i,key:String)->void:
	var quality:Dictionary=Cover.QUALITY[snapshot.profile]
	ck(snapshot.failed.is_empty() and snapshot.instances<=quality.instances and snapshot.triangles<=quality.triangles and snapshot.batches<=5 and snapshot.cached_packs<=4,"actual batch/mesh/triangle budget")
	var counts:Dictionary={}
	var exact:=0
	for r in snapshot.rows:
		var c:Vector2i=Cover.chunk_of(r.cell)
		var valid:=terrain.has(c)
		if valid:
			var tile:Node=terrain[c]
			valid=tile.get_meta("native_world_key")==key and int(tile.get_meta("native_terrain"))==r.terrain
		ck(valid and Cover.PALETTES.has(r.terrain) and r.kind in Cover.PALETTES[r.terrain],"cover only in actual observed legal terrain")
		ck(r.offset.x>0 and r.offset.x<100 and r.offset.y>0 and r.offset.y<100 and r.offset.distance_squared_to(Vector2(50,50))>=196,"cell-only decor within cell and away from shared citizen diagram")
		var local:Vector2i=r.cell-origin
		var expected:=Vector3(float(local.x)*100+r.offset.x,0,float(local.y)*100+r.offset.y)
		if r.position.is_equal_approx(expected):exact+=1
		if r.has("gpu_readback"):ck(r.gpu_readback.is_equal_approx(expected),"actual renderer transform readback")
		var slot:="%d:%d:%s"%[r.cell.x,r.cell.y,str(r.offset)]
		ck(not counts.has(slot),"no duplicated decorative positions");counts[slot]=true
	ck(exact==snapshot.instances,"all uploaded MultiMesh transform positions match stable local native cell offsets")
	ck(snapshot.rows.size()==snapshot.instances,"visible rows count matches MultiMesh instances")

func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"actual native seed")
	var hash_before:String=scene.session.last_state.hash
	var first:Dictionary=await settle(scene)
	validate_rows(first,scene.terrain_nodes,scene.render_origin_cell,scene.session.world_key)
	ck(first.instances>0,"actual visible decor")
	var calls:int=scene.session.chunk_queries
	var rebuilds:int=first.rebuilds
	for i in 8:await process_frame
	ck(scene.session.chunk_queries==calls and scene.decorative_cover.view_snapshot().rebuilds==rebuilds,"stable camera produces no queries or decor rebuild")
	var first_fingerprint:=fingerprint(first)
	# Actual native camera / rebase / quality changes. Cover doesn't own or
	# query native world, no resource count/biology records get introduced.
	for focus in [Vector2i(63,0),Vector2i(65,0),Vector2i(0,-33),Vector2i(19999999,-20000000),Vector2i(-20000000,19999999),Vector2i.ZERO]:
		ck(scene.focus_native_cell(focus),"valid actual native camera")
		var snapshot:Dictionary=await settle(scene)
		validate_rows(snapshot,scene.terrain_nodes,scene.render_origin_cell,scene.session.world_key)
	ck(fingerprint(scene.decorative_cover.view_snapshot())==first_fingerprint,"pan away/back keeps exact cosmetic placement")
	for profile in ["low","high","balanced"]:
		scene.set_graphics_preferences({"schema":1,"profile":profile,"fps_cap":60})
		var snapshot:Dictionary=await settle(scene)
		ck(snapshot.profile==profile,"actual graphics profile applied")
		validate_rows(snapshot,scene.terrain_nodes,scene.render_origin_cell,scene.session.world_key)
	ck(fingerprint(scene.decorative_cover.view_snapshot())==first_fingerprint,"quality restore repeats exact decorative placement")
	ck(scene.session.refresh_state().hash==hash_before,"all cover view operations preserve authoritative hash")
	var checkpoint:=ProjectSettings.globalize_path("user://native_cover_qa")
	var saved:Dictionary=scene.save_world(checkpoint);ck(saved.ok and saved.hash==hash_before,"actual save unchanged")
	var pending:Dictionary=scene.session.step(1,1)
	ck(pending.ok and pending.pending_days>0,"actual pending native work")
	calls=scene.session.chunk_queries;rebuilds=scene.decorative_cover.view_snapshot().rebuilds
	scene.focus_native_cell(Vector2i(1000,1000))
	for i in 5:await process_frame
	ck(scene.session.chunk_queries==calls and scene.decorative_cover.view_snapshot().rebuilds==rebuilds,"native pending day: no chunk queries or cosmetic recomputation")
	var loaded:Dictionary=scene.load_world(checkpoint);ck(loaded.ok and scene.session.last_state.hash==saved.hash,"restore authoritative state")
	scene.focus_native_cell(Vector2i.ZERO)
	var restored:Dictionary=await settle(scene)
	ck(fingerprint(restored)==first_fingerprint,"world token change on restore does not alter cosmetic pattern")
	# Isolate renderer with controlled class receipt nodes to test all nine
	# classifications and worst-case density. Not a native scenario/stock.
	var holder:=Node3D.new();root.add_child(holder)
	var p:=Cover.new();holder.add_child(p)
	var tile:=MeshInstance3D.new();tile.set_meta("native_world_key","qa-class-receipt");tile.set_meta("native_chunk",Vector2i.ZERO);holder.add_child(tile)
	var receipt:Dictionary={Vector2i.ZERO:tile}
	var max_count:=0;var max_triangles:=0
	for terrain in range(1,10):
		tile.set_meta("native_terrain",terrain)
		ck(p.schedule(receipt,"qa-class-receipt",Vector2i(16,16),Vector2i.ZERO,"high"),"controlled legal terrain class")
		for i in range(1000):
			var old_batches:int=p.view_snapshot().batches
			p.service();await process_frame
			ck(p.view_snapshot().batches-old_batches<=1,"at most one new decorative batch per service")
			OS.delay_msec(2)
			if p.view_snapshot().pending==0:break
		var snapshot:Dictionary=p.view_snapshot()
		validate_rows(snapshot,receipt,Vector2i.ZERO,"qa-class-receipt")
		if terrain in [5,6]:ck(snapshot.instances==0,"never add cover on river/lake")
		elif terrain==8:ck(snapshot.instances>0 and snapshot.rows.all(func(r):return r.kind=="stone"),"desert has generic stones only")
		else:ck(snapshot.instances>0,"terrain class has compatible cover")
		max_count=maxi(max_count,snapshot.instances);max_triangles=maxi(max_triangles,snapshot.triangles)
	ck(max_count<=800 and max_triangles<=160000,"worst-case controlled class budgets")
	holder.queue_free();scene.queue_free();await process_frame;await process_frame
	# Actual native menu forwards committed quality, without opening or
	# modifying the independent simulation. Immediate exit drains loads.
	var controller:Node=load("res://game/ui/world_menu_controller.tscn").instantiate()
	root.add_child(controller);await process_frame
	controller.menu.settings["graphics"]={"schema":1,"profile":"low","fps_cap":60}
	controller.menu.show_play();await process_frame
	var button:Button=controller.menu.find_child("NativeSettlementButton",true,false)
	ck(button!=null and not button.disabled,"native actual menu entry")
	button.pressed.emit()
	var native_loaded:bool=await controller.await_world_instance()
	var native:Node=controller.world
	ck(native_loaded and not controller.is_loading_world() and native.graphics_preferences.profile=="low","committed menu graphics profile forwarded to native scene")
	if not native_loaded:controller.free();quit(1);return
	ck(native.start_world("20261227").ok,"fresh native world after menu")
	await process_frame
	ck(native.decorative_cover.view_snapshot().profile=="low","actual native cover uses low profile")
	# Exercise the same real return and audio ownership teardown as the
	# native menu regression. Freeing an active controller directly leaves
	# detached mixer playback references alive until the next audio tick.
	native._request_exit()
	ck(native._leave_dialog.visible,"Actual native menu return confirmation")
	native._leave_dialog.confirmed.emit()
	await process_frame;await process_frame
	ck(controller.world==null and controller.menu.visible and not is_instance_valid(native),"Actual native scene retired before controller teardown")
	ck(is_instance_valid(controller.audio_director) and controller.audio_director.audio_snapshot().music_playing,"Actual return-to-menu score active")
	ck(await controller.audio_director.drain_shutdown(),"Actual native cover fixture releases the detached audio decoder")
	ck(controller.audio_director.shutdown_drained() and controller.audio_director.audio_snapshot().simultaneous==0 and not controller.audio_director.audio_snapshot().music_loaded,"No retained playable audio owner")
	controller.free();await process_frame;await process_frame
	print("NATIVE_DECORATIVE_COVER checks=",checks," failures=",failures," max_instances=",max_count," max_triangles=",max_triangles)
	quit(1 if failures else 0)
