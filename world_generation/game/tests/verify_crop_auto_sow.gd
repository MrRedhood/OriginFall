extends "res://game/tests/verify_city_crop_farms.gd"

func run()->void:
	catalog=Catalog.new();def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new();var p=Production.new(catalog);var arrival:=180
	var techs:Array=["wood.basic"]
	check(prod_advance(p,arrival*24,10000),"Actual initialized calendar")
	var owner=make(w,p,arrival,2)
	var a:=_field(w,p,owner,"PBL-000115",750100,1,1,arrival)
	var b:=_field(w,p,owner,"PBL-000115",750200,1,1,arrival)
	var day:=arrival+20
	check(not a.is_empty() and not b.is_empty() and advance(owner,day,1000,true) and owner.is_operational(a) and owner.is_operational(b),"Two actual completed plots")
	var farm:=Farm.new(w,p,owner)
	check(farm.snapshot().schema==Farm.SCHEMA and farm.auto_sow.is_empty(),"Historical default manual sow")
	var before:Dictionary=p.snapshot()
	check(not farm.set_auto_sow(a,true,"rice",0,day,techs,"Neolithic").ok and not farm.set_auto_sow(a,true,"bread_wheat",0,day,techs,"Stone Age").ok,"Wrong crop type and early era rejected")
	for invalid in [-1,1.5,1000000001,true,"2",null]:
		check(not farm.set_auto_sow(a,true,"bread_wheat",invalid,day,techs,"Neolithic").ok,"Invalid seed floor denied")
	check(not farm.set_auto_sow(a,true,"bread_wheat",2,day+1,techs,"Neolithic").ok and p.snapshot()==before,"Busy/stale invalid setting no stock change")
	check(Calendar.season_slot(day) not in Farm.CROPS.bread_wheat.sow,"Actual out-of-season field test")
	# Real embedded touch controls configure future crop even outside its
	# currently eligible season, without granting any planting stock.
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return farm.view(day,techs,"Neolithic"),func(cmd):
		if cmd.action=="farm_auto_sow":return farm.set_auto_sow(cmd.instance_id,cmd.enabled,cmd.get("crop_id",""),cmd.get("retain_units",0),day,techs,"Neolithic")
		return {"ok":false})
	for i in panel.crops.size():
		if panel.crops[i].id=="bread_wheat":panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
	panel.seed_reserve.value=2
	check(panel.selected_field==a and panel.sow_button.disabled and not panel.auto_sow_button.disabled and panel.auto_sow_button.custom_minimum_size.y>=48,"Actual controls distinguish seasonal manual sow and permitted future policy")
	panel.auto_sow_button.pressed.emit()
	check(farm.auto_sow[a].crop=="bread_wheat" and farm.auto_sow[a].retain==2 and farm.rows.is_empty() and p.snapshot()==before,"Opt-in no seed debit or instantaneous planting")
	check(farm.set_auto_sow(b,true,"bread_wheat",2,day,techs,"Neolithic").ok and farm.set_auto_harvest(a,true,day).ok,"Independent fields and auto-harvest permission")
	var saved:=farm.snapshot()
	check(saved.schema==Farm.AUTO_SOW_SCHEMA and saved.base.schema==Farm.AUTO_HARVEST_SCHEMA,"Compatible nested harvest and sow policies")
	var restored:=Farm.new(w,p,owner)
	check(restored.restore(JSON.parse_string(JSON.stringify(saved)),day,p.snapshot()) and restored.snapshot()==saved,"Exact policy restore")
	for key in ["retain","crop","created_day"]:
		var malformed:=saved.duplicate(true);malformed.auto_sow[a][key]="forged"
		check(not restored.restore(malformed,day,p.snapshot()) and restored.snapshot()==saved,"Reject forged rule "+key)
	check(p.credit_external("bread_wheat",3,"fixture:autosow:wheat"),"Explicit finite available seed")
	var last_spring:=-1
	for date in range(day,day+365):
		if Calendar.season_slot(date) in Farm.CROPS.bread_wheat.sow and Calendar.season_slot(date+1) not in Farm.CROPS.bread_wheat.sow and farm._suitable(farm._field(a),Farm.CROPS.bread_wheat,date):last_spring=date;break
	check(last_spring>=0 and "Next day outside sowing season" in farm._auto_sow_reason(farm._field(a),farm.auto_sow[a],last_spring,techs,"Neolithic"),"No automatic seed commitment immediately before closed sowing season")
	# All out-of-season eligible worker days refuse seed transactions.
	while Calendar.season_slot(day+1) not in Farm.CROPS.bread_wheat.sow:
		day+=1;check(advance(owner,day,1000,true) and farm.advance_budget(day,2,0,2,techs,"Neolithic").complete,"Actual out-of-season bounded day")
		check(farm.rows.is_empty() and p.available("bread_wheat")==3,"No out-of-season seed reservation")
	# Advance the first spring day with zero authorized named volunteers.
	day+=1;check(advance(owner,day,1000,true) and farm.advance_budget(day,2,0,0,techs,"Neolithic").complete,"No volunteer day")
	check(farm.rows.is_empty() and p.available("bread_wheat")==3,"No willing worker, no automatic seed debit")
	while not farm._suitable(farm._field(a),Farm.CROPS.bread_wheat,day+1) or not farm._suitable(farm._field(a),Farm.CROPS.bread_wheat,day+2):
		day+=1;check(advance(owner,day,1000,true) and farm.advance_budget(day,2,0,0,techs,"Neolithic").complete,"Wait for actual suitable consecutive days")
	day+=1;check(advance(owner,day,1000,true),"Owner at eligible planting day")
	var partial:=farm.advance_budget(day,0,0,2,techs,"Neolithic")
	check(not partial.complete and partial.work==0 and farm.pending_day==day and farm.rows.is_empty(),"No budget means no automatic booking; resumable pending pass")
	var pending:=farm.snapshot()
	var peer_stock=Production.new(catalog);check(peer_stock.restore(p.snapshot()),"Exact pending stock peer")
	var peer_owner=make(w,peer_stock,arrival,2);check(peer_owner.restore(owner.snapshot()),"Exact pending field owner")
	var peer:=Farm.new(w,peer_stock,peer_owner)
	check(peer.restore(JSON.parse_string(JSON.stringify(pending)),day,peer_stock.snapshot()),"Pending policy pass restores at real boundary")
	check(farm.advance_budget(day,1,0,2,techs,"Neolithic").complete and peer.advance_budget(day,128,0,2,techs,"Neolithic").complete,"Both bounded paths order one normal cycle")
	check(farm.rows.size()==1 and p.available("bread_wheat")==2 and farm.rows.values()[0].sow_work==0 and int(farm.rows.values()[0].ordered_day)==day,"One real seed consumed; no same-day work or output")
	check(p.snapshot()==peer_stock.snapshot() and farm.snapshot()==peer.snapshot() and p.audit().valid,"Exact saved policy continuation and receipt conservation")
	check(farm.advance_budget(day,2,0,2,techs,"Neolithic").complete and farm.rows.size()==1,"Same-day replay cannot double book")
	var cycle:Dictionary=farm.rows.values()[0];var field:String=cycle.field
	check(farm.set_auto_sow(field,false,"",0,day,techs,"Neolithic").ok and farm.active.has(field) and p.available("bread_wheat")==2,"Stop policy never deletes existing crop or refunds committed seed")
	day+=1;check(advance(owner,day,1000,true) and farm.advance_budget(day,2,0,1,techs,"Neolithic").complete,"Ordinary willing farmer plants next eligible day")
	check(int(cycle.sow_work)==1 and int(cycle.sown_day)==day and farm.crew_spent_today==1 and p.available("bread_wheat")==2 and farm.rows.size()==1,"Named worker plants once; second policy cannot breach seed reserve")
	var other:String=b if field==a else a
	check(farm.set_auto_sow(other,false,"",0,day,techs,"Neolithic").ok and farm.snapshot().schema==Farm.AUTO_HARVEST_SCHEMA,"Removing last auto-sow preserves old auto-harvest schema")
	check(farm.sow(other,"bread_wheat",day,techs,"Neolithic").ok and p.available("bread_wheat")==1,"Explicit ordinary manual sow still works")
	check(p.audit().valid,"Exact owned seed receipts, no credits before harvest")
	panel.queue_free()
	print("CROP_AUTO_SOW_QA checks=",tested," failures=",failed," ordered=",cycle.ordered_day," planted=",cycle.sown_day," seed_remaining=",p.available("bread_wheat"))
	quit(1 if failed else 0)
