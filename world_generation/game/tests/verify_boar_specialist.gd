extends "res://game/tests/verify_citizen_hunting.gd"
## New exact boar byproducts use the existing paid specialist facility,
## researched method and owned finite tool blank. No extra carcass pool.
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	catalog=Catalog.new()
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var w:=V.new()
	check(w.configure_virtual(2026122947,1500000,7,15) and catalog.valid,"Actual current V2 world")
	var day:=69
	var e:=Eco.new()
	check(e.initialize(w,Plants.new(w.world_seed),null,false),"Existing actual ecology owner")
	e.tick=day*Eco.DAY_TICKS
	var tile:=Vector2i(2738090,5472342)
	var source_id:="W:%s:%s:0"%[w.world_seed,e.key(tile)]
	check(e._ensure_patch(tile,true) and e.entities.get(source_id,{}).get("species_id")==Hunt.BOAR_ASSET,"Actual deterministic admitted adult boar")
	var boar:Dictionary=e.entities.get(source_id,{})
	if boar.is_empty():quit(1);return
	check(Hunt._eligible(e,boar),"Eligible living adult wild boar")
	var origin:Array=[]
	for angle_n in 16:
		var angle:=TAU*float(angle_n)/16.0
		var p:Array=w.geodesic(boar.lat,boar.lon,32.0*cos(angle),32.0*sin(angle))
		if Camp.site(w,p[0],p[1]).is_empty() and Hunt._reachable(w,p,boar,day):origin=p;break
	check(not origin.is_empty(),"Actual safe nearby camp")
	if origin.is_empty():quit(1);return
	var camp:=Camp.new();camp.populate(origin[0],origin[1])
	var stock=Production.new(catalog)
	var owner=make(w,stock,0,2);owner.assign_camp(origin)
	var d:Dictionary=owner.definition(Hunt.FAT_STATION)
	add_materials(stock,d,"boar-specialist-station",8)
	var planned:Dictionary={}
	for distance in [30.0,50.0,80.0]:
		for bearing in 12:
			var angle:=float(bearing)*TAU/12.0
			var p:Array=w.geodesic(origin[0],origin[1],distance*cos(angle),distance*sin(angle))
			var assessment:Dictionary=owner.assess(Hunt.FAT_STATION,p[0],p[1],0,["stone_tools"],"Neolithic",0)
			if assessment.ok:
				planned=owner.place(Hunt.FAT_STATION,p[0],p[1],0,["stone_tools"],true,"Neolithic",0)
				if planned.ok:break
		if planned.get("ok",false):break
	check(planned.get("ok",false),"Real paid Smoke-Curing Hut terrain placement")
	if not planned.get("ok",false):quit(1);return
	check(owner.set_crew(planned.instance.id,16).ok and advance(owner,day,1000,true) and owner.is_operational(planned.instance.id),"Real materials, allocated construction crew and operational station")
	check(Hunt.advanced_ready(owner,stock,["stone_tools"],"Neolithic").is_empty(),"Station alone does not grant advanced products")
	var research:=Research.new();research.bind(owner,catalog,["stone_tools"])
	var cost:int=int(research.nodes.animal_processing.cost)
	var prior:Dictionary={"schema":1,"earned":cost,"spent":0,"last_day":day,"purchased":{},"legacy":[]}
	check(cost>0 and research.restore(prior,day,1,["stone_tools"]) and research.buy("animal_processing",1,day).ok and research.points()==0,"Actual previously earned test balance migrated and research purchased")
	check(Hunt.advanced_ready(owner,stock,research.techs(),"Neolithic").is_empty(),"No advanced transfer without real material")
	check(stock.credit_external("flint",1,"fixture:boar-specialist-tool-blank"),"Explicit test-only existing owned tool blank")
	var result:Dictionary=e.advance_citizen_hunt(camp,owner,stock,research.techs(),"Neolithic",day,0,2)
	check(result.ok and result.get("advanced",false) and result.get("source_id")==source_id,"Actual finite boar through existing researched specialist owner")
	if not result.ok:printerr(result);quit(1);return
	check(result.resources=={"boar_meat":10,"boar_hide":3,"boar_fat":2,"boar_bone":2},"Exact boar output, one shared dead-animal pool")
	check(boar.carcass_player_units==17 and int(boar.carcass_consumed)+int(boar.carcass_remaining)==int(boar.carcass_created),"All products debit same finite carcass")
	var receipt_id:="hunt-tool:%s:%d"%[w.world_seed,day]
	check(stock.reservation(receipt_id).requirements=={"flint":1} and stock.reservation(receipt_id).status=="consumed" and stock.available("flint")==0 and stock.audit().valid,"Actual owned tool blank spent once and ledger conserved")
	var saved:Dictionary=e.snapshot()
	var restore:=Eco.new();check(restore.initialize(w,Plants.new(w.world_seed),null,false) and restore.restore(JSON.parse_string(JSON.stringify(saved,"",true,true))),"Actual species-specific specialty history restores")
	var union:Dictionary={"camp":camp.snapshot(),"construction":owner.snapshot(),"production":stock.snapshot(),"ecology":saved,"research":research.snapshot()}
	check(Hunt.cross_owner_tool_receipts(union).ok,"Station, research and exact tool receipt reconcile")
	var forged:=union.duplicate(true);forged.production.reservations.erase(receipt_id)
	check(not Hunt.cross_owner_tool_receipts(forged).ok,"Missing real tool spend rejected")
	forged=union.duplicate(true);forged.research.purchased.clear()
	check(not Hunt.cross_owner_tool_receipts(forged).ok,"Missing research rejected")
	forged=saved.duplicate(true)
	for claim in forged.carcass_claims.values():
		if claim.resource_id=="boar_fat":claim.resource_id="deer_fat";break
	check(not restore.restore(forged),"Reject cross-species specialized product")
	print("BOAR_SPECIALIST_QA checks=%d failures=%d fat=%d bone=%d tool=1 tier=%s"%[tested,failed,int(stock.available("boar_fat")),int(stock.available("boar_bone")),str(ProjectSettings.get_setting("application/config/v1_content_tier","legacy"))])
	quit(1 if failed else 0)
