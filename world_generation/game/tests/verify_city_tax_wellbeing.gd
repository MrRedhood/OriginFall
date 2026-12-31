extends "res://game/tests/verify_city_citizen_survival.gd"
## Historical/direct survival API compatibility only. Current player policy
## never supplies a nonzero rate or a payer. Preserve old wellbeing
## calibration for migrated low wellbeing, adversarial input and recovery.
func taxed_tick(a:Dictionary,day:int,rate:int)->void:
	check(advance(a.owner,day,128,true),"Completed stock and construction boundary")
	check(a.survival.advance_day(day,rate).ok,"Legacy-compatible direct survival day")
func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Real catalog")
	var supply:={"hazelnut":1000,"rainwater":1000}
	var no_tax:=setup(20.0,supply)
	var low:=setup(20.0,supply)
	var high:=setup(20.0,supply)
	check(not high.survival.advance_day(1,101).ok and high.survival.last_day==0,"Out of range tax fails closed")
	for day in range(1,16):
		taxed_tick(no_tax,day,0)
		taxed_tick(low,day,10)
		taxed_tick(high,day,80)
	check(no_tax.survival.mean_wellbeing()==100.0,"Untaxed recovery is unchanged")
	check(low.survival.mean_wellbeing()==93.0,"Low rate approaches calibrated equilibrium")
	check(high.survival.mean_wellbeing()==45.0,"High rate lowers actual citizen wellbeing gradually")
	check(high.survival.living_count()==30 and high.survival.workforce_capacity()==30,"Tax stress alone does not injure, kill or force protest")
	check(high.survival.total_food==low.survival.total_food and high.survival.total_water==low.survival.total_water and high.stock.audit().valid,"Taxation does not alter physical ration ledger")
	var loaded:=Survival.new(high.world,high.stock,high.owner,high.camp)
	check(loaded.restore(JSON.parse_string(JSON.stringify(high.survival.snapshot())),15,high.stock.snapshot()),"Tax-affected established save schema restores")
	check(loaded.mean_wellbeing()==high.survival.mean_wellbeing(),"Exact affected wellbeing after save/load")
	check(loaded.all_residents().all(func(p):return p.wellbeing==45),"Actual citizen profiles expose wellbeing")
	var replay:=setup(20.0,supply)
	for day in range(1,16):taxed_tick(replay,day,80)
	check(JSON.stringify(replay.survival.snapshot())==JSON.stringify(high.survival.snapshot()),"Deterministic high-tax replay")
	high.survival=loaded
	for day in range(16,23):
		taxed_tick(high,day,0)
		taxed_tick(replay,day,0)
	check(high.survival.mean_wellbeing()==59.0,"Retired policy zero-tax continuation allows gradual recovery")
	check(JSON.stringify(replay.survival.snapshot())==JSON.stringify(high.survival.snapshot()),"Deterministic save/resume after tax policy change")
	check(Survival._daily_wellbeing(10,4,80)==6 and Survival._daily_wellbeing(0,4,0)==0,"Tax does not hide actual deprivation or introduce invalid levels")
	print("CITY_TAX_WELLBEING_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
