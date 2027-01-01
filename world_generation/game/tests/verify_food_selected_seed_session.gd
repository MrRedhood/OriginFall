extends "res://game/tests/verify_food_processing3_session.gd"
const SELECT_SITES=["BLD-000501","BLD-000502","BLD-000503","BLD-000504","BLD-000505","BLD-000506","BLD-000508","BLD-000509"]
const SELECT_CROPS=["bread_wheat","rice","maize","barley","millet","potato","cotton_seed","flax_seed"]
func selected_plot(id:String,x:float,z:float)->String:
	var d:Dictionary=Plots.definition(id,2,2)
	for i in d.stages.size():
		for res in d.stages[i].materials:
			if not s.production.credit_external(res,int(d.stages[i].materials[res]),"fixture:selected-field:%d:%d:%d:%s"%[int(x),int(z),i,res]):return ""
	var p:Array=w.from_global_meters(x,z)
	var out:Dictionary=s.command({"api":1,"action":"place","definition_id":id,"lat":p[0],"lon":p[1],"accept_conditional":true,"plot_width":2,"plot_depth":2},day)
	if not out.ok:printerr(out);return ""
	var inst:String=out.instance.id
	return inst if s.command({"api":1,"action":"set_crew","instance_id":inst,"workers":1},day).ok else ""
