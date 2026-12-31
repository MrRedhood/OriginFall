extends "res://game/tests/verify_production_quota.gd"
## Ordinary geographic source, actual two hearth builds and paid stock;
## input guard affects future automated batches but not manual stock owner.
func guarded(s,station:String,output_id:String,goal:int,input_id:Variant,floor_units:Variant)->Dictionary:
	return s.command({"api":1,"action":"quota_set","station":station,"recipe":FUEL,"output":output_id,"target":goal,"workers":1,"retain_input":input_id,"retain_units":floor_units},s.construction.current_day())

func run()->void:
	var w=World.new();ck(w.load_atlas(),"Actual geographic atlas")
	var e=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Ordinary ecosystem")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Ordinary real workshop")
	s.set_site_async_generation(false)
	harvest_bank(w,s)
	var oak:=plant_at(w,50718072,40507732,"PLT-000026")
	ck(not oak.is_empty(),"Actual mature generated oak")
	if oak.is_empty():quit(1);return
	var receipt:Dictionary=s.gather_plant(e,oak,"wood",oak.lat,oak.lon)
	ck(receipt.ok and receipt.units>=60,"Actual finite harvested timber")
	var anchor:Dictionary={"lat":-0.48476457217222,"lon":-2.10800875924686}
	var h1:=place(s,"BLD-000031",vacant(w,s,anchor,"BLD-000031",0),1)
	var h2:=place(s,"BLD-000031",vacant(w,s,anchor,"BLD-000031",0),1)
	if h1.is_empty() or h2.is_empty():quit(1);return
	day_to(e,s,3)
	ck(s.construction.is_operational(h1) and s.construction.is_operational(h2),"Two actual completed hearths")
	var before:int=s.production.available("oak_log")
	ck(before>=20,"Enough real owned timber for two batches")
	var old:Dictionary=s.production.snapshot()
	for invalid in [-1,0,1.5,1000000001,"10",true,null]:
		ck(not guarded(s,h1,"green_firewood",5,"oak_log",invalid).ok,"Malformed input floor rejected")
	ck(not guarded(s,h1,"green_firewood",5,"river_gravel",1).ok,"Non-input resource cannot become a policy reserve")
	ck(not s.command({"api":1,"action":"quota_set","station":h1,"recipe":FUEL,"output":"green_firewood","target":5,"workers":1,"retain_units":5},3).ok,"Incomplete reserve pair rejected")
	ck(s.quotas.rows.is_empty() and s.production.snapshot()==old,"Invalid policy never changes escrow or stock")
	# Real existing workshop UI and selected exact recipe input.
	var panel=BuildPanel.new();root.add_child(panel)
	panel.bind(s.construction,s.production,func():return s.context(anchor.lat,anchor.lon),func(cmd):return s.command(cmd,s.construction.current_day()))
	ck(panel.select_building_instance(h1) and panel.select_recipe(FUEL),"Workshop selects actual hearth and recipe")
	await process_frame
	var control=panel._quota_panel
	var out:=-1;var input_choice:=-1
	for i in control.output.item_count:
		if control.output.get_item_metadata(i)=="green_firewood":out=i
	for i in control.retain_input.item_count:
		if control.retain_input.get_item_metadata(i)=="oak_log":input_choice=i
	ck(out>=0 and input_choice>=0 and control.retain_input.custom_minimum_size.y>=48 and control.retain_units.custom_minimum_size.y>=48,"Actual touch reserve controls and exact recipe input")
	if out<0 or input_choice<0:quit(1);return
	control.output.select(out);control.target.value=5
	control.retain_input.select(input_choice);control.retain_input.item_selected.emit(input_choice);control.retain_units.value=before-10
	control.set_button.pressed.emit()
	ck(s.quotas.rows[h1].retain_input=="oak_log" and s.quotas.rows[h1].retain_units==before-10,"Actual touch command enables exact retained stock")
	ck(guarded(s,h2,"oak_bark",50,"oak_log",before-10).ok,"Second genuine rule shares raw stock but has distinct output goal")
	ck(s.production.snapshot()==old and s.quotas.snapshot().schema==2,"Guarded policy persists without instant stock changes")
	advance_ecology(e,4)
	var n:=0
	while s.quotas.cursor!=1 and n<10000:
		var r:Dictionary=s.advance(4,1);ck(r.ok and int(r.get("work",0))<=1,"Bounded partial simulation work")
		if not r.ok:quit(1);return
		n+=1
	ck(s.quotas.cursor==1 and s.production.available("oak_log")==before-10 and s.production.active_jobs().size()==1,"First rule accepts exact input floor and reserves ten only")
	var mid:=snapshot(s,e)
	ck(mid.quotas.schema==2 and mid.quotas.rows[h1].retain_units==before-10,"Exact nested guarded schema saved at unfinished pass")
	var peer=Session.new();ck(peer.configure(w),"Independent restore owner")
	var file:="user://quota_reserve_partial.json"
	ck(s.save(e,file),"Actual checksummed save mid guarded pass")
	var restored:Dictionary=peer.restore_file(file)
	ck(not restored.is_empty(),"Ordinary file restore accepts guard and existing escrow")
	if restored.is_empty():quit(1);return
	var e2=restored.ecology
	for field in ["retain_input","retain_units"]:
		var invalid:=mid.duplicate(true);invalid.quotas.rows[h2][field]="invalid"
		ck(peer.load_snapshot(invalid).is_empty(),"Corrupt persisted guard rejected")
	var invalid:=mid.duplicate(true);invalid.quotas.schema=1
	ck(peer.load_snapshot(invalid).is_empty(),"Old nested schema cannot hide protected policy")
	finish_day(s,4,1);finish_day(peer,4,48)
	var view:Array=s.quota_view()
	ck(view.size()==2 and view[1].reason.contains("Input reserve") and view[1].input_after_batch==before-20,"Second rule sees already reserved raw stock and explicitly waits")
	ck(s.production.active_jobs().size()==1 and s.production.available("oak_log")==before-10,"No second reservation or double depletion")
	ck(s.production.snapshot()==peer.production.snapshot() and s.quotas.snapshot()==peer.quotas.snapshot(),"Exact pending guarded continuation across budgets")
	day_to(e,s,5);day_to(e2,peer,5)
	ck(s.production.available("green_firewood")==5 and s.production.available("oak_bark")==2 and s.production.available("oak_log")==before-10,"First normal job finishes while guard blocks second")
	ck(s.production.snapshot()==peer.production.snapshot() and s.quotas.snapshot()==peer.quotas.snapshot(),"Exact completed first batch across restored branch")
	# Explicitly lower the retained floor for second policy. It may reserve
	# one batch and must then wait again despite unmet output target.
	ck(guarded(s,h2,"oak_bark",50,"oak_log",before-20).ok and guarded(peer,h2,"oak_bark",50,"oak_log",before-20).ok,"Actual rule changes retain floor")
	day_to(e,s,6);day_to(e2,peer,6)
	ck(s.production.available("oak_log")==before-20 and not active_for(s,h2).is_empty(),"Second batch allowed exactly at revised floor")
	day_to(e,s,7);day_to(e2,peer,7)
	ck(s.production.available("oak_bark")==4 and active_for(s,h2).is_empty() and s.production.available("oak_log")==before-20,"Second batch finishes; no repeat below protected floor")
	ck(s.production.snapshot()==peer.production.snapshot() and s.quotas.snapshot()==peer.quotas.snapshot() and s.production.audit().valid,"Exact finite two-batch ledger conserved")
	ck(policy(s,h1,"quota_stop").ok and set_rule(s,h2,FUEL,"oak_bark",50).ok,"Explicit no-guard update removes protected field")
	ck(s.quotas.snapshot().schema==1 and not s.quotas.rows[h2].has("retain_units"),"Legacy nested schema retained with no guarded rule")
	# Cooperating shared output targets must propagate only target, never
	# reserve, pause, or crew configuration from one physical station.
	ck(guarded(s,h1,"oak_bark",50,"oak_log",before-20).ok,"Station joins common output target with its own reserve")
	ck(not s.quotas.rows[h2].has("retain_units") and guarded(s,h1,"oak_bark",60,"oak_log",before-20).ok and s.quotas.rows[h2].target==60 and not s.quotas.rows[h2].has("retain_units"),"Shared target edit preserves independent absence of reserve")
	ck(guarded(s,h2,"oak_bark",60,"oak_log",before-30).ok and policy(s,h2,"quota_pause").ok,"Second shared station sets separate reserve and pauses")
	ck(guarded(s,h1,"oak_bark",70,"oak_log",before-25).ok and s.quotas.rows[h2].target==70 and s.quotas.rows[h2].retain_units==before-30 and not s.quotas.rows[h2].enabled,"Shared target edits never propagate reserves or pause")
	print("PRODUCTION_QUOTA_RESERVE_QA checks=",checks," failures=",failures," input_before=",before," retained=",before-20," firewood=",s.production.available("green_firewood")," bark=",s.production.available("oak_bark"))
	panel.queue_free();s.close_site_clearance();peer.close_site_clearance();await process_frame;quit(1 if failures else 0)
