extends "res://game/tests/verify_city_staffing_report.gd"
const Cohorts=preload("res://game/scripts/city_demographic_cohorts.gd")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	catalog=Catalog.new()
	check(catalog.valid,"Actual production catalog")
	var world:=FixtureWorld.new();world.radius=10240.0
	var stock=Production.new(catalog);var owner=make(world,stock,0,6)
	var camp:=Camp.new();camp.populate(0,0)
	var survival:=Survival.new(world,stock,owner,camp)
	var before:=JSON.stringify(survival.snapshot(),"",true,true)
	var report:=Cohorts.build(0,survival,30)
	check(not report.is_empty() and report.totals.living==30 and report.totals.older==0,"Real seeded canonical adult roster; no invented older residents")
	var total:=0
	for row in report.rows:total+=int(row.count)
	check(total==30 and report.rows.size()==12 and report.adult_peak.count>0 and report.older_peak.is_empty(),"All real residents appear in exactly one bounded band")
	check(report.totals.to_school==0 and report.totals.to_adult==0 and report.totals.to_older==0,"Opening age thresholds follow actual ages")
	check(JSON.stringify(survival.snapshot(),"",true,true)==before,"Report never mutates owned resident state")
	check(Cohorts.build(1,survival,30).is_empty() and Cohorts.build(0,survival,31).is_empty(),"Stale/unreconciled population rejected")
	# Controlled age-boundary fixture on actual living/deceased visitor only.
	# These ages are synthetic QA inputs, not a simulated lifespan prediction.
	var age_days:=[4*365+364,5*365,6*365,17*365,18*365,59*365,60*365,65*365,69*365,70*365,79*365,80*365]
	var ids:Array=survival.states.keys()
	for i in ids.size():
		if i>=age_days.size():
			survival.states[ids[i]].death_day=0
			continue
		var person:Dictionary=survival.families.people[ids[i]]
		person.birth_day=-age_days[i];person.age_base=age_days[i];person.age_origin_day=0
	survival.states[ids[4]].withholding=true
	before=JSON.stringify(survival.snapshot(),"",true,true)
	report=Cohorts.build(0,survival,age_days.size())
	check(not report.is_empty() and report.totals.living==12 and report.totals.older==6,"Only twelve controlled survivors count, including six older residents")
	var expected:=[2,1,1,1,0,0,1,1,2,1,1,1]
	for i in expected.size():check(report.rows[i].count==expected[i],"Exact age-band boundary "+str(report.rows[i].label))
	check(report.totals.to_school==1 and report.totals.to_adult==1 and report.totals.to_older==1,"Only birthdays within next 365 days; one-day-before-window excluded")
	check(report.older_peak.lower==65 and report.older_peak.upper==69 and report.older_peak.count==2,"Actual largest older cohort, not death forecast")
	check(report.adult_peak.lower==65 and report.adult_peak.count==2,"Exact largest adult five-year cohort, including withholding residents")
	check(Cohorts.build(0,survival,13).is_empty(),"Deceased historical identities cannot inflate counts")
	check(JSON.stringify(survival.snapshot(),"",true,true)==before and Cohorts.build(0,survival,12)==report,"Repeated report deterministic and read-only")
	for id in ids:survival.states[id].death_day=0
	report=Cohorts.build(0,survival,0)
	check(not report.is_empty() and report.totals.living==0 and report.adult_peak.is_empty() and report.older_peak.is_empty(),"Extinct population remains valid, without phantom age bands")
	print("CITY_DEMOGRAPHIC_COHORTS_QA checks=%d failures=%d"%[tested,failed]);quit(1 if failed else 0)
