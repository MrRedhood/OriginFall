extends "res://game/tests/verify_food_livestock_housing_session.gd"
const FeedVariants=preload("res://game/scripts/city_manual_workshop_variants.gd")
const ManagedFeed=preload("res://game/scripts/managed_livestock.gd")
const FEED_IDS=["BLD-000561","BLD-000562","BLD-000563","BLD-000564","BLD-000565","BLD-000566","BLD-000567","BLD-000570"]
const PEN_IDS=["BLD-000551","BLD-000552","BLD-000553","BLD-000554","BLD-000555","BLD-000556","BLD-000557","BLD-000560"]
# QA-only exhausted pasture soil: actual grazing growth is zero; owned
# recipe feed is the only non-staple fallback. The game itself keeps real
# fertility/moisture, weather, seasonal growth and stock allocation.
class DryPenWorld extends SeedWorld:
	func sample(lat:float,lon:float,d:int=0)->Dictionary:
		var b:Dictionary=super.sample(lat,lon,d)
		var pos:Array=global_meters(lat,lon)
		if pos[0]>=750300 and pos[0]<=750520 and pos[1]>=750090 and pos[1]<=750220:
			b["soil_fertility"]=.05
		return b
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=DryPenWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded world with explicit low-fertility fixture"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent owner setup"):quit(1);return
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	for id in FEED_IDS:
		var d:Dictionary=s.construction.definition(id);var rid:String=FeedVariants.recipe_ids(id)[0]
		check(FeedVariants.matches(d) and FeedVariants.accepts(id,s.catalog.recipe(rid)) and Classifier.building(d,s.catalog,s.construction).recipe_ids==[rid],"Exact paid station and species feed recipe "+id)
		if not need(supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"All raw feed ingredients have actual acquisition witnesses "+rid):printerr(supply.recipe_source_chain(rid,s.construction,scope));quit(1);return
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction source "+id+"/"+resource)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"feed-homes") and s.production.credit_external("hazelnut",60000,"fixture:feed:food") and s.production.credit_external("spring_water",60000,"fixture:feed:water"),"Actual founding and explicit finite fixture stock"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid housing"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed Bronze"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit research point fixture"):quit(1);return
	var workshops:Array=[];var pens:Array=[]
	for i in FEED_IDS.size():
		var id:String=FEED_IDS[i];var pen:String=PEN_IDS[i]
		if not need(buy_gate(FeedVariants.gate(id)) and seed_bill(id,1,"feed-"+id) and buy_gate(PenAliases.gate(pen)) and seed_bill(pen,1,"feed-"+pen),"Paid researched building bill"):quit(1);return
		workshops.append(request(id,750120+(i%4)*24,750100+floori(float(i)/4.0)*24,1))
		pens.append(request(pen,750320+(i%4)*24,750100+floori(float(i)/4.0)*24,1))
		if not need(not workshops.has("") and not pens.has(""),"Actual normal fixed footprints "+id):quit(1);return
	if not need(step_with_ecology(125) and workshops.all(func(id):return paid(id) and s.construction.is_operational(id)) and pens.all(func(id):return paid(id) and s.construction.structurally_ready(id)),"Actual paid constructed feed and animal sites"):quit(1);return
	if "food.mill" not in s.current_techs():
		var choices:Array=s.research.nodes.values().filter(func(n):return "food.mill" in n.grants)
		for node in choices:
			if buy_gate(str(node.id)) and "food.mill" in s.current_techs():break
	if not need("food.mill" in s.current_techs(),"Actual milling research"):quit(1);return
	var jobs:=0;var shifts:=0
	for i in FEED_IDS.size():
		var rid:String=FeedVariants.recipe_ids(FEED_IDS[i])[0];var recipe:Dictionary=s.catalog.recipe(rid)
		for resource in recipe.inputs:
			if not need(s.production.credit_external(resource,int(recipe.inputs[resource]),"fixture:feed:ingredient:"+rid+":"+resource),"Explicit finite raw ingredient "+rid):quit(1);return
		var result:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":workshops[i],"recipe_id":rid,"workers":2},day)
		if not need(result.ok,"Actual named feed production command "+str(result)):quit(1);return
		var jid:String=result.job_id
		for attempt in 12:
			if s.production.job(jid).status=="completed":break
			if not need(step_with_ecology(day+1),"Actual elapsed feed labor"):quit(1);return
			for entity in s.careers.view().actual_shifts:
				var shift:Dictionary=s.careers.view().actual_shifts[entity]
				if shift.get("role")=="craftsman" and shift.get("station")==jid:
					shifts+=1
					check(s.careers.workplace_specialty(entity,s.production).get("specialty_title")==FeedVariants.profession(FEED_IDS[i]),"Actual exact feed-maker shift")
		if not need(s.production.job(jid).status=="completed" and s.production.reservation("production:"+jid).status=="consumed" and s.production.available(recipe.outputs.keys()[0])==8,"Eight actual owned species feed units, consumed recipe inputs"):quit(1);return
		jobs+=1
	var sources:Dictionary={}
	var cell:int=Ecology.AnimalSites.CELL_M
	for x in range(749330,750700,cell):
		for z in range(749330,750700,cell):
			var pt:Array=w.from_global_meters(x,z);var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
			if site.is_empty():continue
			var kind:String=e.profiles[site.model].species_key
			if not sources.has(kind):sources[kind]=site
	for i in PEN_IDS.size():
		var kind:String=PenAliases.species(PEN_IDS[i])[0]
		var pen:Dictionary=s.construction.get_instance(pens[i])
		if not need(sources.has(kind),"Authentic seeded managed species "+kind):quit(1);return
		var site:Dictionary=sources[kind]
		if not need(e.admit_managed(site.receipt,site.model,pen.lat,pen.lon,1,0,pen).size()==1,"Actual seeded managed animal admission "+kind):quit(1);return
		check(e.husbandry.set_protect_staples(pen,true),"Real dedicated-feed policy "+kind)
	var before:Dictionary={}
	for rid in ManagedFeed.SPECIES_FEED.values():before[rid]=s.production.available(rid)
	# Complete the current owner boundary, as a public escort delivery
	# does, before advancing the animal clock. No alternate feed authority.
	var settled:=false
	for attempt in 200:
		var result:Dictionary=s.advance(day,1000)
		if not need(result.ok,"Current owner boundary after authentic deliveries "+str(result)):quit(1);return
		if not result.pending:settled=true;break
	if not need(settled and s.synchronized(day),"Actual keeper ration allocation from processed owned feed"):quit(1);return
	var consumed:=0;var all_species:=0
	for i in PEN_IDS.size():
		var kind:String=PenAliases.species(PEN_IDS[i])[0];var res:String=ManagedFeed.SPECIES_FEED[kind]
		var record:Dictionary=s.construction.get_instance(pens[i]);var view:Dictionary=e.pasture_view(record)
		var units:int=int(view.last_supply.get(res,0))
		if not need(units>0 and view.keepers>0 and s.production.available(res)==int(before[res])-units and view.food==units,"Exact produced-and-consumed species feed "+kind+" "+str(view.last_supply)):quit(1);return
		for wrong in ManagedFeed.SPECIES_FEED.values():
			if wrong!=res:check(not view.last_supply.has(wrong),"Unrelated species feed not consumed")
		for input in ManagedFeed.PLANT_FEED:check(not view.last_supply.has(input),"Dedicated policy protects ordinary staples")
		consumed+=units;all_species+=1
	# Advance the actual animal ecology before the next keeper allocation:
	# each matching animal must consume some of its previous paid ration.
	var rations_before:Dictionary={}
	for pen in pens:
		var animal:String=e.husbandry.members[pen].keys()[0]
		rations_before[pen]=[animal,int(e.husbandry.pens[pen].rations[animal].food_left)]
	for attempt in 2000:
		if int(e.tick)/e.DAY_TICKS>=day+1:break
		e.advance_days(day+1,128)
	var eaten:=0
	for pen in pens:
		var a:Array=rations_before[pen]
		var left:int=e.husbandry.pens[pen].rations[a[0]].food_left
		check(left<a[1],"Actual matching animal ate its prior paid ration "+pen)
		eaten+=int(a[1])-left
	if not need(step_with_ecology(day+1),"Actual next complete ecological and settlement day"):quit(1);return
	var completed:=checkpoint();var loaded:Dictionary=s.load_snapshot(completed)
	if not need(not loaded.is_empty(),"Actual whole-save restores typed feed histories and paid recipe chain"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==completed and s.production.audit().valid,"Exact normalized combined save and conserved stock")
	for i in PEN_IDS.size():
		var kind:String=PenAliases.species(PEN_IDS[i])[0]
		check(ManagedFeed.SPECIES_FEED[kind] in ManagedFeed._plot_species_feeds(PEN_IDS[i]) and ManagedFeed._plot_species_feeds(PEN_IDS[i]).size()==1,"Strict species-specific receipt validation")
	s.close_site_clearance()
	print("FOOD_SPECIES_FODDER_QA checks=",checks," failures=",failures," sites=",jobs," named_shifts=",shifts," species=",all_species," paid_feed=",consumed," eaten=",eaten," day=",day)
	quit(int(failures>0))
