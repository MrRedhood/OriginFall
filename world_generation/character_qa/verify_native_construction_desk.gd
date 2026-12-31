extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func step_day(s)->bool:
	var r:Dictionary=s.step(1,32)
	while r.ok and r.pending_days>0:r=s.step(0,32)
	return r.ok
func press_card(scene:Node,card:Button,kind:int)->void:
	scene.management_panel.scroll.ensure_control_visible(card)
	for i in 4:await process_frame
	var rect:=card.get_global_rect()
	ck(rect.size.y>=48 and scene.management_panel.scroll.get_global_rect().grow(1).encloses(rect),"Touch-sized card in visible scroll area")
	var pos:=rect.get_center()
	var e:=InputEventScreenTouch.new();e.index=0;e.position=pos;e.pressed=true;Input.parse_input_event(e.xformed_by(root.get_final_transform()))
	ck(not scene._gestures.accepted.has(0),"Construction card touch not camera pan")
	e=InputEventScreenTouch.new();e.index=0;e.position=pos;e.pressed=false;Input.parse_input_event(e.xformed_by(root.get_final_transform()))
	for i in 4:await process_frame
	if scene.native_construction_desk.selected_kind!=kind:
		var m:=InputEventMouseButton.new();m.position=pos;m.global_position=pos;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=true;Input.parse_input_event(m.xformed_by(root.get_final_transform()))
		m=InputEventMouseButton.new();m.position=pos;m.global_position=pos;m.button_index=MOUSE_BUTTON_LEFT;m.pressed=false;Input.parse_input_event(m.xformed_by(root.get_final_transform()))
		for i in 4:await process_frame
	ck(scene.native_construction_desk.selected_kind==kind,"Actual card selection through touch or emulated click")
func models(scene)->Array:
	var v:Dictionary=scene.structure_presenter.view_snapshot()
	for i in 200:
		if not v.pending and (v.meshes.size()==v.wanted or not v.failed.is_empty()):break
		await process_frame
		OS.delay_msec(2)
		v=scene.structure_presenter.view_snapshot()
	var names:Array=[]
	for m in v.meshes.values():names.append(m.mesh)
	return names
