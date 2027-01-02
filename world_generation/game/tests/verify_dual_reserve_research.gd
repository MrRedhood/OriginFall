extends "res://game/tests/verify_city_sewer_connected_session.gd"
## The existing virtual-city finite QA fixture seeds explicit stock and
## earned RP. All construction, gates, named labor, jobs and saves are real.
const Method=preload("res://game/scripts/city_inventory_reserve_research.gd")
const QuotaControl=preload("res://game/scripts/production_quota_panel.gd")
const KILN:="BLD-000040"
const RECIPE:="brick_from_clay"
const CLAY:="alluvial_clay"
const FUEL:="dry_firewood"
const OUTPUT:="fired_brick"
func command_for(id:String,primary:int,secondary:int=-1)->Dictionary:
	var raw:Dictionary={"api":1,"action":"quota_set","station":id,"recipe":RECIPE,"output":OUTPUT,"target":80,"workers":2,"retain_input":CLAY,"retain_units":primary}
	if secondary>=0:raw.merge({"secondary_input":FUEL,"secondary_units":secondary})
	return raw
func choose(input:OptionButton,id:String)->void:
	for i in input.item_count:
		if input.get_item_metadata(i)==id:input.select(i);input.item_selected.emit(i);return
func active_job(id:String)->String:
	for job_id in s.production.active_jobs():
		if s.production.job(job_id).station_instance==id:return str(job_id)
	return ""
