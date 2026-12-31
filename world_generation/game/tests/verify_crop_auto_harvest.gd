extends "res://game/tests/verify_city_crop_farms.gd"

func run()->void:
	catalog=Catalog.new()
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new()
	var p=Production.new(catalog)
	var day:=240
	var techs:Array=["wood.basic"]
	check(prod_advance(p,day*24,10000),"Actual calendar initialized")
	var owner=make(w,p,day,2)
	var a:=_field(w,p,owner,"PBL-000115",750100,1,1,day)
	var b:=_field(w,p,owner,"PBL-000115",750200,1,1,day)
	day+=20
	check(advance(owner,day,1000,true) and owner.is_operational(a) and owner.is_operational(b),"Both real fields complete")
	var farms:=Farm.new(w,p,owner)
	check(farms.valid and farms.snapshot().schema==Farm.SCHEMA,"Default save format remains unchanged")
	check(not farms.set_auto_harvest("not_a_field",true,day).ok and not farms.set_auto_harvest(a,true,day+1).ok,"Invalid field and stale day rejected")
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return farms.view(day,techs,"Neolithic"),func(cmd):
		if cmd.action=="farm_auto_harvest":return farms.set_auto_harvest(cmd.instance_id,cmd.enabled,day)
		return {"ok":false})
	check(panel.selected_field==a and not panel.auto_harvest_button.button_pressed,"Real farm control defaults OFF")
	panel.auto_harvest_button.toggled.emit(true)
	check(farms.auto_harvest.has(a) and panel.auto_harvest_button.button_pressed and panel.auto_harvest_button.text.contains("ON"),"Real toggle uses authoritative policy")
	check(farms.rows.is_empty() and p.available("bread_wheat")==0,"No automatic planting stock or crops created")
	check(farms.set_auto_harvest(b,true,day).ok,"Second real field permits independent opt-in")
	var saved:=farms.snapshot()
	check(saved.schema==Farm.AUTO_HARVEST_SCHEMA and saved.base.rows.is_empty() and saved.auto_harvest.size()==2,"Bounded policy is explicit separate save extension")
	var bad:=saved.duplicate(true);bad.auto_harvest["not_a_field"]=true
	var restored:=Farm.new(w,p,owner)
	check(not restored.restore(bad,day,p.snapshot()),"Unknown field policy rejected")
	bad=saved.duplicate(true);bad.auto_harvest[a]=1
	check(not restored.restore(bad,day,p.snapshot()),"Non-boolean policy rejected")
	check(restored.restore(JSON.parse_string(JSON.stringify(saved)),day,p.snapshot()) and JSON.stringify(restored.snapshot())==JSON.stringify(saved),"Opt-in save exact round trip")
	farms=restored
	check(p.credit_external("bread_wheat",2,"fixture:farm:auto:wheat"),"Owned seed fixture")
	check(farms.sow(a,"bread_wheat",day,techs,"Neolithic").ok and farms.sow(b,"bread_wheat",day,techs,"Neolithic").ok and p.available("bread_wheat")==0,"Actual manual seed debit for both fields")
	var one:=farms._cycle_id(1);var two:=farms._cycle_id(2)
	var partial_found:=false
	for n in 370:
		day+=1
		check(advance(owner,day,1000,true),"Owner advances actual calendar")
		var partial:=farms.advance_budget(day,1)
		if int(farms.rows[one].harvest_order_day)==day:
			partial_found=true
			check(not partial.complete and partial.work==1 and farms.pending_day==day and int(farms.rows[one].harvest_work)==0 and int(farms.rows[two].harvest_order_day)==-1,"Automatic order respects one processed row budget and never does same-day harvest")
			check(int(farms.rows[one].mature_day)<=day and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest,"Order only in real mature seasonal window")
			var pending:=farms.snapshot()
			var next:=Farm.new(w,p,owner)
			check(next.restore(JSON.parse_string(JSON.stringify(pending)),day,p.snapshot()),"Interrupted automatic order restores mid-day cursor")
			check(next.advance_budget(day,128).complete and farms.advance_budget(day,1).complete,"Both resumed budget paths settle")
			check(JSON.stringify(next.snapshot())==JSON.stringify(farms.snapshot()),"Work budget chunking yields exact same active policy, orders and progress")
			check(int(farms.rows[two].harvest_order_day)==day and p.available("bread_wheat")==0 and p.available("bread_wheat_straw")==0,"Both orders exist; no credit before actual labor")
			break
		check(farms.advance_budget(day,128).complete,"Complete ordinary bounded field day")
	check(partial_found,"Reached actual seasonal auto-harvest order")
	if not partial_found:quit(1);return
	check(farms.set_auto_harvest(a,false,day).ok and int(farms.rows[one].harvest_order_day)==day,"Disabling future automatic harvest preserves already-ordered work")
	# Alternate save with only the second field ordered. With zero workers
	# the daily cursor must still visit that field first, without credit.
	var single:=farms.snapshot()
	single.base.rows[one].harvest_order_day=-1
	var ordered:=Farm.new(w,p,owner)
	check(ordered.restore(single,day,p.snapshot()),"Load one ordered and one unrequested mature field")
	day+=1
	check(advance(owner,day,1000,true) and farms.advance_budget(day,128,0,0).complete,"No volunteer day advances safely")
	check(int(farms.rows[one].harvest_work)==0 and p.available("bread_wheat")==0,"Zero authorized workers means zero crop work/output")
	var step:=ordered.advance_budget(day,1,0,0)
	check(not step.complete and ordered.rows[two].checked_day==day and ordered.rows[one].checked_day==day-1,"Second field moves ahead of unrequested first field")
	var resumed:=Farm.new(w,p,owner)
	check(resumed.restore(JSON.parse_string(JSON.stringify(ordered.snapshot())),day,p.snapshot()) and resumed.advance_budget(day,1).complete,"Restore reordered cursor and finish the day")
	check(resumed.crew_spent_today==0 and p.available("bread_wheat")==0,"Resumed priority cannot invent workers or grain")
	for n in 10:
		day+=1
		check(_day(owner,farms,day,128),"Real assigned field workers progress")
		if farms.active.is_empty():break
	check(farms.active.is_empty() and p.available("bread_wheat")==6 and p.available("bread_wheat_straw")==2,"Actual two grain and straw harvests credited once")
	check(farms.expected_reservation_ids().size()==2 and farms.expected_external_ids().size()==4 and p.audit().valid,"Conserved receipts for manual planting and actual auto-ordered harvests")
	check(farms.auto_harvest.has(b) and not farms.auto_harvest.has(a),"Repeat permission retained for selected field alone")
	check(farms.set_auto_harvest(b,false,day).ok and farms.snapshot().schema==Farm.RESIDUE_SCHEMA,"Removing last policy returns compatible original save shape")
	var legacy:=Farm.new(w,p,owner)
	check(legacy.restore(farms.snapshot(),day,p.snapshot()) and legacy.auto_harvest.is_empty(),"Existing crop schema remains readable with default OFF")
	panel.queue_free()
	print("CROP_AUTO_HARVEST_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
