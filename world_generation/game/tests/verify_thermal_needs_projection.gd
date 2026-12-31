extends "res://game/tests/verify_city_citizen_survival.gd"
## Host-only synthetic projection stress. Never advance or save these labelled
## artificial archived people or fixture garment rows. Real paid clothing and
## checksummed restores remain in the dedicated clothing integration suites.
const Gear=preload("res://game/scripts/city_thermal_clothing.gd")
const Needs=preload("res://game/scripts/world_needs_panel.gd")
const ROUNDS:=120

func fixture(live:int,lifetime:int)->Dictionary:
	var a:=setup(20.0,{});var city=a.survival;city.last_day=365
	var original:Dictionary=city.families.people.values()[0]
	for n in range(30,lifetime):
		var id:="needs-fixture-%06d"%n;var p:Dictionary=original.duplicate(true)
		p.entity_id=id;p.display_name="Fixture "+str(n);p.sex="male" if n%2==0 else "female"
		var age:int=12*365 if n%5==0 else (18*365-1 if n%11==0 else 19*365+n%300)
		p.birth_day=city.last_day-age;p.age_base=age;p.age_origin_day=city.last_day
		city.families.people[id]=p
		var st:=Survival._initial_state()
		if n>=live:st.death_day=0;st.cause="old age"
		city.states[id]=st
	var males:Array=[];var females:Array=[];var i:=0
	for id in city.states:
		var p:Dictionary=city.families.people[id]
		if int(city.states[id].death_day)<0 and city.last_day-int(p.birth_day)>=18*365:
			if p.sex=="male":males.append(id)
			else:females.append(id)
		# Synthetic prior issue timestamps to test counting only, not stock
		# origin or legitimate clinical history. No production mutation.
		if i%3==0:city.thermal.clothing._record({"entity_id":id,"resource":Gear.WINTER,"day":1 if i%2==0 else 0})
		if i%4==0:city.thermal.clothing._record({"entity_id":id,"resource":Gear.SUMMER,"day":365 if i%2==0 else 100})
		i+=1
	for n in mini(males.size(),females.size()):city.families.pairs[females[n]]={"father_id":males[n],"status":"married","married_day":0}
	return a

# Reference roster path with independent future activity checks,
# including stock, enabled, issue count and history-full flags.
func baseline(city)->Dictionary:
	var gear=city.thermal.clothing;var day:int=city.last_day
	var winter:=0;var summer:=0;var adults:=0;var cloaks_due:=0;var outfits_due:=0
	for p in city.living_residents():
		if not p.alive or day-int(p.birth_day)<18*365:continue
		adults+=1
		if gear._active(str(p.entity_id),Gear.WINTER,day):
			winter+=1
			if not gear._active(str(p.entity_id),Gear.WINTER,day+30):cloaks_due+=1
		if gear._active(str(p.entity_id),Gear.SUMMER,day):
			summer+=1
			if not gear._active(str(p.entity_id),Gear.SUMMER,day+30):outfits_due+=1
	return {"enabled":gear.enabled,"adults":adults,"cloaks_due":cloaks_due,"outfits_due":outfits_due,"winter_owned":winter,"summer_owned":summer,"winter_stock":city._stock.available(Gear.WINTER),"summer_stock":city._stock.available(Gear.SUMMER),"issued_today":gear.count_on_day(day),"history_full":gear.history.size()>=Gear.MAX_HISTORY}

func state(a:Dictionary)->String:
	return JSON.stringify([a.survival.snapshot(),a.stock.snapshot(),a.owner.snapshot()],"",true,true).sha256_text()

func ui_witness(panel)->Dictionary:
	return {"summary":panel._summary.text,"labels":panel._labels.map(func(label):return label.text),"buttons":panel.rows.map(func(button):return [button.text,button.disabled,button.custom_minimum_size.y])}

