extends "res://game/tests/verify_food_livestock_housing_session.gd"
const DairyVariants=preload("res://game/scripts/city_manual_workshop_variants.gd")
const SITES6=["BLD-000351", "BLD-000352", "BLD-000353", "BLD-000361", "BLD-000371", "BLD-000372", "BLD-000373", "BLD-000381", "BLD-000382", "BLD-000383", "BLD-000356", "BLD-000386", "BLD-005966"]
const MANAGED_INPUTS=["cow_milk","sheep_milk","goat_milk","chicken_egg","duck_egg","domestic_turkey_eggs","domestic_quail_eggs","cheese","cooked_poultry_egg_stock"]
const PEN6=["BLD-000551","BLD-000552","BLD-000553","BLD-000555","BLD-000556","PBL-000092","PBL-000094"]
var jobs6:=0
var shifts6:=0
func method6(tech:String)->bool:
	if tech in s.current_techs():return true
	var choices:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
	choices.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
	for node in choices:
		if buy_gate(str(node.id)) and tech in s.current_techs():return true
	return false
func job6(inst:String,rid:String)->bool:
	var recipe:Dictionary=s.catalog.recipe(rid)
	if not need(method6(str(recipe.tech)),"Actual researched method "+str(recipe.tech)):return false
	for resource in recipe.inputs:
		var units:int=recipe.inputs[resource]
		if resource in MANAGED_INPUTS:
			if not need(s.production.available(resource)>=units,"Actual previously manufactured intermediate "+resource):return false
		elif not need(s.production.credit_external(resource,units,"fixture:dairy:owned-raw:"+rid+":"+resource+":"+str(jobs6)),"Explicit finite raw input "+rid+"/"+resource):return false
	var out:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
	if not need(out.ok,"Actual ordinary paid recipe command "+rid+" "+str(out)):return false
	var jid:String=out.job_id;var n:=0
	var began:=day
	for attempt in 40:
		if s.production.job(jid).status=="completed":break
		if not need(step_with_ecology(day+1),"Actual elapsed manual named work"):return false
		for person in s.careers.view().actual_shifts:
			var shift:Dictionary=s.careers.view().actual_shifts[person]
			if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
			n+=1
			var row:Dictionary=s.construction.get_instance(inst)
			if DairyVariants.has(row.definition_id):
				check(s.careers.workplace_specialty(person,s.production).get("specialty_title")==DairyVariants.profession(row.definition_id),"Actual exact specialty shift "+rid)
	if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed" and n>0 and s.production.audit().valid,"Actual named work, conserved recipe input/output "+rid):return false
	if rid=="foodlane6_mature_cheese":check(day-began>=30,"Actual cellar elapsed at least thirty game days")
	jobs6+=1;shifts6+=n
	return true

