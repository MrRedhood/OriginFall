extends SceneTree
const Assets=preload("res://game/scripts/city_portable_shelter_catalog.gd")
const Moves=preload("res://game/scripts/city_portable_relocation.gd")
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const CareerFixture=preload("res://game/tests/verify_city_citizen_careers.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Survival=preload("res://game/scripts/city_citizen_survival.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const PortablePanel=preload("res://game/scripts/construction_panel.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
class World:
	extends RefCounted
	var world_seed:=20261230
	var radius:=892062058.076
	var side_length_m:=1500000
	var blocked:=false
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,lon:float,_day:int)->Dictionary:return {"height":10.0,"water":"water" if blocked and lon*radius>21 and lon*radius<37 else "none","travel_cost":1.0,"soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
	return ok
func _initialize()->void:call_deferred("run")
func advance(owner,day:int,budget:int=37)->bool:
	for i in 100000:
		var r:Dictionary=owner.advance_calendar(day,budget)
		if not r.ok:return false
		if not r.pending:return true
	return false
func run()->void:
	var catalog:=Catalog.new()
	ck(catalog.valid,"Actual production catalog")
	var max_triangles:=0
	for id in Assets.IDS:
		var d:=Assets.definition(id);var mesh:=Assets.mesh(id);var card:=Assets.picture(id)
		if not ck(not d.is_empty() and mesh!=null and card!=null,"Valid authored shelter "+id):continue
		var n:=mesh.surface_get_array_len(0)/3;max_triangles=maxi(max_triangles,n)
		ck(n>0 and n<=150 and absf(mesh.get_aabb().position.y)<.001 and mesh.get_aabb().size.x<=d.site_width_m+.001 and mesh.get_aabb().size.z<=d.site_depth_m+.001,"Bounded measured mobile mesh "+id+" "+str(mesh.get_aabb())+" "+str([d.site_width_m,d.site_depth_m]))
		for stage in d.stages:
			for key in stage.materials:ck(catalog.has_resource(key),"Finite input "+key)
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var defs:=Assets.expand(base)
	if not ck(not defs.is_empty() and defs.records.size()==base.records.size()+10,"Append-only measured catalog"):quit(1);return
	var world:=World.new();var stock:=Production.new(catalog);var owner:=Construction.new()
	if not ck(owner.configure(world,stock,defs,0,8),"Configure construction"):quit(1);return
	var id:String=Assets.IDS[0];var d:=Assets.definition(id);var techs:Array=d.techs
	for i in d.stages.size():
		for res in d.stages[i].materials:ck(stock.credit_external(res,int(d.stages[i].materials[res]),"fixture:%d:%s"%[i,res]),"Actual fixture finite resource")
	var built:Dictionary=owner.place(id,0,0,0,techs,true,"Neolithic")
	if not ck(built.ok,"Placement: "+str(built)):quit(1);return
	var b:String=built.instance.id
	ck(owner.set_crew(b,8).ok,"Construction crew")
	for i in 2:ck(advance(owner,owner.current_day()+1),"Actual paid stage")
	if not ck(owner.is_operational(b),"Erected and operational"):quit(1);return
	var before_stock:Dictionary=stock.snapshot();var before:Dictionary=owner.get_instance(b)
	var point:Array=world.from_global_meters(750070,750000)
	var q:Dictionary=owner.portable_quote(b,point[0],point[1],owner.current_day(),techs,"Neolithic",90)
	if not ck(q.ok,"Real 70m quote: "+str(q)):quit(1);return
	ck(not owner.portable_quote(b,0,0,owner.current_day(),techs,"Neolithic").ok,"Reject overlapping origin")
	ck(not owner.portable_quote(b,0,200.0/world.radius,owner.current_day(),techs,"Neolithic").ok,"Reject unreachable far relocation")
	world.blocked=true
	ck(not owner.portable_quote(b,point[0],point[1],owner.current_day(),techs,"Neolithic").ok,"Reject wet route")
	world.blocked=false
	ck(owner.request_portable_move(b,point[0],point[1],owner.current_day(),techs,"Neolithic",90,true).ok,"Reserve actual destination")
	ck(not owner.is_operational(b) and not owner.demolition_quote(b,[]).ok and not owner.request_repair(b).ok,"No shelter or destructive actions while moving")
	ck(not owner.assess(id,point[0],point[1],owner.current_day(),techs,"Neolithic",90).ok,"Reserved destination disallows duplicate placement")
	ck(owner.cancel_portable_move(b).ok and owner.is_operational(b) and not owner.snapshot().has("portable_policy"),"Cancel before actual work restores same structure")
	ck(owner.request_portable_move(b,point[0],point[1],owner.current_day(),techs,"Neolithic",90,true).ok,"Restart actual relocation")
	ck(advance(owner,owner.current_day()+1) and Moves.total_work(owner.get_instance(b))==0,"No anonymous progress")
	ck(not owner.set_crew(b,2).ok,"Single named builder bound")
	var first:=true;var shifts:=0
	while owner.portable_view(b).active and shifts<32:
		var day:int=owner.current_day()+1
		ck(owner.set_named_workday(day,{b:1}),"Named actual authorization")
		ck(advance(owner,day,1 if shifts%2==0 else 37),"Bounded calendar progression")
		shifts+=1
		var state:Dictionary=owner.get_instance(b)
		ck(Moves.total_work(state)==shifts,"Exactly one worked day evidence")
		if owner.portable_view(b).active:ck(state.lat==before.lat and state.lon==before.lon,"No premature coordinate teleport")
		if first:
			first=false
			ck(not owner.cancel_portable_move(b).ok,"No teleport-cancel after labor")
			var snap:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot()))
			var clone_stock:=Production.new(catalog);var clone:=Construction.new()
			ck(clone_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and clone.configure(world,clone_stock,defs,0,8),"Load independent owner")
			ck(clone.restore(snap),"Mid-move persisted receipt and exact progress")
			var bad:=snap.duplicate(true);bad.buildings[0].portable_moves[0].work[0].amount+=1
			ck(not clone.restore(bad),"Reject forged relocation work")
			bad=snap.duplicate(true);bad.erase("portable_policy")
			ck(not clone.restore(bad),"Reject absent policy")
			ck(owner.set_crew(b,0).ok,"Pause move")
			ck(advance(owner,owner.current_day()+1) and Moves.total_work(owner.get_instance(b))==shifts,"Pause preserves work")
			ck(owner.set_crew(b,1).ok,"Resume")
	var after:Dictionary=owner.get_instance(b)
	ck(owner.is_operational(b) and after.id==before.id and after.definition_id==before.definition_id and after.stage_index==before.stage_index and after.created_day==before.created_day,"Exactly one erected same paid identity")
	ck(world.distance_m(after.lat,after.lon,q.move.to.lat,q.move.to.lon)<.001 and after.orientation_deg==90,"Exact reserved destination")
	ck(after.condition<before.condition and stock.snapshot().reservations==before_stock.reservations and stock.snapshot().external==before_stock.external,"Condition and actual material receipts conserved")
	ck(owner.assess(id,before.lat,before.lon,owner.current_day(),techs,"Neolithic").ok,"Old footprint released")
	var saved:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot()))
	var restored:=Construction.new()
	ck(restored.configure(world,stock,defs,0,8) and restored.restore(saved),"Completed move replay and restoration")
	# Actual voluntary named builder plan, no shift from allocation alone.
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var registry:=CareerFixture.Registry.new();registry.people=survival.all_residents();registry.day=owner.current_day()
	var careers:=Career.new(world,owner)
	ck(careers.restore({},registry.day,registry),"Actual career owner at calendar boundary")
	var prior:Dictionary=owner.get_instance(b)
	var panel:=PortablePanel.new();root.add_child(panel)
	var calls:Array=[]
	var camera:Array=[before.lat,before.lon]
	var ctx:=func()->Dictionary:return {"lat":camera[0],"lon":camera[1],"day":owner.current_day(),"techs":techs,"era":"Neolithic","city_v2":true}
	var dispatch:=func(raw:Dictionary)->Dictionary:
		calls.append(raw.duplicate(true))
		if raw.action=="portable_relocate":return owner.request_portable_move(raw.instance_id,camera[0],camera[1],owner.current_day(),techs,"Neolithic",int(prior.orientation_deg),bool(raw.accept_conditional))
		if raw.action=="portable_cancel":return owner.cancel_portable_move(raw.instance_id)
		return {"ok":false}
	ck(panel.bind(owner,stock,ctx,dispatch),"Actual touch panel bound")
	panel._current_instance=b;panel.refresh()
	ck(panel._portable_panel.visible and not panel._portable_review.disabled and panel._portable_confirm.disabled,"Portable target review control visible")
	var stock_before_review:=stock.snapshot();var city_before_review:=owner.snapshot()
	panel._portable_review.pressed.emit()
	ck(not panel._portable_confirm.disabled and calls.is_empty() and stock.snapshot()==stock_before_review and owner.snapshot()==city_before_review,"Review is read-only and exposes exact confirmation")
	camera[1]+=1000/world.radius
	panel._portable_confirm.pressed.emit()
	ck(calls.is_empty(),"Stale camera target confirmation denied")
	camera[1]=before.lon
	panel._portable_review.pressed.emit();panel._portable_confirm.pressed.emit()
	ck(calls.size()==1 and calls[0].action=="portable_relocate" and owner.portable_view(b).active and panel._portable_cancel.visible,"Actual confirmation reserves exact second relocation")
	ck(stock.snapshot()==stock_before_review,"UI reservation creates no new stock")
	panel._portable_cancel.pressed.emit()
	ck(calls.size()==2 and calls[1].action=="portable_cancel" and owner.is_operational(b),"Actual pre-packing cancellation")
	panel._portable_review.pressed.emit();panel._portable_confirm.pressed.emit()
	ck(calls.size()==3 and owner.portable_view(b).active,"Second relocation requested from actual UI")
	panel.queue_free();await process_frame
	var day:=owner.current_day()+1
	ck(careers.prepare_workday(day,registry,stock),"Willing named work plan")
	var plan:Dictionary=careers.snapshot().plan
	ck(plan.jobs.has("builder:"+b) and plan.jobs["builder:"+b].people.size()==1,"One actual willing named builder selected")
	var resumed:=Career.new(world,owner)
	ck(resumed.restore(JSON.parse_string(JSON.stringify(careers.snapshot())),owner.current_day(),registry,null,null,null,stock) and resumed.apply_workday(day,stock),"Pending portable career plan restore")
	ck(advance(owner,day,1) and resumed.finish_base_work(day,stock),"Named daily relocation progress reconciles")
	var actual:Dictionary=resumed.snapshot().plan
	ck(actual.worked.size()==1 and actual.worked.has(plan.jobs["builder:"+b].people[0]),"Actual named builder earns one shift")
	ck(Moves.total_work(owner.get_instance(b))==Moves.total_work(prior)+1,"Second move persistent work chain")
	ck(resumed.record_hunt(day,false) and resumed.authorize_water(day,0).is_empty() and resumed.record_water(day,null) and resumed.advance_day(day,registry,null,null).ok,"Actual named career day")
	registry.day=day
	var final_career:=Career.new(world,owner)
	ck(final_career.restore(JSON.parse_string(JSON.stringify(resumed.snapshot())),day,registry,null,null,null,stock),"Completed builder shift restored against actual move day")
	var bad_career:Dictionary=resumed.snapshot();bad_career.last_plan.jobs["builder:"+b].before.portable_progress+=1
	ck(not final_career.restore(bad_career,day,registry,null,null,null,stock),"Tampered moving-builder progress denied")
	var session:=Session.new()
	var configured:bool=session.configure(world)
	ck(configured,"Actual integrated catalog")
	if not configured:
		print("DEFS ",session.definitions.get("records",[]).size()," prefixes ",session.definitions.get("compatible_prefix_counts",[])," owner ",session.construction.definitions().size()," farms ",session.farms!=null)
		for row in session.definitions.get("records",[]):
			if not owner._valid_def(row,stock):print("BAD DEF ",row.id)
		quit(1);return
	if not session.definitions.is_empty():
		var offset:int=session.definitions.records.find(Assets.definition(Assets.IDS[0]))
		ck(offset>0 and offset in session.definitions.compatible_prefix_counts,"Actual append-only portable prefix")
		if offset>0:
			var old_defs:Dictionary=session.definitions.duplicate(true);old_defs.records.resize(offset);old_defs.compatible_prefix_counts=old_defs.compatible_prefix_counts.filter(func(n):return n<offset)
			var old_owner:=Construction.new();var current_owner:=Construction.new();var empty:=Production.new(catalog)
			ck(old_owner.configure(world,empty,old_defs,0,8) and current_owner.configure(world,empty,session.definitions,0,8) and current_owner.restore(old_owner.snapshot()),"Old catalog save exact")
			var old_research:=Research.new();var new_research:=Research.new()
			old_research.bind(old_owner,catalog,Session.TECHS);new_research.bind(current_owner,catalog,Session.TECHS)
			for key in old_research.gates:ck(old_research.gates[key]==new_research.gates.get(key),"Prior research gate unchanged")
			for shelter in Assets.IDS:ck(new_research.gates.get(shelter)=="portable_shelters","Actual research unlock")
	print("CITY_PORTABLE_SHELTERS_QA checks=",checks," failures=",failures," assets=",Assets.IDS.size()," named_shifts=",shifts," max_triangles=",max_triangles)
	quit(1 if failures else 0)
