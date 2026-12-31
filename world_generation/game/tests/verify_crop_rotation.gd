extends "res://game/tests/verify_city_crop_farms.gd"

func _step(owner,farm,day:int,techs:Array,budget:int=128)->bool:
	if not advance(owner,day,1000,true):return false
	for i in 64:
		if farm.advance_budget(day,budget,0,2,techs,"Neolithic").complete:return true
	return false

func run()->void:
	catalog=Catalog.new();def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=FieldWorld.new();var p=Production.new(catalog);var arrival:=240;var techs:Array=["wood.basic"]
	check(prod_advance(p,arrival*24,10000),"Actual initial field calendar")
	var owner=make(w,p,arrival,2)
	var field:=_field(w,p,owner,"PBL-000115",750100,1,1,arrival)
	var day:=arrival+20
	if not check_ready(owner,field,day):quit(1);return
	var farm:=Farm.new(w,p,owner)
	var before:Dictionary=p.snapshot()
	check(not farm.set_auto_sow(field,true,"bread_wheat",1,day,techs,"Neolithic","bread_wheat").ok,"Duplicate crop cannot become rotation")
	check(not farm.set_auto_sow(field,true,"bread_wheat",1,day,techs,"Neolithic","rice").ok,"Incompatible alternate rejected")
	check(farm.auto_sow.is_empty() and p.snapshot()==before,"Invalid pair changes nothing")
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return farm.view(day,techs,"Neolithic"),func(cmd):
		if cmd.action=="farm_auto_sow":return farm.set_auto_sow(cmd.instance_id,cmd.enabled,cmd.get("crop_id",""),cmd.get("retain_units",0),day,techs,"Neolithic",cmd.get("alternate_crop_id",""))
		return {"ok":false})
	for i in panel.crops.size():
		if panel.crops[i].id=="bread_wheat":panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
	var alternate_idx:=-1
	for i in panel.rotation_picker.item_count:
		if panel.rotation_picker.get_item_metadata(i)=="barley":alternate_idx=i;break
	check(alternate_idx>=0 and panel.rotation_picker.custom_minimum_size.y>=48 and not panel.rotation_picker.disabled,"Actual touch picker offers compatible secondary crop")
	if alternate_idx<0:quit(1);return
	panel.rotation_picker.select(alternate_idx);panel.rotation_picker.item_selected.emit(alternate_idx);panel.seed_reserve.value=1
	panel.auto_sow_button.pressed.emit()
	check(farm.auto_sow[field].crop=="bread_wheat" and farm.auto_sow[field].alternate=="barley" and farm._next_crop(field,farm.auto_sow[field])=="bread_wheat" and "next: Bread wheat" in panel.auto_sow_details.text,"Actual explicit primary and alternate UI, starts primary")
	check(p.snapshot()==before and farm.rows.is_empty(),"Policy creates no crop or seed")
	check(farm.set_auto_harvest(field,true,day).ok and farm.snapshot().schema==Farm.ROTATION_SCHEMA and farm.snapshot().base.schema==Farm.AUTO_HARVEST_SCHEMA,"Independent harvest opt-in retained in nested schema")
	check(p.credit_external("bread_wheat",2,"fixture:rotation:wheat") and p.credit_external("barley",2,"fixture:rotation:barley"),"Finite owned seed inputs")
	var saved:=farm.snapshot();var peer:=Farm.new(w,p,owner)
	check(peer.restore(JSON.parse_string(JSON.stringify(saved)),day,p.snapshot()) and peer.snapshot()==saved,"Actual exact rotation restore")
	var bad:=saved.duplicate(true);bad.auto_sow[field].alternate="bread_wheat"
	check(not peer.restore(bad,day,p.snapshot()),"Tampered duplicate alternate denied")
	bad=saved.duplicate(true);bad.schema=Farm.AUTO_SOW_SCHEMA;bad.policy=Farm.AUTO_SOW_POLICY
	check(not peer.restore(bad,day,p.snapshot()) and peer.snapshot()==saved,"Old schema cannot hide rotation")
	# First complete paid wheat crop; no progression from orders alone.
	var first:=""
	for n in 350:
		day+=1
		if not _step(owner,farm,day,techs,1):check(false,"Bounded real farm day");quit(1);return
		if first.is_empty() and farm.active.has(field):
			first=str(farm.active[field]);check(farm.rows[first].crop=="bread_wheat" and farm.rows[first].sow_work==0 and p.available("bread_wheat")==1,"Actual primary seed committed and floor preserved")
		if not first.is_empty() and int(farm.rows[first].harvest_day)>=0:break
	if first.is_empty() or int(farm.rows[first].harvest_day)<0:check(false,"Genuine primary harvest");quit(1);return
	check(farm._next_crop(field,farm.auto_sow[field])=="barley" and p.available("bread_wheat")==4 and p.available("bread_wheat_straw")==1,"Only genuine paid harvest flips to barley with unchanged wheat/straw yield")
	check(farm.set_auto_sow(field,true,"bread_wheat",1,day,techs,"Neolithic","barley").ok and farm._next_crop(field,farm.auto_sow[field])=="barley","Editing same pair does not reset actual harvest sequence")
	var harvest_save:=farm.snapshot();var clone:=Farm.new(w,p,owner)
	check(clone.restore(JSON.parse_string(JSON.stringify(harvest_save)),day,p.snapshot()) and clone._next_crop(field,clone.auto_sow[field])=="barley","Restore rebuilds genuine last-harvest index from validated records")
	check(farm.set_auto_harvest(field,false,day).ok,"Disable only automatic harvest to exercise actual expiry")
	var second:=""
	for n in 750:
		day+=1
		if not _step(owner,farm,day,techs):check(false,"Bounded rotating farm day");quit(1);return
		if second.is_empty() and farm.active.has(field):
			second=str(farm.active[field]);check(farm.rows[second].crop=="barley" and Calendar.season_slot(day) in Farm.CROPS.barley.sow and p.available("barley")==1,"Actual alternate waits for compatible season and owned seed")
		if not second.is_empty() and int(farm.rows[second].expired_day)>=0:break
	if second.is_empty() or int(farm.rows[second].expired_day)<0:check(false,"Actual alternate expiry");quit(1);return
	check(farm._next_crop(field,farm.auto_sow[field])=="barley" and farm.rows[second].harvest_day==-1 and p.available("barley")==1,"Expired unharvested crop does not rotate or grant seed")
	check(p.credit_external("barley",1,"fixture:rotation:replenish"),"Explicit finite replacement seed")
	check(farm.set_auto_harvest(field,true,day).ok,"Re-enable genuine harvest")
	var third:=""
	for n in 750:
		day+=1
		if not _step(owner,farm,day,techs):check(false,"Bounded retry crop day");quit(1);return
		if third.is_empty() and farm.active.has(field):third=str(farm.active[field]);check(farm.rows[third].crop=="barley","Retry same crop after expiry")
		if not third.is_empty() and int(farm.rows[third].harvest_day)>=0:break
	if third.is_empty() or int(farm.rows[third].harvest_day)<0:check(false,"Genuine alternate harvest");quit(1);return
	check(farm._next_crop(field,farm.auto_sow[field])=="bread_wheat" and p.available("barley")==4 and p.available("bread_wheat")==4 and p.available("bread_wheat_straw")==1,"Actual alternate harvest flips to wheat; no invented bonus")
	check(farm.expected_reservation_ids().size()==3 and farm.expected_external_ids().size()==3 and p.audit().valid,"Exactly three seed debits, only two genuine harvests with wheat residue")
	var final:=farm.snapshot();var verified:=Farm.new(w,p,owner)
	check(verified.restore(JSON.parse_string(JSON.stringify(final)),day,p.snapshot()) and verified.snapshot()==final and verified._next_crop(field,verified.auto_sow[field])=="bread_wheat","Exact long actual rotation history restored")
	# Explicit ordinary manual sow of an unrelated compatible crop is
	# allowed while the rotation stands; its genuine harvest isn't a pair
	# harvest and may neither replace nor advance the chosen sequence.
	check(p.credit_external("millet",1,"fixture:rotation:unrelated"),"Finite manual unrelated seed")
	var manual:Dictionary=farm.sow(field,"millet",day,techs,"Neolithic")
	check(manual.ok,"Actual unrelated manual crop remains permitted")
	if not manual.ok:quit(1);return
	for n in 250:
		day+=1
		if not _step(owner,farm,day,techs):check(false,"Actual unrelated crop day");quit(1);return
		if int(farm.rows[manual.id].harvest_day)>=0:break
	check(int(farm.rows[manual.id].harvest_day)>=0 and p.available("millet")==3 and farm._next_crop(field,farm.auto_sow[field])=="bread_wheat" and p.audit().valid,"Genuine unrelated harvest leaves the wheat/barley sequence unchanged")
	check(farm.set_auto_sow(field,true,"bread_wheat",1,day,techs,"Neolithic").ok and farm.snapshot().schema==Farm.AUTO_SOW_SCHEMA,"Remove alternate only; historical simple policy shape")
	panel.queue_free()
	print("CROP_ROTATION_QA checks=",tested," failures=",failed," wheat_harvest=",farm.rows[first].harvest_day," barley_expired=",farm.rows[second].expired_day," barley_harvest=",farm.rows[third].harvest_day)
	quit(1 if failed else 0)

func check_ready(owner,field:String,day:int)->bool:
	var ok:bool=not field.is_empty() and advance(owner,day,1000,true) and owner.is_operational(field)
	check(ok,"Actual paid compatible crop plot complete")
	return ok
