extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/limestone_margin_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const SeedSites=preload("res://game/scripts/wild_seed_sites.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: ",label)
	return ok
func _initialize()->void:call_deferred("run")

func _probe(w)->Array:
	var result:Array=[]
	var seen:Dictionary={}
	for i in 5:
		for z in range(120000,1400000,60000):
			var center:float=(float(i)+.5)*float(w.side_length_m)/5.0
			var bank:float=center+sin(float(z)*.000047+w.terrain.phase+i)*14500.0+sin(float(z)*.00011+w.terrain.phase*.7+i*2.0)*2500.0
			for dz in [-64,0,64]:
				for dx in range(-160,161,16):
					var p:Array=w.from_global_meters(bank+dx,float(z+dz))
					var ij:=Loose.source_indices(w,p[0],p[1]);var k:=str(ij)
					if seen.has(k):continue
					seen[k]=true
					var source:=Loose.geographic_source(w,ij[0],ij[1])
					if source.get("resource_id")==Margin.RESOURCE and source.evidence.contains(Margin.POLICY):result.append(source)
	return result

func run()->void:
	var w:=World.new();w.configure_virtual(20261230)
	var e:=Ecology.new();var s:=Session.new()
	if not ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual geology owner"):quit(1);return
	var candidates:=_probe(w);var chosen:Array=[]
	for row in candidates:
		if not SeedSites.accessible(w,row.lat,row.lon,0) or not SeedSites.accessible(w,row.lat,row.lon,1) or not SeedSites.accessible(w,row.lat,row.lon,2):continue
		chosen.append(row)
		if chosen.size()>=24:break
	ck(chosen.size()==24,"Actual eligible finite limestone sites")
	var granite:=Loose.geographic_source(w,43811966,87579011)
	if not ck(granite.get("resource_id")=="granite","Previously proven actual granite site"):quit(1);return
	for day in [0,1,2]:
		if day>0:
			var guard:=0
			while int(e.tick)/Ecology.DAY_TICKS<day and guard<10000:e.advance_days(day,64);guard+=1
			guard=0
			while not s.synchronized(day) and guard<10000:
				var progression:Dictionary=s.advance(day,64)
				if not progression.ok:break
				guard+=1
			if not ck(s.synchronized(day),"Actual day "+str(day)):quit(1);return
		if s.production.available("granite")<5:
			var g:Dictionary=s.gather_loose(granite.id,granite.lat,granite.lon,day)
			ck(g.ok,"Actual finite granite debit")
		for source in chosen:
			if s.production.available("limestone")>=66:break
			var r:Dictionary=s.gather_loose(source.id,source.lat,source.lon,day)
			ck(r.ok,"Actual finite limestone debit")
		if s.production.available("limestone")>=66 and s.production.available("granite")>=5:break
	var stone:int=s.production.available("limestone");var gran:int=s.production.available("granite")
	if not ck(stone>=60 and gran>=5,"Sufficient actual mineral stock for full workshop and one batch"):quit(1);return
	# No geological input is fixture-credited. Prove exact finite receipts.
	var mineral_receipts:Dictionary={"limestone":0,"granite":0};var real_receipts:=true
	var ledger:Dictionary=s.production.snapshot()
	for id in ledger.external:
		var row:Dictionary=ledger.external[id]
		if mineral_receipts.has(row.resource):
			real_receipts=real_receipts and str(id).begins_with("loose:")
			mineral_receipts[row.resource]+=int(row.quantity)
	ck(real_receipts and mineral_receipts.limestone==stone and mineral_receipts.granite==gran,"Every mineral unit from actual finite loose receipt only")
	# Deliberate Classical entitlement for this construction/payment QA;
	# not a player grant or test of spontaneous technology progression.
	var owner=s.construction;var d:Dictionary=owner.definition("BLD-000195");var day:int=owner.current_day();var camp:Array=[chosen[0].lat,chosen[0].lon]
	owner.assign_camp(camp)
	var techs:Array=d.techs.duplicate();techs.append("stone.cut")
	var gate:String=s.research.gates.get(d.id,"")
	if not gate.is_empty():techs.append("research."+gate)
	for i in d.stages.size():
		for id in d.stages[i].materials:
			if id not in ["limestone","granite"]:ck(s.production.credit_external(id,int(d.stages[i].materials[id]),"fixture:stonecutters:"+str(i)+":"+id),"Finite non-mineral QA material "+id)
	var location:Array=[]
	for z in range(-12,13):
		for x in range(-12,13):
			var p:Array=w.geodesic(camp[0],camp[1],x*24.0,z*24.0)
			if owner.assess(d.id,p[0],p[1],day,techs,"Classical").ok:location=p;break
		if not location.is_empty():break
	if not ck(not location.is_empty(),"Actual local seeded placement with explicit Classical test entitlement"):quit(1);return
	var placed:Dictionary=owner.place(d.id,location[0],location[1],day,techs,true,"Classical")
	if not ck(placed.ok and owner.set_crew(placed.instance.id,2).ok,"Actual paid workshop construction"):quit(1);return
	var instance:String=placed.instance.id;var completed:=day
	for i in range(1,80):
		completed=day+i
		for step in 10000:
			var r:Dictionary=owner.advance_calendar(completed,64)
			if not r.ok or not r.pending:break
		if owner.is_operational(instance):break
	if not ck(owner.is_operational(instance) and s.production.available("limestone")==stone-50 and s.production.available("granite")==gran-5 and s.production.audit().valid,"Exactly 50 actual limestone + 5 actual granite paid by actual workshop stages"):quit(1);return
	var job:Dictionary=owner.start_recipe(instance,"limestone_block",techs,"Classical",1)
	if not ck(job.ok and s.production.available("limestone")==stone-60,"Actual owned ten limestone into cut block job"):quit(1);return
	for step in 10000:
		var r:Dictionary=owner.advance_calendar(completed+1,64)
		if not r.ok or not r.pending:break
	ck(s.production.job(job.job_id).status=="completed" and s.production.available("cut_limestone_block")==8 and s.production.audit().valid,"Eight actual cut blocks from ten actual loose limestone units")
	print("LIMESTONE_DOWNSTREAM_QA checks=",checks," failures=",failures," acquired=",stone," granite=",gran," construction_limestone=50 construction_granite=5 batch_limestone=10 output=",s.production.available("cut_limestone_block")," completed_day=",completed)
	quit(1 if failures else 0)
