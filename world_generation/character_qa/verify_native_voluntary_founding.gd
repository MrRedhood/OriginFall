extends SceneTree
## Actual New founders UI path on the approved reserve-calibrated native core.
## No fixture camp, stock injection, actor-forced establishment, or travel commands.
var checks:=0
var failures:=0
func ck(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(why)
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene:Node=load("res://native_canonical_preview.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var new_button:Button=scene.find_child("NativeNewFounders",true,false)
	ck(new_button!=null and not new_button.disabled,"Actual new-game UI available")
	if new_button==null:quit(1);return
	new_button.pressed.emit()
	ck(new_button.disabled and not scene._seed.editable,"New-world controls locked once the active native world exists")
	var initial:Dictionary=scene.session.last_state
	ck(initial.get("ok",false) and initial.get("day",-1)==0 and initial.get("humans",0)==5 and initial.get("records",0)==5,"Five initial human founders, day zero")
	var policies:Dictionary=scene.session.autonomy_status()
	ck(policies.ok and policies.autonomy and policies.camp_reserves,"Player entry explicitly enables existing voluntary camp policies")
	for i in range(1,6):
		var stats:Dictionary=scene.session.entity_stats(str(i))
		ck(stats.ok and stats.resources.ok and stats.resources.rows.all(func(x):return int(x.native_amount)==0),"No starting personal stock "+str(i))
	ck(scene.settlements.is_empty(),"No pre-established or synthetic camp")
	var founded_day:=-1
	for day in range(1,31):
		var passes:=0
		while int(scene.session.last_state.day)<day and passes<16:
			var result:Dictionary=scene.advance_day(32)
			ck(result.get("ok",false) and int(result.get("work",0))<=32,"Actual bounded native work")
			passes+=1
			await process_frame
		ck(int(scene.session.last_state.day)==day and int(scene.session.last_state.pending_days)==0,"Exactly completed native day "+str(day))
		if founded_day<0 and not scene.settlements.is_empty():
			var site:Dictionary=scene.settlements[scene.settlements.keys()[0]]
			ck(site.autonomous and site.founded_present,"Actual native autonomous founding receipt, not UI-generated membership")
			founded_day=int(site.founded_day)
	ck(founded_day==3,"Canonical default-seed camp first founded on day 3")
	ck(scene.settlements.size()==1 and int(scene.session.last_state.humans)==5,"One actual native settlement, five living founders after 30 days")
	ck(scene.session.last_state.hash=="cf54057880b9eecdd8309d5bb32d5ff70582cf2911eddf0d2a15c5c576d720a5","Exact native release reference-seed hash unchanged through UI")
	print("NATIVE_VOLUNTARY_FOUNDING checks=",checks," failures=",failures," founded_day=",founded_day," hash=",scene.session.last_state.hash)
	scene.queue_free()
	await process_frame
	quit(1 if failures else 0)
