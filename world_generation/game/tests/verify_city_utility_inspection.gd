extends "res://game/tests/verify_city_blueprint_planning.gd"
const Utility=preload("res://game/scripts/city_utility_inspection.gd")

func run()->void:
	var w:=FlatWorld.new();check(w.configure_virtual(20261231),"Actual V2 city")
	var s:=Session.new();check(s.configure(w),"Actual local session")
	if not s.ready:quit(1);return
	s.construction.require_site_clearance(_clear)
	var center:Array=w.from_global_meters(750000,750000)
	check(s.found_camp(center[0],center[1]),"Actual settlement")
	if s.camp==null:quit(1);return
	var before:=_state(s)
	var report:=Utility.read(s,center,0)
	check(report.ok and not report.grid.get("ok",false) and report.sewer.available_stock_credit==0,"No structures means honest unavailable generation and zero sewer stock")
	var text:=Utility.caption(report)
	check(text.contains("capacity planning only") and text.contains("no completed endpoint") and text.contains("No delivered electricity"),"Explicit no phantom utility delivery")
	check(not Utility.read(s,center,1).ok and not Utility.read(s,[INF,0],0).ok,"Invalid day and coordinates rejected")
	var ui:=PlanningPanel.new();root.add_child(ui)
	root.size=Vector2i(640,320)
	ui.configure(func():return s,func():return center)
	ui.layout_for_viewport(Vector2(640,320));ui.open_for_world()
	await process_frame
	var tabs:=ui.find_child("PlanningTabs",true,false) as TabContainer
	tabs.current_tab=1
	await process_frame
	check(ui._utility_button.is_visible_in_tree() and ui._utility_button.custom_minimum_size.y>=48,"Compact actual utility control")
	ui._utility_button.pressed.emit()
	check(ui._utility_summary.text.contains("Actual available ceramic pipes: 0") and ui._utility_summary.text.contains("WASTEWATER"),"Real panel displays owner evidence")
	check(_state(s)==before and s.production.audit().valid,"Utility inspection grants no stock or construction")
	ui.close_panel();check(ui._utility_day==-1,"Closing clears stale report")
	ui.queue_free();await process_frame;s.close_site_clearance()
	print("CITY_UTILITY_INSPECTION_QA checks=",checks," failures=",failures)
	quit(1 if failures else 0)
