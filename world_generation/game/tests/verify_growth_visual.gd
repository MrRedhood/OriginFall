extends SceneTree
const Presenter=preload("res://game/scripts/animal_animation_presenter.gd")
const Plants=preload("res://plant_ecology.gd")
func _initialize()->void:
	call_deferred("_run")
func _run()->void:
	var p:=Presenter.new();root.add_child(p)
	await process_frame
	var ratios=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/juvenile_growth_scales.json")).models
	var ratio:float=ratios["JUV-PAN-000026"].scale_to_adult_height
	var snapshot={"id":"growth-test","species_id":"JUV-PAN-000026","taxon_model_id":"PAN-000026","life_stage":"juvenile","juvenile_visual_available":true,"juvenile_growth_ratio":ratio,"growth_progress":0.0}
	if not p.show_entity(snapshot,Vector3.ZERO,0,"walk"):push_error(p.get_last_error());quit(1);return
	var start:float=p.get_entity_visual_state("growth-test").visual_scale
	snapshot.growth_progress=0.5;p.show_entity(snapshot,Vector3.ZERO,0,"walk")
	var middle:float=p.get_entity_visual_state("growth-test").visual_scale
	snapshot.growth_progress=.999;p.show_entity(snapshot,Vector3.ZERO,0,"walk")
	var end:float=p.get_entity_visual_state("growth-test").visual_scale
	if not (start==1 and middle>start and end>middle):push_error("calf does not grow progressively");quit(1);return
	snapshot.species_id="PAN-000026";snapshot.life_stage="adult";p.show_entity(snapshot,Vector3.ZERO,0,"walk")
	if absf(p.get_entity_visual_state("growth-test").visual_scale-1)>0.001:quit(1);return
	var tree:=Plants.new(20261227);var id="PLANT:20261227:10:10"
	if not tree.register_initial(id,"PLT-000155",{"temperature_c":12,"humidity":.5}):quit(1);return
	var wood:=tree.fell(id)
	var age_limit:int=tree.profiles["PLT-000155"].growth_ticks
	# A felled pine cannot instantly regrow; elapsed game years required.
	tree.advance_budget(365,10000)
	var early:float=tree.visual_scale(id)
	if wood<=0 or age_limit<3650 or early>=1:push_error("pine growth should take years");quit(1);return
	while tree.clock<age_limit+100:tree.advance_budget(age_limit+100,10000)
	if tree.view(id).stage!="mature":push_error("pine did not grow with elapsed game days");quit(1);return
	print("GROWTH VISUAL calf=",start,"→",middle,"→",end," adult switch valid; pine after game year=",early," mature days=",age_limit)
	p.queue_free();quit()
