extends "res://game/tests/verify_tailor_workshop_session.gd"
const Variants=preload("res://game/scripts/city_manual_workshop_variants.gd")
const IDS=["BLD-000302", "BLD-000306", "BLD-000307", "BLD-000309", "BLD-000310", "BLD-000324", "BLD-000326", "BLD-000327", "BLD-000328", "BLD-000329", "BLD-000342", "BLD-000343", "BLD-000344", "BLD-000345", "BLD-000346", "BLD-000347", "BLD-000348", "BLD-000349", "BLD-000350"]
const DOWNSTREAM={"cleaned_barley_grain":"foodlane2_cook_cleaned_barley_grain","cleaned_maize_grain":"foodlane2_cook_cleaned_maize_grain","cleaned_millet_grain":"foodlane2_cook_cleaned_millet_grain","cleaned_buckwheat_grain":"foodlane2_cook_cleaned_buckwheat_grain","cleaned_cassava_root":"foodlane2_cook_cleaned_cassava_root","fermented_oat_slurry":"foodlane2_cook_fermented_oat_slurry","fermented_maize_dough":"foodlane2_cook_fermented_maize_dough","fermented_millet_grain":"foodlane2_cook_fermented_millet_grain","fermented_sorghum_slurry":"foodlane2_cook_fermented_sorghum_slurry","fermented_buckwheat_batter":"foodlane2_cook_fermented_buckwheat_batter","basket_packed_barley":"foodlane2_cook_basket_packed_barley","basket_packed_rye":"foodlane2_cook_basket_packed_rye","basket_packed_oat":"foodlane2_cook_basket_packed_oat","basket_packed_rice":"foodlane2_cook_basket_packed_rice","basket_packed_maize":"foodlane2_cook_basket_packed_maize","basket_packed_millet":"foodlane2_cook_basket_packed_millet","basket_packed_sorghum":"foodlane2_cook_basket_packed_sorghum","basket_packed_buckwheat":"foodlane2_cook_basket_packed_buckwheat","basket_packed_cassava":"foodlane2_cook_basket_packed_cassava"}
const INTERMEDIATES=["cleaned_barley_grain", "cleaned_maize_grain", "cleaned_millet_grain", "cleaned_buckwheat_grain", "cleaned_cassava_root", "fermented_oat_slurry", "fermented_maize_dough", "fermented_millet_grain", "fermented_sorghum_slurry", "fermented_buckwheat_batter", "basket_packed_barley", "basket_packed_rye", "basket_packed_oat", "basket_packed_rice", "basket_packed_maize", "basket_packed_millet", "basket_packed_sorghum", "basket_packed_buckwheat", "basket_packed_cassava"]
var shifts:=0
var jobs:=0
var outputs:Dictionary={}
var verified_active:=false
func ensure_method(tech:String)->bool:
	if tech in s.current_techs():return true
	var choices:Array=s.research.nodes.values().filter(func(n):return tech in n.grants)
	choices.sort_custom(func(a,b):return int(a.rank)<int(b.rank) if int(a.rank)!=int(b.rank) else str(a.id)<str(b.id))
	for node in choices:
		if buy_gate(str(node.id)) and tech in s.current_techs():return true
	return false
