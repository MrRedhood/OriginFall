extends "res://game/tests/verify_city_communal_leisure_session.gd"
const PortableAssets=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const PortableMoves=preload("res://game/scripts/city_portable_relocation.gd")
const PortablePanel=preload("res://game/scripts/construction_panel.gd")
const SHELTER:="BLD-001341"
const CAMP_POINT:=[0.000823929113298316,0.0000337050656067679]

func _portable_fixture_checkpoint(w,s,e)->Dictionary:
	var out:Dictionary=s.snapshot(e)
	var m:Array=w.global_meters(s.camp.point[0],s.camp.point[1])
	var region:=Coords.region(m[0],m[1])
	var ledger:=Regions.new();ledger.configure(w.world_seed);ledger.register_region(region,s.camp.residents.size());ledger.claim_active(region);ledger.advance_to(s.construction.current_day())
	out.view={"lat":s.camp.point[0],"lon":s.camp.point[1],"zoom":100,"render_window_km":12,"virtual_position":Coords.from_meters(m[0],m[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return out
func _portable_site(w,s,id:String,origin:Array,day:int)->Dictionary:
	for radius in [20.,35.,50.,65.,80.,95.]:
		for i in 16:
			var angle:=i*TAU/16
			var p:Array=w.geodesic(origin[0],origin[1],radius*cos(angle),radius*sin(angle))
			var q:Dictionary=s.construction.assess(id,p[0],p[1],day,s.current_techs(),s.current_era())
			if q.get("ok",false):return {"lat":q.get("lat",p[0]),"lon":q.get("lon",p[1])}
	return {}
func _move_target(w,s,id:String,p:Dictionary,day:int)->Dictionary:
	for radius in [25.,40.,55.,70.,85.]:
		for i in 16:
			var angle:=i*TAU/16
			var target:Array=w.geodesic(p.lat,p.lon,radius*cos(angle),radius*sin(angle))
			var q:Dictionary=s.construction.portable_quote(id,target[0],target[1],day,s.current_techs(),s.current_era(),0)
			if q.get("ok",false):return q.move.to
	return {}
func checked(ok:bool,msg:String)->bool:
	ck(ok,msg);return ok
func run()->void:
	var w:=Virtual.new()
	ck(w.configure_virtual(20261230,1500000,0,9),"Actual seeded V2 world")
	var e:=Ecology.new();ck(e.initialize(w,Plants.new(w.world_seed)),"Actual ecology")
	var normal:=Session.new();ck(normal.configure(w),"Real normal session catalog")
	ck(normal.research!=null and not normal.research.locked_building(SHELTER).is_empty(),"Normal world cannot bypass research")
	normal.close_site_clearance()
	# Explicit existing development fixture mode permits finite test-owned
	# cloth and rope inputs, and does not claim organic RP progression.
	var s:=Session.new(true)
	if not checked(s.configure(w) and s.ensure_gathering(e) and s.found_camp(CAMP_POINT[0],CAMP_POINT[1]),"Explicit real-world fixture session"):quit(1);return
	s.set_site_async_generation(false)
	var p:=_portable_site(w,s,"BLD-000001",CAMP_POINT,0)
	if not checked(not p.is_empty(),"Actual starter dry cleared location"):quit(1);return
	var starter:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000001","lat":p.lat,"lon":p.lon,"accept_conditional":true},0)
	if not checked(starter.ok,"Starter structure actual command "+str(starter)):quit(1);return
	s.command({"api":1,"action":"set_crew","instance_id":starter.instance.id,"workers":2},0)
	for day in range(1,4):day_to(e,s,day)
	if not checked(s.synchronized(3) and s.current_era()=="Neolithic","Actual construction-age progression"):quit(1);return
	var day:int=s.construction.current_day()
	var d:=PortableAssets.definition(SHELTER)
	for i in d.stages.size():
		for res in d.stages[i].materials:ck(s.production.credit_external(res,int(d.stages[i].materials[res]),"fixture:portable:%d:%s"%[i,res]),"Explicit fixture finite material")
	p=_portable_site(w,s,SHELTER,CAMP_POINT,day)
	if not checked(not p.is_empty(),"Actual portable cleared site"):quit(1);return
	var placed:Dictionary=s.command({"api":1,"action":"place","definition_id":SHELTER,"lat":p.lat,"lon":p.lon,"accept_conditional":true},day)
	if not checked(placed.ok,"Actual portable place command "+str(placed)):quit(1);return
	var inst:String=placed.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":2},day).ok,"Actual assigned initial construction")
	for i in 8:
		day+=1;day_to(e,s,day)
		if s.construction.is_operational(inst):break
	if not checked(s.construction.is_operational(inst),"Paid completed portable shelter"):quit(1);return
	var r:Dictionary=s.construction.get_instance(inst)
	var target:=_move_target(w,s,inst,r,day)
	if not checked(not target.is_empty(),"Actual bounded dry reachable relocation destination"):quit(1);return
	var command:={"api":1,"action":"portable_relocate","instance_id":inst,"accept_conditional":true}
	var far:Array=w.geodesic(r.lat,r.lon,1000.,0)
	ck(not s.command_portable_shelter(command,far[0],far[1],day).ok,"Actual session rejects distant destination")
	var before:Dictionary=s.production.snapshot()
	var moved:=s.command_portable_shelter(command,target.lat,target.lon,day)
	if not checked(moved.ok and s.production.snapshot()==before and not s.construction.is_operational(inst),"Actual session dispatcher reserves no new stock"):quit(1);return
	ck(s.construction.set_named_workday(day+1,{inst:1}),"Explicit named worker fixture permission")
	day+=1;day_to(e,s,day)
	ck(PortableMoves.total_work(s.construction.get_instance(inst))==1,"Actual bounded work shift")
	var saved:=_portable_fixture_checkpoint(w,s,e)
	var rejected:=saved.duplicate(true)
	for row in rejected.construction.buildings:
		if row.id==inst:row.portable_moves[0].work[0].amount+=1
	ck(s.load_snapshot(rejected).is_empty(),"Full session rejects fabricated relocation work")
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	if not checked(not restored.is_empty(),"Actual full fixture session JSON checkpoint restores"):quit(1);return
	e=restored.ecology;s.set_site_async_generation(false)
	ck(s.construction.set_named_workday(day+1,{inst:1}),"Restore reauthorizes explicit fixture builder")
	day_to(e,s,day+1)
	var expected:=_portable_fixture_checkpoint(w,s,e)
	var replay:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(saved,"",true,true)))
	if not checked(not replay.is_empty(),"Replay actual combined checkpoint"):quit(1);return
	e=replay.ecology;s.set_site_async_generation(false)
	ck(s.construction.set_named_workday(day+1,{inst:1}),"Exact same workday authorization")
	day_to(e,s,day+1);day+=1
	var actual_checkpoint:=_portable_fixture_checkpoint(w,s,e)
	ck(JSON.stringify(actual_checkpoint,"",true,true)==JSON.stringify(expected,"",true,true),"Combined deterministic relocation continuation")
	var shifts:=2
	while s.construction.portable_view(inst).active and shifts<32:
		ck(s.construction.set_named_workday(day+1,{inst:1}),"Bounded explicit fixture named work")
		day+=1;day_to(e,s,day);shifts+=1
	var completed:Dictionary=s.construction.get_instance(inst)
	ck(s.construction.is_operational(inst) and completed.id==r.id and w.distance_m(completed.lat,completed.lon,target.lat,target.lon)<.001,"Actual same-ID relocation completed")
	ck(s.production.snapshot().reservations==before.reservations and s.production.snapshot().external==before.external and s.production.audit().valid,"Actual finite construction receipts conserved")
	s.close_site_clearance()
	print("CITY_PORTABLE_SESSION_QA checks=",checks," failures=",failures," named_fixture_shifts=",shifts," normal_research_gate=true")
	quit(1 if failures else 0)