func equal_view(a:Dictionary,label:String,panel_old,panel_new)->void:
	var before:=state(a);var city=a.survival
	var old:=baseline(city);var newer:Dictionary=city.thermal_clothing_view()
	check(old==newer,label+" exact entire published Needs dictionary")
	var view:Dictionary=a.owner.settlement_needs_snapshot();view["thermal_clothing"]=old;panel_old.update_view(view)
	view["thermal_clothing"]=newer;panel_new.update_view(view)
	check(ui_witness(panel_old)==ui_witness(panel_new) and panel_new.clothing_button.custom_minimum_size.y>=48,label+" identical actual Needs labels, controls and touch sizes")
	check(state(a)==before,label+" exact authoritative survival, production and construction snapshot unchanged")

func probe(live:int,lifetime:int)->void:
	var a:=fixture(live,lifetime);var city=a.survival
	check(city.living_count()==live and city.lifetime_resident_count()==lifetime,"Exact labeled workload population and archive scale")
	var old_panel:=Needs.new();root.add_child(old_panel);old_panel.configure(Callable(),func(_enabled):return {"ok":true});old_panel.set_touch_style(48.0,15)
	var new_panel:=Needs.new();root.add_child(new_panel);new_panel.configure(Callable(),func(_enabled):return {"ok":true});new_panel.set_touch_style(48.0,15)
	equal_view(a,"initial",old_panel,new_panel)
	var old_times:Array[int]=[];var new_times:Array[int]=[]
	for n in 5:baseline(city);city.thermal_clothing_view()
	for n in ROUNDS:
		if n%2==0:
			var t:=Time.get_ticks_usec();baseline(city);old_times.append(Time.get_ticks_usec()-t)
			t=Time.get_ticks_usec();city.thermal_clothing_view();new_times.append(Time.get_ticks_usec()-t)
		else:
			var t:=Time.get_ticks_usec();city.thermal_clothing_view();new_times.append(Time.get_ticks_usec()-t)
			t=Time.get_ticks_usec();baseline(city);old_times.append(Time.get_ticks_usec()-t)
	old_times.sort();new_times.sort()
	var expected:Dictionary=baseline(city)
	print("THERMAL_NEEDS_PROJECTION_BENCH ",JSON.stringify({"living":live,"lifetime":lifetime,"relationships":city.families.pairs.size(),"rounds":ROUNDS,"old_median_us":old_times[ROUNDS/2],"new_median_us":new_times[ROUNDS/2],"old_p95_us":old_times[int(ROUNDS*.95)],"new_p95_us":new_times[int(ROUNDS*.95)],"old_intermediate_roster_json_bytes":JSON.stringify(city.living_residents()).to_utf8_buffer().size(),"new_published_summary_json_bytes":JSON.stringify(city.thermal_clothing_view()).to_utf8_buffer().size(),"view_sha256":JSON.stringify(expected,"",true,true).sha256_text(),"state_sha256":state(a),"scope":"host synthetic projection, not physical Android or whole frame timing"}))
	# No day-only count cache: same-day death, actual exact birthday,
	# policy and live stock changes must all refresh the visible view.
	var target:String=city.states.keys()[0];city.states[target].death_day=city.last_day;city.states[target].cause="old age"
	equal_view(a,"same day death",old_panel,new_panel)
	var person:Dictionary=city.families.people[city.states.keys()[1]]
	person.birth_day=city.last_day-18*365+1
	equal_view(a,"same day underage",old_panel,new_panel)
	person.birth_day-=1
	equal_view(a,"exact adulthood boundary",old_panel,new_panel)
	city.thermal.clothing.set_enabled(true,city.last_day)
	check(a.stock.credit_external(Gear.WINTER,1,"fixture:projection-only-stock"),"Labelled finite available stock changes immediately")
	equal_view(a,"same day opt-in and stock",old_panel,new_panel)
	city.last_day+=1
	equal_view(a,"service expiry and advancement",old_panel,new_panel)
	old_panel.free();new_panel.free()

func run()->void:
	catalog=Catalog.new();def_data=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	check(catalog.valid,"Actual stock catalog")
	for scale in [[30,30],[256,256],[256,Survival.Families.MAX_LIFETIME],[30,Survival.Families.MAX_LIFETIME]]:probe(scale[0],scale[1])
	print("THERMAL_NEEDS_PROJECTION_QA checks=",tested," failures=",failed)
	quit(1 if failed else 0)
