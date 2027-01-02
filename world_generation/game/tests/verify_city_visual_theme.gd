extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const CampStart=preload("res://tests/fixtures/confirm_camp.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Solid=preload("res://game/scripts/terrain_solid_canopy.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func click(control:Control)->void:
	var p:=Geometry.point(control,control.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=p;e.global_position=p;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		root.push_input(e,false)
	for i in 4:await process_frame
func run()->void:
	root.size=Vector2i(960,540)
	var controller=Controller.instantiate();root.add_child(controller);await process_frame
	controller.menu.settings["graphics"]={"schema":1,"profile":"low","fps_cap":35}
	controller.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=controller.menu.find_child("WorldSeed",true,false)
	seed.text="20261227";seed.text_changed.emit(seed.text)
	controller.menu.find_child("StartNewButton",true,false).pressed.emit()
	var ready:bool=await controller.await_world_instance()
	ck(ready,"Actual menu starts world")
	if not ready:quit(1);return
	var scene=controller.world
	ck(await CampStart.place(self,scene),"Actual player confirmed settlement")
	scene.living.game_speed=0.0
	var deadline:=Time.get_ticks_msec()+120000
	while Time.get_ticks_msec()<deadline and (not scene.pending.is_empty() or not scene.decoration_queue.is_empty() or not scene.pack_requests.is_empty() or scene.chunk_worker!=null):
		await create_timer(.05).timeout
	ck(scene.world.side_length_m==500000 and scene.graphics_preferences.profile=="low" and scene.workshop.living_population()==30,"Real fresh 500km Performance world and 30 people")
	var count:=0;var instances:=0;var triangles:=0;var original_triangles:=0
	var exact_ids:Dictionary={}
	for holder in scene.chunks.values():
		for node in holder.get_children():
			if node is MultiMeshInstance3D and node.multimesh!=null and node.multimesh.mesh!=null and node.multimesh.mesh.get_meta("originfall_solid_canopy",false):
				count+=1;instances+=node.multimesh.instance_count
				var n:=Solid.triangle_count(node.multimesh.mesh)
				triangles+=n*node.multimesh.instance_count
				original_triangles+=int(node.multimesh.mesh.get_meta("originfall_source_triangles",0))*node.multimesh.instance_count
				ck(n<=48 and node.multimesh.mesh.get_surface_count()==1,"Actual same source tree batch one surface and ≤48 triangles")
				var rows:Array=node.get_meta("inspect_items",[])
				ck(rows.size()==node.multimesh.instance_count,"Original inspectable flora instances preserved")
				for row in rows:
					ck(not exact_ids.has(row.id),"No duplicated live flora identity")
					exact_ids[row.id]=true
	if scene._v1_package():ck(count>0 and instances>0 and original_triangles>=triangles,"Actual imported solid canopy batches present and no added triangles")
	var b=scene.virtual_benchmark
	ck(is_instance_valid(b) and b._secondary_only and not b._panel.visible and not b._toggle.visible and not b.is_processing(),"No default diagnostic overlay or sampling")
	var h=scene.hud_layout
	await click(h._city_menu_toggle)
	ck(h._city_menu_panel.visible,"Actual city menu")
	await click(h._city_menu_tiles["City details"])
	ck(h._details.visible,"Actual status dialog")
	var performance:Button=h._details.find_child("WorldHUDVirtualBenchmark",true,false)
	ck(is_instance_valid(performance) and performance.is_visible_in_tree(),"Performance is a secondary action")
	if not is_instance_valid(performance):quit(1);return
	await click(performance)
	ck(not h._details.visible and b._panel.visible and b._toggle.visible and b.is_processing(),"Actual Performance opens existing diagnostics")
	await click(b._toggle)
	ck(not b._panel.visible and not b._toggle.visible and not b.is_processing(),"Closing diagnostics stops sampling")
	scene._refresh_readout_labels(0,true)
	var before:int=scene._readout_updates
	var state:String=JSON.stringify(scene.workshop.production.snapshot()).sha256_text()
	var start:=Time.get_ticks_usec()
	for i in range(1,1001):scene._refresh_readout_labels(i*16)
	var bounded:=Time.get_ticks_usec()-start
	var sampled:int=scene._readout_updates-before
	start=Time.get_ticks_usec()
	for i in range(1,1001):scene._refresh_readout_labels(i*16,true)
	var every:=Time.get_ticks_usec()-start
	ck(sampled==62,"Bounded 62 readout refreshes over 1000 synthetic 16ms render frames")
	ck(scene.life_label.text==scene.living.status_text(),"Exact latest life readout")
	ck(scene.workshop_status.text.contains("%d settlers"%scene.workshop.living_population()),"Exact latest settlement readout")
	ck(JSON.stringify(scene.workshop.production.snapshot()).sha256_text()==state and scene.living.game_speed==0.0,"Visual cadence changes no stocks or game clock")
	scene._refresh_readout_labels(Time.get_ticks_msec(),true)
	scene.menu_button.pressed.emit()
	ck(scene.leave_dialog.visible,"Actual return confirmation")
	scene.leave_dialog.confirmed.emit();await process_frame;await process_frame
	ck(controller.world==null and controller.menu.visible,"Actual return retires world")
	ck(await controller.audio_director.drain_shutdown(),"Menu teardown releases audio")
	controller.free();await process_frame;await process_frame
	print("CITY_VISUAL_THEME_QA checks=",checks," failures=",failures," canopy_batches=",count," canopy_instances=",instances," canopy_triangles=",triangles," original_canopy_triangles=",original_triangles," readout_calls=1000 refreshes=",sampled," bounded_usec=",bounded," unthrottled_usec=",every)
	quit(1 if failures else 0)
