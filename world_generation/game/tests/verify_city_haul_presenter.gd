extends "res://game/tests/verify_city_local_haul.gd"
const HaulPresenter=preload("res://game/scripts/city_haul_presenter.gd")
func rows(haul)->Array[Dictionary]:return HaulPresenter.projected_rows(world,haul,0,0)
func build_carrier(stock,owner,haul,src:String,type:String,serial:int)->String:
	var spec:=Assets.vehicle(type)
	for id in spec.materials:check(stock.credit_external(id,int(spec.materials[id]),"test:visual_haul:"+str(serial)+":"+id),"Finite paid carrier stock")
	var made:Dictionary=haul.assemble(src,type,0,0,owner.current_day(),serial,techs,spec.era)
	check(made.ok,"Actual assembly order")
	return str(made.vehicle.id) if made.ok else ""
func row_named(result:Array,id:String)->Dictionary:
	for r in result:
		if r.id==id:return r
	return {}
func run()->void:
	catalog=Catalog.new()
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	def_data=Assets.expand(base)
	var stock=Production.new(catalog);var owner=make(world,stock)
	var src:=depot(owner,stock,Assets.LOADING,0);var dst:=depot(owner,stock,Assets.TERMINAL,140)
	if src.is_empty() or dst.is_empty():quit(1);return
	var haul:=Haul.new(world,stock,owner,owner._basket_storage)
	var view:=HaulPresenter.new();root.add_child(view)
	check(rows(haul).is_empty(),"No fabricated unbuilt carrier")
	view.refresh(world,haul,0,0)
	check(view.metrics().pack_requests==0,"No pack request for zero paid carriers")
	var sledge:=build_carrier(stock,owner,haul,src,Assets.SLEDGE,1)
	check(not sledge.is_empty() and rows(haul).is_empty(),"Paid but unfinished carrier not visible")
	step(owner,haul,[])
	check(rows(haul).is_empty(),"No unnamed or idle assembly")
	step(owner,haul,["porter:1"])
	var first:=row_named(rows(haul),sledge)
	check(first.get("status")=="parked" and first.get("asset")==Assets.SLEDGE and first.get("pos")==Vector3.ZERO,"Actual paid carrier parked at measured depot")
	var lot:=deposit(owner,stock,src,"river_gravel",12,"visual-stone")
	check(haul.request(src,dst,lot,sledge,0,0,owner.current_day(),1).ok,"Actual local haul request")
	check(row_named(rows(haul),sledge).get("status")=="queued","Queued carrier still at source")
	step(owner,haul,["porter:1"])
	var transit:=row_named(rows(haul),sledge)
	check(transit.get("status")=="outbound" and absf(float(transit.progress)-60.0/140.0)<0.00001 and transit.pos.distance_to(Vector3(0,0,-60))<0.01,"Committed route fraction, no visual advance ahead")
	var before:=JSON.stringify(haul.snapshot());var stock_before:=JSON.stringify(stock.snapshot());var owner_before:=JSON.stringify(owner.snapshot())
	for i in 12:check(rows(haul)==[transit],"Repeated read-only projection")
	check(JSON.stringify(haul.snapshot())==before and JSON.stringify(stock.snapshot())==stock_before and JSON.stringify(owner.snapshot())==owner_before,"No authoritative mutation from view")
	check(haul.cancel("HAUL-00000001",0,0,owner.current_day()).return_required,"Actual reversal requested")
	var back:=row_named(rows(haul),sledge)
	check(back.get("status")=="returning" and back.pos==transit.pos and is_equal_approx(float(back.heading)-float(transit.heading),PI),"Return direction changes without teleporting")
	step(owner,haul,["porter:1"])
	check(row_named(rows(haul),sledge).get("status")=="parked" and row_named(rows(haul),sledge).pos==Vector3.ZERO,"Actual returned cargo and vehicle at source")
	var barrow:=build_carrier(stock,owner,haul,src,Assets.BARROW,2)
	step(owner,haul,["porter:1"])
	check(rows(haul).size()==1,"Two-shift barrow not shown early")
	step(owner,haul,["porter:1"])
	check(rows(haul).size()==2 and not row_named(rows(haul),barrow).is_empty(),"Both actual paid carriers")
	var translated:=rows(haul)
	world.anchor_lat=30.0/world.radius
	var shifted:=rows(haul)
	check(shifted[0].pos.z-translated[0].pos.z>29.9,"Local origin rebases actual parked coordinates")
	world.anchor_lat=0.0
	check(HaulPresenter.projected_rows(world,haul,1000.0/world.radius,0).is_empty(),"Far focus excludes all local carriers")
	if "--render" in OS.get_cmdline_user_args():
		check(ResourceLoader.exists(HaulPresenter.PACK),"Actual staged shared pack present")
		view.refresh(world,haul,0,0)
		for i in 600:
			if not view.metrics().pending:break
			await process_frame
		var m:=view.metrics()
		check(m.visible==2 and m.buckets==2 and m.cached_models==2 and m.triangles==256 and m.pack_requests==1,"Actual shared-pack two types, 164+92 triangles in 2 static batches")
		check(view.view_snapshot()==rows(haul),"Visible rows equal projected authority")
		var picks:=view.inspection_candidates()
		check(picks.size()==2 and picks[0].transform.origin!=picks[1].transform.origin,"Actual picking and distinct parked render slots")
		check(picks.all(func(row):return row.id in [barrow,sledge] and row.observed["Carrier ID"]==row.id),"Pick only actual paid identities")
		view.refresh(world,haul,0,0)
		check(view.metrics().pack_requests==1 and view.metrics().visible==2,"No duplicate request or actor")
		view.refresh(world,haul,1000.0/world.radius,0)
		check(view.metrics().visible==0,"No visible far carriers")
		view.refresh(world,haul,0,0)
		check(view.metrics().visible==2 and view.metrics().pack_requests==1,"Reuse exact staged R1 models")
	# 32 additional paid carriers, real assembly receipts and 32 offered
	# workers. Selection must not scan history or exceed the visible budget.
	var workers:Array=[]
	for serial in range(3,35):
		check(not build_carrier(stock,owner,haul,src,Assets.SLEDGE,serial).is_empty(),"Real assembly request within bounded owner registry")
		workers.append("porter:"+str(serial))
	check(rows(haul).size()==2,"New pending carriers still absent")
	step(owner,haul,workers)
	var bounded:=rows(haul)
	check(haul.vehicles.size()==34 and bounded.size()==HaulPresenter.MAX_VISIBLE and bounded[0].id==sledge and bounded[1].id==barrow and str(bounded[-1].id)=="CARRIER-00000032","34 actual carriers select stable nearest 32")
	if "--render" in OS.get_cmdline_user_args():
		view.refresh(world,haul,0,0)
		check(view.metrics().visible==32 and view.metrics().triangles==31*164+92 and view.metrics().buckets==2 and view.metrics().pack_requests==1,"32 actual carrier low-poly cap and bounded reuse")
		view.clear()
		check(view.metrics().visible==0 and view.metrics().cached_models==0,"Release presentation on reset")
	view.free()
	print("CITY_HAUL_PRESENTER_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
