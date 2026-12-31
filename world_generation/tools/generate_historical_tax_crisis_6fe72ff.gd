extends "res://game/tests/verify_city_crisis.gd"
## Historical fixture writer only. Run against an isolated read-only export
## of exact commit 6fe72ff, where the actual old tax owner still existed,
## not the current trade-only runtime. No alternate runtime owner is included.
## Output path is user://historical_tax_crisis_6fe72ff.json.
const Journal=preload("res://game/scripts/settlement_event_journal.gd")
func run()->void:
	def_data=Facilities.expand(JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json")));catalog=Catalog.new()
	var a:=setup(20.0,{"hazelnut":4000,"spring_water":4000})
	var careers:=Careers.new(a.world,a.owner);var safety:=Safety.new(a.world,a.stock,a.owner,a.camp);var money:=Money.new(a.world,a.owner)
	if not money.initialize(a.survival) or not money.sync_currency(["research.currency_cloth"],a.survival,0) or not money.set_tax_rate(80,0):quit(2);return
	var peak:=0;var first:=-1;var shifts:=0
	for day in range(1,29):
		if not advance(a.owner,day,256,true):quit(3);return
		if not safety.advance_day(day,a.survival,[],"Stone Age",0,careers).ok or not careers.advance_day(day,a.survival,null,safety).ok or not money.advance_day(day,a.survival,careers,safety).ok:quit(4);return
		var payers:Array=money.taxed_ids(day);shifts+=payers.size()
		if not a.survival.advance_day(day,80,{},[],payers).ok:quit(5);return
		var n:int=a.survival.crisis_view().tax_strikers;peak=maxi(peak,n)
		if n>0 and first<0:first=day
	var j=Journal.new();j.observe_calendar(28,30,"");j.observe_tax_pressure(28,true,80,a.survival.mean_wellbeing())
	if not j.is_tax_pending() or peak<=0 or not money.audit().valid or not a.survival.validate_tax_history(money):quit(6);return
	var fingerprint={"writer_commit":"6fe72ff","seed":a.world.world_seed,"day":28,"peak":peak,"first_strike":first,"tax_shifts":shifts,"strikers":a.survival.crisis_view().tax_strikers,"wellbeing":a.survival.mean_wellbeing(),"stock":a.stock.snapshot(),"construction":a.owner.snapshot(),"survival":a.survival.snapshot(),"careers":careers.snapshot(),"safety":safety.snapshot(),"money":money.snapshot(),"audit":money.audit(),"journal":j.snapshot()}
	var f:=FileAccess.open("user://historical_tax_crisis_6fe72ff.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(fingerprint,"",true,true)+"\n");f.close()
	print("HISTORICAL_TAX_CRISIS_WRITER day28 strikers=",fingerprint.strikers," peak=",peak," first=",first," paid_shifts=",shifts," audit=",money.audit())
	quit(0)
