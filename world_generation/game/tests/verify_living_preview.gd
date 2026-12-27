extends SceneTree
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var scene=load("res://planet_preview.tscn").instantiate();root.add_child(scene)
	var deadline:=Time.get_ticks_msec()+150000
	while (not is_instance_valid(scene.living) or not scene.living.ready_for_life or scene.chunks.size()<25 or scene.living.placed_animals==0) and Time.get_ticks_msec()<deadline:
		await create_timer(.1).timeout
	if not scene.living.ready_for_life or scene.chunks.size()!=25 or scene.living.placed_animals==0:push_error("actual living preview not populated");quit(1);return
	var count:int=scene.living.ecology.entities.size();var plants:int=scene.living.plants.plants.size()
	print("LIVE PREVIEW animals=",count," rendered=",scene.living.placed_animals," plants=",plants," chunks=",scene.chunks.size())
	scene.living.cut_nearest()
	var clock:=Time.get_ticks_msec()+12000
	while scene.living.pending_cut and Time.get_ticks_msec()<clock:await create_timer(.05).timeout
	if scene.living.ecology.wood_harvested<=0:push_error("tree harvest did not connect");quit(1);return
	print("LIVE FELL wood=",scene.living.ecology.wood_harvested," visual falls=",scene.living.fall_ids.size())
	scene.living.request_days(2)
	var end:=Time.get_ticks_msec()+60000
	while scene.living.calendar_target>0 and Time.get_ticks_msec()<end:await create_timer(.05).timeout
	if scene.living.ecology.tick/21600<2:push_error("calendar did not progress");quit(1);return
	print("LIVE CALENDAR day=",scene.living.ecology.tick/21600," births=",scene.living.ecology.event_counts.births," plants=",scene.living.plants.plants.size())
	scene.queue_free();quit()
