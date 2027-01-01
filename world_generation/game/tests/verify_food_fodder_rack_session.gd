extends "res://game/tests/verify_food_species_fodder_session.gd"
const RACK="BLD-000057"
const RACK_PENS=["BLD-000551","BLD-000552","BLD-000553"]
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=DryPenWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded world; low fertility only at pen fixture"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual independent authorities"):quit(1);return
	var d:Dictionary=s.construction.definition(RACK)
	var recipes:Array=FeedVariants.recipe_ids(RACK)
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	check(FeedVariants.matches(d) and recipes.size()==3 and s.research.gates[RACK]==FeedVariants.gate(RACK),"Exact preserved historic rack identity and researched owner")
	for rid in recipes:
		check(supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness and FeedVariants.accepts(RACK,s.catalog.recipe(rid)),"Actual existing witnessed feed recipe "+rid)
	for stage in d.stages:
		for res in stage.materials:check(supply.describe(res,s.construction,null,scope).source_chain_witness,"Finite rack material "+res)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"rack-homes") and s.production.credit_external("hazelnut",60000,"fixture:rack:food") and s.production.credit_external("spring_water",60000,"fixture:rack:water"),"Actual founders and explicitly labelled finite QA supplies; no straw fixture or processed feed"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual paid homes"):quit(1);return
	if not need(step_with_ecology(20) and s.current_era()=="Bronze Age","Actual elapsed progression"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit QA research point fixture"):quit(1);return
	if not need(buy_gate(FeedVariants.gate(RACK)) and seed_bill(RACK,1,"rack-build") and buy_gate("agriculture_basic"),"Actual paid ordered unlocks"):quit(1);return
	var rack:=request(RACK,750120,750100,1)
	var farm:=field(750255,750160,8)
	var pens:Array=[]
	for i in RACK_PENS.size():
		var pen:String=RACK_PENS[i]
		if not need(buy_gate(PenAliases.gate(pen)) and seed_bill(pen,1,"rack-"+pen),"Actual exact pen construction bill"):quit(1);return
		pens.append(request(pen,750320+i*24,750100,1))
	if not need(not rack.is_empty() and not farm.is_empty() and not pens.has("") and step_with_ecology(125) and paid(rack) and s.construction.is_operational(rack) and s.construction.is_operational(farm) and pens.all(func(id):return paid(id) and s.construction.structurally_ready(id)),"Actual paid rack, field and three managed pens"):quit(1);return
	# Produce the straw co-product using ordinary sow/grow/harvest, never QA credit.
	while CAL.season_slot(day)!=0:
		if not need(step_with_ecology(day+1),"Actual calendar waits for sowing"):quit(1);return
	if not need(s.production.credit_external("bread_wheat",64,"fixture:rack:owned-wheat-seed"),"Finite owned starting wheat seed"):quit(1);return
	var planted:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":farm,"crop_id":"bread_wheat"},day)
	if not need(planted.ok,"Actual ordinary sowing paid debit"):printerr(planted);quit(1);return
	while day<700 and int(s.farms.rows[planted.id].harvest_day)<0:
		if not need(step_with_ecology(day+1),"Actual seasonal farm named work"):quit(1);return
		var f:Dictionary=s.farms.rows[planted.id]
		if int(f.mature_day)>=0 and int(f.harvest_order_day)<0 and CAL.season_slot(day) in CropOwner.CROPS.bread_wheat.harvest:
			if not need(s.command({"api":1,"action":"farm_harvest","instance_id":farm},day).ok,"Actual harvest order"):quit(1);return
	if not need(s.farms.harvested_units(planted.id)==192 and s.production.available("bread_wheat_straw")==64 and s.production.audit().valid,"Actual 192 grain plus atomic 64 wheat straw, never fixture straw"):quit(1);return
	if "food.mill" not in s.current_techs():
		for node in s.research.nodes.values():
			if "food.mill" in node.grants and buy_gate(str(node.id)) and "food.mill" in s.current_techs():break
	if not need("food.mill" in s.current_techs(),"Actual ordered milling method"):quit(1);return
	var produced:=0;var shifts:=0
	for rid in recipes:
		var recipe:Dictionary=s.catalog.recipe(rid)
		for res in recipe.inputs:
			if res=="bread_wheat_straw":continue
			if not need(s.production.credit_external(res,int(recipe.inputs[res]),"fixture:rack:grain:"+res),"Explicit finite separately owned grain "+res):quit(1);return
		var q:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":rack,"recipe_id":rid,"workers":2},day)
		if not need(q.ok,"Actual paid rack feed job "+rid):printerr(q);quit(1);return
		for attempt in 12:
			if s.production.job(q.job_id).status=="completed":break
			if not need(step_with_ecology(day+1),"Actual named dry fodder shifts"):quit(1);return
			for worker in s.careers.view().actual_shifts:
				var shift:Dictionary=s.careers.view().actual_shifts[worker]
				if shift.get("role")=="craftsman" and shift.get("station")==q.job_id:
					shifts+=1
					check(s.careers.workplace_specialty(worker,s.production).get("specialty_title")==FeedVariants.profession(RACK),"Actual exact rack specialty")
		var r:Dictionary=s.production.reservation("production:"+q.job_id)
		if not need(s.production.job(q.job_id).status=="completed" and r.status=="consumed" and r.requirements.bread_wheat_straw==4 and s.production.available(recipe.outputs.keys()[0])==8,"Exact straw-to-species-feed conserved output"):quit(1);return
		produced+=8
	if not need(s.production.available("bread_wheat_straw")==52,"Exact 12 actual harvested straw units consumed"):quit(1);return
	var source:Dictionary={}
	var cell:int=Ecology.AnimalSites.CELL_M
	for x in range(749330,750700,cell):
		for z in range(749330,750700,cell):
			var pt:Array=w.from_global_meters(x,z);var site:Dictionary=e.animal_discovery_site(pt[0],pt[1])
			if site.is_empty():continue
			var kind:String=e.profiles[site.model].species_key
			if not source.has(kind):source[kind]=site
	for i in RACK_PENS.size():
		var kind:String=PenAliases.species(RACK_PENS[i])[0];var record:Dictionary=s.construction.get_instance(pens[i])
		if not need(source.has(kind),"Actual seeded managed source "+kind):quit(1);return
		var site:Dictionary=source[kind]
		if not need(e.admit_managed(site.receipt,site.model,record.lat,record.lon,1,0,record).size()==1 and e.husbandry.set_protect_staples(record,true),"Actual unique admission, dedicated feed policy "+kind):quit(1);return
	var settled:=false
	for attempt in 200:
		var q:Dictionary=s.advance(day,1000)
		if not need(q.ok,"Actual same-day owner after delivery"):quit(1);return
		if not q.pending:settled=true;break
	if not need(settled and s.synchronized(day),"Actual named caretaker provision"):quit(1);return
	var eaten:=0;var animal_ids:Array=[];var rations:Dictionary={}
	for i in RACK_PENS.size():
		var kind:String=PenAliases.species(RACK_PENS[i])[0]
		var rid:String=ManagedFeed.SPECIES_FEED[kind];var record:Dictionary=s.construction.get_instance(pens[i]);var view:Dictionary=e.pasture_view(record)
		var n:=int(view.last_supply.get(rid,0))
		if not need(n>0 and view.keepers>0 and s.production.available(rid)==8-n,"Actual matched owned feed spent "+kind):quit(1);return
		for other in ManagedFeed.SPECIES_FEED.values():
			if other!=rid:check(not view.last_supply.has(other),"Wrong species feed not used")
		for res in ManagedFeed.PLANT_FEED:check(not view.last_supply.has(res),"Protect ordinary crop stock")
		var animal:String=e.husbandry.members[pens[i]].keys()[0];animal_ids.append(animal)
		rations[animal]=e.husbandry.pens[pens[i]].rations[animal].duplicate(true);eaten+=n
	# Advance exactly the animal owner boundary to verify actual consumption of allocated units.
	for attempt in 2000:
		if int(e.tick)/e.DAY_TICKS>=day+1:break
		e.advance_days(day+1,128)
	for i in animal_ids.size():
		var animal:String=animal_ids[i];var after:Dictionary=e.husbandry.pens[pens[i]].rations[animal]
		check(int(after.food_left)<int(rations[animal].food_left),"Actual paired managed animal consumed this rack's ration")
	if not need(step_with_ecology(day+1),"Actual next complete owner boundary"):quit(1);return
	var save:=checkpoint();var loaded:Dictionary=s.load_snapshot(save)
	if not need(not loaded.is_empty(),"Actual whole-save restore with farm, rack and 3 exact managed diets"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==save and s.production.audit().valid,"Actual exact conserved restoration")
	s.close_site_clearance()
	print("FOOD_FODDER_RACK_QA checks=",checks," failures=",failures," straw_harvested=64 straw_used=12 feed_produced=",produced," feed_allocated=",eaten," named_shifts=",shifts," day=",day)
	quit(int(failures>0))