func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,15) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 independent research/stock owners"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"dual-reserve-housing") and s.production.credit_external("hazelnut",60000,"fixture:dual:food") and s.production.credit_external("spring_water",60000,"fixture:dual:water"),"Actual founders, finite fixture stock"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing "+str(i)):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed Bronze Age milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA-only earned point acceleration"):quit(1);return
	if not need(s.research.nodes.has(Method.GATE),"Research method available to actual owner: supported=%s prior=%s recipe=%s"%[Method.supported(s.construction,s.catalog),s.research.nodes.has(Method.PRIOR),str(s.catalog.recipe(RECIPE))]):quit(1);return
	var owned_before:int=s.research.points()
	check(s.research.nodes[Method.GATE].prior==Method.PRIOR and s.research.nodes[Method.GATE].playability=="playable" and not s.command({"api":1,"action":"research_unlock","research_id":Method.GATE},day).ok and s.research.points()==owned_before,"Eligible era cannot skip ordered paid Neolithic Industry")
	if not need(buy_gate(Method.PRIOR) and seed_bill(KILN,1,"dual-reserve-kiln"),"Actual building research and finite construction bill"):quit(1);return
	var kiln:String=request(KILN,750130,750125,4)
	if not need(not kiln.is_empty() and step_with_ecology(day+15) and paid(kiln),"Actual named construction completes kiln"):quit(1);return
	if not need(s.production.credit_external(CLAY,40,"fixture:dual:clay") and s.production.credit_external(FUEL,20,"fixture:dual:fuel"),"Finite actual ingredients"):quit(1);return
	var clay:int=s.production.available(CLAY);var fuel:int=s.production.available(FUEL)
	var initial:Dictionary=s.production.snapshot()
	var cmd:=command_for(kiln,clay-10,fuel-1);cmd["techs"]=[Method.TOKEN]
	check(not s.command(cmd,day).ok and s.quotas.rows.is_empty() and s.production.snapshot()==initial,"Client research tokens cannot activate second protected stock")
	# Existing ordinary one-input policy remains available, without a new
	# nested save schema or immediate spending.
	if not need(s.command(command_for(kiln,clay-10),day).ok and s.quotas.snapshot().schema==2 and s.production.snapshot()==initial,"Legacy single reserve works before new research"):quit(1);return
	var old_created:int=s.quotas.rows[kiln].created_day
	var panel:=QuotaControl.new();root.add_child(panel)
	panel.configure(func(raw):
		var r:Dictionary=raw.duplicate(true);r["api"]=1
		s.command(r,day))
	var recipe:Dictionary=s.production.recipe(RECIPE)
	panel.update_selection(s.context(camp[0],camp[1]),kiln,recipe,s.production,true,2)
	check(not panel.secondary_input.visible and not panel.secondary_units.visible,"New second input controls unavailable before research")
	owned_before=s.research.points()
	if not need(s.command({"api":1,"action":"research_unlock","research_id":Method.GATE},day).ok and owned_before-s.research.points()==2 and not s.command({"api":1,"action":"research_unlock","research_id":Method.GATE},day).ok,"Actual two-point one-time Inventory Reserve Planning unlock"):quit(1);return
	panel.update_selection(s.context(camp[0],camp[1]),kiln,recipe,s.production,true,2)
	check(panel.secondary_input.visible and panel.secondary_units.visible and panel.secondary_input.custom_minimum_size.y>=48 and panel.secondary_units.custom_minimum_size.y>=48,"New visible touch controls after real research")
	for bad_value in [0,1.5,-1,true,"5"]:
		cmd=command_for(kiln,clay-10,fuel-1);cmd.secondary_units=bad_value
		check(not s.command(cmd,day).ok,"Reject malformed second floor")
	cmd=command_for(kiln,clay-10,fuel-1);cmd.secondary_input=CLAY
	check(not s.command(cmd,day).ok,"Duplicate ingredient protection rejected")
	cmd.secondary_input="river_pebble"
	check(not s.command(cmd,day).ok,"Non-recipe ingredient protection rejected")
	cmd.erase("retain_input");cmd.erase("retain_units");cmd.secondary_input=FUEL
	check(not s.command(cmd,day).ok,"Second guard needs the primary guard")
	# Exact UI selection updates the existing rule, not reservation or stock.
	choose(panel.retain_input,CLAY);panel.retain_units.value=clay-10
	choose(panel.secondary_input,FUEL);panel.secondary_units.value=fuel-1
	panel.set_button.pressed.emit()
	if not need(s.quotas.rows[kiln].get("secondary_input")==FUEL and s.quotas.rows[kiln].secondary_units==fuel-1 and s.quotas.rows[kiln].created_day==old_created and s.quotas.rows[kiln].secondary_set_day==day and s.quotas.snapshot().schema==Method.SCHEMA and s.production.snapshot()==initial,"Actual touch action sets two protected floors without stock mutation"):quit(1);return
	var q:Dictionary=s.quota_view()[0]
	check(q.reason.contains("Second input reserve") and q.input_after_batch==clay-10 and q.secondary_after_batch==fuel-2,"Exactly one failing reserve prevents batch despite first accepting")
	if not need(step_with_ecology(day+1) and active_job(kiln).is_empty() and s.production.available(OUTPUT)==0,"Actual next completed day cannot reserve when second fails"):quit(1);return
	var saved:=checkpoint();var restored:Dictionary=s.load_snapshot(saved)
	if not need(not restored.is_empty(),"Actual full owner schema3 saved/reloaded"):quit(1);return
	e=restored.ecology
	check(checkpoint()==saved and s.quotas.rows[kiln].secondary_units==fuel-1,"Exact normalized policy roundtrip")
	var bad:=saved.duplicate(true);bad.research.purchased.erase(Method.GATE);bad.research.spent-=2
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Removing purchased research cannot preserve dual policy")
	bad=saved.duplicate(true);bad.research.purchased[Method.GATE]=day
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Later purchase cannot authorize earlier policy")
	bad=saved.duplicate(true);bad.quotas.schema=2
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Old nested schema cannot hide a second policy")
	bad=saved.duplicate(true);bad.quotas.rows[kiln].secondary_input=CLAY
	check(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Duplicated saved ingredient rejected")
	# Lower second floor by one; ordinary quote and paid actual job now
	# reserve exactly 10 clay and 2 fuel; future batches still stop at floor.
	clay=s.production.available(CLAY);fuel=s.production.available(FUEL)
	if not need(s.command(command_for(kiln,clay-9,fuel-2),day).ok and s.quota_view()[0].reason.begins_with("Input reserve"),"Primary floor independently blocks even when second permits"):quit(1);return
	if not need(step_with_ecology(day+1) and active_job(kiln).is_empty() and s.production.available(OUTPUT)==0,"Actual day does not debit either ingredient when primary blocks"):quit(1);return
	clay=s.production.available(CLAY);fuel=s.production.available(FUEL)
	if not need(s.command(command_for(kiln,clay-10,fuel-2),day).ok and s.quota_view()[0].ready,"Both guarded stocks accept exactly-at-floor batch"):quit(1);return
	if not need(step_with_ecology(day+1) and not active_job(kiln).is_empty(),"Actual following day creates paid production job"):quit(1);return
	var job_id:=active_job(kiln)
	var held:Dictionary=s.production.reservation(s.production.job(job_id).reservation_id)
	check(held.requirements=={CLAY:10,FUEL:2} and s.production.available(CLAY)==clay-10 and s.production.available(FUEL)==fuel-2,"Exact real two-input reservation, no doubled or fake stock")
	var named:Array=[]
	for i in 5:
		if not step_with_ecology(day+1):quit(1);return
		for worker in s.careers.station_worker_names(job_id,s.survival,day):
			if worker not in named:named.append(worker)
		if s.production.job(job_id).status=="completed":break
	if not need(not named.is_empty() and s.production.job(job_id).status=="completed" and s.production.available(OUTPUT)==8 and s.production.audit().valid,"Actual named workers produce exactly eight fired brick units"):quit(1);return
	if not need(step_with_ecology(day+2),"Two actual subsequent daily repeat attempts"):quit(1);return
	check(s.production.available(CLAY)==clay-10 and s.production.available(FUEL)==fuel-2 and active_job(kiln).is_empty(),"Both retained floors stop future batches")
	var completed:=checkpoint();restored=s.load_snapshot(completed)
	if not need(not restored.is_empty(),"Actual completed production and policy reload accepted"):quit(1);return
	e=restored.ecology;check(checkpoint()==completed,"Exact completed save retained")
	check(s.command(command_for(kiln,1),day).ok and s.quotas.snapshot().schema==2 and not s.quotas.rows[kiln].has("secondary_input"),"Removing second guard restores legacy single policy schema")
	print("DUAL_RESERVE_RESEARCH_QA checks=",checks," failures=",failures," output=",s.production.available(OUTPUT)," families=",s.research.nodes.size()," named_craft_workers=",named.size())
	panel.queue_free();s.close_site_clearance();await process_frame;quit(1 if failures else 0)
