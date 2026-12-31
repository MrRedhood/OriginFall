extends "res://game/tests/verify_city_crop_weather.gd"
## Real constructed fields, finite stock, explicit UI request, weather,
## actual labor/harvest credits and strict JSON roundtrip. Sufficiency of
## terrain sample is tested without requiring a particular procedural seed.
class SurveyWorld extends StressWorld:
	var soil_calls:=0
	func sample(lat:float,lon:float,day:int)->Dictionary:
		var base:Dictionary=super.sample(lat,lon,day)
		var p:Array=global_meters(lat,lon)
		soil_calls+=1
		base.soil_fertility=.82 if p[0]>=750104.0 else .64
		# This cell intersects the final two tile rows of the test plot.
		if p[1]>=751016.0:base.water="river"
		return base

func run()->void:
	catalog=Catalog.new();check(catalog.valid,"Exact actual catalog")
	def_data=Plot.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")))
	var w:=SurveyWorld.new();var p=Production.new(catalog);var start:=240
	check(prod_advance(p,start*24,10000),"Actual spring stock clock")
	var owner=make(w,p,start,8)
	var field:=_field(w,p,owner,"PBL-000115",750100,20,20,start)
	check(not field.is_empty() and owner.set_crew(field,8).ok,"Actual surveyed farm")
	var day:=start+10
	check(advance(owner,day,1000,true) and owner.is_operational(field),"Farm constructed")
	var farms:=Farm.new(w,p,owner);var original:=farms.snapshot()
	check(p.credit_external("bread_wheat",800,"fixture:survey:wheat") and p.credit_external("cattle_manure",40,"fixture:survey:manure"),"Finite seeds and amendment")
	var panel:=FarmPanel.new();root.add_child(panel)
	panel.bind(func():return farms.view(day,["wood.basic"],"Neolithic"),func(cmd):
		if cmd.action=="farm_survey":return farms.survey_soil(cmd.instance_id)
		return farms.sow(cmd.instance_id,cmd.crop_id,day,["wood.basic"],"Neolithic",cmd.get("manure",""),cmd.get("soil_survey",false)))
	for i in panel.crops.size():
		if panel.crops[i].id=="bread_wheat":panel.crop_choices.select(i);panel.crop_choices.item_selected.emit(i);break
	check(not panel.survey_sow_button.visible and farms.snapshot()==original,"Ordinary view no survey state or yield change")
	var pre_calls:=w.soil_calls
	panel.soil_button.pressed.emit()
	var result:Dictionary=farms.view(day,["wood.basic"],"Neolithic").fields[0].survey
	check(result.fertile_tiles==252 and result.dry_tiles==360 and result.samples==6 and w.soil_calls-pre_calls==6,"Six weighted cells give exact 252 fertile/360 dry tiles")
	check(panel.survey_sow_button.visible and not panel.survey_sow_button.disabled and panel.crop_details.text.contains("1956") and farms.snapshot()==original,"Survey enables an explicitly different real sow order without save mutation")
	var maximum:Dictionary=farms._soil_survey({"id":"survey-limit","tile_x":750095,"tile_z":750095,"width":200,"depth":200,"area":40000})
	check(maximum.samples<=196 and maximum.dry_tiles==40000 and maximum.fertile_tiles>=0 and maximum.fertile_tiles<=40000,"A 200×200 survey never samples more than 196 cells")
	check(not farms.sow(field,"bread_wheat",day,["wood.basic"],"Stone Age","",true).ok and p.available("bread_wheat")==800,"No bonus bypass of actual research/era or seed gates")
	panel.fertilizer.select(1);panel.fertilizer.item_selected.emit(1);panel.survey_sow_button.pressed.emit()
	var id:=farms._cycle_id(1)
	check(farms.active.has(field) and int(farms.rows[id].fertile_tiles)==252 and p.available("bread_wheat")==400 and p.available("cattle_manure")==0,"Same finite seed/dose quantities consumed atomically")
	check(farms.snapshot().schema==Farm.SOIL_SCHEMA and farms.snapshot().base.schema==Farm.RESIDUE_SCHEMA,"Survey-only save upgrade leaves prior base policy intact")
	day+=1;check(_day(owner,farms,day,1),"Real labor sowing")
	var sown:=day
	w.environment.stress_begin=day+1+180;w.environment.stress_end=day+13+180
	var raw:Dictionary=JSON.parse_string(JSON.stringify(farms.snapshot()));var restored:=Farm.new(w,p,owner)
	check(restored.restore(raw,day,p.snapshot()) and restored.snapshot()==farms.snapshot(),"Surveyed crop mid-cycle restore validates exact geometry")
	var bad:Dictionary=raw.duplicate(true);bad.base.rows[id].fertile_tiles=253
	check(not restored.restore(bad,day,p.snapshot()),"Forged fertile area rejected from actual sampled ground")
	check(not restored.restore(raw.base,day,p.snapshot()),"Strip surveyed schema without stripping bonus rejected")
	farms=restored;panel.queue_free()
	while day<sown+365:
		day+=1
		if not _day(owner,farms,day,128):check(false,"Bounded actual calendar advance");quit(1);return
		var row:Dictionary=farms.rows[id]
		if int(row.mature_day)>=0 and int(row.harvest_order_day)<0 and Calendar.season_slot(day) in Farm.CROPS.bread_wheat.harvest:check(farms.harvest(field,day).ok,"Actual mature crop order")
		if int(row.harvest_day)>=0:break
	check(farms.harvested_units(id)==1877 and farms.harvested_straw_units(id)==521 and p.available("bread_wheat")==2277 and p.available(Farm.STRAW_RESOURCE)==521,"252 fertile tiles plus paid amendment and 20% weather loss yield real 1877 grain + 521 straw")
	check(p.audit().valid,"Exact output ledger conservation")
	raw=JSON.parse_string(JSON.stringify(farms.snapshot()));restored=Farm.new(w,p,owner)
	check(restored.restore(raw,day,p.snapshot()) and restored.snapshot()==farms.snapshot(),"Completed v7 data and receipts roundtrip exactly")
	var forged:Dictionary=p.snapshot();forged.external[farms._harvest_receipt(id)].quantity+=1
	check(not restored.restore(raw,day,forged),"Forged survey output refused")
	print("CROP_SOIL_SURVEY_METRICS area=400 fertile=252 sampled_cells=6 grain=1877 straw=521")
	print("CROP_SOIL_SURVEY_QA checks=",tested," failures=",failed);quit(1 if failed else 0)
