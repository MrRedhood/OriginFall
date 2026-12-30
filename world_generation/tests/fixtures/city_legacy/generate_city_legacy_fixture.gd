extends SceneTree
const V=preload("res://game/scripts/virtual_world.gd")
const C=preload("res://game/scripts/virtual_world_coordinates.gd")
const R=preload("res://game/scripts/virtual_region_state.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const SEED=-2026122917
var s
var w
var e
var journal
var mode: String
func _initialize():call_deferred("run")
func fail(message:String)->void:
	printerr("LEGACY_GENERATOR_FAILED ",message);quit(1)
func find_clay()->Dictionary:
	for z in [300000.0,500000.0,750000.0,1000000.0,1200000.0]:
		for channel in 5:
			var phase:float=w.terrain.phase
			var center:float=(channel+0.5)*float(w.side_length_m)/5.0
			var bank:=center+sin(z*0.000047+phase+channel)*14500.0+sin(z*0.00011+phase*0.7+channel*2.0)*2500.0
			var width:=30.0+22.0*(0.5+0.5*sin(z*0.000032+channel+phase))
			for sign in [-1.0,1.0]:
				var geo:Array=w.from_global_meters(bank+sign*(width+20.0),z)
				var ij:=Loose.source_indices(w,geo[0],geo[1])
				for dz in range(-2,3):
					for dx in range(-2,3):
						var source:=Loose.geographic_source(w,ij[0]+dz,ij[1]+dx)
						if source.get("resource_id")=="alluvial_clay":return source
	return {}
func place(id:String,day:int)->String:
	for radius in [25,35,50,70,90,120,150,200]:
		for i in range(32):
			var angle:float=i*TAU/32.0
			var p:Array=w.geodesic(s.camp.point[0],s.camp.point[1],radius*cos(angle),radius*sin(angle))
			var result:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":p[0],"lon":p[1],"orientation_deg":0,"accept_conditional":true},day)
			if result.ok:
				var instance: String=str(result.get("instance_id",result.get("id","")))
				if instance.is_empty():
					var rows:Array=s.construction.list_instances(false)
					instance=str(rows.back().id)
				print("Placed ",id," ",instance)
				if journal!=null:journal.track_project(instance,id)
				var crew:Dictionary=s.command({"api":1,"action":"set_crew","instance_id":instance,"workers":4},day)
				if not crew.ok:printerr("crew ",crew)
				return instance
	return ""
func step(day:int)->bool:
	var count:=0
	while int(e.tick)/Ecology.DAY_TICKS<day or not e.pending.is_empty() or e.plants.pending:
		count+=1
		if count>10000:printerr("ecology step cap ",e.tick);return false
		var result:Dictionary=e.advance_days(day,1024)
		if not result.get("ok",true):printerr(result);return false
	count=0
	while not s.synchronized(day):
		count+=1
		if count>10000:printerr("session step cap ",s.construction.current_day()," ecology ",e.tick," loose ",s.loose.clock," water ",s.water_service.clock," production ",s.production.clock);return false
		var result:Dictionary=s.advance(day,128)
		if not result.ok:printerr(result);return false
	if journal!=null:
		var people:int=s.camp.residents.size()
		journal.observe_calendar(day,people,"")
		journal.observe_projects(day,{"ok":true,"rows":[]},s.construction)
	return true
func run():
	var args:=OS.get_cmdline_user_args()
	mode=args[0]
	w=V.new()
	if not w.configure_virtual(SEED):fail("virtual");return
	s=Session.new()
	if not s.configure(w):fail("session config");return
	if mode=="currency_catalog":
		var restored:Dictionary=s.restore_file(args[2])
		if restored.is_empty():fail("original schema1 restore "+str(s.save_status));return
		e=restored.ecology
		journal=load("res://game/scripts/settlement_event_journal.gd").new()
		if not journal.restore(restored.view.city_journal,20):fail("journal restore");return
		s.construction.set("_site_clearance_required",false)
		var target_id:="LGT-000002"
		print("Old catalog plan ",s.construction.definition(target_id)," gate ",s.research.gates.get(target_id,""))
		var gate:String=s.research.gates.get(target_id,"")
		if not gate.is_empty() and not s.research.purchased.has(gate):
			var unlock:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":gate},20)
			print("Catalog purchase ",unlock)
			if not unlock.ok:fail("catalog gate");return
		# Gather actual finite cobble, not fixture credit.
		for z in range(30000,1400000,50000):
			for x in range(30000,1400000,50000):
				var geo:Array=w.from_global_meters(x,z)
				var ij:Array=Loose.source_indices(w,geo[0],geo[1])
				var q:Dictionary=Loose.geographic_source(w,ij[0],ij[1])
				if q.get("resource_id")=="cobble":
					var collected:Dictionary=s.gather_loose(q.id,q.lat,q.lon,20)
					if collected.ok and s.production.available("cobble")>=3:break
			if s.production.available("cobble")>=3:break
		if s.production.available("cobble")<3:fail("cobble");return
		var inst:String=place(target_id,20)
		if inst.is_empty():fail("old reference plan");return
		for research_id in ["currency_cloth","currency_metal"]:
			var purchase:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":research_id},20)
			print("Currency purchase ",purchase)
			if not purchase.ok:fail("currency");return
		if not s.command({"api":1,"action":"set_origincoin_tax","percent":25},20).ok:fail("tax");return
		for day in range(21,24):
			if not step(day):fail("advance "+str(day));return
		var view:Dictionary=restored.view
		var ledger=R.new()
		if not ledger.restore(view.virtual_region_state) or not ledger.advance_to(23):fail("region clock");return
		view.virtual_region_state=ledger.snapshot()
		var point:Array=s.camp.point
		var m:Array=w.global_meters(point[0],point[1])
		var region:=C.region(m[0],m[1])
		if ledger.has_method("record_active_mortality"):ledger.call("record_active_mortality",region,s.survival.living_count())
		view.virtual_region_state=ledger.snapshot();view.city_journal=journal.snapshot()
		print("Currency catalog state ",s.research.snapshot()," money ",s.money.purchase_state()," plan ",s.construction.definition(target_id))
		if not s.save(e,args[1],view):fail("save "+str(s.save_status));return
		print("LEGACY_GENERATOR_OK file=",args[1]," sha=",FileAccess.get_sha256(args[1]));quit(0);return
	e=Ecology.new()
	if not e.initialize(w,preload("res://plant_ecology.gd").new(w.world_seed),null,false) or not s.ensure_gathering(e):fail("ecology/gather");return
	for z in range(100000,1400000,100000):
		for x in range(100000,1400000,100000):
			var p:Array=w.from_global_meters(x+0.5,z+0.5)
			if Camp.site(w,p[0],p[1]).is_empty() and s.found_camp(p[0],p[1]):break
		if s.camp!=null:break
	if s.camp==null:fail("camp");return
	if ResourceLoader.exists("res://game/scripts/settlement_event_journal.gd"):
		journal=load("res://game/scripts/settlement_event_journal.gd").new()
		journal.observe_calendar(0,30,"")
	# Source-only fixture explicitly disables the visual vegetation clearance gate.
	# Terrain, collision, material reservation, and all save validators remain active.
	if s.construction.has_method("require_site_clearance"):s.construction.set("_site_clearance_required",false)
	var count:int=3 if mode== "schema1_research" else 1
	for i in count:
		if place("BLD-000001",0).is_empty():fail("shelter "+str(i));return
	if mode=="schema1_research":
		var clay:Dictionary=find_clay()
		if clay.is_empty():fail("clay");return
		for i in range(3):
			if s.production.available("alluvial_clay")>=3:break
			var gathered:Dictionary=s.gather_loose(clay.id,clay.lat,clay.lon,0)
			print("Clay ",gathered)
		if s.production.available("alluvial_clay")<3:fail("clay short");return
		if place("BLD-000031",0).is_empty():fail("school");return
	var target:int=20 if mode=="schema1_research" else 5
	for day in range(1,target+1):
		if not step(day):fail("advance "+str(day));return
		if mode=="schema1_research" and day in [10,15,20]:print("research state ",s.research.snapshot()," era ",s.current_era())
	if mode=="schema1_research":
		var r:Dictionary=s.command({"api":1,"action":"research_unlock","research_id":"medicine_novice"},target)
		print("Purchase ",r)
		if not r.ok:fail("research buy");return
	var point:Array=s.camp.point
	var m:Array=w.global_meters(point[0],point[1])
	var region:=C.region(m[0],m[1])
	var ledger=R.new();ledger.configure(w.world_seed)
	if not ledger.register_region(region,s.camp.residents.size()) or not ledger.claim_active(region) or not ledger.advance_to(target):fail("ledger");return
	var view:Dictionary={"lat":point[0],"lon":point[1],"zoom":100.0,"render_window_km":12,"virtual_position":C.from_meters(m[0],m[1]),"virtual_region_state":ledger.snapshot()}
	if journal!=null:
		view["city_journal"]=journal.snapshot();view["city_calendar_credit"]=2.125
	print("SKILLS ",JSON.stringify(s.current_techs()));print("Builds ",s.construction.list_instances(false)," era ",s.current_era()," day ",target)
	if not s.save(e,args[1],view):fail("save "+str(s.save_status));return
	print("LEGACY_GENERATOR_OK file=",args[1]," sha=",FileAccess.get_sha256(args[1]));quit(0)
