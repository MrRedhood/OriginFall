extends SceneTree
## Seeded compact actual menu, camp and construction scene oracle. No synthetic
## stock/worker writes. Run with an isolated XDG_DATA_HOME; generated world
## never saved. Read-only injected needs projection only tests pictogram size.
const Menu=preload("res://game/ui/world_menu_controller.tscn")
const CampConfirm=preload("res://tests/fixtures/confirm_camp.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
const SEED:=-2026122917
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
	else:print("PASS ",why)
func wait_for(test:Callable,timeout_ms:int=60000)->bool:
	var end:=Time.get_ticks_msec()+timeout_ms
	while not test.call() and Time.get_ticks_msec()<end:await create_timer(.025).timeout
	return test.call()
func _initialize()->void:call_deferred("run")
func yard_state(scene,id:String)->Dictionary:
	return scene.workshop.construction.progress(id)
func project_width(camera:Camera3D,sprite:Sprite3D,logical_width:float)->float:
	var span:float=root.get_visible_rect().size.y if camera.keep_aspect==Camera3D.KEEP_HEIGHT else root.get_visible_rect().size.x
	var factor:=2.0*tan(deg_to_rad(camera.fov)*.5) if camera.projection==Camera3D.PROJECTION_PERSPECTIVE else camera.size
	return sprite.pixel_size*logical_width*span/factor
func advance_one_day(scene,day:int)->bool:
	scene.living.game_speed=2.0
	var okay:=await wait_for(func():return scene.workshop.synchronized(day) and scene.workshop.construction.current_day()==day,90000)
	scene.living.game_speed=0.0
	return okay
func run()->void:
	root.size=Vector2i(1600,720)
	var c:=Menu.instantiate()
	var base:="user://qa_visual_construction_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	c.storage=Storage.new(base);root.add_child(c)
	await process_frame
	c.menu.show_play();c.menu.seed_editor.text=str(SEED);c.menu._start_new()
	ck(await c.await_world_instance(150000),"actual menu creates world")
	var scene=c.world
	if scene==null:quit(1);return
	ck(await wait_for(func():return not c.is_loading_world() and scene.worker==null and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled,180000),"actual terrain ready and legal founding control")
	ck(await CampConfirm.place(self,scene),"actual physical settlement confirmation")
	if scene.workshop.camp==null:quit(1);return
	scene.living.game_speed=0.0
	scene.set_graphics_preferences({"schema":1,"profile":"low","fps_cap":60})
	ck(await wait_for(func():return not str(scene.workshop.construction.starter_yard_id).is_empty(),30000),"actual founding queues starter storage yard")
	var yard:String=scene.workshop.construction.starter_yard_id
	if yard.is_empty():quit(1);return
	var point:Array=scene.workshop.camp.point
	var site:Dictionary=scene.workshop.construction.get_instance(yard)
	var ll:Array=scene.world.local_xy(float(site.lat),float(site.lon))
	# Bring the actual starter worksite into the player's ordinary view, no stock changes.
	scene.target.x=float(ll[0]);scene.target.z=float(ll[1]);scene.zoom=45.0;scene._update_camera();scene.workshop_dirty=true
	ck(await wait_for(func():return scene.building_presenter._visible_nodes.has(yard) and scene.building_presenter._status_badges.has(yard),30000),"actual construction site + icon in scene")
	var view=scene.building_presenter
	var work=scene.settler_view
	if not view._visible_nodes.has(yard) or not view._status_badges.has(yard):quit(1);return
	var initial:Dictionary=yard_state(scene,yard);var node:MeshInstance3D=view._visible_nodes[yard]
	var badge:Sprite3D=view._status_badges[yard]
	var white:Color=node.material_override.albedo_color
	ck(initial.stage_action=="collect" and initial.material_done==0 and badge.get_meta("phase")=="collect" and badge.get_meta("progress_bp")==0,"actual initial empty delivery bar")
	ck(white.r>.95 and white.g>.95 and white.b>.9 and white.a<.8 and node.get_node_or_null("ArchitecturalOutline")!=null,"actual translucent ivory construction and source line contour")
	ck(badge is Sprite3D and badge.fixed_size and not badge.no_depth_test and badge.texture.get_width()==112 and absf(project_width(scene.camera,badge,112.0)-68.0)<.5,"actual 68px building pictogram+fill, no text node")
	ck(scene.workshop.survival.living_count()==30 and scene.workshop.construction.current_day()==0,"all original citizens and zero hidden progression")
	ck(await wait_for(func():return work.v1_metrics().visible_total==30 and work.v1_metrics().individual_actors==12 and work.v1_metrics().fallback_instances==0,30000),"actual Performance profile shows 12 rigs plus 18 exact crowd")
	# Real first day: all required construction goods reserved, no labor yet.
	ck(await advance_one_day(scene,1),"actual player speed progresses one full day")
	ck(await wait_for(func():return view._status_badges.has(yard) and view._status_badges[yard].get_meta("phase")=="build",10000),"actual first material transfer switches visual to hammer stage")
	var delivered:Dictionary=yard_state(scene,yard);badge=view._status_badges[yard]
	ck(delivered.material_done==delivered.material_total and delivered.labor_done==0 and badge.get_meta("progress_bp")==0,"actual separate delivered materials and starting labor progress")
	var assignments:Dictionary=scene.workshop.careers.construction_visual_assignments(1)
	ck(await wait_for(func():return not work._construction_rows.is_empty(),10000),"actual named construction rows reach citizen scene")
	ck(not assignments.is_empty() and work._construction_rows.values().all(func(row):return assignments.has(row.entity_id) and assignments[row.entity_id].action==row.action and assignments[row.entity_id].source==row.source),"visual rows are exact actual named delivery shifts")
	# Props must only be actual visible individual rig hand attachments.
	ck(await wait_for(func():return not work._work_props.is_empty(),15000),"actual named carrier receives visible rig prop in Performance profile")
	var props_after_delivery:Dictionary={}
	for idx in work._work_props:
		var p=work._work_props[idx]
		var row:Dictionary=work._construction_rows[idx]
		props_after_delivery[row.entity_id]=p.action
	ck(props_after_delivery.keys().all(func(id):return assignments.has(id) and assignments[id].action==props_after_delivery[id]),"no anonymous/made-up material prop")
	print("ACTUAL_DELIVERY_VISUAL assignments=",assignments.size()," rows=",work._construction_rows.size()," rigs=",work.actors.size()," props=",props_after_delivery.size()," routes=",work._travel.size())
	# A real speed-2 tick moves the actual visible carrier and rig while
	# retaining the finite stock receipt in the simulation.
	var mover:int=-1
	for idx in work._work_props:
		if work._work_props[idx].action=="collect":mover=idx;break
	if mover>=0:
		var last:Vector3=work._targets[mover].pos
		scene.living.game_speed=2.0
		ck(await wait_for(func():return work._targets[mover].pos.distance_to(last)>.20,1500),"actual visible cargo carrier moves during selected speed")
		scene.living.game_speed=0.0
	# Second day: actual paid yard is completed and starter inventory is deposited.
	ck(await advance_one_day(scene,2),"actual next day builds starter yard")
	ck(await wait_for(func():return scene.workshop.construction.is_operational(yard) and view._visible_nodes.has(yard) and view._visible_nodes[yard].get_node_or_null("StarterSupplyPiles")!=null,30000),"real completed yard renders actual grouped opening supplies")
	if not view._visible_nodes.has(yard):quit(1);return
	node=view._visible_nodes[yard];var piles=node.get_node_or_null("StarterSupplyPiles") as MeshInstance3D
	var group_rows:Array=scene.workshop.construction.starter_storage_groups()
	var expected_groups:Dictionary={}
	for row in group_rows:expected_groups[row.resource]=int(expected_groups.get(row.resource,0))+int(row.units)
	var actual_groups:Dictionary={}
	if piles!=null:
		for row in piles.get_meta("groups",[]):actual_groups[row.resource]=int(actual_groups.get(row.resource,0))+int(row.units)
	ck(piles!=null and not actual_groups.is_empty() and actual_groups==expected_groups,"actual rendered pile groups match finite owned custody exactly")
	await process_frame
	await process_frame
	var old_outline:=node.get_node_or_null("ArchitecturalOutline") as MeshInstance3D
	print("COMPLETE_VISUAL_STATE ",JSON.stringify({"badge":view._status_badges.has(yard),"override":node.material_override!=null,"outline":old_outline!=null,"outline_visible":old_outline!=null and old_outline.is_visible_in_tree(),"published":view.view_snapshot().meshes.get(yard,{})}))
	ck(not view._status_badges.has(yard) and node.material_override==null and (old_outline==null or not old_outline.is_visible_in_tree()),"complete site no longer has displayed work icon, outline or ivory shell")
	ck(scene.workshop.production.audit().valid and scene.workshop.survival.living_count()==30,"real stock and all surviving residents conserved")
	# Real imported actors, detached renderer-only needs projection; exact
	# gameplay needs are never mutated or invented in production.
	var roster:Dictionary=scene.workshop.survival.render_roster(work.V1_INSTANCE_CAP)
	for row in roster.people:row.thermal_feels="cold";row.need_alert=""
	work._sync_thermal_indicators(roster.people,scene.target,scene.zoom)
	ck(work.thermal_indicator_count()>0 and work.thermal_indicator_count()<=work.THERMAL_MARKER_LIMIT,"actual nearby imported residents show bounded need pictograms")
	var widths:Array=[]
	for idx in work._thermal_markers:
		var marker:Sprite3D=work._thermal_markers[idx];var actor:Node3D=marker.get_parent()
		var actor_scale:=maxf(.05,actor.global_basis.get_scale().length()/sqrt(3.0))
		widths.append(project_width(scene.camera,marker,48.0)*actor_scale)
	ck(not widths.is_empty() and widths.all(func(v):return absf(float(v)-22.0)<.5),"actual 22px projection symbolic size (not a measured Android screenshot)")
	# Let additional actual finite starter custody deliveries finish, then
	# recheck newly visible water and all held-group counts.
	ck(await advance_one_day(scene,3),"actual additional provision delivery day")
	ck(await wait_for(func():return scene.workshop.construction.starter_storage_groups().any(func(r):return "water" in str(r.resource)) and node.get_node_or_null("StarterSupplyPiles")!=null,15000),"actual stored water arrives after starter food")
	if node.get_node_or_null("StarterSupplyPiles")!=null:
		var all_groups:Dictionary={}
		for row in scene.workshop.construction.starter_storage_groups():all_groups[row.resource]=int(all_groups.get(row.resource,0))+int(row.units)
		var projected:Dictionary={}
		for row in node.get_node("StarterSupplyPiles").get_meta("groups",[]):projected[row.resource]=int(projected.get(row.resource,0))+int(row.units)
		ck(all_groups==projected,"all currently held groups remain exact after additional supply delivery")
		print("STARTER_YARD_DAY3 ",all_groups)
	# Actual now-stocked shelter construction order, from the ordinary named
	# owner command path with exact free terrain and finite yard materials.
	var before_piles:Mesh=node.get_node("StarterSupplyPiles").mesh
	var before_pile_signature:Variant=node.get_node("StarterSupplyPiles").get_meta("visual_signature",[]).duplicate(true)
	ck(await advance_one_day(scene,4),"additional ration/supply day")
	await wait_for(func():return node.get_node_or_null("StarterSupplyPiles")!=null,10000)
	await process_frame;await process_frame
	var after_piles:MeshInstance3D=node.get_node("StarterSupplyPiles")
	ck((after_piles.mesh==before_piles)==(after_piles.get_meta("visual_signature",[])==before_pile_signature),"actual pallet meshes reused exactly when real material stages and layout are unchanged")
	scene.workshop.set_site_async_generation(false)
	var next_site:Array=[]
	for radius in [20.0,30.0,40.0]:
		for angle in 12:
			var qpoint:Array=scene.world.geodesic(point[0],point[1],radius*cos(TAU*angle/12),radius*sin(TAU*angle/12))
			var q:Dictionary=scene.workshop.construction.assess("BLD-000001",qpoint[0],qpoint[1],4,scene.workshop.current_techs(),scene.workshop.current_era(),0,"standard",0,0)
			if q.ok:next_site=qpoint;break
		if not next_site.is_empty():break
	ck(not next_site.is_empty(),"real multi-stage lean-to site available")
	if not next_site.is_empty():
		var place:Dictionary=scene.workshop.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":next_site[0],"lon":next_site[1],"accept_conditional":true},4)
		ck(place.ok,"actual first player shelter construction order")
		if place.ok:
			var shelter:String=place.instance.id
			var xx:Array=scene.world.local_xy(next_site[0],next_site[1])
			scene.target.x=xx[0];scene.target.z=xx[1];scene._update_camera();scene.workshop_dirty=true
			ck(await advance_one_day(scene,5),"actual shelter ground anchor supply work")
			ck(await advance_one_day(scene,6),"actual first shelter hammer shift then more stages")
			var builders:Dictionary=scene.workshop.careers.construction_visual_assignments(6)
			ck(builders.values().any(func(r):return r.action=="build" and bool(r.site_open)),"actual building remains visibly underway after named hammer shift")
			ck(await wait_for(func():return work._work_props.values().any(func(p):return p.action=="build"),15000),"actual staged imported actor shows hand hammer for named open construction")
			ck(work._work_props.size()<=work.WORK_PROP_LIMIT and work.v1_metrics().individual_actors<=12,"actual named hammer props retain Performance caps")
	print("FEEDBACK_LIVE_VISUAL_QA checks=",checks," failures=",failures," starter_groups=",actual_groups," citizen_icon_widths=",widths," initial_deliverers=",props_after_delivery.size())
	var director=c.audio_director
	scene.world_return.emit()
	await wait_for(func():return c.world==null,30000)
	if director!=null:await director.drain_shutdown()
	c.queue_free();await process_frame;quit(1 if failures else 0)
