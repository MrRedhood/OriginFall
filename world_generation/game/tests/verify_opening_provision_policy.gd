extends SceneTree
## Actual independent V2 opening credit, daily finite survival and exact
## restore. Historical shapes are validated against real legacy stock receipts.
const V=preload("res://game/scripts/virtual_world.gd")
const Coords=preload("res://game/scripts/virtual_world_coordinates.gd")
const Regions=preload("res://game/scripts/virtual_region_state.gd")
const World=preload("res://planet_world.gd")
const Starts=preload("res://game/scripts/virtual_start_presets.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const Stock=preload("res://production_engine.gd")
const SEED:=20270101
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",label)
func same(a,b)->bool:return JSON.stringify(a,"",true,true)==JSON.stringify(b,"",true,true)
func same_camp(w,a:Dictionary,b:Dictionary)->bool:
	# JSON normalizes binary floating-point coordinates. Compare exact
	# schema/identity/policy/people and verify the same canonical position
	# within sub-micrometre tolerance, like the historical save migration QA.
	var ap:Array=w.global_meters(float(a.lat),float(a.lon))
	var bp:Array=w.global_meters(float(b.lat),float(b.lon))
	if absf(float(ap[0])-float(bp[0]))>0.000001 or absf(float(ap[1])-float(bp[1]))>0.000001:return false
	if Coords.region(ap[0],ap[1],w.side_length_m)!=Coords.region(bp[0],bp[1],w.side_length_m):return false
	var x:=a.duplicate(true);var y:=b.duplicate(true)
	x.erase("lat");x.erase("lon");y.erase("lat");y.erase("lon")
	return same(x,y)

func opening(w,point:Array,difficulty:String)->Dictionary:
	var s:=Session.new();var e:=Ecology.new()
	if not s.configure(w) or not e.initialize(w,Plants.new(w.world_seed)) or not s.ensure_gathering(e) or not s.found_camp(point[0],point[1],difficulty):return {}
	return {"session":s,"ecology":e}
func checkpoint(w,s,e)->Dictionary:
	var data:Dictionary=s.snapshot(e);var point:Array=s.camp.point;var m:Array=w.global_meters(point[0],point[1])
	var region:=Coords.region(m[0],m[1],w.side_length_m)
	var ledger:=Regions.new();ledger.configure(w.world_seed,int(w.side_length_m)/Coords.REGION_M)
	ledger.register_region(region,s.survival.living_count());ledger.claim_active(region);ledger.advance_to(s.construction.current_day())
	data.view={"lat":point[0],"lon":point[1],"zoom":38.0,"render_window_km":12,"virtual_position":Coords.from_meters(m[0],m[1],w.side_length_m),"virtual_region_state":ledger.snapshot()}
	return data
func day_to(e,s,target:int)->bool:
	while int(e.tick)/e.DAY_TICKS<target:
		var day:int=int(e.tick)/e.DAY_TICKS+1;var loops:=0
		while int(e.tick)/e.DAY_TICKS<day and loops<2000:e.advance_days(day,128);loops+=1
		if loops>=2000:return false
		loops=0
		while not s.synchronized(day) and loops<2000:
			var r:Dictionary=s.advance(day,48)
			if not r.ok:printerr(r);return false
			loops+=1
		if loops>=2000:return false
	return true
func compatible_legacy(w,data:Dictionary,profile:String)->void:
	# Construct exact old day-zero receipt shape through actual former
	# stock-credit contract. This is a compatibility witness; the separate
	# historical migration suite uses authentic committed old save files.
	var s:=Session.new();ck(s.configure(w),"Fresh owner for legacy "+profile)
	var raw:=data.duplicate(true)
	var old:=Camp.new();old.populate(data.camp.lat,data.camp.lon,profile,Camp.OPENING_POLICY_LEGACY)
	var stock:=Stock.new(s.catalog);var old_supplies:=Camp.opening_supplies(profile,Camp.OPENING_POLICY_LEGACY)
	for id in old_supplies:ck(stock.credit_external(id,old_supplies[id],"camp:"+id),"Actual legacy credit "+profile+" "+id)
	raw.camp=old.snapshot();raw.production=stock.snapshot()
	var restored:Dictionary=s.load_snapshot(JSON.parse_string(JSON.stringify(raw,"",true,true)))
	ck(not restored.is_empty(),"Exact historical camp schema "+str(old.snapshot().version)+" restores against old receipts")
	if restored.is_empty():return
	ck(s.camp.opening_policy==Camp.OPENING_POLICY_LEGACY and same_camp(w,s.camp.snapshot(),raw.camp) and same(s.production.snapshot(),raw.production),"Legacy shape and all old receipt quantities unchanged; no automatic top-up")
	var path:="user://qa_opening_legacy_"+profile+".json"
	ck(not FileAccess.file_exists(path) and s.save(restored.ecology,path,raw.view),"Legacy camp saves through current writer with unchanged provisioning")
	var peer:=Session.new();ck(peer.configure(w),"Actual new legacy-file restore owner")
	var file:Dictionary=peer.restore_file(path)
	ck(not file.is_empty() and same_camp(w,peer.camp.snapshot(),raw.camp) and same(peer.production.snapshot(),raw.production),"Legacy file reload no extra food/water")
	var forge:=raw.duplicate(true);forge.camp.version=3;forge.camp.difficulty=profile;forge.camp.opening_policy=Camp.OPENING_POLICY_CURRENT
	ck(peer.load_snapshot(forge).is_empty() and same(peer.production.snapshot(),raw.production),"Legacy stock cannot be misrepresented as current policy")
	peer.close_site_clearance();s.close_site_clearance()
func run()->void:
	var w:=V.new();ck(w.configure_virtual(SEED,Coords.SIDE_M,7,World.FLORA_INDUSTRIAL_FIELDS,"mild"),"Actual seeded 1,500km current V2 world")
	var point:Array=Starts.point(w)
	ck(point.size()==2 and Camp.site(w,point[0],point[1]).is_empty(),"Actual mild suggested camp site")
	if point.size()!=2:quit(1);return
	var expected:Dictionary={"easy":1800,"normal":900,"hard":450,"extreme":210}
	for profile in expected:
		var stock:=Camp.opening_supplies(profile)
		var legacy:=Camp.opening_supplies(profile,Camp.OPENING_POLICY_LEGACY)
		ck(stock.hazelnut==expected[profile] and stock.rainwater==expected[profile],"Exact current ration quantity "+profile)
		ck(stock.keys()==legacy.keys() and stock.keys().all(func(id):return id in ["hazelnut","rainwater"] or stock[id]==legacy[id]),"Only two finite provision quantities change "+profile)
	var normal:=opening(w,point,"normal");ck(not normal.is_empty(),"Actual new Standard full session")
	if normal.is_empty():quit(1);return
	var s=normal.session;var e=normal.ecology
	var day0:=checkpoint(w,s,e)
	ck(day0.camp.version==3 and day0.camp.opening_policy==Camp.OPENING_POLICY_CURRENT and day0.camp.difficulty=="normal" and s.survival.living_count()==30,"Policy-pinned actual Standard camp and 30 living founders")
	ck(day0.production.external.size()==7 and day0.production.external["camp:hazelnut"].quantity==900 and day0.production.external["camp:rainwater"].quantity==900 and s.production.audit().valid,"Exactly one finite credit per resource, conserved")
	compatible_legacy(w,day0,"normal")
	compatible_legacy(w,day0,"hard")
	var forged:=day0.duplicate(true)
	forged.camp.version=1;forged.camp.erase("opening_policy");forged.camp.erase("difficulty")
	ck(s.load_snapshot(forged).is_empty() and same(s.production.snapshot(),day0.production),"Current credit cannot be forged into old schema")
	forged=day0.duplicate(true);forged.camp.difficulty="easy"
	ck(s.load_snapshot(forged).is_empty() and same(s.production.snapshot(),day0.production),"Current credit cannot be forged into other difficulty")
	ck(not s.found_camp(point[0],point[1],"normal") and same(s.production.snapshot(),day0.production),"No repeat founding grant")
	ck(day_to(e,s,10),"Actual 10 ecology/workshop daily ration ticks")
	ck(s.survival.living_count()==30 and s.survival.last_summary.food_missing==0 and s.survival.last_summary.water_missing==0,"All 30 original residents retain food and water through day 10")
	ck(s.production.available("hazelnut")==600 and s.production.available("rainwater")==600 and s.survival.total_food==300 and s.survival.total_water==300 and s.production.audit().valid,"Exactly 300 food and water consumed; 600 finite remainder")
	var saved:=checkpoint(w,s,e);var target:="user://qa_opening_current_checked.json"
	ck(not FileAccess.file_exists(target) and s.save(e,target,saved.view),"Current expanded ration save")
	var peer:=Session.new();ck(peer.configure(w),"Actual fresh current owner")
	var loaded:Dictionary=peer.restore_file(target)
	ck(not loaded.is_empty() and peer.camp.opening_policy==Camp.OPENING_POLICY_CURRENT and peer.survival.living_count()==30 and same(peer.production.snapshot(),saved.production),"Current save restores exact remainder; no top-up")
	var full_horizon:=not loaded.is_empty()
	if full_horizon:
		for day in range(11,31):
			if not day_to(loaded.ecology,peer,day) or peer.survival.last_summary.food_missing!=0 or peer.survival.last_summary.water_missing!=0:
				full_horizon=false;break
	ck(full_horizon and peer.survival.living_count()==30 and peer.survival.total_food==900 and peer.survival.total_water==900 and peer.production.available("hazelnut")==0 and peer.production.available("rainwater")==0 and peer.production.audit().valid,"Actual resumed Standard consumes exact finite 900/900 over 30 days, with no missed ration and 30 living founders")
	s.close_site_clearance();peer.close_site_clearance()
	var extreme:=opening(w,point,"extreme");ck(not extreme.is_empty(),"Actual new Extreme full session")
	if extreme.is_empty():quit(1);return
	s=extreme.session;e=extreme.ecology
	ck(day_to(e,s,7),"Actual seven finite Extreme daily ration ticks")
	ck(s.survival.living_count()==30 and s.production.available("hazelnut")==0 and s.production.available("rainwater")==0 and s.survival.total_food==210 and s.survival.total_water==210,"Extreme stock completely depleted through seven fair days")
	ck(day_to(e,s,8) and s.survival.last_summary.food_missing==30 and s.survival.last_summary.water_missing==30,"Real day-eight shortages still occur; no free infinite rations")
	ck(s.production.audit().valid and s.production.snapshot().external.size()==7,"No hidden stock credits after depletion")
	s.close_site_clearance()
	print("OPENING_PROVISION_POLICY_QA checks=",checks," failures=",failures," tier=",ProjectSettings.get_setting("application/config/v1_content_tier","legacy")," standard_consumed=",900," extreme_consumed=",210)
	quit(0 if failures==0 else 1)
