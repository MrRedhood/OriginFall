extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func day(s,budget:int=32)->bool:
	var r:Dictionary=s.step(1,budget)
	while r.ok and r.pending_days>0:r=s.step(0,budget)
	return r.ok
func finish(s,id:String)->bool:
	for i in 60:
		var p:Dictionary=s.processing_page(int(id),1)
		if not p.ok or p.rows.is_empty():return false
		if int(p.rows[0].state)==2:return true
		if int(p.rows[0].state)==3:return false
		if not day(s):return false
	return false
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	var desk=scene.native_farm_panel
	ck(not desk.body.visible and desk.toggle.custom_minimum_size.y>=48,"Collapsed cultivation panel")
	ck(scene.start_world("20261227",true).ok,"Canonical founders")
	var s=scene.session
	scene.management_panel.show_page(1);desk.refresh(true);ck(s.farm_queries==0,"No collapsed read")
	desk.toggle.pressed.emit();desk.refresh(true)
	ck(desk.cards[0].disabled and desk.cards[1].disabled and desk.cards[2].disabled,"No invented camp or crop")
	var hash_before:String=s.last_state.hash
	ck(not s.propose_processing("4","1",12).ok and s.refresh_state().hash==hash_before,"Native nonexistent camp")
	for i in 3:ck(day(s),"Actual day")
	scene._refresh_complete();ck(scene.select_site("1") and scene.select_citizen("4"),"Real voluntary camp")
	desk.refresh(true)
	var r:Dictionary=s.farm_status("1")
	ck(r.ok and r.crop==null and r.goods[12]==0 and r.raw[0]==0 and r.soil.supported and r.soil.current==85,"Actual initial soil and empty food/seed")
	ck(desk.cards[0].disabled and desk.cards[1].disabled and desk.cards[2].disabled and desk.requirements[0].text.contains("Missing Food"),"Actual missing stock blockers")
	desk.policy.button_pressed=true
	ck(s.farm_status("1").soil_enabled and desk.policy.button_pressed,"Real optional soil care policy")
	hash_before=s.last_state.hash
	ck(not s.propose_processing("4","1",14).ok and s.refresh_state().hash==hash_before,"Native impossible early harvest")
	var reads:int=s.farm_queries
	for i in 10:desk.refresh()
	ck(s.farm_queries==reads and s.refresh_state().hash==hash_before,"Read-only same-context bound")
	scene.management_panel.show_page(0);desk.refresh(true)
	ck(s.farm_queries==reads,"Hidden no read")
	scene.management_panel.show_page(1);desk.refresh()
	ck(scene.post_supply_selected(0,6,100).ok and scene.post_supply_selected(1,30,100).ok,"Actual voluntary food/water supply")
	for i in range(3,18):ck(day(s),"Actual elapsed supply day")
	scene._refresh_complete();ck(scene.select_citizen("1"),"Actual local adult recipe proposer")
	desk.refresh(true);r=s.farm_status("1")
	ck(r.ok and int(r.raw[0])>=2 and not desk.cards[0].disabled,"Actual seed selection prerequisites")
	var food_before:int=r.raw[0]
	desk.cards[0].pressed.emit()
	var seed_job:String=desk._selected
	var p:Dictionary=s.processing_page(int(seed_job),1)
	ck(p.ok and p.rows[0].recipe==12 and p.rows[0].state==1 and p.rows[0].worker=="0" and p.rows[0].raw[0]==2,"Actual seed escrow and no assigned worker")
	if not p.ok or p.rows.is_empty():scene.queue_free();quit(1);return
	r=s.farm_status("1")
	ck(r.raw[0]==food_before-2 and r.goods[12]==0 and r.crop==null,"Native food reserved, not instant seed")
	var seed_save:=ProjectSettings.globalize_path("user://farm_seed_job_checkpoint")
	ck(scene.save_world(seed_save).ok,"Save actual select-seed escrow")
	var part:Dictionary=s.step(1,1)
	ck(part.ok and part.pending_days>0,"Actual partial day")
	hash_before=s.last_state.hash;reads=s.farm_queries;desk.refresh(true)
	ck(desk.cards[0].disabled and desk.cancel_button.disabled and s.farm_queries==reads,"Pending farm read/write withheld")
	ck(s._request("farm_status 1").get("status")==3 and s._request("soil_policy 0").get("status")==3 and s.refresh_state().hash==hash_before,"Native pending guards")
	while part.ok and part.pending_days>0:part=s.step(0,32)
	ck(part.ok and finish(s,seed_job),"Actual voluntary seed work")
	r=s.farm_status("1")
	ck(int(s.last_state.day)==20 and r.goods[12]==1 and r.crop==null,"Completed real seed, no crop")
	scene._refresh_complete();scene.select_site("1");scene.select_citizen("1");desk.refresh(true)
	ck(not desk.cards[1].disabled and desk.requirements[1].text.contains("Crop seed 1/1"),"Actual planting prerequisite")
	desk.cards[1].pressed.emit();var plant_job:String=desk._selected
	r=s.farm_status("1")
	ck(r.goods[12]==0 and r.crop==null and s.processing_page(int(plant_job),1).rows[0].goods[12]==1,"Native seed escrow, no instant plant")
	ck(finish(s,plant_job),"Actual voluntary planting work")
	r=s.farm_status("1")
	ck(r.crop!=null and int(r.crop.planted_day)==22 and r.crop.growth==0 and r.sown=="1" and r.soil.planted_fertility==85,"Actual planted crop ownership and initial growth")
	scene._refresh_complete();scene.select_site("1");desk.refresh(true)
	ck(desk.crop_label.text.contains("0/20") and desk.cards[2].disabled and desk.cards[1].disabled,"Visible growth and invalid duplicate planting/harvest")
	hash_before=s.last_state.hash
	ck(not s.propose_processing("1","1",14).ok and s.refresh_state().hash==hash_before,"Native rejects unripe crop harvest")
	var grow_save:=ProjectSettings.globalize_path("user://farm_growth_checkpoint")
	var saved:Dictionary=scene.save_world(grow_save)
	ck(saved.ok,"Actual crop checkpoint")
	for i in range(22,49):
		if not day(s):ck(false,"Actual crop day");break
	r=s.farm_status("1")
	ck(r.crop.ripe and r.crop.growth==20 and r.crop.irrigated==3 and r.crop["yield"]==11 and r.irrigated_total=="3","Actual elapsed weather-dependent ripe crop and irrigation")
	scene._refresh_complete();scene.select_site("1");scene.select_citizen("2");desk.refresh(true)
	ck(not desk.cards[2].disabled and desk.crop_label.text.contains("11 native food") and desk.crop_label.text.contains("actual irrigation 3"),"Actual ripe yield and water")
	var before_harvest:int=r.raw[0]
	desk.cards[2].pressed.emit();var harvest_job:String=desk._selected
	ck(s.farm_status("1").harvested=="0","No instant harvest")
	ck(finish(s,harvest_job),"Actual voluntary harvest job")
	r=s.farm_status("1")
	ck(int(s.last_state.day)==51 and r.crop==null and r.harvested=="11" and r.soil.harvests==1 and r.soil.current==80 and r.soil.depleted=="5","Actual harvest food and soil loss")
	p=s.processing_page(int(harvest_job),1)
	ck(p.rows[0].result_units==11 and r.raw[0]>=before_harvest+11,"Actual crop output into owned native camp stock")
	scene._refresh_complete();scene.select_site("1");desk.refresh(true)
	ck(desk.status.text.contains("11 food harvested") and desk.soil_label.text.contains("current 80") and desk.detail.text.contains("output units 11"),"Actual native receipt shown")
	hash_before=s.last_state.hash
	ck(not s.propose_processing("2","1",14).ok and s.refresh_state().hash==hash_before,"No duplicate harvest")
	var final_hash:String=s.last_state.hash
	var harvest_checkpoint:=ProjectSettings.globalize_path("user://farm_harvest_checkpoint")
	ck(scene.save_world(harvest_checkpoint).ok,"Actual post-harvest soil checkpoint")
	var fallow=Session.new()
	ck(fallow.load_checkpoint(harvest_checkpoint).ok,"Independent fallow continuation")
	for i in 30:day(fallow)
	var rested:Dictionary=fallow.farm_status("1")
	ck(rested.soil.current==81 and rested.soil.recovered=="1" and rested.soil.amendments==0 and rested.crop==null,"Actual 30-day fallow recovery without compost")
	scene.select_citizen("2");desk.refresh(true)
	ck(not desk.cards[3].disabled and desk.requirements[3].text.contains("Organic waste"),"Actual compost recipe available")
	var waste_before:int=r.goods[10]
	desk.cards[3].pressed.emit()
	var compost_job:String=desk._selected
	var compost_pending:Dictionary=s.processing_page(int(compost_job),1)
	ck(compost_pending.ok and compost_pending.rows[0].recipe==6 and compost_pending.rows[0].goods[10]==2 and s.farm_status("1").goods[10]==waste_before-2,"Actual two-waste reservation")
	ck(finish(s,compost_job),"Actual voluntary compost processing")
	var amended:Dictionary=s.farm_status("1")
	for i in 30:
		if amended.soil.amendments>0:break
		day(s);amended=s.farm_status("1")
	ck(amended.soil.amendments==1 and amended.soil.compost_recovered=="5" and amended.soil.current==85 and amended.goods[11]==1 and amended.soil.last_amender!=null,"Actual voluntary local soil amendment consumed one compost")
	scene._refresh_complete();scene.select_site("1");desk.refresh(true)
	ck(desk.soil_label.text.contains("compost recovery 5") and desk.soil_label.text.contains("by resident #"),"Actual soil amendment receipt")
	print("FARM compost day ",s.last_state.day," hash ",s.last_state.hash," soil ",amended.soil)

	ck(scene.load_world(grow_save).ok and scene.session.last_state.hash==saved.hash,"Restore growing native crop")
	s=scene.session
	for i in range(22,49):day(s,13)
	var harvest:Dictionary=s.propose_processing("2","1",14,100)
	ck(harvest.ok and finish(s,harvest.job),"Same actual harvest after restored growth")
	ck(s.last_state.hash==final_hash,"Exact different-budget crop/harvest replay")
	var alt=Session.new()
	ck(alt.load_checkpoint(seed_save).ok and alt.cancel_processing("1",seed_job).ok,"Separate native cancellation continuation")
	var cancelled:Dictionary=alt.farm_status("1")
	ck(cancelled.raw[0]==food_before and cancelled.goods[12]==0 and cancelled.sown=="0","Exact seed reservation refund, no invented food")
	hash_before=alt.last_state.hash
	ck(not alt.cancel_processing("1",seed_job).ok and alt.refresh_state().hash==hash_before,"No double refund")
	print("FARM canonical day ",s.last_state.day," hash ",s.last_state.hash," receipt ",r)
	ck(scene.load_world(seed_save).ok,"Actual UI cancellation checkpoint")
	s=scene.session
	scene.management_panel.show_page(1);scene.select_site("1");scene.select_citizen("1");desk.refresh(true)
	desk.lookup.text=seed_job;desk.lookup_button.pressed.emit()
	ck(not desk.cancel_button.disabled,"Actual saved open job selected in UI")
	desk.cancel_button.pressed.emit()
	ck(s.farm_status("1").raw[0]==food_before and desk.detail.text.contains("Cancelled"),"Actual UI cancel returns reserved food")

	scene.queue_free();await process_frame
	print("NATIVE FARM PANEL checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
