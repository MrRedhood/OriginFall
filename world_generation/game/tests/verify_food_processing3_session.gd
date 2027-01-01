extends "res://game/tests/verify_food_field_aliases_session.gd"
const Variants3=preload("res://game/scripts/city_manual_workshop_variants.gd")
const SITES3=["BLD-000082", "BLD-000359", "BLD-000385", "BLD-000387", "BLD-000389", "BLD-000375", "BLD-000396", "PBL-000021", "PBL-000019", "PBL-000017"]
const FINISH3={"trimmed_deer_meat": "foodlane4_smoke_trimmed_deer", "trimmed_boar_meat": "foodlane4_smoke_trimmed_boar", "trimmed_rabbit_meat": "foodlane4_smoke_trimmed_rabbit", "deer_rendered_cooking_fat": "foodlane4_roast_roots", "dried_carrot_ingredient": "foodlane4_cook_vegetable_stew", "dried_cabbage_ingredient": "foodlane4_cook_vegetable_stew", "dried_onion_ingredient": "foodlane4_cook_vegetable_stew"}
const GENERATED3=["trimmed_deer_meat", "trimmed_boar_meat", "trimmed_rabbit_meat", "deer_rendered_cooking_fat", "dried_carrot_ingredient", "dried_cabbage_ingredient", "dried_onion_ingredient", "sugarcane_bagasse"]
var jobs3:=0
var shifts3:=0
func method3(tech:String)->bool:
	if tech in s.current_techs():return true
	var choices:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
	choices.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
	for node in choices:
		if buy_gate(str(node.id)) and tech in s.current_techs():return true
	return false
