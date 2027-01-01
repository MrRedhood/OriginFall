extends "res://game/tests/verify_city_sewer_connected_session.gd"
const Proc=preload("res://game/scripts/city_aromatic_process.gd")

func batch(id:String,feed:String)->Dictionary:
	return s.command({"api":1,"action":"start_recipe","instance_id":id,"recipe_id":"aroma_"+feed,"workers":2},day)

func run()->void:
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual V2 owners and specified controlled terrain"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"aroma-homes") and s.production.credit_external("hazelnut",24000,"fixture:sewer-connected:food") and s.production.credit_external("spring_water",24000,"fixture:sewer-connected:water") and s.production.credit_external("rainwater",10000,"fixture:sewer-connected:rain"),"Actual 30 founders and explicitly finite fixture inputs"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual housing plan "+str(i)):quit(1);return
	if not need(step_with_ecology(90) and s.current_era()=="Medieval" and s.construction.finished_structures()>=12,"Real Medieval era milestone and living calendar"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Labeled inherited QA point acceleration"):quit(1);return
	if not need(buy_gate(str(s.research.gates.get(Proc.STATION,""))) and seed_bill(Proc.STATION,1,"aromas"),"Ordered station and exact bill"):quit(1);return
	var id:=request(Proc.STATION,750090,750070,8)
	if not need(not id.is_empty() and step_with_ecology(day+12) and paid(id),"Real named construction"):quit(1);return
	for key in s.research.nodes:
		if Proc.gate_at(s.research,day*24):break
		if Proc.TECH in s.research.nodes[key].grants and s.research.nodes[key].rank<=s.camp.rank:
			if not need(buy_gate(key),"Ordered extraction research"):quit(1);return
	if not need(Proc.gate_at(s.research,day*24),"Aromatic grant"):quit(1);return
	for feed in Proc.FEEDS:
		var r:Dictionary=s.production.catalog.recipe("aroma_"+feed)
		if not need(Proc.accepts(s.construction.definition(Proc.STATION),r,true) and s.production.credit_external(feed,30,"fixture:aroma:"+feed),"Exact recipe "+feed):print(r);quit(1);return
	if not need(not batch(id,"basil_leaf").ok,"Missing process inputs"):quit(1);return
	if not need(s.production.credit_external("dry_firewood",26,"fixture:aroma:fuel") and s.production.credit_external("clay_pot",13,"fixture:aroma:vessel"),"Finite process supplies"):quit(1);return
	var stock:Dictionary=s.production.snapshot().inventory
	if not need(not batch(id,"unknown_feed").ok,"Unknown feed rejected"):quit(1);return
	var first:=batch(id,"basil_leaf")
	if not need(first.ok,"Funded reservation"):print(first);quit(1);return
	if not need(s.command({"api":1,"action":"cancel_recipe","job_id":first.job_id},day).ok and s.production.aromatic_space(id).free==12,"Unworked refund frees vessel"):quit(1);return
	if not need(stock==s.production.snapshot().inventory,"Exact four-input refund"):quit(1);return
	var last_receipt:String=""
	for i in 12:
		var feed:String=Proc.FEEDS.keys()[i%6]
		var oil:String=Proc.FEEDS[feed]+"_essential_oil"
		var before:int=s.production.available(oil)
		var job:=batch(id,feed)
		if not need(job.ok and s.production.aromatic_space(id).held==1,"Sealed slot held"):quit(1);return
		last_receipt="production:"+job.job_id
		var held:Dictionary=s.production.reservation(last_receipt)
		if not need(held.status=="reserved" and held.requirements=={feed:10,"rainwater":2,"dry_firewood":2,"clay_pot":1},"Exact four-input hold"):print(held);quit(1);return
		var pending:Dictionary=checkpoint() if i==0 else {}
		var start_day:int=day
		if not need(step_with_ecology(day+1) and s.production.job(job.job_id).status=="completed" and s.production.available(oil)==before+2,"Completed paid batch"):print(s.production.job(job.job_id));quit(1);return
		if i==0:
			var completed:=checkpoint()
			var resumed:Dictionary=s.load_snapshot(pending)
			if not need(not resumed.is_empty(),"Pre-shift session restores"):quit(1);return
			e=resumed.ecology
			day=start_day
			if not need(checkpoint()==pending and s.production.aromatic_space(id).held==1 and s.production.available(oil)==before,"Exact pending hold and no early oil"):quit(1);return
			if not need(step_with_ecology(day+1) and checkpoint()==completed,"Uninterrupted and resumed days match including assignments and inventory"):quit(1);return
		var actual:Dictionary=s.careers.view().actual_shifts
		if not need({"role":"craftsman","station":job.job_id} in actual.values() and s.production.reservation(last_receipt).status=="consumed","Named paid shift and spent bill"):quit(1);return
	if not need(not batch(id,"basil_leaf").ok and s.production.aromatic_space(id).effluent==24 and s.production.audit().valid,"Storage bound and conservation"):quit(1);return
	var saved:=checkpoint()
	var bad:Dictionary=saved.duplicate(true)
	bad.production.reservations[last_receipt].requirements.dry_firewood=1
	bad.production.inventory.dry_firewood+=1
	if not need(s.load_snapshot(bad).is_empty() and checkpoint()==saved,"Compensated fuel forgery refused atomically"):quit(1);return
	if not need(not s.load_snapshot(saved).is_empty() and s.production.aromatic_space(id).sealed==12,"Complete session reload"):quit(1);return
	print("ASTRA_PROCESS_QA checks=",checks," failures=",failures)
	quit(int(failures>0))