func choose_local(scene)->bool:
	for id in ["1","2","3","4","5"]:
		if scene.rows.has(id):
			scene.select_citizen(id)
			if scene._onboarding_state().actor_here:return true
	return false
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	ck(scene.start_world("20261227",true).ok,"Five founder canonical arrival")
	var s=scene.session;var desk=scene.native_construction_desk
	scene.management_panel.show_page(1);await process_frame;desk.refresh(true)
	ck(desk.build_button.disabled and desk.cancel_button.disabled and desk.focus_button.disabled,"No camp, no fake placement")
	var hash_before:String=s.last_state.hash
	ck(not s.propose_build("4","1",1).ok and s.refresh_state().hash==hash_before,"Nonexistent site rejected")
	for i in 3:ck(step_day(s),"Actual game day")
	scene._refresh_complete();ck(scene.select_site("1") and scene.select_citizen("4"),"Actual autonomous camp")
	desk.refresh(true)
	ck(desk.requirements.text.contains("Wood 0/10") and desk.requirements.text.contains("Stone 0/4") and desk.requirements.text.contains("Fiber 0/2") and desk.build_button.disabled,"Exact shelter recipe and absent resources")
	root.size=Vector2i(960,600)
	for i in 4:await process_frame
	await press_card(scene,desk.cards[1],2)
	ck(desk.selected_kind==2 and desk.requirements.text.contains("Wood 0/8") and desk.requirements.text.contains("Stone 0/6") and desk.requirements.text.contains("Fiber 0/2") and desk.requirements.text.contains("100 to 500"),"Distinct storage card verified requirement")
	await press_card(scene,desk.cards[0],1)
	hash_before=s.last_state.hash
	ck(not s.propose_build("4","1",1).ok and s.refresh_state().hash==hash_before,"Native missing resource rejection")
	ck(scene.focus_native_cell(Vector2i(10,10)),"User camera moved")
	desk.focus_button.pressed.emit();await process_frame
	ck(scene.camera_native_cell()==scene.settlements["1"].native_cell and s.refresh_state().hash==hash_before,"Focus actual camp, no mutation")
	var reads:int=s.construction_queries
	for i in 10:desk.refresh()
	ck(s.construction_queries==reads,"Stable-state query bounded")
	scene.management_panel.show_page(2);desk.refresh(true)
	ck(s.construction_queries==reads,"Hidden desk no query")
	scene.management_panel.show_page(1)
	for item in [[2,20,80],[3,12,70],[4,6,60]]:
		ck(scene.post_supply_selected(item[0],item[1],item[2]).ok,"Actual voluntary material request")
	var offered:=false
	for i in 200:
		if not step_day(s):break
		var r:Dictionary=s.construction_status("1")
		if r.ok and r.raw[2]>=10 and r.raw[3]>=4 and r.raw[4]>=2:
			scene._refresh_complete();scene.select_site("1");choose_local(scene);desk.refresh(true)
			if desk.build_button.disabled:continue
			var before:Array=r.raw
			desk.build_button.pressed.emit()
			var after:Dictionary=s.construction_status("1")
			if after.project!=1:continue
			offered=true
			ck(after.work==0 and after.required==12 and after.conditions[0]==null,"Actual material escrow creates no instant building")
			ck(int(before[2])-int(after.raw[2])==10 and int(before[3])-int(after.raw[3])==4 and int(before[4])-int(after.raw[4])==2,"Exact shelter escrow")
			ck(desk.current.text.contains("0/12 actual work") and (await models(scene)).is_empty(),"No premature model")
			break
	ck(offered,"Native proposal reached")
	if not offered:scene.queue_free();quit(1);return
	var accepted:int=s.last_state.day
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual partial day")
	hash_before=s.last_state.hash;reads=s.construction_queries;desk.refresh(true)
	ck(desk.build_button.disabled and desk.cancel_button.disabled and s.construction_queries==reads,"Pending native UI withholds commands/reads")
	ck(s._request("construction_status 1").get("status")==3 and s._request("construction_cancel 4 1").get("status")==3 and s.refresh_state().hash==hash_before,"Native pending boundary")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	var saw_frame:=false
	var worked:Dictionary={}
	for i in 40:
		var r:Dictionary=s.construction_status("1")
		if r.project==1 and r.work>0:
			scene._refresh_complete();scene.select_site("1");choose_local(scene);desk.refresh(true)
			if not desk.cancel_button.disabled:
				worked=r;saw_frame="BLD-000001_frame" in (await models(scene));break
		step_day(s)
	ck(not worked.is_empty() and saw_frame and desk.current.text.contains("actual work"),"Native actual in-progress frame")
	if worked.is_empty():scene.queue_free();quit(1);return
	var cancelled_day:int=s.last_state.day
	hash_before=s.last_state.hash
	ck(not s.cancel_construction("999","1").ok and s.refresh_state().hash==hash_before,"Invalid cancellation rejected")
	desk.cancel_button.pressed.emit()
	var returned:Dictionary=s.construction_status("1")
	ck(returned.project==0 and int(returned.raw[2])-int(worked.raw[2])==10 and int(returned.raw[3])-int(worked.raw[3])==4 and int(returned.raw[4])-int(worked.raw[4])==2 and returned.conditions[0]==null,"Exact reservation returned after actual work")
	ck((await models(scene)).is_empty() and desk.current.text.contains("No active"),"Cancelled frame removed, no fabricated building")
	hash_before=s.last_state.hash;ck(not s.cancel_construction("4","1").ok and s.refresh_state().hash==hash_before,"No double refund")
	desk.build_button.pressed.emit()
	ck(s.construction_status("1").project==1,"Real re-proposal")
	var save_path:=ProjectSettings.globalize_path("user://native_construction_checkpoint")
	var saved:Dictionary=scene.save_world(save_path)
	ck(saved.ok,"Actual project checkpoint")
	for i in 100:
		if s.construction_status("1").conditions[0]!=null:break
		if not step_day(s):break
	var shelter:Dictionary=s.construction_status("1")
	var sheltered_day:int=s.last_state.day
	ck(shelter.conditions[0]!=null and shelter.conditions[0].built_day==sheltered_day and shelter.project==0,"Actual completion and built date")
	scene._refresh_complete();scene.select_site("1");desk.refresh(true)
	ck("BLD-000001_R1" in (await models(scene)) and desk.requirements.text.contains("Built Day") and desk.requirements.text.contains("durability") and desk.build_button.disabled,"Existing shell asset and actual built condition")
	ck(shelter.conditions[0].material.map(func(n):return int(n))==[0,0,10,4,2,0],"Actual structural ledger")
	var final_hash:String=s.last_state.hash
	ck(scene.load_world(save_path).ok and scene.session.last_state.hash==saved.hash,"Restore project")
	s=scene.session
	while int(s.last_state.day)<sheltered_day:step_day(s)
	ck(s.last_state.hash==final_hash,"Deterministic shelter continuation")
	var storage_posted:=false
	for i in 200:
		var r:Dictionary=s.construction_status("1")
		if r.raw[2]>=8 and r.raw[3]>=6 and r.raw[4]>=2:
			scene._refresh_complete();scene.select_site("1");choose_local(scene);scene.management_panel.show_page(1);desk.refresh(true);desk.cards[1].pressed.emit()
			if not desk.build_button.disabled:
				desk.build_button.pressed.emit();var after:Dictionary=s.construction_status("1")
				if after.project==2:
					storage_posted=true
					ck(after.work==0 and after.required==8 and after.capacity==100,"Real storage project not an instant capacity boost")
					break
		step_day(s)
	ck(storage_posted,"Storage reached using remaining actual finite supply")
	if storage_posted:
		var storage_day:int=s.last_state.day
		for i in 100:
			if s.construction_status("1").conditions[1]!=null:break
			step_day(s)
		var actual:Dictionary=s.construction_status("1")
		ck(actual.conditions[1]!=null and actual.project==0 and actual.capacity==500 and int(actual.conditions[1].built_day)>storage_day,"Native actual storage completed and capacity")
		scene._refresh_complete();scene.select_site("1");desk.refresh(true)
		var art:Array=await models(scene)
		ck("BLD-000021_R1" in art and "BLD-000001_R1" in art,"Real exterior representatives")
		ck(actual.conditions[1].material.map(func(n):return int(n))==[0,0,8,6,2,0],"Actual storage material ledger")
		print("CONSTRUCTION timeline shelter proposal ",accepted," canceled ",cancelled_day," built ",sheltered_day," storage proposal ",storage_day," built ",s.last_state.day," final_hash ",s.last_state.hash)
	scene.queue_free();await process_frame
	print("NATIVE CONSTRUCTION DESK checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
