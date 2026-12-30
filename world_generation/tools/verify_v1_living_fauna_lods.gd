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
	print("V1_LIVING_FAUNA_LOD_QA checks=%d failures=%d model=%s"%( [checks,failures,str(entity.model_id)] ))
	quit(1 if failures else 0)
