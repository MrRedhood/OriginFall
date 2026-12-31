extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Policy=preload("res://game/scripts/v1_fauna_lod_policy.gd")
const Living=preload("res://game/scripts/living_world.gd")
var checks:=0
var failures:=0
func ck(v:bool,why:String)->void:
	checks+=1
	if not v:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("_run")
# Real imported cattle and hen models through the authoritative owned
# adapter and published 24-actor cap. This is a render stress fixture,
# not free production animals in an ordinary player settlement.
func _crowd_paused_test()->void:
	var w:=World.new()
	ck(w.configure_virtual(20261230,1500000,7),"actual crowded virtual world")
	var living:=Living.new();root.add_child(living);living.set_process(false);living.presenter.async_pack_loading=false
	ck(living._reset(w),"actual crowded ecology and roster")
	var pos:Array=[]
	for z in range(8):
		for x in range(8):
			var point:Array=w.from_global_meters(15000+x*100000,15000+z*100000)
			if w.sample(point[0],point[1],180).water=="none":
				pos=point;break
		if not pos.is_empty():break
	ck(not pos.is_empty(),"actual dry biome")
	if pos.is_empty():living.free();return
	w.set_anchor(pos[0],pos[1]);living.focus_lat=pos[0];living.focus_lon=pos[1]
	var animals:Array=[]
	for j in 12:
		for k in 2:
			var point:Array=w.geodesic(pos[0],pos[1],float(j*2),float(k*3))
			animals.append_array(living.ecology.admit_managed("qa:mobile-crowd:%d:%d"%[j,k],"PAN-000026" if k==0 else "PAN-000001",point[0],point[1],1,0))
	ck(animals.size()==24,"actual 24 managed adapter identities")
	living._publish()
	ck(living.actor_snapshots.size()==24,"actual full bounded view publication")
	living.game_speed=0.0;living.set_virtual_view_zoom(900)
	for i in 30:living._present(0.0)
	var stats:Dictionary=living.presenter.get_visual_counts()
	ck(stats.active==24 and stats.static_batch.instances==24 and stats.static_batch.triangles<=24*150,"actual authored 24 R2 meshes within the far budget")
	if stats.active!=24:living.free();return
	var hash:String=living.ecology.state_hash()
	var before:int=living.visual_applications
	var reuse:int=living.visual_reuses
	var tracks:Dictionary=living.display_tracks.duplicate(true)
	for i in 120:living._present(1.0/60)
	ck(living.visual_applications==before and living.visual_reuses-reuse==24*120 and living.display_tracks==tracks,"unchanged paused view reuses actual meshes and poses")
	living.set_virtual_view_zoom(100)
	for i in 5:living._present(1.0/60)
	ck(living.presenter.get_visual_counts().static_batch.instances==24,"camera zoom invalidates exact view")
	living.set_virtual_view_zoom(35)
	for i in 5:living._present(1.0/60)
	ck(living.presenter.get_visual_counts().near==6,"actual skinned near R1 limit")
	living.presenter.set_detail_limit(2)
	for i in 5:living._present(1.0/60)
	ck(living.presenter.get_visual_counts().near==2,"changed detail admission invalidates individual wrapper receipt")
	# Focus changes at the same zoom must still update the tier and keep
	# world coordinates unchanged. No new render-only ecological actor.
	var remote:Array=w.geodesic(pos[0],pos[1],1000.0,0.0)
	living.focus_lat=remote[0];living.focus_lon=remote[1]
	for i in 5:living._present(1.0/60)
	ck(living.presenter.get_visual_counts().static_batch.instances==24 and living.presenter.get_visual_counts().static_batch.triangles<=24*150,"actual pan invalidates camera signature without simulation")
	living.focus_lat=pos[0];living.focus_lon=pos[1];living.set_virtual_view_zoom(900)
	for i in 5:living._present(1.0/60)
	var id:String=living.actor_snapshots[0].id
	var token:int=living.presenter.normal_visual_token(id)
	living.presenter.remove_entity(id);living._present(1.0/60)
	ck(living.presenter.normal_visual_token(id)!=0 and living.presenter.normal_visual_token(id)!=token and living.presenter.get_visual_counts().active==24,"external removal invalidates exact wrapper token")
	before=living.visual_applications
	living._publish();living._present(1.0/60)
	ck(living.visual_applications-before==24,"new publication refreshes all actual visual roles")
	living.game_speed=1.0;living._present(1.0/60)
	ck(not living.presenter.get_entity_visual_state(id).visual_paused,"resuming releases paused visual state")
	# A busy calendar is the other real pause condition. It must refresh the
	# presenter once, then safely reuse until the authoritative day advances.
	living.calendar_target=1;living._present(1.0/60)
	ck(living.presenter.get_entity_visual_state(id).visual_paused,"busy calendar holds current pose")
	before=living.visual_applications;reuse=living.visual_reuses
	living._present(1.0/60)
	ck(living.visual_applications==before and living.visual_reuses-reuse==24,"actual busy calendar unchanged-pose reuse")
	ck(living.ecology.state_hash()==hash,"all view transitions leave exact ecology state unchanged")
	living.free()

