extends "res://game/tests/verify_opening_provision_policy.gd"
const Yard=preload("res://game/scripts/livestock_plot_catalog.gd")
func run()->void:
	# Exact historical 1,500 km forest geography already used by real
	# worker-clearance regression; this is a newly founded opted-in camp,
	# not a mutation of an earlier save or forest resource fixture.
	var w:=V.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded forest region")
	var point:Array=w.from_global_meters(800000,50000)
	var s:=Session.new();var e:=Ecology.new()
	ck(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e) and s.found_camp(point[0],point[1],"normal",true),"Actual new opted-in forest camp")
	if not s.ready:quit(1);return
	s.set_site_async_generation(false)
	var eligible:Dictionary={}
	for radius in s.STARTER_YARD_RINGS:
		for i in s.STARTER_YARD_ANGLES:
			var theta:float=TAU*float(i)/float(s.STARTER_YARD_ANGLES)
			var qpoint:Array=w.geodesic(point[0],point[1],radius*cos(theta),radius*sin(theta))
			var quote:Dictionary=s._starter_yard_quote(qpoint,0,6)
			if s._starter_yard_clearable(quote,0):
				s._consider_starter_yard_clearance(quote,0)
				if eligible.is_empty() or quote.vegetation.obstruction_count<eligible.vegetation.obstruction_count:eligible=quote
	ck(not eligible.is_empty() and not s._starter_yard_clear_candidate.is_empty(),"Actual otherwise-valid surveyed ring contains a fully reachable mapped obstruction")
	if eligible.is_empty():quit(1);return
	var before:Dictionary=s.production.snapshot()
	# Isolate the exhausted-clear-alternatives branch without manufacturing
	# vegetation or bypassing the real queue/worker/cost/site authority.
	s._starter_yard_cursor=s.STARTER_YARD_RINGS.size()*s.STARTER_YARD_ANGLES
	s._starter_yard_day=0
	ck(s.poll_site_clearance() and not s.clearance_order.is_empty() and not s.construction.starter_clear_target.is_empty(),"Auto fallback submits normal exact named clearance order")
	ck(s.construction.instance_count()==0 and same(before,s.production.snapshot()),"No free building or wood before actual workers act")
	var target:Array=s.construction.starter_clear_target.duplicate()
	var sources:Array=s.clearance_order.sources.duplicate()
	ck(sources.size()==int(eligible.vegetation.obstruction_count) and eligible.vegetation.obstructions.all(func(row):return str(row.id) in sources),"Only actual eligible local obstructions requested")
	var saved:=checkpoint(w,s,e)
	var forged:=saved.duplicate(true);forged.construction.auto_project.clear_target= [999.0,999.0]
	ck(s.load_snapshot(forged).is_empty() and same(before,s.production.snapshot()),"Forged off-world pending automatic target rejected")
	forged=saved.duplicate(true);forged.construction.auto_project.clear_target=w.geodesic(target[0],target[1],10,0)
	ck(s.load_snapshot(forged).is_empty() and same(before,s.production.snapshot()),"Forged local mismatch with exact pending clearance rejected")
	ck(s.cancel_site_clearance(0).ok and s.construction.starter_clear_target.is_empty() and s.construction.starter_auto_clear_paused and same(before,s.production.snapshot()),"Explicit cancellation pauses automatic felling and preserves stock")
	var paused:=checkpoint(w,s,e)
	var pause_restore:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(paused,"",true,true)))
	ck(not pause_restore.is_empty() and s.construction.starter_auto_clear_paused and s.clearance_order.is_empty(),"Explicit automatic felling pause survives reload")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.clearance_order.sources==sources and w.distance_m(target[0],target[1],s.construction.starter_clear_target[0],s.construction.starter_clear_target[1])<.001,"Exact pending ordinary clearance and desired yard target survive save/reload")
	if restored.is_empty():quit(1);return
	e=restored.ecology
	s.set_site_async_generation(false)
	var target_day:=0
	for day in range(1,5):
		if not day_to(e,s,day):quit(1);return
		target_day=day
		if s.clearance_order.is_empty():break
	ck(s.clearance_order.is_empty() and s.gathering.receipts.size()>0 and not s._clearance_daily_shift.is_empty(),"Real named eligible felling produced actual finite stock before placement")
	ck(s._clearance_daily_shift.assignments.all(func(row):return str(row.source) in sources and s.survival.families.adult(row.worker,target_day) and s.gathering.receipts.has(row.receipt)),"Each real clearance shift has a named adult and exact wood receipt")
	# Save after the tree work but BEFORE ordinary placement tests the
	# durable target link separately from the now-completed clearance queue.
	saved=checkpoint(w,s,e);restored=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	ck(not restored.is_empty() and s.clearance_order.is_empty() and not s.construction.starter_clear_target.is_empty(),"Completed clearance still retains exact pending yard target across reload")
	if restored.is_empty():quit(1);return
	e=restored.ecology;s.set_site_async_generation(false)
	ck(s.poll_site_clearance() and not s.construction.starter_yard_id.is_empty() and s.construction.starter_clear_target.is_empty(),"Auto places ordinary reviewed paid blueprint after real clearance")
	var id:String=s.construction.starter_yard_id
	var building:Dictionary=s.construction.get_instance(id)
	ck(not building.is_empty() and building.status=="planned" and w.distance_m(building.lat,building.lon,target[0],target[1])<.001 and s.construction.progress(id).material_done==0,"The exact cleared site is planned, not instantly built")
	ck(day_to(e,s,target_day+2) and s.construction.is_operational(id) and s.production.audit().valid and s.survival.living_count()==30,"Actual material collection and hammer labor complete the cleared starter yard")
	# Stored starter dry lots remain genuinely reachable for ordinary
	# builds, and the reviewed placement shortage never ignores them.
	var next_quote:Dictionary={}
	for radius in [30.0,42.0,54.0,66.0]:
		for i in 8:
			var p:Array=w.geodesic(point[0],point[1],radius*cos(TAU*i/8),radius*sin(TAU*i/8))
			var q:Dictionary=s.construction.assess(Yard.STORAGE_YARD,p[0],p[1],target_day+2,s.current_techs(),s.current_era(),0,"standard",4,4)
			if q.ok:next_quote=q;break
		if not next_quote.is_empty():break
	ck(not next_quote.is_empty() and next_quote.material_shortage.is_empty(),"Actual next-site quote includes reachable dry yard-held materials")
	var routes:Dictionary=s.careers.construction_visual_assignments(target_day+2)
	ck(routes.values().any(func(row):return row.get("storage_delivery",false) and not row.get("routes",[]).is_empty() and row.routes[0].units>0 and row.routes[0].resource in s.construction.STARTER_SUPPLY_IDS),"Actual starter crate carriers have precise source, resource and quantity")
	s.close_site_clearance()
	print("STARTER_YARD_CLEARANCE_QA checks=",checks," failures=",failures," exact_sources=",sources.size())
	quit(1 if failures else 0)
