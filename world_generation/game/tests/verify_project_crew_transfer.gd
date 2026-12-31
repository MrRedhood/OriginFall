extends "res://game/tests/verify_recipe_crew_allocation.gd"

func transfer(owner,source:Variant,target:Variant,day:Variant,from_count:Variant,to_count:Variant)->Dictionary:
	return owner.execute_command({"api":1,"action":"transfer_project_worker","source_id":source,"target_id":target,"day":day,"expected_source":from_count,"expected_target":to_count})

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,2)
	add_materials(stock,owner.definition("BLD-000001"),"transfer-home")
	add_materials(stock,owner.definition("BLD-000133"),"transfer-yard")
	var techs:=["wood.basic","stone_tools"]
	var source:Dictionary=owner.place("BLD-000001",0,0,0,techs)
	var target:Dictionary=owner.place("BLD-000133",0,80.0/world.radius,0,techs)
	check(source.ok and target.ok,"Two genuine distinct planned projects")
	if not source.ok or not target.ok:quit(1);return
	var a:String=source.instance.id;var b:String=target.instance.id
	check(source.instance.crew==1 and target.instance.crew==1 and owner.workforce_snapshot().available==0,"Finite shared pool initially assigned equally")
	var option:Dictionary=owner.project_transfer_options(b)
	check(option.ok and option.day==0 and option.workers==1 and option.donor_count==1 and option.donors==[{"id":a,"name":owner.definition("BLD-000001").name,"workers":1}],"Exact active local donor with real requested count")
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true)
	for invalid in [[a,b,-1,1,1],[a,b,0,2,1],[a,b,0,1,2],[a,a,0,1,1],["unknown",b,0,1,1],[a,"unknown",0,1,1],[a,b,0,1.5,1],[a,b,0,true,1],[true,b,0,1,1]]:
		check(not transfer(owner,invalid[0],invalid[1],invalid[2],invalid[3],invalid[4]).ok,"Reject stale, unknown, malformed or self-transfer "+str(invalid))
	check(JSON.stringify([owner.snapshot(),stock.snapshot()],"",true,true)==before,"Every invalid transfer leaves all persisted state unchanged")
	root.size=Vector2i(640,320)
	var panel:=PanelScript.new();root.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctx={"lat":0.0,"lon":0.0,"day":0,"techs":techs,"era":"Stone Age"}
	check(panel.bind(owner,stock,func():return ctx,func(cmd):signals_seen+=1;return owner.execute_command(cmd)),"Actual panel bound to authoritative projects")
	panel._switch_tab(1);check(panel.select_building_instance(b),"Target workplace selected")
	var scale:=Geometry.window_from_local(panel).y.length();panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(13.0/scale))
	for i in 5:await process_frame
	check(panel._transfer_box.visible and panel._transfer_source==a and not panel._transfer_action.disabled,"Project offers actual donor even though no unallocated workforce")
	for control in [panel._transfer_picker,panel._transfer_action]:
		var t:=Geometry.window_from_local(control)
		check(control.size.x*t.x.length()>=47.5 and control.size.y*t.y.length()>=47.5,"Physical transfer control target at 640x320")
	var saved_stock:Dictionary=stock.snapshot();var src_before:Dictionary=owner.get_instance(a);var dst_before:Dictionary=owner.get_instance(b)
	await click(panel,panel._transfer_action)
	check(signals_seen==1 and panel.shown_state().ok and owner.get_instance(a).crew==0 and owner.get_instance(b).crew==2,"Real physical transfer action moves exactly one requested worker")
	src_before.crew=0;dst_before.crew=2
	check(owner.get_instance(a)==src_before and owner.get_instance(b)==dst_before and stock.snapshot()==saved_stock,"Only authoritative requested crew fields changed; no material, labor progress, coordinates or owner changed")
	check(owner.workforce_snapshot()=={"capacity":2,"used":2,"available":0} and panel._transfer_action.disabled,"Shared capacity conserved and depleted donor disabled")
	check(not transfer(owner,a,b,0,1,1).ok and not transfer(owner,a,b,0,0,2).ok,"Cannot repeat the same transfer or take from empty donor")
	var saved_p:Dictionary=JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true));var saved_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))
	var replay=Production.new(catalog);check(replay.restore(saved_p),"Paired stock save restored")
	var replay_owner=make(world,replay);check(replay_owner.restore(saved_c),"Existing construction schema validates changed allocations")
	check(replay_owner.get_instance(a).crew==0 and replay_owner.get_instance(b).crew==2,"Exact donor and receiver requests survive save")
	var registry:=Registry.new();var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp);registry.people=survival.all_residents()
	var careers:=Career.new(world,owner);var replay_careers:=Career.new(world,replay_owner)
	check(careers.prepare_workday(1,registry,stock) and replay_careers.prepare_workday(1,registry,replay),"Actual voluntary authorization on both replay owners")
	var partial:Dictionary=owner.advance_calendar(1,1)
	check(partial.ok and partial.pending and not transfer(owner,b,a,0,2,0).ok,"Busy production clock prevents changing prepared workday allocation")
	check(advance(owner,1,32,true) and advance(replay_owner,1,100,true),"Actual budgeted next day")
	check(owner.get_instance(a).stage_index==0 and owner.get_instance(a).stage_labor==0 and (owner.get_instance(b).stage_index>0 or owner.get_instance(b).stage_labor>0),"Donor paused while requested recipient progresses using actual work")
	check(stock.audit().valid and JSON.stringify(stock.snapshot(),"",true,true)==JSON.stringify(replay.snapshot(),"",true,true) and JSON.stringify(owner.snapshot(),"",true,true)==JSON.stringify(replay_owner.snapshot(),"",true,true),"Resource conservation and exact save replay across work budgets")
	check(careers.finish_base_work(1,stock) and careers.record_hunt(1,false),"Actual workday receipts reconcile")
	careers.authorize_water(1,0);check(careers.record_water(1,null),"No offered water shifts")
	check(careers.advance_day(1,registry,null,null).ok and careers.view().current_counts.builder==2,"Two working citizens resolve into real professions")
	for who in careers.view().actual_shifts:
		check(careers.willing(who,"builder") and careers.view().actual_shifts[who].station==b,"Named willing labor at chosen recipient, not forced identities")
	panel.queue_free();await process_frame
	print("PROJECT_CREW_TRANSFER_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
