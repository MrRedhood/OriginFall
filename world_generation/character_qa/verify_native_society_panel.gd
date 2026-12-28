extends SceneTree
const Session=preload("res://game/scripts/originai_canonical_session.gd")
const PUBLIC_ROW_KEYS=["id","species","detail","life","age","lod","stage","name","birth_day","parents","guardians"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize():call_deferred("run")
func step_day(s,budget:int=32)->bool:
	var r:Dictionary=s.step(1,budget)
	while r.ok and r.pending_days>0:r=s.step(0,budget)
	return r.ok
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	var desk=scene.native_society_panel
	ck(not desk.body.visible and desk.toggle.custom_minimum_size.y>=48,"Population is opt-in collapsed touch section")
	ck(scene.start_world("20261227",true).ok,"Exact canonical founders")
	var s=scene.session
	scene.management_panel.show_page(0)
	desk.refresh(true)
	ck(s.society_queries==0,"Collapsed no native query")
	var hash_before:String=s.last_state.hash
	desk.toggle.pressed.emit();await process_frame
	ck(desk.body.visible and desk.receipt.ok and desk.records.item_count==5,"Actual bounded five founder records")
	ck(desk.summary.text.contains("5 living humans") and desk.summary.text.contains("adult 5") and desk.summary.text.contains("deceased 0"),"Exact global and page counts")
	ck(desk.detail.text.contains("Om") and desk.detail.text.contains("18 years") and desk.detail.text.contains("none recorded"),"Actual founder name and stage, no parents invented")
	ck(desk.previous.disabled and desk.next.disabled,"Only 5 records, no next page")
	ck(desk.history.text.contains("births 0") and desk.history.text.contains("No public life events"),"No fake births or history")
	var page:Dictionary=s.society_page()
	ck(page.ok and int(page.records)==5 and int(page.humans)==5 and page.first=="1" and page.next=="0","Exact native page")
	for i in 5:
		var row:Dictionary=page.rows[i]
		ck(row.id==str(i+1) and row.name==["Om","Mira","Ananya","Kavya","Ishita"][i] and int(row.age)==[18,28,23,25,30][i],"Canonical identity age")
		ck(row.parents==["0","0"] and row.guardians.is_empty() and row.birth_day==null and int(row.stage)==5 and int(row.life)==1,"No predetermined genealogies or invented birth dates")
		ck(row.keys().size()==PUBLIC_ROW_KEYS.size() and row.keys().all(func(k):return k in PUBLIC_ROW_KEYS),"Only approved public fields")
	ck(s.refresh_state().hash==hash_before,"Society projection no mutation")
	desk.records.select(4);desk.records.item_selected.emit(4)
	ck(desk.detail.text.contains("Ishita") and desk.detail.text.contains("30 years") and not desk.detail.text.contains("Om"),"Actual record browsing")
	ck(not s.society_page("7",20).ok and not s.society_page("1",21).ok and not s._request("society_page 1 21").ok and s.refresh_state().hash==hash_before,"Strict bounded page request")
	var queries:int=s.society_queries
	for i in 10:desk.refresh()
	ck(s.society_queries==queries,"Stable hash no repeated read")
	scene.management_panel.show_page(1);desk.refresh(true)
	ck(s.society_queries==queries,"Hidden page no read")
	scene.management_panel.show_page(0);desk.refresh()
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Actual pending native day")
	hash_before=s.last_state.hash;queries=s.society_queries;desk.refresh(true)
	ck(desk.records.item_count==0 and desk.summary.text.contains("Wait") and s.society_queries==queries,"Pending status withheld")
	ck(s._request("society_page 1 20").get("status")==3 and s.refresh_state().hash==hash_before,"Native partial guard")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	ck(partial.ok,"Finish partial day")
	for i in range(1,365):
		if not step_day(s):ck(false,"Long native step");break
	scene._refresh_complete();desk.refresh(true)
	page=s.society_page()
	ck(page.ok and int(page.day)==365 and int(page.records)==5 and int(page.humans)==5 and page.births=="0","Actual one year canonical population")
	for i in 5:ck(int(page.rows[i].age)==[19,29,24,26,31][i],"Exact simulated year aging")
	ck(desk.detail.text.contains("Ishita") and desk.detail.text.contains("31 years"),"Selected identity persists across time")
	var checkpoint:=ProjectSettings.globalize_path("user://society_canonical_checkpoint")
	var saved:Dictionary=scene.save_world(checkpoint)
	ck(saved.ok,"Actual native checkpoint")
	var old:Dictionary=s.society_page()
	for i in 5:step_day(s,32)
	var final_hash:String=s.last_state.hash
	ck(scene.load_world(checkpoint).ok and scene.session.last_state.hash==saved.hash,"Exact canonical restore")
	s=scene.session
	scene.management_panel.show_page(0);desk.refresh(true)
	var restored:Dictionary=s.society_page()
	ck(restored.ok and restored.rows==old.rows and restored.events==old.events,"Exact public identities and history restored")
	for i in 5:step_day(s,13)
	ck(s.last_state.hash==final_hash,"Deterministic continuation across budgets")
	ck(desk.records.item_count==5,"Restored presentation")
	print("SOCIETY canonical day ",s.last_state.day," hash ",s.last_state.hash," canonical-year receipt ",old)
	scene.queue_free();await process_frame
	print("NATIVE SOCIETY PANEL checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