func run()->void:
	if "--compact" in OS.get_cmdline_user_args():ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	w=SeedWorld.new();s=FixtureSession.new();e=Ecology.new()
	if not need(w.configure_virtual(20261231,1500000,0,FieldBinding.LATEST_REVISION),"Actual seeded world"):quit(1);return
	var climate:=StableClimate.new();climate.configure_virtual(w.world_seed);w.environment=climate
	if not need(s.configure(w) and e.initialize(w,Plants.new(w.world_seed)) and s.ensure_gathering(e),"Actual normal game authorities"):quit(1);return
	var supply:=FoodSupply.new(s.catalog);var scope={"city_v2":true,"flora_revision":FieldBinding.LATEST_REVISION}
	var fingerprint:String=s.construction.catalog_fingerprint()
	for i in SELECT_SITES.size():
		var id:String=SELECT_SITES[i];var crop:String=SELECT_CROPS[i];var d:Dictionary=s.construction.definition(id);var rid:String=Variants3.recipe_ids(id)[0]
		var q:Dictionary=s.catalog.recipe(rid);var stock_id:=CropOwner.selected_seed_id(crop)
		check(Variants3.matches(d) and Variants3.accepts(id,q) and q.inputs.has(crop) and q.outputs.size()==1 and int(q.outputs.get(stock_id,0))==8 and s.research.gates[id]==Variants3.gate(id),"Exact existing historical seed selection site and stock "+id)
		check(supply.recipe_source_chain(rid,s.construction,scope).input_chain_witness,"Actual witnessed raw propagation stock "+crop)
		for stage in d.stages:
			for resource in stage.materials:check(supply.describe(resource,s.construction,null,scope).source_chain_witness,"Actual finite construction material "+id+"/"+resource)
	s.construction.require_site_clearance(_clear)
	var camp:Array=w.from_global_meters(750000,750000)
	if not need(s.found_camp(camp[0],camp[1]) and seed_bill("BLD-000001",24,"selected-seed-homes") and s.production.credit_external("hazelnut",60000,"fixture:selected:food") and s.production.credit_external("spring_water",60000,"fixture:selected:water"),"Actual founders and finite labelled QA materials"):quit(1);return
	for i in 24:
		if not need(not request("BLD-000001",750030+(i%8)*9,750030+floori(float(i)/8.0)*9).is_empty(),"Actual houses"):quit(1);return
	if not need(step_with_ecology(20),"Elapsed Bronze milestone"):quit(1);return
	if not need(s.research.restore({"schema":1,"earned":300,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter),"Explicit point pool acceleration"):quit(1);return
	for gate in ["agriculture_basic","agriculture_irrigated","agriculture_specialized"]:
		if not need(buy_gate(gate),"Actual corresponding farming knowledge "+gate):quit(1);return
	var sites:Array=[];var fields:Array=[]
	for i in SELECT_SITES.size():
		var id:String=SELECT_SITES[i];var crop:String=SELECT_CROPS[i]
		if not need(buy_gate(Variants3.gate(id)) and seed_bill(id,1,"selected-"+id),"Actual historical paid construction "+id):quit(1);return
		sites.append(request(id,750120+(i%4)*24,750100+floori(float(i)/4.0)*24,1))
		var farm_type:String="PBL-000114" if crop=="rice" else "PBL-000208" if crop=="cotton_seed" else "PBL-000209" if crop=="flax_seed" else "PBL-000115"
		fields.append(selected_plot(farm_type,750130+(i%4)*20,750170+floori(float(i)/4.0)*20))
		if not need(not sites.has("") and not fields.has(""),"Actual fixed paid selector and actual small crop plot"):quit(1);return
	if not need(step_with_ecology(140) and sites.all(func(id):return paid(id) and s.construction.is_operational(id)) and fields.all(func(id):return s.construction.is_operational(id)),"Actual completed eight workshops and fields"):quit(1);return
	for i in SELECT_SITES.size():
		if not need(job3(sites[i],Variants3.recipe_ids(SELECT_SITES[i])[0]) and s.production.available(CropOwner.selected_seed_id(SELECT_CROPS[i]))==8,"Actual owned selected stock, no synthetic credits"):quit(1);return
	# Produce compost in the existing paid chain; apply it with dedicated
	# wheat seed through the same atomic wheat+straw production contract.
	var extra:Dictionary={}
	for id in ["PBL-000007","PBL-000017"]:
		if not need(buy_gate(Variants3.gate(id)) and seed_bill(id,1,"selected-compost-"+id),"Actual paid compost chain site"):quit(1);return
		extra[id]=request(id,750260,750100 if id=="PBL-000007" else 750125,1)
		if not need(not str(extra[id]).is_empty(),"Actual fixed compost chain placement"):quit(1);return
	if not need(step_with_ecology(day+20) and extra.values().all(func(id):return paid(id) and s.construction.is_operational(id)),"Actual completed compost chain"):quit(1);return
	if not need(job3(extra["PBL-000007"],"foodlane_press_sugarcane_juice") and job3(extra["PBL-000017"],"foodlane4_compost_bagasse") and s.production.available("sugarcane_residue_compost")==8,"Actual produced compost from actual cane residue"):quit(1);return
	while CAL.season_slot(day)!=0:
		if not need(step_with_ecology(day+1),"Wait for all corresponding crop sow seasons"):quit(1);return
	var cycles:Dictionary={};var before_stock:Dictionary={}
	for i in SELECT_CROPS.size():
		var crop:String=SELECT_CROPS[i];var field_id:String=fields[i];var selected:=CropOwner.selected_seed_id(crop)
		before_stock[crop]=s.production.available(crop)
		var before:Dictionary=s.farms.snapshot()
		var forged:Dictionary=s.command({"api":1,"action":"farm_sow","instance_id":field_id,"crop_id":crop,"seed_stock":CropOwner.selected_seed_id(SELECT_CROPS[(i+1)%SELECT_CROPS.size()])},day)
		check(not forged.ok and s.farms.snapshot()==before and s.production.available(selected)==8,"Unrelated selected stock cannot bypass actual crop "+crop)
		var result:Dictionary={}
		if i==0:
			var panel:=CropPanel.new();root.add_child(panel)
			var observed:Array=[]
			panel.bind(func():return s.farms.view(day,s.current_techs(),s.current_era()),func(cmd):
				var reply:Dictionary=s.command(cmd,day);observed.append(reply);return reply)
			for j in panel.fields.size():
				if panel.fields[j].id==field_id:panel.field_choices.select(j);panel.field_choices.item_selected.emit(j);break
			for j in panel.crops.size():
				if panel.crops[j].id==crop:panel.crop_choices.select(j);panel.crop_choices.item_selected.emit(j);break
			if not need(panel.selected_sow_button.visible and not panel.selected_sow_button.disabled and panel.selected_sow_button.custom_minimum_size.y>=48 and panel.crop_details.text.contains("Dedicated selected planting stock"),"Actual dedicated mobile planting button and truthful UI"):quit(1);return
			var compost:=-1
			for option in panel.fertilizer.item_count:
				if panel.fertilizer.get_item_metadata(option)=="sugarcane_residue_compost":compost=option;break
			if not need(compost>0,"Actual compost option available even if ordinary wheat seed unavailable"):quit(1);return
			panel.fertilizer.select(compost)
			panel.selected_sow_button.pressed.emit()
			if not need(observed.size()==1,"Actual selected sow UI command"):quit(1);return
			result=observed[0];panel.queue_free()
		else:result=s.command({"api":1,"action":"farm_sow","instance_id":field_id,"crop_id":crop,"seed_stock":selected},day)
		if not need(result.ok and result.seed_units==4 and s.production.available(selected)==4 and s.production.available(crop)==before_stock[crop],"Actual finite dedicated seed cost, standard crop stock untouched "+crop+" "+str(result)):quit(1);return
		var debit:Dictionary=s.production.reservation(s.farms._seed_receipt(result.id))
		check(debit.status=="consumed" and debit.requirements.size()==(2 if i==0 else 1) and int(debit.requirements.get(selected,0))==4 and (i!=0 or int(debit.requirements.get("sugarcane_residue_compost",0))==1) and s.farms.rows[result.id].seed_stock==selected,"Actual exact seed reservation and persisted optional input")
		cycles[field_id]=result.id
	var active:=checkpoint();var loaded:Dictionary=s.load_snapshot(active)
	if not need(not loaded.is_empty(),"Actual full active selected seed cycles and workshop jobs restore"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==active and s.construction.catalog_fingerprint()==fingerprint,"Exact active normalized historic fingerprint preserved")
	var forged_save:=active.duplicate(true)
	var first:String=cycles[fields[0]]
	for c in forged_save.farms.rows.values():
		if c.id==first:c.seed_stock=CropOwner.selected_seed_id("barley")
	check(s.load_snapshot(forged_save).is_empty() and checkpoint()==active,"Whole-save wrong alternate seed identity rejected atomically")
	var harvested:=0;var units:=0
	while day<850 and harvested<fields.size():
		if not need(step_with_ecology(day+1),"Actual named seasonal work"):quit(1);return
		harvested=0;units=0
		for field_id in cycles:
			var cid:String=cycles[field_id];var r:Dictionary=s.farms.rows[cid]
			if int(r.expired_day)>=0:printerr("EXPIRED ",r.crop," day=",day," row=",r);quit(1);return
			if int(r.harvest_day)>=0:
				harvested+=1;units+=s.farms.harvested_units(cid);continue
			if int(r.mature_day)>=0 and int(r.harvest_order_day)<0 and CAL.season_slot(day) in CropOwner.CROPS[r.crop].harvest:
				if not need(s.command({"api":1,"action":"farm_harvest","instance_id":field_id},day).ok,"Actual normal seasonal harvest "+str(r.crop)):quit(1);return
	if not need(harvested==fields.size() and s.production.audit().valid,"Actual eight selected-seed crops harvested through same simulation"):quit(1);return
	for id in cycles:
		var r:Dictionary=s.farms.rows[cycles[id]]
		var normal:=4*int(CropOwner.CROPS[r.crop].yield)
		var expected:=normal+floori(normal*.2) if r.crop=="bread_wheat" else normal
		check(s.farms.harvested_units(r.id)==expected,"No invented selected seed yield bonus; wheat alone receives paid compost")
		if r.crop=="bread_wheat":check(int(s.production.snapshot().external[s.farms._straw_receipt(r.id)].quantity)==4,"Actual atomic four-unit straw co-product retained with selected seed and compost")
	var saved:=checkpoint();loaded=s.load_snapshot(saved)
	if not need(not loaded.is_empty(),"Actual harvested whole save restores"):quit(1);return
	e=loaded.ecology
	check(checkpoint()==saved,"Exact completed normalized save")
	print("FOOD_SELECTED_SEED_QA checks=",checks," failures=",failures," sites=",SELECT_SITES.size()," jobs=",jobs3," named_shifts=",shifts3," selected_seed_debit=32 actual_harvests=",harvested," actual_units=",units," day=",day)
	quit(int(failures>0))
