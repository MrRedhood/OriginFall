extends "res://game/tests/verify_city_citizen_families.gd"
## Actual first birth after the earlier water-exposure episode. The old
## global-only upper bound erroneously accepted risky-water exposure before
## this real child's existence. Preserve the genuine save and reject forgery.
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	var a:=fixture(true);var stock=a.stock;var owner=a.owner
	var n:int=stock.available("spring_water")
	check(stock.reserve_inputs({"spring_water":n},"test:newborn:drain") and stock.consume_reservation("test:newborn:drain") and stock.credit_external("rainwater",480,"test:newborn:rain"),"Finite unsafe-water episode")
	var newborn:="";var day:=0
	while day<1080:
		day+=1
		if day==14:check(stock.credit_external("spring_water",100000,"test:newborn:restore-protected"),"Real protected water supplied far before birth")
		var r:Dictionary=step(a,day)
		if r.is_empty() or not r.ok:check(false,"Actual family day");quit(1);return
		if not r.births.is_empty():newborn=str(r.births[0].entity_id);break
	check(not newborn.is_empty() and day>14,"Actual new identity after exposure ended")
	if newborn.is_empty():quit(1);return
	var save:Dictionary=a.survival.snapshot();var source:Dictionary=stock.snapshot();var rebuilt:=Survival.new(a.world,stock,owner,a.camp)
	check(rebuilt.restore(save,day,source),"Legitimate exact newborn and prior episode restored")
	check(rebuilt.crisis_status(newborn).illness_days==0 and int(save.states[newborn].sanitation_exposure)==0,"Newborn has no prior exposure")
	var forged:Dictionary=save.duplicate(true)
	forged.states[newborn].sanitation_exposure=12;forged.states[newborn].illness_days=7
	check(not rebuilt.restore(forged,day,source),"Child cannot inherit risky rations predating their joining day")
	check(rebuilt.crisis_status(newborn).illness_days==0,"Failure atomic; previous validated identity survives")
	forged=save.duplicate(true);forged.states["camp-01"].sanitation_exposure=12;forged.states["camp-01"].illness_days=7
	check(not rebuilt.restore(forged,day,source),"Adult active symptoms cannot persist centuries of protected rations after last actual risky day")
	print("CITY_CRISIS_NEWBORN_QA checks=",tested," failures=",failed," birth_day=",day," newborn=",newborn)
	quit(1 if failed else 0)