func _run()->void:
	var world:=World.new()
	ck(world.configure_virtual(42981),"actual virtual world")
	var living:=Living.new()
	root.add_child(living)
	living.set_process(false)
	living.game_speed=0.0
	living.presenter.async_pack_loading=false
	ck(living._reset(world),"actual virtual ecology+roster reset")
	if not living.ecology:
		quit(1);return
	var land:Array[float]=[]
	for z in range(10):
		for x in range(10):
			var geo:=world.from_global_meters((x+.5)*100000.0,(z+.5)*100000.0)
			var sample:=world.sample(geo[0],geo[1],180)
			if sample.water=="none" and not living.ecology.native_candidates(geo[0],geo[1]).is_empty():
				land=geo;break
		if not land.is_empty():break
	ck(not land.is_empty(),"actual seeded eligible habitat")
	if land.is_empty():quit(1);return
	ck(living.ecology.activate_region(land[0],land[1])>0,"actual seeded ecology")
	var entities:Dictionary=living.ecology.entities
	ck(not entities.is_empty(),"actual actors exist")
	if entities.is_empty():quit(1);return
	# Focus on the first native verified actor, not a fabricated scene node.
	var selected:String=str(entities.keys()[0])
	var entity:Dictionary=entities[selected]
	living.focus_lat=float(entity.lat);living.focus_lon=float(entity.lon)
	world.set_anchor(living.focus_lat,living.focus_lon)
	living._publish()
	var found:=false
	for a in living.actor_snapshots:
		if a.id==selected:found=true;break
	ck(found,"actual authority snapshot contains selected actor")
	if not found:quit(1);return
	var canonical_hash:String=living.ecology.state_hash()
	var static_only:bool=Policy.static_only(str(entity.species_id))
	for stage in [[35.0,"R1",static_only],[180.0,"R1",true],[900.0,"R2",true],[35.0,"R1",static_only]]:
		living.set_virtual_view_zoom(float(stage[0]))
		for i in 30:living._present(0.0)
		var state:Dictionary=living.presenter.get_entity_visual_state(selected)
		ck(not state.is_empty(),"actual presenter role "+str(stage[1]))
		ck(str(state.get("mesh_name","")).ends_with("_"+str(stage[1])),"camera chooses "+str(stage[1])+": "+str(state))
		ck(bool(state.get("batched",false))==bool(stage[2]),"camera static/near branch "+str(stage[1]))
		ck(living.ecology.state_hash()==canonical_hash,"render-only zoom leaves ecology state hash unchanged")
		var token:int=living.presenter.normal_visual_token(selected)
		var before:int=living.visual_reuses
		living._present(0.0)
		ck(living.presenter.normal_visual_token(selected)==token and token!=0,"unchanged visual token")
		ck(living.visual_reuses>before,"receipt reuse when exact tier/transform unchanged")
	ck(living.ecology.state_hash()==canonical_hash,"all LOD passes preserve actual ecology")
	living.presenter.clear_entities()
	living.queue_free();await process_frame
	_crowd_paused_test()
	print("V1_LIVING_FAUNA_LOD_QA checks=%d failures=%d model=%s"%( [checks,failures,str(entity.model_id)] ))
	quit(1 if failures else 0)
