extends "res://game/tests/verify_city_citizen_families.gd"
const Career=preload("res://game/scripts/city_citizen_careers.gd")
const Safety=preload("res://game/scripts/city_public_safety.gd")
const Civil=preload("res://game/scripts/settlement_calendar.gd")

func run()->void:
	def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"));catalog=Catalog.new()
	check(catalog.valid,"Actual stock catalog")
	# Actual finite construction and named voluntary work precede a genuine
	# no-ration mortality scenario; no manually fabricated deaths.
	var w:=Ground.new();var stock=Production.new(catalog);var owner=make(w,stock,0,2);var camp:=Camp.new();camp.populate(0,0);owner.assign_camp(camp.point)
	var survival:=Survival.new(w,stock,owner,camp);var careers:=Career.new(w,owner);var safety:=Safety.new(w,stock,owner,camp)
	var techs:=["wood.basic","stone_tools"]
	add_materials(stock,owner.definition("BLD-000001"),"history-home")
	var planned:Dictionary=owner.place("BLD-000001",0,60.0/w.radius,0,techs)
	check(planned.ok and owner.set_crew(planned.instance.id,2).ok,"Actual construction labor request")
	var day:=0
	for target in range(1,15):
		day=target
		if not careers.prepare_workday(day,survival,stock) or not advance(owner,day,128,true):check(false,"Actual named calendar");quit(1);return
		if not careers.finish_base_work(day,stock) or not careers.record_hunt(day,false):check(false,"Actual base labor receipts");quit(1);return
		careers.authorize_water(day,0)
		if not careers.record_water(day,null):quit(1);return
		var security:Dictionary=safety.advance_day(day,survival,techs,"Stone Age",0,careers,careers.occupied_work_ids(day))
		if not security.ok or not careers.advance_day(day,survival,null,safety).ok or not survival.advance_day(day).ok:
			check(false,"Real named careers, safety and survival boundary");quit(1);return
		if survival.living_count()==0:break
	check(survival.living_count()==0 and careers.synchronized(day) and safety.synchronized(day),"All thirty actual resident deaths under resource exhaustion; complete owners")
	var first:Dictionary=survival.life_history_page(day,"death","",{},"first",careers,safety)
	check(first.total==30 and first.rows.size()==20 and first.offset==0 and first.has_next and not first.has_previous,"First bounded actual death page")
	var second:Dictionary=survival.life_history_page(day,"death","",first.last,"older",careers,safety)
	check(second.total==30 and second.rows.size()==10 and second.offset==20 and second.has_previous and not second.has_next,"Final actual death page")
	check(survival.life_history_page(day,"death","",second.first,"newer",careers,safety)==first,"Reverse keyset pagination reproduces exact prior page")
	var seen:Dictionary={};var profession_count:=0;var absent_count:=0;var profession_example:Dictionary={}
	for row in first.rows+second.rows:
		var state:Dictionary=survival.states[row.entity_id];var person:Dictionary=survival.families.people[row.entity_id];var date:=Civil.date(int(state.death_day))
		check(not seen.has(row.key) and row.day==state.death_day and row.name==person.display_name and row.cause==state.cause and row.cause=="dehydration" and row.month_day==date.day and row.month_name==date.name and row.year==date.year,"Exact persistent citizen death/date "+str(row.entity_id))
		seen[row.key]=true
		if row.profession_origin=="last_duty":
			var cr:Dictionary=careers.last_profession_record(row.entity_id,int(row.day));var sr:Dictionary=safety.last_profession_record(row.entity_id,int(row.day))
			var expected:=sr if not sr.is_empty() and (cr.is_empty() or int(sr.day)>int(cr.day)) else cr
			check(not expected.is_empty() and row.profession==expected.name and row.profession_day==expected.day and row.profession_day<=row.day,"Exact last recorded duty, never attributed to death day blindly")
			profession_count+=1
			if profession_example.is_empty():profession_example=row
		elif row.profession.is_empty():absent_count+=1
	check(seen.size()==30 and profession_count>0,"All distinct death identities and actual recorded historical professions")
	if not profession_example.is_empty():
		var by_duty:Dictionary=survival.life_history_page(day,"death",str(profession_example.profession).to_lower(),{},"first",careers,safety)
		check(by_duty.rows.any(func(r):return r.entity_id==profession_example.entity_id and r.profession_origin=="last_duty"),"Actual last recorded duty is searchable without falsely claiming profession at death")
	var selected:Dictionary=first.rows[0]
	var named:Dictionary=survival.life_history_page(day,"death",str(selected.entity_id).to_upper(),{},"first",careers,safety)
	check(named.total==1 and named.rows[0]==selected,"Case-insensitive exact persistent identifier search")
	var filtered:Dictionary=survival.life_history_page(day,"all","dehydration",{},"first",careers,safety)
	check(filtered.total==30 and filtered.rows.size()==20 and survival.life_history_page(day,"birth","",{},"first",careers,safety).total==0,"Cause search and independent birth filter")
	var dates:Dictionary=survival.life_history_page(day,"death","%s %d Year %d"%[selected.month_name,selected.month_day,selected.year],{},"first",careers,safety)
	check(dates.total>0 and dates.rows.all(func(row):return row.day==selected.day),"Exact civil date search")
	check(survival.life_history_page(day,"invalid").is_empty() and survival.life_history_page(day+1).is_empty() and survival.life_history_page(day,"all","x".repeat(97)).is_empty(),"Invalid filter/day/oversized searches rejected")
	check(survival.life_history_page(day,"death","",{"key":"death:unknown","day":1},"older",careers,safety).is_empty() and survival.life_history_page(day,"death","",{"key":first.last.key,"day":-1},"older",careers,safety).is_empty(),"Unknown or invalid cursor fails without invented rows")
	var before:=JSON.stringify([survival.snapshot(),careers.snapshot(),safety.snapshot(),stock.snapshot()],"",true,true)
	check(survival.life_history_page(day,"death","",{},"first",careers,safety)==first and JSON.stringify([survival.snapshot(),careers.snapshot(),safety.snapshot(),stock.snapshot()],"",true,true)==before,"Repeated history reads do not change event, profession or stock state")
	var restored:=Survival.new(w,stock,owner,camp)
	check(restored.restore(JSON.parse_string(JSON.stringify(survival.snapshot())),day,stock.snapshot()),"Existing death ledger schema round-trip")
	var restored_career:=Career.new(w,owner);var restored_safety:=Safety.new(w,stock,owner,camp)
	check(restored_safety.restore(JSON.parse_string(JSON.stringify(safety.snapshot())),day,stock.snapshot(),restored),"Existing historical safety duty ledger restore")
	check(restored_career.restore(JSON.parse_string(JSON.stringify(careers.snapshot())),day,restored,null,restored_safety,null,stock),"Existing actual career records restore")
	check(restored.life_history_page(day,"death","",{},"first",restored_career,restored_safety)==first,"Lossless actual death history including previous duties after save/load")
	# Actual independent family simulation birth, not a fabricated journal event.
	var born:=fixture(true);var birth_day:=-1
	for target in range(1,1081):
		var result:=step(born,target)
		if not result.get("ok",false):quit(1);return
		if not result.get("births",[]).is_empty():birth_day=target;break
	check(birth_day>0,"Genuine independently simulated birth")
	if birth_day<=0:quit(1);return
	var birth:Dictionary=born.survival.life_history_page(birth_day,"birth")
	check(birth.total==born.survival.birth_count() and birth.rows.size()>0 and birth.rows.all(func(r):return r.kind=="birth" and r.day==birth_day and r.name==born.survival.families.people[r.entity_id].display_name),"Exact actual newborn identities and birth dates")
	check(born.survival.life_history_page(birth_day,"death").total==0,"Birth scenario has no fabricated deaths")
	# Actual monthly reports are regenerated from the same births/deaths as
	# the lower-left rollover journal, including months with zero events.
	var month_deaths:Dictionary=survival.life_history_page(day,"months","",{},"first",careers,safety)
	check(month_deaths.ok and month_deaths.total==1 and month_deaths.rows[0].month_name=="July" and month_deaths.rows[0].year==1 and month_deaths.rows[0].births==0 and month_deaths.rows[0].deaths==30 and not month_deaths.rows[0].complete and month_deaths.rows[0].current,"Exact current partial month includes all thirty genuine deaths, no invented opening births")
	check(restored.life_history_page(day,"months","",{},"first",restored_career,restored_safety)==month_deaths,"Monthly population report regenerates exactly from existing save schema")
	# Continue the independently fed genuine family experiment across more
	# than twenty months. No fabricated births/deaths or journal entries.
	var through:=750
	for target in range(birth_day+1,through+1):
		if not step(born,target).get("ok",false):quit(1);return
	var monthly:Dictionary=born.survival.life_history_page(through,"months")
	check(monthly.ok and monthly.total==25 and monthly.rows.size()==20 and monthly.has_next and monthly.rows[0].year==3 and monthly.rows[0].month_name=="July" and monthly.rows[0].through_month_day==21 and not monthly.rows[0].complete and monthly.rows[0].current,"Arithmetic month coverage across actual two-year boundary and partial current month")
	var older:Dictionary=born.survival.life_history_page(through,"months","",monthly.last,"older")
	check(older.ok and older.offset==20 and older.rows.size()==5 and not older.has_next and older.rows.back().month_name=="July" and older.rows.back().year==1,"Bounded older month page includes initial actual month")
	check(born.survival.life_history_page(through,"months","",older.first,"newer")==monthly,"Reverse arithmetic month keyset exactly reproduces previous page")
	var birth_counts:Dictionary=born.survival.monthly_birth_counts();var death_counts:Dictionary=born.survival.monthly_death_counts()
	var seen_months:Dictionary={};var counted_births:=0;var counted_deaths:=0;var zeros:=0
	for row in monthly.rows+older.rows:
		var key:="%d-%02d"%[int(row.year),int(row.month)]
		check(not seen_months.has(key) and int(row.births)==int(birth_counts.get(key,0)) and int(row.deaths)==int(death_counts.get(key,0)),"Exact historic month/year and same actual rollover birth/death totals")
		seen_months[key]=true;counted_births+=int(row.births);counted_deaths+=int(row.deaths)
		if int(row.births)==0 and int(row.deaths)==0:zeros+=1
		if not row.current:check(row.complete and int(row.month_day)==1 and int(row.through_month_day)==int(row.month_days),"Elapsed full month displays exact full coverage")
	check(seen_months.size()==25 and counted_births==born.survival.birth_count() and counted_deaths==0 and zeros>0,"All actual births accounted across months, including explicit zero-event months")
	var year_page:Dictionary=born.survival.life_history_page(through,"months","Year 2")
	check(year_page.total==12 and year_page.rows.size()==12 and year_page.rows[0].year==2 and year_page.rows[0].month==12 and year_page.rows.back().month==1,"Exact year-only query without scanning elapsed month range")
	var one_month:Dictionary=born.survival.life_history_page(through,"months","2-07")
	check(one_month.total==1 and one_month.rows[0].births==int(birth_counts.get("2-07",0)) and one_month.rows[0].year==2 and one_month.rows[0].month==7,"Exact numeric year/month search")
	check(born.survival.life_history_page(through,"months","2-13").total==0 and born.survival.life_history_page(through,"months","No invented dates").total==0,"Invalid monthly query yields no fabricated report")
	check(born.survival.life_history_page(through,"months","",{"key":monthly.last.key,"day":monthly.last.day+1},"older").is_empty() and born.survival.life_history_page(through,"months","3",monthly.last,"older").is_empty(),"Forged or out-of-filter month cursor rejected")
	var family_before:=JSON.stringify(born.survival.snapshot(),"",true,true)
	born.survival.life_history_page(through,"months","",monthly.last,"older")
	check(JSON.stringify(born.survival.snapshot(),"",true,true)==family_before,"Monthly history queries never change authoritative family state")
	# A migrated pre-family save begins recording in a partial civil month,
	# not at an invented founding-day history spanning unknown prior months.
	var migrate:=fixture(false)
	check(advance(migrate.owner,17,512,true),"Actual legacy completed workshop day")
	var newly_recorded:=Survival.new(migrate.world,migrate.stock,migrate.owner,migrate.camp)
	check(newly_recorded.restore({},17,migrate.stock.snapshot()),"Existing no-survival-schema migration begins at actual completed day")
	var migrated_month:Dictionary=newly_recorded.life_history_page(17,"months")
	check(migrated_month.ok and migrated_month.rows.size()==1 and migrated_month.rows[0].month_day==18 and migrated_month.rows[0].through_month_day==18 and not migrated_month.rows[0].complete and migrated_month.rows[0].births==0 and migrated_month.rows[0].deaths==0,"Migrated partial start displays only recorded days, never invents unknown history")
	print("MONTHLY_CITIZEN_HISTORY_EVIDENCE months=",seen_months.size()," zeros=",zeros," real_births=",counted_births," real_deaths=",counted_deaths," sha256=",JSON.stringify(monthly,"",true,true).sha256_text())
	# Synthetic bounded query stress only. Populate 130 historical identity
	# pairs directly to exercise all pages beyond the 96-notification ring;
	# this fixture is never saved or presented as ordinary simulated births.
	var synthetic:=fixture(false)
	for d in range(1,6):
		if not step(synthetic,d).get("ok",false):quit(1);return
	for i in 130:
		var id:="born-%06d"%(i+1)
		synthetic.survival.families.people[id]={"entity_id":id,"display_name":"Synthetic Citizen #%03d"%i,"opening_resident":false,"birth_day":1+i%3}
		synthetic.survival.states[id]={"death_day":3+i%3,"profession":"QA recorded occupation","cause":"old age"}
	var page:Dictionary=synthetic.survival.life_history_page(5)
	var synthetic_seen:Dictionary={};var pages:=0;var previous:Dictionary={}
	while true:
		check(page.total==260 and page.rows.size()<=20 and page.offset==synthetic_seen.size(),"Bounded stable page beyond notification-ring capacity")
		if not previous.is_empty():check(synthetic.survival.life_history_page(5,"all","",page.first,"newer")==previous,"Reverse stable keyset across synthetic page")
		for row in page.rows:
			check(not synthetic_seen.has(row.key),"No duplicate persistent event key across pages")
			synthetic_seen[row.key]=true
		pages+=1
		if not page.has_next:break
		previous=page
		page=synthetic.survival.life_history_page(5,"all","",page.last,"older")
		if page.is_empty():check(false,"Next synthetic history page missing");break
	check(synthetic_seen.size()==260 and pages==13 and synthetic.survival.life_history_page(5,"birth").total==130 and synthetic.survival.life_history_page(5,"death").total==130,"All 260 synthetic records paginated independently of bounded journal")
	var exact:Dictionary=synthetic.survival.life_history_page(5,"all","Synthetic Citizen #012")
	check(exact.total==2 and exact.rows[0].kind=="death" and exact.rows[1].kind=="birth" and exact.rows[0].profession_origin=="recorded","Search one historical identity returns actual stored birth/death fields in stable date order")
	check(synthetic.survival.life_history_page(5,"death","qa recorded occupation").total==130,"Explicit recorded profession search, not an aspiration")
	print("CITY_LIFE_HISTORY_QA checks=%d failures=%d actual_deaths=30 recorded_last_duties=%d actual_birth_day=%d synthetic_events=%d pages=%d"%[tested,failed,profession_count,birth_day,synthetic_seen.size(),pages])
	quit(1 if failed else 0)
