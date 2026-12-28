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
func run()->void:
	var scene=load("res://native_canonical_preview.tscn").instantiate();root.add_child(scene);await process_frame
	var desk=scene.native_trade_panel
	ck(not desk.body.visible and desk.toggle.custom_minimum_size.y>=48,"Collapsed by default")
	ck(scene.start_world("20261227",true).ok,"Actual canonical founders")
	var s=scene.session
	scene.management_panel.show_page(1);desk.refresh(true);ck(s.trade_queries==0,"Collapsed no query")
	desk.toggle.pressed.emit();desk.refresh(true)
	var r:Dictionary=s.trade_status()
	ck(r.ok and r.occupied==0 and r.barter_count==0 and r.cargo_count==0 and not r.auto_barter and not r.auto_cargo and not r.demand_cargo,"Exact initial native policies and empty ledgers")
	ck(desk.cargo_button.disabled and desk.policy[1].disabled and desk.policy[2].disabled,"No intercamp proposals")
	var hash_before:String=s.last_state.hash
	ck(not s.set_trade_policy(1,true).ok and not s.set_trade_policy(2,true).ok and s.refresh_state().hash==hash_before,"Bridge rejects enabling intercamp policies without two camps")
	desk.policy[0].button_pressed=true
	ck(s.trade_status().auto_barter and desk.policy[0].button_pressed,"Actual local auto-barter checkbox")
	desk.policy[0].button_pressed=false
	ck(not s.trade_status().auto_barter and not desk.policy[0].button_pressed and s.refresh_state().hash==hash_before,"Disable policy preserves untouched initial state")
	# Explicit opt-in then opt-out. Use a separate actual canonical session so
	# the no-policy gameplay fixture below remains independent.
	var policy_test=Session.new();ck(policy_test.start("20261227",true).ok,"Independent policy fixture")
	ck(policy_test.set_trade_policy(0,true).ok and policy_test.trade_status().auto_barter,"Actual autonomous local barter policy")
	ck(policy_test.set_trade_policy(0,false).ok and not policy_test.trade_status().auto_barter,"Actual policy disable")
	for i in 3:ck(step_day(s),"Actual native day")
	scene._refresh_complete();ck(scene.select_site("1") and scene.select_citizen("4"),"Actual autonomous camp")
	desk.refresh(true)
	ck(desk.status.text.contains("Occupied camps: 1") and desk.status.text.contains("Intercamp cargo unavailable"),"One camp clearly not intercamp economy")
	ck(not s.offer_cargo("4","2",2,1).ok,"Actual cargo invalid in single site")
	for resource in [2,3,4]:ck(scene.post_supply_selected(resource,20,80).ok,"Native voluntary materials request for actual owner inventories")
	for i in range(3,59):ck(step_day(s),"Native elapsed day")
	scene._refresh_complete();ck(scene.select_citizen("2"),"Select actual maker")
	desk.peer_id.text="4";desk.check_peer.pressed.emit();desk.offer_asset.select(3);desk.request_asset.select(2);desk.refresh(true)
	r=s.trade_status("2","4")
	ck(r.ok and r.actor.raw[3]==1 and r.peer.raw[2]==1 and r.actor.x==r.peer.x and r.actor.y==r.peer.y,"Actual owned personal counterpart stock")
	ck(not desk.barter_button.disabled and desk.cargo_button.disabled,"Local reciprocal offer available, cargo unavailable")
	hash_before=s.last_state.hash;var reads:int=s.trade_queries
	for i in 10:desk.refresh()
	ck(s.trade_queries==reads and s.refresh_state().hash==hash_before,"Stable read-only and bounded")
	scene.management_panel.show_page(0);desk.refresh(true);ck(s.trade_queries==reads,"Hidden no read")
	scene.management_panel.show_page(1);desk.refresh()
	desk.barter_button.pressed.emit()
	var id:String=desk._record_id
	var pending:Dictionary=s.trade_lookup(0,id)
	if not pending.ok:
		ck(false,"Native offer lookup unavailable");scene.queue_free();quit(1);return
	ck(pending.ok and pending.record.status==1 and pending.record.maker=="2" and pending.record.receiver=="4","Native maker accepted proposal, receiver pending")
	r=s.trade_status("2","4")
	ck(r.actor.raw[3]==0 and r.peer.raw[2]==1 and r.peer.raw[3]==0,"Only offered good reserved, no premature exchange")
	ck(desk.details.text.contains("reserved") and not desk.cancel_button.disabled,"Actual pending receipt")
	hash_before=s.last_state.hash
	ck(not s.cancel_trade(0,"4",id).ok and s.refresh_state().hash==hash_before,"Nonmaker cancellation refused")
	ck(not s.offer_barter("2","4",[0,3,1],[0,2,1]).ok and s.refresh_state().hash==hash_before,"Duplicate engagement rejected")
	var checkpoint:=ProjectSettings.globalize_path("user://trade_pending")
	var saved:Dictionary=scene.save_world(checkpoint);ck(saved.ok,"Actual pending escrow saved")
	var partial:Dictionary=s.step(1,1)
	ck(partial.ok and partial.pending_days>0,"Native partial day")
	hash_before=s.last_state.hash;reads=s.trade_queries;desk.refresh(true)
	ck(desk.barter_button.disabled and desk.cancel_button.disabled and desk.check_peer.disabled and s.trade_queries==reads,"Pending trade read/write withheld")
	ck(s._request("trade_status 2 4").get("status")==3 and s._request("trade_cancel 0 2 "+id).get("status")==3 and s.refresh_state().hash==hash_before,"Native pending guard")
	while partial.ok and partial.pending_days>0:partial=s.step(0,32)
	var final:Dictionary=s.trade_lookup(0,id)
	ck(final.ok and final.record.status==2 and int(final.record.resolved)==60,"Actual reciprocal receiver consent day60")
	r=s.trade_status("2","4")
	ck(r.actor.raw[2]>=1 and r.peer.raw[3]>=1,"Actual paired material transfer")
	scene._refresh_complete();scene.management_panel.show_page(1);desk.refresh(true)
	ck(desk.details.text.contains("Both legs exchanged atomically"),"Native actual result")
	var final_hash:String=s.last_state.hash
	ck(scene.load_world(checkpoint).ok and scene.session.last_state.hash==saved.hash,"Restore pending barter")
	s=scene.session
	step_day(s)
	ck(s.last_state.hash==final_hash,"Deterministic continuation")
	# Separate cancellation continuation: exact personally reserved asset returns.
	var alt=Session.new()
	ck(alt.load_checkpoint(checkpoint).ok and alt.cancel_trade(0,"2",id).ok,"Actual cancel")
	var cancelled:Dictionary=alt.trade_lookup(0,id)
	var after:Dictionary=alt.trade_status("2","4")
	ck(cancelled.record.status==6 and after.actor.raw[3]==1 and after.peer.raw[2]==1 and after.peer.raw[3]==0,"Exact return with no transfer")
	hash_before=alt.last_state.hash
	ck(not alt.cancel_trade(0,"2",id).ok and alt.refresh_state().hash==hash_before,"Duplicate cancellation no refund")
	ck(s.trade_lookup(1,"1").ok==false,"No fabricated cargo")
	print("TRADE canonical completed ",s.last_state.day," hash ",s.last_state.hash," receipt ",final)
	scene.queue_free();await process_frame
	print("NATIVE TRADE PANEL checks=%d failures=%d"%[checks,failures]);quit(int(failures>0))
