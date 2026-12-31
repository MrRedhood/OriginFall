extends "res://game/tests/verify_construction.gd"
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")

class Registry:
	var day:=0
	var people:Array[Dictionary]=[]
	func synchronized(d:int)->bool:return day==d
	func all_residents()->Array[Dictionary]:return people
	func workforce_residents()->Array[Dictionary]:return people

func issue(owner,job:String,count:Variant,day:Variant,previous:Variant)->Dictionary:
	return owner.execute_command({"api":1,"action":"set_recipe_workers","job_id":job,"workers":count,"day":day,"expected_workers":previous})

func click(panel:Control,button:Control)->void:
	panel._tab_scroll.ensure_control_visible(button)
	for i in 8:await process_frame
	var point:=Geometry.point(button,button.size*.5)
	check(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point) and panel._tab_scroll.get_global_rect().has_point(button.get_global_rect().get_center()),"Visible active crew button within actual scroll and physical viewport")
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;e.position=point;e.global_position=point;root.push_input(e,false)
		await process_frame
	for i in 5:await process_frame

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new();check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0 # 80 m donor offset has exact JSON round-trip at 1/128 radians.
	var stock=Production.new(catalog);var owner=make(world,stock,0,2)
	add_materials(stock,owner.definition("BLD-000133"),"crew-yard",30)
	var techs:=["wood.basic","stone_tools"]
	var site:Dictionary=owner.place("BLD-000133",0,0,0,techs)
	check(site.ok,"Real workshop planned")
	if not site.ok:quit(1);return
	var instance:String=site.instance.id
	check(advance(owner,12,100,true) and owner.is_operational(instance),"Actual workshop complete at combined clock boundary")
	var made:Dictionary=owner.start_recipe(instance,"split_oak_log",techs,"Stone Age",1)
	check(made.ok,"Actual active recipe job")
	if not made.ok:quit(1);return
	var job:String=made.job_id
	var day:int=owner.current_day();var reservation:String=stock.job(job).reservation_id
	var held:Dictionary=stock.reservation(reservation);var inventory:Dictionary=stock.inventory_snapshot()
	var quote:Dictionary=owner.recipe_crew_quote(job)
	check(quote.ok and quote.day==day and quote.workers==1 and quote.max_workers==2 and quote.available==1,"Actual worker request quote and shared capacity")
	# A second construction allocates the remaining manual worker; jobs may
	# release existing labor while expansion cannot exceed the shared pool.
	var donor:Dictionary=owner.place("BLD-000001",0,80.0/world.radius,day,techs)
	check(donor.ok and int(donor.instance.crew)==1,"Second plan owns the remaining request")
	if not donor.ok:quit(1);return
	var donor_id:String=donor.instance.id
	var before:=JSON.stringify([owner.snapshot(),stock.snapshot()])
	for bad in [[job,2,day,1],[job,-1,day,1],[job,1.5,day,1],[job,0,day+1,1],[job,0,day,2],[job,true,day,1],["BUILDJOB-99999999",0,day,1],["external-job",0,day,1]]:
		check(not issue(owner,bad[0],bad[1],bad[2],bad[3]).ok,"Reject invalid/stale/nonlocal or oversubscribed labor request "+str(bad))
	check(JSON.stringify([owner.snapshot(),stock.snapshot()])==before,"Rejected adjustments cannot mutate any persisted authority")
	root.size=Vector2i(640,320)
	var panel:=PanelScript.new();root.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ctx={"lat":0.0,"lon":0.0,"day":day,"techs":techs,"era":"Stone Age"}
	check(panel.bind(owner,stock,func():return ctx,func(cmd):signals_seen+=1;return owner.execute_command(cmd)),"Actual workshop panel command dispatch")
	panel._switch_tab(2)
	check(panel.select_active_job(job) and panel._job_crew_more.disabled and not panel._job_crew_less.disabled,"Actual selected job offers reduction but no oversubscription")
	var scale:=Geometry.window_from_local(panel).y.length()
	panel.set_mobile_touch_style(ceilf(48.0/scale),roundi(13.0/scale))
	for i in 5:await process_frame
	for b in [panel._job_crew_less,panel._job_crew_more]:
		var t:=Geometry.window_from_local(b)
		check(b.size.x*t.x.length()>=47.5 and b.size.y*t.y.length()>=47.5,"Physical active-crew touch target at 640x320")
	await click(panel,panel._job_crew_less)
	check(signals_seen==1 and panel.shown_state().ok and stock.job(job).workers==0 and owner.workforce_snapshot().available==1,"Real physical decrement pauses labor and frees requested worker")
	check(stock.reservation(reservation)==held and stock.inventory_snapshot()==inventory and stock.audit().valid,"Pausing changes no inventory ownership or reserved materials")
	check(panel._job_crew_less.disabled and not panel._job_crew_more.disabled and panel._job_detail.text.contains("Labor paused"),"Real panel displays paused job and correct controls")
	# Saves keep the paused request in the existing authoritative job field.
	var saved_p:Dictionary=JSON.parse_string(JSON.stringify(stock.snapshot(),"",true,true));var saved_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot(),"",true,true))
	var replay=Production.new(catalog);check(replay.restore(saved_p),"Paused production save validated")
	var replay_owner=make(world,replay);check(replay_owner.restore(saved_c),"Paired paused construction save validated")
	check(replay.job(job).workers==0 and replay.reservation(reservation)==held and replay_owner.workforce_snapshot()==owner.workforce_snapshot(),"Save retains paused request and actual reservation")
	# Prepare a named career workday on both original and restored authority.
	var registry:=Registry.new();registry.day=day
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp);registry.people=survival.all_residents()
	var careers:=Career.new(world,owner);check(careers.restore({},day,registry),"Actual career owner starts from saved day")
	var replay_careers:=Career.new(world,replay_owner);check(replay_careers.restore({},day,registry),"Restored career owner at matching day")
	check(careers.prepare_workday(day+1,registry,stock) and replay_careers.prepare_workday(day+1,registry,replay),"Voluntary workday authorization for paused job")
	var partial:Dictionary=owner.advance_calendar(day+1,1)
	check(partial.ok and partial.pending and not issue(owner,job,1,day,0).ok,"Mid-workday adjustment rejected")
	check(advance(owner,day+1,32,true) and advance(replay_owner,day+1,100,true),"Paused labor advances through a real game day under two work budgets")
	check(stock.job(job).status=="running" and stock.job(job).labor_done==0 and stock.job(job).elapsed_hours==0 and stock.reservation(reservation)==held,"Paused work did not produce output or consume input")
	check(JSON.stringify(stock.snapshot(),"",true,true)==JSON.stringify(replay.snapshot(),"",true,true) and JSON.stringify(owner.snapshot(),"",true,true)==JSON.stringify(replay_owner.snapshot(),"",true,true),"Exact budget-independent paused save replay")
	check(careers.finish_base_work(day+1,stock) and careers.record_hunt(day+1,false),"Actual paused workday reconciliation")
	careers.authorize_water(day+1,0);check(careers.record_water(day+1,null),"No offered collection work")
	check(careers.advance_day(day+1,registry,null,null).ok and careers.view().current_counts.craftsman==0,"Paused job generates no named craftsman shift or wage claim")
	var updated_day:int=owner.current_day();ctx.day=updated_day;registry.day=updated_day
	check(owner.set_crew(donor_id,0).ok,"Release other planned crew request at completed boundary")
	panel.refresh();check(panel.select_active_job(job),"Actual paused job still selectable")
	await click(panel,panel._job_crew_more)
	check(signals_seen==2 and stock.job(job).workers==1,"Real physical increment resumes requested labor")
	await click(panel,panel._job_crew_more)
	check(signals_seen==3 and stock.job(job).workers==2 and panel._job_crew_more.disabled,"Second real increment reaches recipe maximum")
	check(not issue(owner,job,3,updated_day,2).ok,"Recipe maximum cannot be overridden by command")
	check(careers.prepare_workday(updated_day+1,registry,stock),"Named resumed workday offers real willing adults")
	check(advance(owner,updated_day+1,32,true),"Actual resumed calendar works")
	check(stock.job(job).status=="completed" and stock.available("green_firewood")==8 and stock.reservation(reservation).status=="consumed" and stock.audit().valid,"Resumed job consumes exact reserved input once and produces real output")
	check(careers.finish_base_work(updated_day+1,stock) and careers.record_hunt(updated_day+1,false),"Actual resumed craftsman work reconciled")
	careers.authorize_water(updated_day+1,0);check(careers.record_water(updated_day+1,null),"No offered collection work on resumed day")
	check(careers.advance_day(updated_day+1,registry,null,null).ok and careers.view().current_counts.craftsman==2,"Only actual willing worked shifts create two craftsman professions")
	for who in careers.view().actual_shifts:
		check(careers.willing(who,"craftsman") and careers.view().actual_shifts[who].station==job,"No forced named assignment or fabricated workplace")
	panel.refresh();check(panel.select_active_job(job) and not panel._job_crew_row.visible and not issue(owner,job,1,owner.current_day(),2).ok,"Completed job remains inspectable but labor editing is unavailable")
	panel.queue_free();await process_frame
	print("RECIPE_CREW_ALLOCATION_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
