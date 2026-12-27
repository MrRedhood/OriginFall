extends SceneTree
const Optimized=preload("res://game/scripts/living_world.gd")
const Plant=preload("res://tests/counting_plant_ecology.gd")
const Journal=preload("res://vegetation_state.gd")
var checks:=0
var failures:=0
func expect(ok:bool,message:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(message)
func _initialize()->void:
	call_deferred("_test")
func _test()->void:
	var seed:=20261227
	var species:="PLT-000001"
	var plants=Plant.new(seed)
	for key in plants.profiles:
		if plants.profiles[key].get("edible_capacity",0)>0 and not plants.profiles[key].water_habitat:
			species=key;break
	var prepared:Dictionary={}
	for chunk in range(25):
		var rows:Array[Dictionary]=[]
		for i in range(64):
			var id:="PLANT:%d:%d:%d"%[seed,chunk,i]
			expect(plants.register_initial(id,species,{"temperature_c":20.0,"humidity":0.6}),"real registered plant")
			if i%8==0:
				expect(plants.consume_forage(id,100000)>0,"real depletion")
				expect(plants.visual_stage(id)=="harvested","harvested authoritative state")
			rows.append({"id":id,"asset":species,"lat":0.0,"lon":0.0})
		prepared[Vector2i(chunk,0)]=rows
	var updated:=Optimized.new()
	updated.plants=plants
	var before:=plants.snapshot()
	plants.stage_reads=0;plants.scale_reads=0
	var start:=Time.get_ticks_usec()
	for c in prepared:updated.watch_chunk(c,prepared[c])
	var new_us:=Time.get_ticks_usec()-start
	var new_reads:int=plants.stage_reads
	expect(new_reads==1600,"new one-pass new-ID scan proven")
	expect(updated.visual_stages.size()==200 and updated.visual_scales.size()==200,"real harvested projections retained while visible")
	expect(plants.snapshot()==before,"render-only watch preserves actual plant authority")
	expect(updated.watched_candidates.size()==1600 and updated.watched_by_chunk.size()==25,"matching projection membership")
	var changed_id:="PLANT:%d:0:1"%seed
	expect(plants.consume_forage(changed_id,100000)>0,"real later resource depletion")
	updated._refresh_plants()
	expect(updated.vegetation_visual(changed_id,species).state=="harvested","authoritative later publish updates watched plant")
	var persistent_before:=plants.snapshot()
	for c in prepared:updated.unwatch_chunk(c)
	expect(updated.watched_candidates.is_empty() and updated.watched_by_chunk.is_empty(),"unwatched candidate membership empty")
	expect(updated.visual_stages.is_empty() and updated.visual_scales.is_empty(),"render-only cache bounded after unload")
	expect(plants.snapshot()==persistent_before and plants.view(changed_id).edible==0,"unload preserves harvested actual stock")
	updated.watch_chunk(Vector2i.ZERO,prepared[Vector2i.ZERO])
	expect(updated.vegetation_visual(changed_id,species).state=="harvested","reload actual depletion, never resets stock")
	var first_id:String=prepared[Vector2i.ZERO][0].id
	updated.watch_chunk(Vector2i.ZERO,[prepared[Vector2i.ZERO][1]])
	expect(not updated.watched_candidates.has(first_id) and not updated.visual_stages.has(first_id),"replacement watch removes stale cache")
	updated.clear_watches()
	expect(updated.visual_stages.is_empty() and updated.visual_scales.is_empty(),"map jump clears render projection")
	expect(plants.snapshot()==persistent_before,"map jump preserves authoritative snapshot")
	# Repeated stream-in/out of genuine registered plants must never retain
	# offscreen render records or mutate the authoritative plant stock.
	var peak_cache:=0
	for cycle in range(8):
		for c in prepared:updated.watch_chunk(c,prepared[c])
		peak_cache=maxi(peak_cache,updated.visual_stages.size())
		expect(updated.visual_stages.size()<=updated.watched_candidates.size(),"render state bounded by current visible candidates")
		for c in prepared:updated.unwatch_chunk(c)
		expect(updated.visual_stages.is_empty() and updated.visual_scales.is_empty(),"repeat stream evicts render projection")
	expect(plants.snapshot()==persistent_before,"repeated stream preserves all authoritative stocks")
	# Trees cut by an already accepted ecological operation have a separate
	# in-progress falling journal. That visual event must survive unload.
	var journal:=Journal.new(seed)
	var tree:=""
	for key in journal.bindings:
		if journal.bindings[key].get("can_fell",false) and plants.profiles.get(key,{}).get("wood_capacity",0)>0 and not plants.profiles[key].water_habitat:
			tree=key;break
	expect(not tree.is_empty(),"actual canonical tree profile and felling binding")
	var tree_id:="PLANT:%d:999:999"%seed
	expect(plants.register_initial(tree_id,tree,{"temperature_c":20.0,"humidity":0.6}),"actual tree registered")
	expect(plants.fell(tree_id)>0,"actual accepted wood transaction")
	expect(journal.transition_accepted(tree_id,tree,"fell",10.0,1.4),"real falling journal event")
	updated.journal=journal
	updated.fall_ids[tree_id]=tree
	updated.visual_seconds=11.0
	var journal_before:=journal.snapshot()
	updated.watch_chunk(Vector2i(999,0),[{"id":tree_id,"asset":tree}])
	expect(updated.vegetation_visual(tree_id,tree).state=="falling","falling state projected")
	updated.unwatch_chunk(Vector2i(999,0))
	expect(updated.fall_ids.has(tree_id) and journal.snapshot()==journal_before,"unwatch leaves active accepted falling journal")
	updated.clear_watches()
	expect(updated.fall_ids.has(tree_id) and journal.snapshot()==journal_before,"map jump leaves active accepted falling journal")
	updated.watch_chunk(Vector2i(999,0),[{"id":tree_id,"asset":tree}])
	expect(updated.vegetation_visual(tree_id,tree).state=="falling" and plants.view(tree_id).wood==0,"rewatch retains falling journal and actual depleted wood")
	updated.clear_watches()
	print("LIVING_PROJECTION_TESTS ",checks-failures,"/",checks," new_reads=",new_reads," new_us=",new_us," retained_new=",updated.visual_stages.size()," peak_visible_cache=",peak_cache," repeated_cycles=",8," authoritative_plants=",plants.plants.size())
	updated.free()
	quit(1 if failures else 0)
