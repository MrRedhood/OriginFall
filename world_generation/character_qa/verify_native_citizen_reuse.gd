extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const Presenter=preload("res://game/scripts/citizen_visual_presenter.gd")
const Resolver=preload("res://game/scripts/citizen_appearance_resolver.gd")
const CitizenView=preload("res://game/scripts/native_citizen_view.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func cleanup(path:String)->void:
	var d:=DirAccess.open(path)
	if d!=null:
		for file in d.get_files():d.remove(file)
func wait_actor(scene:Node,id:String)->bool:
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		if scene.visual_nodes.has(id) and is_instance_valid(scene.visual_nodes[id]):return true
		await process_frame
	return false
func wait_page(scene:Node)->bool:
	var deadline:=Time.get_ticks_msec()+15000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if not scene._camera_view_dirty and scene.terrain_stream.pending.is_empty() and scene.visual_jobs.is_empty() and scene.presenter.pending.is_empty():return true
	return false
func budget(scene:Node)->void:
	var s:Dictionary=scene.citizen_view.stats()
	ck(s.actors<=8 and s.jobs<=8 and s.markers<=100 and s.cached_packs<=Presenter.MAX_PACKS and s.cached_materials<=Presenter.MAX_MATERIALS,"Bounded representatives, jobs, marker cells and pack/material LRUs")
	ck(s.active_budget.actors<=Presenter.MAX_ACTIVE_ACTORS and s.active_budget.close<=Presenter.MAX_ACTIVE_CLOSE and s.active_budget.triangles<=Presenter.MAX_ACTIVE_TRIANGLES,"Actual presenter weakref/triangle ceilings")
	var cells:Dictionary={}
	for id in scene.visual_nodes:
		var actor:Node3D=scene.visual_nodes[id]
		ck(scene.rows.has(id) and actor.get_meta("citizen_entity_id")==id and actor.get_meta("native_world_key")==scene.session.world_key and actor.get_meta("native_cell")==scene.rows[id].native_cell,"Actor identity and exact completed native cell")
		ck(actor.position.is_equal_approx(scene.render_position(scene.rows[id].native_cell)) and not cells.has(actor.get_meta("native_cell")),"No duplicated cell representatives or interpolated native positions")
		cells[actor.get_meta("native_cell")]=true
	for c in scene.marker_nodes:
		var mark:Label3D=scene.marker_nodes[c]
		var ids:Array=mark.get_meta("entity_ids")
		ck(not ids.is_empty() and ids.all(func(id):return scene.rows.has(id) and scene.rows[id].native_cell==c),"Co-located marker IDs derived from completed page")
func day_step(scene:Node)->bool:
	var start:int=int(scene.session.last_state.day)
	var result:Dictionary=scene.advance_day(32)
	if not result.ok:return false
	var deadline:=Time.get_ticks_msec()+12000
	while scene.pending_step and Time.get_ticks_msec()<deadline:await process_frame
	return int(scene.session.last_state.day)==start+1 and int(scene.session.last_state.pending_days)==0
func row(id:String,cell:Vector2i,species:String="SPC-000001",stage:String="adult",sex:String="male")->Dictionary:
	return {"entity_id":id,"native_cell":cell,"display_name":"QA "+id,"species_id":species,"visual_stage":stage,"sex":sex,"appearance_seed":"qa-"+id}
func settle_helper(view:RefCounted,target:int)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while Time.get_ticks_msec()<deadline:
		view.service()
		if view.actors.size()==target and view.jobs.is_empty() and view.stats().pending_pack=="":return true
		await process_frame
	return false
func run_projection_fixtures()->void:
	# Test-only completed-page projections using real imported registered
	# visual assets, not synthetic native inhabitants or a gameplay mode.
	var art:=Resolver.new();ck(art.load_catalog(),"Real current checked visual registry")
	var p:=Presenter.new();var holder:=Node3D.new();root.add_child(holder)
	var view:=CitizenView.new();view.bind(holder,art,p);view.reset_world("qa-projection-only",Vector2i.ZERO)
	var rows:Dictionary={
		"infant":row("infant",Vector2i(-2,0),"SPC-000001","infant","female"),
		"static":row("static",Vector2i(0,0),"SPC-000011","adult","female"),
		"adult":row("adult",Vector2i(2,0))
	}
	var moves:Dictionary=view.observe_completed_page("qa-projection-only",0,rows)
	ck(moves.is_empty() and view.reconcile(rows,"qa-projection-only",0,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",moves),"Initial pure presentation receipt")
	ck(await settle_helper(view,3),"Real infant/resting, static distant and adult packs instantiated")
	if view.actors.size()!=3:view.release_tree();holder.queue_free();return
	var ids:Dictionary={}
	for id in view.actors:ids[id]=view.actors[id].get_instance_id()
	var static_actor:Node3D=view.actors.static
	ck(static_actor.get_node_or_null("CitizenMotion")==null and static_actor.get_meta("native_motion")=="static","Actual deliberately static R1 variant")
	ck(view.actors.infant.get_meta("native_motion")=="resting","Actual authored infant resting only")
	for id in rows:rows[id].native_cell+=Vector2i(0,1)
	moves=view.observe_completed_page("qa-projection-only",1,rows)
	ck(moves.size()==3 and view.reconcile(rows,"qa-projection-only",1,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",moves),"Consecutive test-only cell receipt")
	for id in ids:ck(view.actors[id].get_instance_id()==ids[id],"Same checked actor retained across cell changes")
	ck(view.stats().walks==1 and view.actors.adult.get_meta("native_motion")=="last_day_walk","Only actual authored adult walk selected")
	ck(view.actors.infant.get_meta("native_motion")=="resting" and not view.actors.infant.has_meta("native_walk_day"),"Moving infant never receives walk")
	ck(view.actors.static.get_meta("native_motion")=="static" and not view.actors.static.has_meta("native_walk_day"),"Static tier never receives fabricated motion")
	var walks:int=view.stats().walks
	# Same-day refresh, skipped day and forged caller event cannot replay.
	moves=view.observe_completed_page("qa-projection-only",1,rows)
	ck(moves.is_empty() and view.reconcile(rows,"qa-projection-only",1,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",moves) and view.stats().walks==walks,"Same completed day never retriggers")
	rows.adult.native_cell+=Vector2i(0,1)
	moves=view.observe_completed_page("qa-projection-only",3,rows)
	ck(moves.is_empty() and view.reconcile(rows,"qa-projection-only",3,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",moves) and view.stats().walks==walks and view.actors.adult.get_meta("native_motion")=="idle","Skipped observed day never infers a route or walk")
	var forged:Dictionary={"adult":{"day":3,"from":Vector2i(2,0),"to":rows.adult.native_cell}}
	ck(view.reconcile(rows,"qa-projection-only",3,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",forged) and view.stats().walks==walks,"Caller cannot replay an unobserved event")
	# Row disappearance is a view change only, never an asserted death.
	var removed:WeakRef=weakref(view.actors.static)
	rows.erase("static")
	moves=view.observe_completed_page("qa-projection-only",4,rows)
	view.reconcile(rows,"qa-projection-only",4,"adult",Vector2i.ZERO,false,"balanced","qa-motion-visual",moves)
	await process_frame;await process_frame
	ck(not view.actors.has("static") and removed.get_ref()==null and view.stats().active_budget.actors==2,"Departed receipt frees actor/budget")
	# Tier and appearance recipe changes legitimately replace only that actor.
	var prior_adult:WeakRef=weakref(view.actors.adult)
	view.reconcile(rows,"qa-projection-only",4,"adult",rows.adult.native_cell,true,"balanced","qa-motion-visual")
	ck(await settle_helper(view,1),"Explicit close tier replacement bounded to one actor")
	await process_frame;await process_frame
	ck(prior_adult.get_ref()==null and view.actors.adult.get_meta("native_visual_tier")=="R0" and view.stats().walks==walks,"LOD replacement does not replay earlier motion")
	var prior_close:WeakRef=weakref(view.actors.adult)
	rows.adult.appearance_seed="changed-visual-identity"
	view.reconcile(rows,"qa-projection-only",4,"adult",rows.adult.native_cell,true,"balanced","qa-motion-visual")
	ck(await settle_helper(view,1),"Changed authoritative appearance model ready")
	await process_frame;await process_frame
	ck(prior_close.get_ref()==null,"Changed authoritative appearance recipe replaces actor")
	var close_walks:int=view.stats().walks
	rows.adult.native_cell+=Vector2i(0,1)
	moves=view.observe_completed_page("qa-projection-only",5,rows)
	view.reconcile(rows,"qa-projection-only",5,"adult",rows.adult.native_cell,true,"balanced","qa-motion-visual",moves)
	ck(view.stats().walks==close_walks+1 and view.actors.adult.get_meta("native_motion")=="last_day_walk","Actual authored R0 walk follows consecutive projection receipt")
	var close_position:Vector3=view.actors.adult.position
	var cp:=view.actors.adult.get_node_or_null("CitizenMotion") as AnimationPlayer
	cp.advance(0.25)
	ck(view.actors.adult.position==close_position,"Close rig walk remains in place")
	# Effective graphics profile applies lower representative cap without
	# changing marker identities or requesting a different simulation page.
	rows.clear()
	for i in range(9):rows[str(i+1)]=row(str(i+1),Vector2i(i,0))
	view.observe_completed_page("qa-projection-only",6,rows)
	view.reconcile(rows,"qa-projection-only",6,"1",Vector2i.ZERO,false,"balanced","qa-motion-visual")
	ck(await settle_helper(view,8) and view.markers.size()==9,"Balanced profile <= eight representatives, all exact markers")
	var retained:int=view.actors["1"].get_instance_id()
	var mark_id:int=view.markers[Vector2i.ZERO].get_instance_id()
	view.reconcile(rows,"qa-projection-only",6,"1",Vector2i.ZERO,false,"low","qa-motion-visual")
	await process_frame;await process_frame
	ck(view.actors.size()==4 and view.markers.size()==9 and view.actors["1"].get_instance_id()==retained and view.markers[Vector2i.ZERO].get_instance_id()==mark_id,"Performance profile reuses retained four and preserves grouped markers")
	ck(view.stats().active_budget.actors==4 and view.stats().cached_packs<=Presenter.MAX_PACKS and view.stats().max_jobs<=8,"Actual bounded weakref/cache after quality drop")
	# Same ID and appearance in a new session must not reuse previous-world nodes.
	var old_session:WeakRef=weakref(view.actors["1"])
	view.reset_world("qa-new-session",Vector2i.ZERO)
	view.observe_completed_page("qa-new-session",5,rows)
	view.reconcile(rows,"qa-new-session",5,"1",Vector2i.ZERO,false,"low","qa-motion-visual")
	ck(await settle_helper(view,4),"New-session projection models ready")
	await process_frame;await process_frame
	ck(old_session.get_ref()==null and view.actors["1"].get_meta("native_world_key")=="qa-new-session","Session change never retains an old actor")
	view.clear_world();await process_frame;await process_frame
	ck(view.actors.is_empty() and view.markers.is_empty() and view.stats().active_budget.actors==0,"All projection actor weakref budget released")
	view.release_tree();p.clear_cache();holder.queue_free();await process_frame
func run()->void:
	ck(Session.available(),"Actual native canonical ABI")
	if failures:quit(1);return
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene);await process_frame
	ck(scene.start_world("20261227").ok,"Actual canonical five founders")
	var native_initial:String=scene.session.last_state.hash
	ck(await wait_actor(scene,"1"),"Real founder strategy rig")
	if not scene.visual_nodes.has("1"):quit(1);return
	var actor_id:int=scene.visual_nodes["1"].get_instance_id()
	var marker_id:int=scene.marker_nodes[Vector2i.ZERO].get_instance_id()
	var first:Dictionary=scene.citizen_view.stats()
	for i in range(20):
		scene.refresh_visuals({},false);await process_frame
	ck(scene.visual_nodes["1"].get_instance_id()==actor_id and scene.marker_nodes[Vector2i.ZERO].get_instance_id()==marker_id,"Twenty same-page reconciliations reuse exact representative and marker")
	var after_refresh:Dictionary=scene.citizen_view.stats()
	ck(after_refresh.builds==first.builds and after_refresh.pack_requests==first.pack_requests and after_refresh.marker_builds==first.marker_builds and after_refresh.reuses>=20,"No actor or pack allocation churn for unchanged page")
	ck(scene.session.refresh_state().hash==native_initial and after_refresh.walks==0,"Read-only refresh preserves native hash and never invents motion")
	budget(scene)
	# Selection changes a representative of a shared cell without duplicate actors.
	ck(scene.select_citizen("2") and await wait_actor(scene,"2"),"Select other real founder in same native cell")
	ck(scene.visual_nodes.size()==1 and scene.marker_nodes[Vector2i.ZERO].get_instance_id()==marker_id,"Same-cell marker reused; exactly one representative")
	ck(scene.select_citizen("1") and await wait_actor(scene,"1"),"Return to actual Om")
	actor_id=scene.visual_nodes["1"].get_instance_id()
	scene.management_panel.open_drawer();scene.management_panel.show_page(0);await process_frame
	var travel:Dictionary=scene.suggest_selected(Vector2i(0,-33))
	ck(travel.ok and travel.reply==1 and scene.session.last_state.day==0 and scene.citizen_view.stats().walks==0,"Accepted native travel suggestion does not itself animate")
	var prior_cell:=Vector2i.ZERO
	var baseline_builds:int=scene.citizen_view.stats().builds
	for actual_cell in [Vector2i(0,-11),Vector2i(0,-22),Vector2i(0,-32),Vector2i(0,-33)]:
		var prior_walks:int=scene.citizen_view.stats().walks
		ck(await day_step(scene),"Actual native day completed")
		ck(scene.rows.has("1") and scene.rows["1"].native_cell==actual_cell,"Actual consecutive native cell receipt")
		ck(scene.visual_nodes.has("1") and scene.visual_nodes["1"].get_instance_id()==actor_id,"Same actual Om actor retained across native movement")
		var actor:Node3D=scene.visual_nodes["1"]
		var event:Dictionary=actor.get_meta("native_observed_travel",{})
		ck(event.get("from")==prior_cell and event.get("to")==actual_cell and event.get("day")==int(scene.session.last_state.day),"Observed consecutive receipt recorded, not inferred route")
		ck(scene.citizen_view.stats().walks==prior_walks+1 and actor.get_meta("native_motion")=="last_day_walk","One actual authored walk for changed native cell")
		var player:=actor.get_node_or_null("CitizenMotion") as AnimationPlayer
		ck(player!=null and player.is_playing() and str(player.current_animation)=="clip_01","Actual registered walk animation playing")
		var exact:Vector3=scene.render_position(actual_cell)
		if player!=null:player.advance(0.25)
		ck(actor.position==exact,"Authored pose stays at exact recorded cell; no route interpolation")
		if player!=null and prior_cell==Vector2i.ZERO:
			var cycle:float=player.current_animation_length
			player.advance(cycle+0.01)
			ck(actor.get_meta("native_motion")=="idle" and str(player.current_animation)=="clip_00" and actor.position==exact,"One authored walk cycle returns to idle, still at exact cell")
		ck("walk-in-place" in scene._detail.text and "no exact route" in scene._detail.text,"Explicit last-observed-day motion label")
		var before_pan:int=scene.citizen_view.stats().walks
		scene.refresh_visuals({},false);await process_frame
		ck(scene.visual_nodes["1"].get_instance_id()==actor_id and scene.citizen_view.stats().walks==before_pan,"Same-day focus refresh cannot replay motion")
		prior_cell=actual_cell
		budget(scene)
	ck(scene.citizen_view.stats().builds-baseline_builds<4,"Actual Om movement avoids former per-day model rebuilding (other representatives may be added)")
	var walk_count:int=scene.citizen_view.stats().walks
	var movement_hash:String=scene.session.last_state.hash
	# Cross anchor threshold with Om still inside the new completed page.
	ck(scene.focus_native_cell(Vector2i(0,-65)) and await wait_page(scene),"Actual nearby camera pan crosses render origin")
	ck(scene.render_origin_cell!=Vector2i.ZERO and scene.rows.has("1") and scene.visual_nodes.has("1") and scene.visual_nodes["1"].get_instance_id()==actor_id,"Rebase retains same visible native identity")
	ck(scene.visual_nodes["1"].position==scene.render_position(Vector2i(0,-33)) and scene.citizen_view.stats().walks==walk_count,"Exact rebased cell and no motion replay")
	ck(scene.session.refresh_state().hash==movement_hash,"Actual camera rebase preserves authoritative hash")
	# Far camera eviction, then same-day return, cannot replay old travel.
	var departed:WeakRef=weakref(scene.visual_nodes["1"])
	ck(scene.focus_native_cell(Vector2i(1000,1000)) and await wait_page(scene),"Far actual view evicts former residents")
	await process_frame;await process_frame
	ck(not scene.visual_nodes.has("1") and departed.get_ref()==null,"No stale actor after view departure")
	ck(scene.focus_native_cell(Vector2i(0,-33)) and await wait_page(scene) and await wait_actor(scene,"1"),"Same-day return to actual resident")
	ck(scene.citizen_view.stats().walks==walk_count and scene.visual_nodes["1"].get_meta("native_motion")!="last_day_walk","No replay after recenter/load of same-day model")
	# R0 close tier on actual resident, no re-add of old motion.
	scene.select_citizen("1");scene.inspect_close=true
	var mid_ref:WeakRef=weakref(scene.visual_nodes["1"])
	scene.refresh_visuals()
	ck(await wait_actor(scene,"1"),"Real close actor")
	ck(scene.visual_nodes["1"].get_meta("native_visual_tier")=="R0" and scene.visual_nodes.size()==1 and scene.citizen_view.stats().walks==walk_count,"Actual close tier no old-day walk")
	await process_frame;await process_frame
	ck(mid_ref.get_ref()==null,"Replaced tier released")
	budget(scene)
	var close_actor_id:int=scene.visual_nodes["1"].get_instance_id()
	ck(scene.open_regional_map(),"Actual regional modal")
	var hidden_builds:int=scene.citizen_view.stats().builds
	for i in 8:await process_frame
	var hidden_player:=scene.visual_nodes["1"].get_node_or_null("CitizenMotion") as AnimationPlayer
	ck(not scene._citizens.visible and not hidden_player.is_playing() and scene.citizen_view.stats().builds==hidden_builds,"Hidden map stops skeletal playback and model builds")
	ck(await day_step(scene),"Actual native day may advance while regional map is open")
	for i in 8:await process_frame
	ck(scene.citizen_view.stats().builds==hidden_builds and scene.citizen_view.stats().walks==walk_count,"Completed-day reconciliation while modal does not instantiate or animate hidden actors")
	scene.regional_map.close_map();await process_frame
	ck(scene._citizens.visible and await wait_actor(scene,"1") and scene.visual_nodes["1"].get_instance_id()==close_actor_id and scene.citizen_view.stats().walks==walk_count,"Map close reuses actor and resumes only idle")
	# Real checkpoint load creates a fresh world identity from unchanged native state.
	var path:=ProjectSettings.globalize_path("user://native_citizen_reuse_checkpoint");cleanup(path)
	var saved:Dictionary=scene.save_world(path)
	var old_world:String=scene.session.world_key
	var old_actor:WeakRef=weakref(scene.visual_nodes["1"])
	ck(saved.ok and scene.load_world(path).ok and scene.session.world_key!=old_world and scene.session.last_state.hash==saved.hash,"Exact native checkpoint / new session")
	ck(await wait_actor(scene,"1"),"Actual restored actor")
	await process_frame;await process_frame
	ck(old_actor.get_ref()==null and scene.visual_nodes["1"].get_meta("native_world_key")==scene.session.world_key and scene.citizen_view.stats().walks==walk_count,"No stale world actor or restored-day replay")
	budget(scene)
	# Actual fast scheduler with explicit frame deltas; coalesced page gaps
	# cannot generate non-consecutive walking, and unchanged actors are reused.
	scene.inspect_close=false;scene.refresh_visuals()
	ck(await wait_actor(scene,"1"),"Strategy tier after restore")
	scene.set_process(false)
	scene.time_controller.set_speed(3);scene.time_controller.resume()
	var fast_start:int=int(scene.session.last_state.day)
	var fast_builds:int=scene.citizen_view.stats().builds
	var reuse_start:int=scene.citizen_view.stats().reuses
	var before_day:int=int(scene.current_page.day)
	var last_walks:int=scene.citizen_view.stats().walks
	var gap_observed:=false
	for i in 12:
		await process_frame;scene._process(1.0/12.0)
		var shown:int=int(scene.current_page.get("day",before_day))
		var now_walks:int=scene.citizen_view.stats().walks
		if shown>before_day+1:
			gap_observed=true;ck(now_walks==last_walks,"Coalesced nonconsecutive completed pages never invent walk")
		before_day=shown;last_walks=now_walks
	scene._pause_native_time()
	ck(int(scene.session.last_state.day)>fast_start and gap_observed and scene.citizen_view.stats().reuses>reuse_start,"Fast actual time coalesced views with retained actors")
	for i in 8:
		await process_frame;scene._process(0.1)
	budget(scene)
	var snap:Dictionary=scene.citizen_view.stats()
	var paused_hash:String=scene.session.last_state.hash
	for i in 8:
		scene.refresh_visuals({},false);await process_frame;scene._process(0.1)
	ck(scene.session.refresh_state().hash==paused_hash and scene.citizen_view.stats().builds==snap.builds,"Paused same-page refresh creates no actors or native changes")
	print("NATIVE_CITIZEN_NATIVE_METRICS ",scene.citizen_view.stats()," fast_build_delta=",scene.citizen_view.stats().builds-fast_builds)
	var presenter_ref:RefCounted=scene.presenter
	cleanup(path);scene.queue_free();await process_frame;await process_frame
	ck(presenter_ref.active_budget().actors==0 and presenter_ref.pending.is_empty(),"Scene teardown drains pending pack and releases all actor weakrefs")
	presenter_ref=null
	await run_projection_fixtures()
	print("NATIVE_CITIZEN_REUSE checks=",checks," failures=",failures)
	quit(1 if failures else 0)
