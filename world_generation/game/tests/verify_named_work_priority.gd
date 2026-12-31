extends "res://game/tests/verify_recipe_crew_allocation.gd"

func priority(owner,id:Variant,value:Variant,day:Variant,previous:Variant)->Dictionary:
	return owner.execute_command({"api":1,"action":"set_work_priority","work_id":id,"priority":value,"day":day,"expected_priority":previous})

func cloned(world,saved_p:Dictionary,saved_c:Dictionary)->Array:
	var p=Production.new(catalog);check(p.restore(saved_p),"Paired production restore")
	var o=make(world,p);check(o.restore(saved_c),"Paired construction restore")
	return [p,o]

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,2)
	var techs:=["wood.basic","stone_tools"]
	add_materials(stock,owner.definition("BLD-000133"),"priority-workshop",30)
	var site:Dictionary=owner.place("BLD-000133",0,0,0,techs)
	if not site.ok:quit(1);return
	check(advance(owner,12,100,true) and owner.is_operational(site.instance.id),"Actual operational workshop")
	var job:Dictionary=owner.start_recipe(site.instance.id,"split_oak_log",techs,"Stone Age",1)
	add_materials(stock,owner.definition("BLD-000001"),"priority-house")
	var site2:Dictionary=owner.place("BLD-000001",0,80.0/world.radius,12,techs)
	check(job.ok and site2.ok and owner.workforce_snapshot().used==2,"Actual requested one worker each for production and construction")
	if not job.ok or not site2.ok:quit(1);return
	var bid:String=site2.instance.id;var jid:String=job.job_id
	var legacy_p:Dictionary=JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true));var legacy_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))
	check(not legacy_c.has("work_priorities") and owner.work_priority(bid)==1 and owner.work_priority(jid)==1,"Old/default save has unchanged Normal order and no extra state")
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true)
	var stock_before:=JSON.stringify(stock.snapshot(),"",true,true)
	for invalid in [[jid,3,12,1],[jid,-1,12,1],[jid,true,12,1],[jid,1.5,12,1],[jid,2,13,1],[jid,2,12,0],["unknown",2,12,1],["BUILDJOB-99999999",2,12,1],[true,2,12,1],[site.instance.id,2,12,1]]:
		check(not priority(owner,invalid[0],invalid[1],invalid[2],invalid[3]).ok,"Reject invalid, stale or unowned/completed target "+str(invalid))
	check(JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true)==before,"All rejected changes leave entire owner and stock unchanged")
	root.size=Vector2i(640,320)
	var panel:=PanelScript.new();root.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctx={"lat":0.0,"lon":0.0,"day":12,"techs":techs,"era":"Stone Age"}
	check(panel.bind(owner,stock,func():return ctx,func(cmd):signals_seen+=1;return owner.execute_command(cmd)),"Actual project and Jobs panel dispatch")
	panel._switch_tab(2);check(panel.select_active_job(jid),"Actual production job selected")
	var scale:=Geometry.window_from_local(panel).y.length();panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(13.0/scale))
	for i in 5:await process_frame
	var t:=Geometry.window_from_local(panel._recipe_priority_button)
	check(panel._recipe_priority_button.visible and panel._recipe_priority_button.text.contains("Normal") and panel._recipe_priority_button.size.y*t.y.length()>=47.5,"Actual production priority selector has physical Android touch floor")
	await click(panel,panel._recipe_priority_button)
	check(signals_seen==1 and panel.shown_state().ok and owner.work_priority(jid)==2 and panel._recipe_priority_button.text.contains("High"),"Real physical tap sets high production priority")
	panel._switch_tab(1);check(panel.select_building_instance(bid),"Actual house project selected")
	for i in 5:await process_frame
	t=Geometry.window_from_local(panel._project_priority_button)
	check(panel._project_priority_button.visible and panel._project_priority_button.size.y*t.y.length()>=47.5,"Actual construction priority selector has physical Android touch floor")
	await click(panel,panel._project_priority_button)
	await click(panel,panel._project_priority_button)
	check(signals_seen==3 and owner.work_priority(bid)==0 and panel._project_priority_button.text.contains("Low"),"Real physical taps independently cycle Low construction priority")
	check(JSON.stringify(stock.snapshot(),"",true,true)==stock_before and owner.get_instance(bid).crew==1 and stock.job(jid).workers==1,"Priority changes never move named citizens, requested positions or stock")
	var saved_p:Dictionary=JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true));var saved_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))
	check(saved_c.work_priorities.entries.size()==2 and int(saved_c.work_priorities.entries.get(bid,-1))==0 and int(saved_c.work_priorities.entries.get(jid,-1))==2,"Compact explicit preference save, no second authoritative roster")
	var high:=cloned(world,saved_p,saved_c);var normal:=cloned(world,legacy_p,legacy_c);var refused:=cloned(world,saved_p,saved_c)
	var p2=high[0];var o2=high[1];var normal_p=normal[0];var normal_o=normal[1]
	check(o2.work_priority(jid)==2 and o2.work_priority(bid)==0 and normal_o.work_priority(jid)==1,"Restored overrides versus authentic legacy default")
	var restored_before:=JSON.stringify(o2.snapshot(),"",true,true)
	var bad:=saved_c.duplicate(true);bad.work_priorities.entries["unknown"]=2
	check(not o2.restore(bad) and JSON.stringify(o2.snapshot(),"",true,true)==restored_before,"Forged unknown priority rejected atomically")
	bad=saved_c.duplicate(true);bad.work_priorities.entries[jid]=1
	check(not o2.restore(bad) and JSON.stringify(o2.snapshot(),"",true,true)==restored_before,"Forged redundant Normal override rejected")
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var c:=Career.new(world,owner);var c2:=Career.new(world,o2);var cn:=Career.new(world,normal_o);var cr:=Career.new(world,refused[1])
	var registry:=Registry.new();registry.day=12
	var refusal:=Registry.new();refusal.day=12
	for person in survival.all_residents():
		if c.willing(person.entity_id,"builder"):
			if registry.people.is_empty() and c.willing(person.entity_id,"craftsman"):registry.people.append(person)
			if refusal.people.is_empty() and not c.willing(person.entity_id,"craftsman"):refusal.people.append(person)
	check(registry.people.size()==1 and refusal.people.size()==1,"Actual one available dual-willing adult versus craftsman refusal fixture")
	if registry.people.size()!=1 or refusal.people.size()!=1:quit(1);return
	for career in [c,c2,cn]:check(career.restore({},12,registry),"Career owner starts at matching day")
	check(cr.restore({},12,refusal),"Refusal fixture career owner")
	check(c.prepare_workday(13,registry,stock) and c2.prepare_workday(13,registry,p2) and cn.prepare_workday(13,registry,normal_p) and cr.prepare_workday(13,refusal,refused[0]),"Actual named authorization in all four owners")
	var h:Dictionary=c.snapshot().plan.jobs;var n:Dictionary=cn.snapshot().plan.jobs;var r:Dictionary=cr.snapshot().plan.jobs
	check(h["craftsman:"+jid].people.size()==1 and h["builder:"+bid].people.is_empty(),"High priority takes first willing shift under real scarcity")
	check(n["builder:"+bid].people.size()==1 and n["craftsman:"+jid].people.is_empty(),"Normal default preserves historical builder-first behavior")
	check(r["craftsman:"+jid].people.is_empty() and r["builder:"+bid].people.size()==1,"High priority cannot override voluntary refusal; low receives willing worker")
	check(c.snapshot().plan==c2.snapshot().plan,"Identical opt-in saved priorities produce exact same named plan")
	check(not priority(owner,jid,0,12,2).ok,"Cannot change priority after named workday already authorized")
	var partial:Dictionary=owner.advance_calendar(13,1)
	check(partial.ok and partial.pending and not priority(owner,bid,2,12,0).ok,"Cannot change priority during pending calendar")
	var resumed:=Career.new(world,owner)
	check(resumed.restore(JSON.parse_string(JSON.stringify(c.snapshot())),owner.current_day(),registry,null,null,null,stock) and resumed.apply_workday(13,stock),"Mid-workday priority authorization restored exactly")
	c=resumed
	check(advance(owner,13,1,true) and advance(o2,13,128,true) and advance(normal_o,13,128,true),"Actual calendars complete across work budgets")
	check(owner.get_instance(bid).stage_index==0 and owner.get_instance(bid).stage_labor==0 and stock.job(jid).status=="completed" and stock.available("green_firewood")==8,"Actual high-priority production completes and low house waits")
	check(normal_p.job(jid).labor_done==0 and (normal_o.get_instance(bid).stage_index>0 or normal_o.get_instance(bid).stage_labor>0),"Default same-scarcity counterfactual builds instead of crafting")
	check(stock.audit().valid and JSON.stringify(stock.snapshot(),"",true,true)==JSON.stringify(p2.snapshot(),"",true,true) and JSON.stringify(owner.snapshot(),"",true,true)==JSON.stringify(o2.snapshot(),"",true,true),"Exact prioritized save replay and stock conservation across budgets")
	check(not owner.snapshot().work_priorities.entries.has(jid) and owner.work_priority(bid)==0,"Completed job priority pruned, still-active construction retained")
	check(c.finish_base_work(13,stock) and c.record_hunt(13,false),"Actual prioritized work receipts reconcile")
	c.authorize_water(13,0);check(c.record_water(13,null),"No invented water shift")
	check(c.advance_day(13,registry,null,null).ok and c.view().current_counts.craftsman==1 and c.view().current_counts.builder==0,"One actual voluntary production shift; no phantom builder")
	check(priority(owner,bid,1,13,0).ok and not owner.snapshot().has("work_priorities"),"Returning to Normal removes last preference and old save shape restored")
	panel.queue_free();await process_frame
	print("NAMED_WORK_PRIORITY_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