func job3(inst:String,rid:String)->bool:
	var recipe:Dictionary=s.catalog.recipe(rid)
	if not need(method3(str(recipe.tech)),"Actual researched method "+str(recipe.tech)):return false
	for resource in recipe.inputs:
		var units:int=recipe.inputs[resource]
		if resource in GENERATED3:
			if not need(s.production.available(resource)>=units,"Actual previously manufactured intermediate "+resource):return false
		elif not need(s.production.credit_external(resource,units,"fixture:processing3:owned-raw:"+rid+":"+resource+":"+str(jobs3)),"Explicit finite raw input "+rid+"/"+resource):return false
	var out:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
	if not need(out.ok,"Actual ordinary paid recipe command "+rid+" "+str(out)):return false
	var jid:String=out.job_id;var n:=0
	for attempt in 12:
		if s.production.job(jid).status=="completed":break
		if not need(step_with_ecology(day+1),"Actual elapsed manual named work"):return false
		for person in s.careers.view().actual_shifts:
			var shift:Dictionary=s.careers.view().actual_shifts[person]
			if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
			n+=1
			var row:Dictionary=s.construction.get_instance(inst)
			if Variants3.has(row.definition_id):
				check(s.careers.workplace_specialty(person,s.production).get("specialty_title")==Variants3.profession(row.definition_id),"Actual exact specialty shift "+rid)
	if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed" and n>0 and s.production.audit().valid,"Actual named work, conserved recipe input/output "+rid):return false
	jobs3+=1;shifts3+=n
	return true
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual owner setup"):quit(1);return
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var fingerprint:String=s.construction.catalog_fingerprint()
	for id in SITES3:
		var d:Dictionary=s.construction.definition(id)
		check(Variants3.matches(d) and d.role=="exterior" and s.research.gates[id]==Variants3.gate(id),"Exact existing fixed site and actual research "+id)
		for rid in Variants3.recipe_ids(id):
			if not need(Variants3.accepts(id,s.catalog.recipe(rid)) and supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Actual source-witnessed site recipe "+rid):printerr(supply.recipe_source_chain(rid,s.construction,scope));quit(1);return
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction source "+id+"/"+resource)
	for res in FINISH3:
		if not need(supply.recipe_source_chain(FINISH3[res],s.construction,scope).input_chain_witness,"Downstream actual intermediate route "+res):printerr(supply.recipe_source_chain(FINISH3[res],s.construction,scope));quit(1);return
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"food3-homes") and s.production.credit_external("hazelnut",60000,"fixture:food3:food") and s.production.credit_external("spring_water",60000,"fixture:food3:water"),"Actual founders and labelled finite inputs"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid starter homes"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research acceleration"):quit(1);return
	var all_sites:Array=SITES3+["PBL-000007","BLD-000085","BLD-000031"]
	var stations:Dictionary={};var ordinal:=0
	for id in all_sites:
		if not need(buy_gate(str(s.research.gates.get(id,""))) and seed_bill(id,1,"food3-"+id),"Actual ordered historical gate and exact bill "+id):quit(1);return
		var inst:=request(id,750110+(ordinal%5)*24,750100+floori(float(ordinal)/5.0)*24,1)
		if not need(not inst.is_empty(),"Actual fixed paid plan "+id):quit(1);return
		stations[id]=inst;ordinal+=1
	if not need(buy_gate("agriculture_basic"),"Actual prior general field construction research"):quit(1);return
	var plot:=field(750255,750160,8)
	if not need(not plot.is_empty() and step_with_ecology(140) and stations.values().all(func(id):return paid(id) and s.construction.is_operational(id)) and s.construction.is_operational(plot),"Actual completed named production sites and general field"):quit(1);return
	if not need(job3(stations["PBL-000007"],"foodlane_press_sugarcane_juice") and s.production.available("sugarcane_bagasse")==4,"Actual pressed cane residue, no synthetic bagasse stock"):quit(1);return
	var used:=0
	for id in SITES3:
		for rid in Variants3.recipe_ids(id):
			if not need(job3(stations[id],rid),"Actual exact job "+rid):quit(1);return
			used+=1
	var done:Dictionary={}
	for res in FINISH3:
		var rid:String=FINISH3[res]
		if done.has(rid):continue
		var station:String=s.catalog.recipe(rid).workstation
		if not need(job3(stations[station],rid),"Actual downstream uses previously manufactured ingredient"):quit(1);return
		done[rid]=true
	if not need(s.production.available("sugarcane_residue_compost")==8 and s.production.available("dish_dried_vegetable_stew")>0 and s.production.available("dish_roasted_root_vegetables")>0,"Actual finite product and compost outputs"):quit(1);return
	if not need(buy_gate("agriculture_basic"),"Actual prior general crop research"):quit(1);return
	if not need(s.production.credit_external("carrot_seed",64,"fixture:food3:carrot-seed"),"Explicit finite owned seed input"):quit(1);return
	while CAL.season_slot(day)==3:
		if not need(step_with_ecology(day+1),"Wait for permitted realistic sowing season"):quit(1);return
	var plant:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":plot,"crop_id":"carrot_seed","manure":"sugarcane_residue_compost"},day)
	if not need(plant.ok and s.production.available("sugarcane_residue_compost")==1 and s.farms.rows[plant.id].manure=="sugarcane_residue_compost","Actual 7 produced compost units applied with paid seed; same nonstacking existing fertilizer owner"):printerr(plant);quit(1);return
	check(s.farms._potential(s.farms.rows[plant.id],CropOwner.CROPS.carrot_seed)==230,"Exact 20% potential yield, no separate additive bonus")
	var active:=checkpoint();var loaded:Dictionary=s.load_snapshot(active)
	if not need(not loaded.is_empty(),"Actual full active compost cycle and processing save"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==active and s.construction.catalog_fingerprint()==fingerprint,"Original construction fingerprint and exact active save restored")
	while int(s.farms.rows[plant.id].harvest_day)<0 and day<700:
		if not need(step_with_ecology(day+1),"Actual finite seasonal crop growth and named farm work"):quit(1);return
		var r:Dictionary=s.farms.rows[plant.id]
		if int(r.mature_day)>=0 and int(r.harvest_order_day)<0 and CAL.season_slot(day) in CropOwner.CROPS.carrot_seed.harvest:
			if not need(s.command({"api":1,"action":"farm_harvest","instance_id":plot},day).ok,"Actual harvest order"):quit(1);return
	if not need(s.farms.harvested_units(plant.id)==230 and s.production.audit().valid,"Actual 230-unit fertilized harvest versus 192 base"):quit(1);return
	var complete:=checkpoint();loaded=s.load_snapshot(complete)
	if not need(not loaded.is_empty(),"Actual completed full processing and crop save"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==complete,"Exact harvested save")
	print("FOOD_PROCESSING3_QA checks=",checks," failures=",failures," sites=",SITES3.size()," primary_jobs=",used," total_jobs=",jobs3," named_shifts=",shifts3," produced_compost=8 applied_compost=7 actual_harvest=230 day=",day)
	quit(int(failures>0))