func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual settlement and ecology owners"):quit(1);return
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var fingerprint:String=s.construction.catalog_fingerprint()
	for id in SITES6:
		var d:Dictionary=s.construction.definition(id)
		check(DairyVariants.matches(d) and d.role=="exterior" and s.research.gates[id]==DairyVariants.gate(id),"Exact existing fixed site and actual family "+id)
		for rid in DairyVariants.recipe_ids(id):
			if not need(DairyVariants.accepts(id,s.catalog.recipe(rid)) and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Actual source-witnessed site recipe "+rid):printerr(supply.recipe_source_chain(rid,s.construction,scope));quit(1);return
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction source "+id+"/"+resource)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"dairy-homes") and s.production.credit_external("hazelnut",200000,"fixture:dairy:human-food") and s.production.credit_external("spring_water",200000,"fixture:dairy:water") and s.production.credit_external("barley",200000,"fixture:dairy:feed"),"Actual founders and explicit finite inputs; no fixture dairy or egg stock"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid starter homes"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research acceleration"):quit(1);return
	var stations:Dictionary={};var ordinal:=0
	for id in SITES6:
		if not need(buy_gate(str(s.research.gates.get(id,""))) and seed_bill(id,1,"dairy-"+id),"Actual ordered historical gate and bill "+id):quit(1);return
		var inst:=request(id,750110+(ordinal%5)*24,750100+floori(float(ordinal)/5.0)*24,1)
		if not need(not inst.is_empty(),"Actual fixed paid plan "+id):quit(1);return
		stations[id]=inst;ordinal+=1
	var pens:Dictionary={}
	for i in PEN6.size():
		var id:String=PEN6[i]
		if not need(buy_gate(PenAliases.gate(id)) and seed_bill(id,1,"dairy-"+id),"Actual paid researched pen "+id):quit(1);return
		var inst:=request(id,750320+(i%4)*24,750100+floori(float(i)/4.0)*24,1)
		if not need(not inst.is_empty(),"Actual fixed pen placement "+id):quit(1);return
		pens[PenAliases.species(id)[0]]=inst
	if not need(step_with_ecology(140) and stations.values().all(func(id):return paid(id) and s.construction.is_operational(id)) and pens.values().all(func(id):return paid(id) and s.construction.structurally_ready(id)),"Actual completed named production sites and empty pens"):quit(1);return
	var sources:Dictionary={}
	var cell:int=Ecology.AnimalSites.CELL_M
	for x in range(749330,750700,cell):
		for z in range(749330,750700,cell):
			var pt:Array=w.from_global_meters(x,z);var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
			if site.is_empty():continue
			var kind:String=e.profiles[site.model].species_key
			if not sources.has(kind):sources[kind]=[]
			sources[kind].append(site)
	for species in pens:
		var pen:Dictionary=s.construction.get_instance(pens[species]);var sexes:Dictionary={}
		var mammal:bool=species in ["cattle","sheep","goat"]
		for site in sources.get(species,[]):
			if e.husbandry.count(pen.id)>=e.husbandry.capacity(pen.id) and e.husbandry.count(pen.id)>0:break
			var animals:Array=e.admit_managed(site.receipt,site.model,pen.lat,pen.lon,1,0,pen)
			if animals.is_empty():continue
			var sex:String=e.entities[animals[0]].sex
			sexes[sex]=int(sexes.get(sex,0))+1
			if (mammal and sexes.size()==2) or (not mammal and sexes.has("female")):break
		if not need((mammal and sexes.size()==2 and e.husbandry.count(pen.id)<e.husbandry.capacity(pen.id)) or (not mammal and sexes.has("female")),"Authentic seeded "+species+" compatible sexes "+str(sexes)):quit(1);return
		if not mammal:check(e.husbandry.set_breeding_target(pen,0),"Food egg collection without simultaneous incubation")
	var settled:=false
	for attempt in 200:
		var result:Dictionary=s.advance(day,1000)
		if not need(result.ok,"Actual ownership boundary after valid deliveries"):quit(1);return
		if not result.pending:settled=true;break
	if not need(settled and s.synchronized(day),"Actual assigned keeper boundary"):quit(1);return
	var wanted:Dictionary={"cow_milk":40,"sheep_milk":30,"goat_milk":30,"chicken_egg":6,"duck_egg":6,"domestic_turkey_eggs":6,"domestic_quail_eggs":6}
	var observed:Dictionary={}
	while day<1000:
		if wanted.keys().all(func(k):return s.production.available(k)>=wanted[k]):break
		if not need(step_with_ecology(day+1),"Actual bounded biological day"):quit(1);return
		if day%50==0:
			observed={}
			for k in wanted:observed[k]=s.production.available(k)
			print("DAIRY_LIVE day=",day," owned=",observed," actual_births=",e.birth_events.size()," living=",s.living_population())
	if not need(wanted.keys().all(func(k):return s.production.available(k)>=wanted[k]),"Managed stock collected after actual births and healthy egg production; no raw fixture credits "+str(observed)):quit(1);return
	# Record source conservation before starting any processing.
	for resource in wanted:
		var total:=0
		for row in e.husbandry.history.values():
			if row.get("outputs",{}).has(resource):total+=int(row.outputs[resource])
		check(total>=wanted[resource],"Actual managed collection receipts for "+resource)
	var all_recipes:=0
	for id in SITES6:
		for rid in DairyVariants.recipe_ids(id):
			if not need(job6(stations[id],rid),"Actual exact conserved job "+rid):quit(1);return
			all_recipes+=1
	var completed:=checkpoint();var loaded:Dictionary=s.load_snapshot(completed)
	if not need(not loaded.is_empty(),"Actual full managed birth, product and processing save"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==completed and s.construction.catalog_fingerprint()==fingerprint and s.production.audit().valid,"Historical construction fingerprint and saved product receipt chain preserved")
	s.close_site_clearance()
	print("FOOD_DAIRY_QA checks=",checks," failures=",failures," sites=",stations.size()," jobs=",jobs6," named_shifts=",shifts6," actual_births=",e.birth_events.size()," day=",day)
	quit(int(failures>0))
