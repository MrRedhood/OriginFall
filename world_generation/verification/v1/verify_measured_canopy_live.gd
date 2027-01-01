extends SceneTree
## A/B exact V1 staged scene observer. Run with identical current source
## and two staged geometry overlay variants; never modify real save files.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const V=preload("res://game/scripts/virtual_world.gd")
const SEED:=20261230
const TARGETS:=["PLT-000001","PLT-000026","PLT-000028","PLT-000029","PLT-000147","PLT-000149"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func wait_for(condition:Callable,ms:int=90000)->bool:
	var end:=Time.get_ticks_msec()+ms
	while not condition.call() and Time.get_ticks_msec()<end:await create_timer(.03).timeout
	return bool(condition.call())
func mesh_triangles(mesh:Mesh)->int:
	var n:=0
	for s in mesh.get_surface_count():
		var count:int=mesh.surface_get_array_index_len(s)
		if count<=0:count=mesh.surface_get_array_len(s)
		n+=count/3
	return n
func projection(scene)->Dictionary:
	var source_rows:Array=[];var counts:Dictionary={};var keys:Dictionary={}
	var natural_triangles:=0;var natural_surfaces:=0
	for c:Vector2i in scene.chunks:
		for item in scene.chunks[c].get_children():
			if not item is MultiMeshInstance3D or not item.has_meta("inspect_items") or item.multimesh==null:continue
			var rows:Array=item.get_meta("inspect_items")
			if rows.is_empty():continue
			var mesh:Mesh=item.multimesh.mesh
			var tier:String=item.get_meta("flora_lod_tier","state")
			var id:String=str(rows[0].asset)
			var row:Dictionary=counts.get(id,{"instances":0,"triangles":0,"surfaces":0,"tiers":{}})
			row.instances+=rows.size();row.triangles+=mesh_triangles(mesh)*rows.size();row.surfaces+=mesh.get_surface_count()
			row.tiers[tier]=int(row.tiers.get(tier,0))+rows.size();counts[id]=row
			natural_triangles+=mesh_triangles(mesh)*rows.size();natural_surfaces+=mesh.get_surface_count()
			for p in rows:
				source_rows.append([str(p.id),str(p.asset),str(scene.world.origin_chunk+c),str(p.position),p.rotation,p.scale,p.get("growth_scale",1.0)])
				keys[p.id]=true
	source_rows.sort_custom(func(a,b):return str(a)<str(b))
	var picks:Array=[]
	for hit in scene._inspect_candidates():
		if hit.kind=="natural":picks.append(str(hit.id))
	picks.sort()
	return {"natural_triangles":natural_triangles,"natural_surfaces":natural_surfaces,"source_rows":source_rows.size(),"unique_source_ids":keys.size(),"source_metadata_hash":JSON.stringify(source_rows).sha256_text(),"natural_pick_count":picks.size(),"natural_pick_hash":JSON.stringify(picks).sha256_text(),"by_id":counts}
func EXPECTED_R1(id:String)->int:
	return int({"PLT-000001":200,"PLT-000026":184,"PLT-000028":176,"PLT-000029":184,"PLT-000147":152,"PLT-000149":196}[id])
func run()->void:
	root.size=Vector2i(1600,720)
	var future:bool=not "--baseline" in OS.get_cmdline_user_args()
	ck(ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1","actual staged compact project required")
	var controller:=Menu.instantiate();root.add_child(controller);await process_frame
	controller.menu.show_play();controller.menu.seed_editor.text=str(SEED);controller.menu._start_new()
	await controller.await_world_instance()
	var scene=controller.world
	ck(scene!=null,"actual menu scene")
	if scene==null:quit(1);return
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	ck(await wait_for(func():return scene.worker==null and scene.world is V and scene.workshop!=null and scene.workshop.ready),"actual V2 owner")
	if scene.workshop==null or not scene.workshop.ready:quit(1);return
	ck(await wait_for(func():return scene.camp_picker!=null and not scene.camp_picker.confirm.disabled and scene.chunks.size()==scene.needed_cells.size() and scene.virtual_horizon.resident.size()==36),"actual legal camp and terrain")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:quit(1);return
	scene._place_camp();scene.living.game_speed=0;scene.zoom=38.0;scene._update_camera();scene._schedule()
	ck(await wait_for(func():return scene.chunks.size()==25 and scene.virtual_horizon.resident.size()==36 and scene.decoration_queue.is_empty() and scene.pack_requests.is_empty() and scene._flora_lod_swaps.is_empty() and scene.settler_view.v1_metrics().visible_total==30 and scene.settler_view.v1_metrics().fallback_instances==0),"actual fully settled compact scene")
	scene.set_process(false);scene.living.set_process(false)
	ck(scene._virtual_citizen_art_ready and scene.settler_view.v1_metrics().v1_enabled,"actual V1 citizen derivatives active")
	var p:=projection(scene)
	for id in TARGETS:
		ck(scene.flora_lod.mobile_far.has(id)==future,"expected exact V1 admission "+id)
		ck(p.by_id.has(id) and p.by_id[id].tiers.has("R2" if future else "R1"),"actual real same-seed selected far tier "+id)
	ck(not scene.flora_lod.mobile_far.has("PLT-000052") and p.by_id.get("PLT-000052",{}).get("tiers",{}).has("R1"),"fern held R1 in actual scene")
	ck(p.by_id.get("PLT-000055",{}).get("tiers",{}).has("R2"),"existing Willow exact admitted role")
	var citizen_ids:Array=[]
	for hit in scene.settler_view.inspection_candidates():citizen_ids.append(hit.id)
	citizen_ids.sort()
	ck(citizen_ids.size()==30,"all 30 real citizen pick identities")
	var result:Dictionary={"candidate":future,"seed":SEED,"zoom":scene.zoom,"geometry":scene._virtual_geometry_metrics(),"natural":p,"citizen_ids_hash":JSON.stringify(citizen_ids).sha256_text(),"population_hash":JSON.stringify(scene.workshop.survival.snapshot()).sha256_text(),"stock_hash":JSON.stringify(scene.workshop.production.snapshot()).sha256_text(),"plant_hash":JSON.stringify(scene.living.plants.snapshot()).sha256_text(),"ecology_hash":scene.living.ecology.state_hash(),"gpu_draw_calls":null}
	# Candidate-only actual source transaction after the read-only A/B receipt.
	# Select an existing visible newly-admitted R2 tree, pay the normal
	# authoritative gathering transaction and observe the original R1 fall.
	if future and "--fall" in OS.get_cmdline_user_args():
		var context:Dictionary=scene._workshop_context()
		var best:=INF
		var chosen:Dictionary={}
		for items in scene.chunk_natural.values():
			for item in items:
				if item.asset not in TARGETS or not scene.workshop.gathering.bindings.get(item.asset,{}).get("lanes",{}).has("wood"):continue
				if scene.living.vegetation_visual(item.id,item.asset).state!="mature":continue
				var distance:float=scene.world.distance_m(context.lat,context.lon,item.lat,item.lon)
				if distance<best:best=distance;chosen=item
		ck(not chosen.is_empty() and best<160.0,"actual visible nearby newly admitted timber source")
		if not chosen.is_empty():
			var rid:String=scene.workshop.gathering.bindings[chosen.asset].lanes.wood
			var before:int=scene.workshop.production.available(rid)
			var transfer:Dictionary=scene.workshop.gather_plant(scene.living.ecology,chosen,"wood",context.lat,context.lon)
			ck(transfer.ok and int(transfer.units)>0 and scene.workshop.production.available(rid)==before+int(transfer.units),"actual finite stock credited by normal owner")
			if transfer.ok:
				scene.living.accept_gather_visual(transfer.source_id,transfer.asset,transfer.kind)
				scene.set_process(true)
				ck(await wait_for(func():return scene.falling_nodes.any(func(row):return row.item.id==chosen.id),20000),"actual accepted newly-admitted tree fall rebuild")
				scene.set_process(false)
				for row in scene.falling_nodes:
					if row.item.id!=chosen.id:continue
					scene.living.visual_seconds=float(scene.living.journal.state(chosen.id).time)+2.0
					var v:Dictionary=scene.living.vegetation_visual(chosen.id,chosen.asset)
					var expected:Transform3D=scene.living.journal.apply_visual(row.base,v)
					scene._update_vegetation_motion()
					ck(v.state=="falling" and v.mesh==chosen.asset+"_R1" and float(v.fall_angle)>0.0 and expected.basis!=row.base.basis and not row.node.has_meta("flora_lod_asset"),"actual original R1 fall presentation retained")
					ck(mesh_triangles(row.node.multimesh.mesh)==EXPECTED_R1(chosen.asset),"actual rendered falling triangles original R1")
					ck(scene.living.plants.view(chosen.id).wood==0 and scene.workshop.production.audit().valid,"actual harvested source depleted and inventory audit valid")
					result["accepted_fall"]={"id":chosen.id,"species":chosen.asset,"units":transfer.units,"resource":rid,"actual_R1_triangles":mesh_triangles(row.node.multimesh.mesh),"journal_angle":v.fall_angle}
					break
	print("MEASURED_CANOPY_LIVE_QA checks=",checks," failures=",failures," evidence=",JSON.stringify(result))
	controller.queue_free();await process_frame;quit(int(failures>0))
