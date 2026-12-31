extends SceneTree
const World=preload("res://game/scripts/virtual_world.gd")
const Loose=preload("res://game/scripts/loose_sources.gd")
const Margin=preload("res://game/scripts/limestone_margin_stock.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Catalog=preload("res://production_catalog.gd")
const Stock=preload("res://production_engine.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Supply=preload("res://game/scripts/city_resource_supply_coverage.gd")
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

func advance_owner(owner,day:int)->bool:
	for step in 10000:
		var r:Dictionary=owner.advance_calendar(day,64)
		if not r.ok:return false
		if not r.pending:return true
	return false

# Optional derived scenario hooks for later material routes. Base lime
# regression remains independent and performs no additional work.
func gather_extra(_w,_s,_e)->bool:return true
func verify_extra(_w,_s,_owner,_instance:String,_kiln:String,_techs:Array,_day:int)->bool:return true

func run()->void:
	var old:=Catalog.new("res://tests/fixtures/production_catalog_843.json")
	var current:=Catalog.new()
	if not ck(old.valid and current.valid and old.digest=="abb59fdca7d3f549368fb1ca4fb8dc8d17d39eee2cec02da11ad82b33d89e316" and current.accepts_save_digest(old.digest) and current.recipe("mortar")==old.recipe("mortar"),"Exact predecessor and unchanged historical mortar"):quit(1);return
	for id in ["village_kiln_quicklime","stonework_slaked_lime","stonework_lime_mortar"]:
		ck(not current.save_recipe_allowed(old.digest,id),"New recipe not legal in historical digest "+id)

	var w:=World.new();w.configure_virtual(20261230)
	var e:=Ecology.new();var s:=Session.new()
	if not ck(e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual geology owner"):quit(1);return
	if not gather_extra(w,s,e):quit(1);return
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
	# A second genuinely paid building, not a fabricated operational station.
	var kiln_d:Dictionary=owner.definition("BLD-000040")
	techs.append_array(kiln_d.techs);techs.append("masonry.mortar")
	var kiln_gate:String=s.research.gates.get(kiln_d.id,"")
	if not kiln_gate.is_empty():techs.append("research."+kiln_gate)
	for i in kiln_d.stages.size():
		for id in kiln_d.stages[i].materials:
			ck(s.production.credit_external(id,int(kiln_d.stages[i].materials[id]),"fixture:kiln_build:"+str(i)+":"+id),"Finite QA kiln material "+id)
	var kiln_site:Array=[]
	var reasons:Dictionary={}
	for z in range(-12,13):
		for x in range(-12,13):
			var p:Array=w.geodesic(camp[0],camp[1],x*24.0,z*24.0)
			var q:Dictionary=owner.assess(kiln_d.id,p[0],p[1],day,techs,"Classical")
			if q.ok:kiln_site=p;break
			for reason in q.blockers:reasons[reason]=int(reasons.get(reason,0))+1
		if not kiln_site.is_empty():break
	if kiln_site.is_empty():printerr(reasons)

	if not ck(not kiln_site.is_empty(),"Second valid site"):quit(1);return
	var kiln_place:Dictionary=owner.place(kiln_d.id,kiln_site[0],kiln_site[1],day,techs,true,"Classical")
	if not ck(kiln_place.ok,"Paid kiln blueprint"):quit(1);return
	var kiln:String=kiln_place.instance.id
	var instance:String=placed.instance.id;var completed:=day
	for i in range(1,80):
		completed=day+i
		for step in 10000:
			var r:Dictionary=owner.advance_calendar(completed,64)
			if not r.ok or not r.pending:break
		if owner.is_operational(instance):break
	if not ck(owner.is_operational(instance) and s.production.available("limestone")==stone-50 and s.production.available("granite")==gran-5 and s.production.audit().valid,"Exactly 50 actual limestone + 5 actual granite paid by actual workshop stages"):quit(1);return
	if not ck(owner.is_operational(kiln) or owner.set_crew(kiln,2).ok,"Assign crew after completed stone workshop"):printerr(owner.get_instance(kiln));quit(1);return
	for i in range(1,80):
		if owner.is_operational(kiln):break
		completed+=1
		if not advance_owner(owner,completed):quit(1);return
	if not ck(owner.is_operational(kiln),"Paid kiln complete"):quit(1);return
	var supply:=Supply.new(current)
	var report:=supply.describe("lime_mortar",owner,null,{"city_v2":true})
	ck(report.producers.any(func(q):return q.id=="stonework_lime_mortar" and q.connected) and report.producers.any(func(q):return q.id=="mortar" and not q.connected),"Guide distinguishes actual mortar from blocked historical specialty")
	var before_stone:int=s.production.available("limestone")
	ck(before_stone>=10,"Finite owned geological feedstock")
	for id in ["dry_firewood","river_sand","river_freshwater"]:
		ck(s.production.credit_external(id,10,"fixture:owned_lime_inputs:"+id),"Finite explicit QA non-mineral input "+id)
	var q:="village_kiln_quicklime";var l:="stonework_slaked_lime";var m:="stonework_lime_mortar"
	ck(not owner.recipe_quote(kiln,q,[],"Classical",1).ready and not owner.recipe_quote(kiln,q,techs,"Bronze Age",1).ready and not owner.recipe_quote(instance,q,techs,"Classical",1).ready,"Technology, era and exact station enforced")
	var job:Dictionary=owner.start_recipe(kiln,q,techs,"Classical",1)
	if not ck(job.ok and s.production.available("limestone")==before_stone-10 and s.production.available("quicklime")==0,"Actual kiln reserves finite limestone; no free premature output"):quit(1);return
	ck(owner.cancel_recipe(job.job_id).ok and s.production.available("limestone")==before_stone and s.production.available("quicklime")==0,"Cancellation refunds reserved limestone")
	job=owner.start_recipe(kiln,q,techs,"Classical",1)
	if not ck(job.ok and advance_owner(owner,completed+1) and s.production.available("quicklime")==8,"Actual elapsed kiln work yields exact quicklime"):quit(1);return
	completed+=1
	job=owner.start_recipe(instance,l,techs,"Classical",1)
	if not ck(job.ok and s.production.available("quicklime")==0 and s.production.available("slaked_lime")==0 and advance_owner(owner,completed+1) and s.production.available("slaked_lime")==8,"Actual stone workshop transforms owned quicklime"):quit(1);return
	completed+=1
	job=owner.start_recipe(instance,m,techs,"Classical",1)
	if not ck(job.ok and s.production.available("slaked_lime")==4 and s.production.available("lime_mortar")==0,"Actual mortar job reserves owned inputs"):quit(1);return
	var snap:Dictionary=s.production.snapshot()
	var restored:=Stock.new(current)
	ck(restored.restore(snap) and restored.snapshot()==snap,"Pending exact production snapshot roundtrip")
	var counterfeit:=snap.duplicate(true);counterfeit.catalog_digest=old.digest
	ck(not restored.restore(counterfeit) and restored.snapshot()==snap,"Cannot impersonate historical digest with future lime job")
	if not ck(advance_owner(owner,completed+1) and s.production.available("lime_mortar")==11 and s.production.audit().valid,"Actual mortar output after elapsed labor; all receipts audited"):quit(1);return
	var completed_snap:Dictionary=s.production.snapshot();var h:=JSON.stringify(completed_snap,"",true,true).sha256_text()
	ck(restored.restore(completed_snap) and JSON.stringify(restored.snapshot(),"",true,true).sha256_text()==h,"Completed chain exact saved inventory and job history")
	print("LIME_CHAIN_QA checks=",checks," failures=",failures," output=",s.production.available("lime_mortar")," production_sha256=",h)
	if not verify_extra(w,s,owner,instance,kiln,techs,completed+1):s.close_site_clearance();quit(1);return
	s.close_site_clearance();quit(1 if failures else 0)