func execute_job(inst:String,rid:String,ui:bool=false)->bool:
	var recipe:Dictionary=s.catalog.recipe(rid)
	for resource in recipe.inputs:
		var amount:int=int(recipe.inputs[resource])
		if resource in INTERMEDIATES:
			if not need(s.production.available(resource)>=amount,"Actual owned processing intermediate "+rid+"/"+resource):return false
		elif not need(s.production.credit_external(resource,amount,"fixture:food-processing2:raw:"+rid+":"+resource+":"+str(jobs)),"Finite explicit raw material fixture "+rid+"/"+resource):return false
	var result:Dictionary={}
	if ui:
		var b:Dictionary=s.construction.get_instance(inst)
		var panel:=Desk.new();root.add_child(panel);panel.position=Vector2.ZERO;panel.size=root.get_visible_rect().size
		var observed:Array[Dictionary]=[]
		var dispatch:=func(cmd:Dictionary):
			var r:Dictionary=s.command(cmd,day);observed.append(r);return r
		if not need(panel.bind(s.construction,s.production,func():return s.context(b.lat,b.lon),dispatch),"Actual manual production panel"):return false
		panel._switch_tab(2);panel.show();panel.set_mobile_touch_style(ceilf(48.0/Geo.screen_from_local(panel).y.length()),roundi(14.0/Geo.screen_from_local(panel).y.length()))
		if not need(panel.select_building_instance(inst) and panel.select_recipe(rid) and not panel._start.disabled,"Actual supported recipe control "+rid):return false
		panel._recipe_workers.value=2;await frames();panel._tab_scroll.ensure_control_visible(panel._start);await frames()
		await physical(panel._start)
		if not need(observed.size()==1 and observed[0].ok,"Actual physical compact start dispatch"):return false
		result=observed[0]
		panel.queue_free();await frames()
	else:
		result=s.command({"api":1,"action":"start_recipe","instance_id":inst,"recipe_id":rid,"workers":2},day)
	if not need(result.ok and result.has("job_id"),"Normal actual production command "+rid+" "+str(result)):return false
	var jid:String=result.job_id
	var held:Dictionary=s.production.reservation("production:"+jid)
	check(held.status=="reserved" and Tailor._amounts(held.requirements,recipe.inputs) and s.production.job(jid).station_instance==inst,"Actual exact owned input escrow "+rid)
	if not verified_active:
		var active:=checkpoint();var loaded:Dictionary=s.load_snapshot(active)
		if not need(not loaded.is_empty(),"Actual active processing chain restores"):return false
		e=loaded.ecology
		check(checkpoint()==active,"Exact active normalized save")
		verified_active=true
	var prior:int=int(s.production.audit().completed_jobs);var named:=0
	for i in 12:
		if s.production.job(jid).status=="completed":break
		if not step_with_ecology(day+1):return false
		for entity in s.careers.view().actual_shifts:
			var shift:Dictionary=s.careers.view().actual_shifts[entity]
			if shift.get("role")!="craftsman" or shift.get("station")!=jid:continue
			named+=1
			var d:Dictionary=s.construction.get_instance(inst)
			if Variants.has(str(d.definition_id)):
				var specialty:Dictionary=s.careers.workplace_specialty(entity,s.production)
				check(specialty.get("specialty_title")==Variants.profession(str(d.definition_id)) and specialty.get("recipe_id")==rid and specialty.get("station_id")==inst,"Actual exact named specialist "+rid)
	if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed" and named>0 and int(s.production.audit().completed_jobs)==prior+1 and s.production.audit().valid,"Real elapsed work, consumed input receipt and conserved output "+rid):return false
	jobs+=1;shifts+=named
	for product in recipe.outputs:outputs[product]=int(outputs.get(product,0))+int(recipe.outputs[product])
	return true
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	root.size=Vector2i(640,320);await frames()
	w=WaterAccessWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20270101) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal game authorities"):quit(1);return
	s.construction.require_site_clearance(_clear)
	var prior_fingerprint:String=s.construction.catalog_fingerprint()
	var supply:=Supply.new(s.catalog);var scope:={"city_v2":true,"flora_revision":Binding.LATEST_REVISION}
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	for id in IDS:
		var d:Dictionary=s.construction.definition(id);var rid:String=Variants.recipe_ids(id)[0]
		var actual:Dictionary=s.catalog.recipe(rid);var fake:=actual.duplicate(true);fake.inputs[fake.inputs.keys()[0]]+=1
		check(Variants.matches(d) and Exteriors.matches(d) and s.research.gates[id]==Variants.gate(id),"Original exact historical site and family "+id)
		check(Classifier.building(d,s.catalog,s.construction).recipe_ids==[rid] and Variants.accepts(id,actual) and not Variants.accepts(id,fake),"Exact single real recipe allowlist and forged quantity rejected "+id)
		check(supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness and supply.recipe_source_chain(rid,s.construction,scope).executable,"Genuine finite ingredient source chain "+rid)
		for stage in d.stages:
			for res in stage.materials:check(supply.describe(res,s.construction,null,scope).source_chain_witness,"Original exact bill source "+id+"/"+res)
		var info:Dictionary=profiles.inspect(id)
		check(info.gameplay_connection.kind=="build" and info.construction_requirements.role=="processing" and info.recipes.size()==1 and Art.picture(id)!=null,"Real building and recipe cards "+id)
	for resource in DOWNSTREAM:
		check(supply.recipe_source_chain(DOWNSTREAM[resource],s.construction,scope).input_chain_witness and supply.recipe_source_chain(DOWNSTREAM[resource],s.construction,scope).executable,"Actual existing hearth connects packed/processed ingredient "+resource)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"food2-home") and s.production.credit_external("hazelnut",60000,"fixture:food2:food") and s.production.credit_external("spring_water",60000,"fixture:food2:water"),"Finite explicit QA food/water and actual founders"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid starter house"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed early milestones"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research point pool only"):quit(1);return
	if not need(step_with_ecology(140) and s.current_era()=="Industrial","Actual elapsed Industrial milestone"):quit(1);return
	for id in IDS:
		if not need(buy_gate(Variants.gate(id)) and ensure_method(str(s.catalog.recipe(Variants.recipe_ids(id)[0]).tech)),"Actual purchased ordered building and recipe methods "+id):quit(1);return
	for recipe in DOWNSTREAM.values():
		if not need(ensure_method(str(s.catalog.recipe(recipe).tech)),"Actual independently purchased downstream cooking method"):quit(1);return
	for ingredient in INTERMEDIATES:
		check(ingredient not in s.survival._food_ids and ingredient not in s.survival._water_ids,"Raw intermediate is not free food/water "+ingredient)
	var instances:Dictionary={};var producer_by_resource:Dictionary={};var i:=0
	for id in IDS:
		if not need(seed_bill(id,1,"food2-paid-"+id),"Finite construction materials "+id):quit(1);return
		var inst:=request(id,750108+(i%5)*24,750100+floori(float(i)/5.0)*24,1)
		if not need(not inst.is_empty(),"Actual paid historical placement "+id):quit(1);return
		instances[id]=inst;i+=1
		var rid:String=Variants.recipe_ids(id)[0]
		for product in s.catalog.recipe(rid).outputs:
			if product in INTERMEDIATES:producer_by_resource[product]={"instance":inst,"recipe":rid}
		check(not s.construction.recipe_quote(inst,rid,s.current_techs(),s.current_era(),1).ready,"Unfinished building cannot produce")
	if not need(seed_bill("BLD-000031",1,"food2-hearth"),"Finite actual downstream hearth bill"):quit(1);return
	var hearth:=request("BLD-000031",750236,750106,1)
	if not need(not hearth.is_empty() and step_with_ecology(200) and paid(hearth) and instances.values().all(func(inst):return paid(inst) and s.construction.is_operational(inst)),"All 19 paid historical processing sites and actual cooking hearth completed"):quit(1);return
	for id in IDS:
		var inst:String=instances[id];var rid:String=Variants.recipe_ids(id)[0]
		check(s.construction.workstations().any(func(row):return row.id==inst and row.visual_definition_id==id and row.recipe_ids==[rid]),"Actual exact workplace in production guide "+id)
		for ingredient in s.catalog.recipe(rid).inputs:
			if ingredient in INTERMEDIATES and s.production.available(ingredient)<int(s.catalog.recipe(rid).inputs[ingredient]):
				var prior:Dictionary=producer_by_resource[ingredient]
				if not await execute_job(str(prior.instance),str(prior.recipe)):quit(1);return
		if not await execute_job(inst,rid,id in ["BLD-000302","BLD-000324","BLD-000342"]):quit(1);return
	for intermediate in DOWNSTREAM:
		var rid:String=DOWNSTREAM[intermediate]
		if s.production.available(intermediate)<int(s.catalog.recipe(rid).inputs[intermediate]):
			var prior:Dictionary=producer_by_resource[intermediate]
			if not await execute_job(str(prior.instance),str(prior.recipe)):quit(1);return
		if not await execute_job(hearth,rid):quit(1);return
	var final:=checkpoint();var restored:Dictionary=s.load_snapshot(final)
	if not need(not restored.is_empty(),"Actual completed whole production chain reloaded"):quit(1);return
	e=restored.ecology
	check(checkpoint()==final and s.construction.catalog_fingerprint()==prior_fingerprint and s.production.audit().valid,"Exact complete owner/save replay and historical fingerprint")
	s.close_site_clearance()
	print("FOOD_CROP_PROCESSING_QA checks=",checks," failures=",failures," sites=",instances.size()," full_chain_jobs=",jobs," named_craft_shifts=",shifts," outputs=",outputs)
	quit(int(failures>0))
