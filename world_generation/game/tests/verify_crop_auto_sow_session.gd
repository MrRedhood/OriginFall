extends "res://game/tests/verify_city_regional_session.gd"
## Ordinary historical Session, earned research, actual finite wilderness
## collection, real field construction, named voluntary farmer planning.
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Seeds=preload("res://game/scripts/wild_seed_sites.gd")
const Calendar=preload("res://game/scripts/settlement_calendar.gd")
const FIELD="PBL-000115"
const SAVE="user://qa_auto_sow_session.json"

func _seed_site()->Dictionary:
	for z in range(50):
		for x in range(50):
			var pt:Array=world.from_global_meters(15016.0+x*29984+32*(z%7),15016.0+z*29984+32*(x%5))
			var id:=Seeds.cell_id(world,pt[0],pt[1])
			if id.is_empty():continue
			var row:=Seeds.definition(world,id)
			if row.is_empty() or int(row.capacity)<2 or not Farm.crop_supported_at_revision(str(row.resource_id),world.flora_revision()):continue
			var crop:Dictionary=Farm.CROPS[row.resource_id]
			if crop.kind!="general" or not Calendar.season_slot(_day()) in crop.sow or not str(crop.get("required_research","")).is_empty():continue
			if Seeds.accessible(world,row.lat,row.lon,_day()):return row
	return {}

func _field_site(crop_id:String)->Array:
	var crop:Dictionary=Farm.CROPS[crop_id]
	for z in range(101000,1401000,100000):
		for x in range(100000,1400000,100000):
			for dx in [0,64,128,256]:
				var point:Array=world.from_global_meters(x+dx,z)
				var base:Dictionary=world.sample_base(point[0],point[1],0)
				if base.water!="none" or float(world.sample(point[0],point[1],180).soil_fertility)<.2:continue
				var suitable:=true
				for day in range(_day()+2,_day()+12):
					var weather:Dictionary=world.environment.climate(world,point[0],point[1],day+180,base)
					if float(weather.temperature_c)<float(crop.min) or float(weather.temperature_c)>float(crop.max) or float(weather.humidity)<float(crop.moisture) or weather.storm or weather.freeze or weather.drought or Calendar.season_slot(day) not in crop.sow:
						suitable=false;break
				if not suitable:continue
				var assessed:Dictionary=session.construction.assess(FIELD,point[0],point[1],_day(),session.current_techs(),session.current_era(),0,"standard",1,1)
				if assessed.ok:return [assessed.lat,assessed.lon]
	return []

func run()->void:
	for ext in ["",".prev",".tmp",".prev.tmp"]:
		if FileAccess.file_exists(SAVE+ext):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+ext))
	var source:=FIXTURES+"schema1_research.json";var read:=Session._read_verified_payload(source)
	if not _require(read.code=="payload" and FileAccess.get_sha256(source)==HASHES.schema1_research,"Authentic historical ordinary fixture"):quit(1);return
	world=create_world(read.data);session=Session.new()
	if not _require(session.configure(world),"Ordinary independent Session"):quit(1);return
	var loaded:Dictionary=session.restore_file(source)
	if not _require(not loaded.is_empty() and session.careers!=null and session.survival.living_count()==30,"Actual named citizen owner and earned research"):quit(1);return
	ecology=loaded.ecology;view=loaded.view;session.set_site_async_generation(false)
	var gate:String=session.research.gates[FIELD]
	if not _require(session.command({"api":1,"action":"research_unlock","research_id":gate},_day()).ok,"Spend actual saved school points on farm gate"):quit(1);return
	if not _require(_materials(),"Finite natural construction supplies and survival rations"):quit(1);return
	var seed:=_seed_site()
	if not _require(not seed.is_empty(),"Actual finite wild seed cache, suitable summer crop"):quit(1);return
	var crop_id:String=seed.resource_id;var point:=_field_site(crop_id)
	if not _require(not point.is_empty(),"Actual suitable surveyed 1×1 crop field"):quit(1);return
	var placed:Dictionary=session.command({"api":1,"action":"place","definition_id":FIELD,"lat":point[0],"lon":point[1],"plot_width":1,"plot_depth":1,"accept_conditional":true},_day())
	if not _require(placed.ok,"Actual public field placement "+str(placed)):quit(1);return
	var field:String=placed.instance.id
	check(session.command({"api":1,"action":"set_crew","instance_id":field,"workers":4},_day()).ok,"Actual field construction crew")
	for i in 8:
		if session.construction.is_operational(field):break
		if not _next():quit(1);return
	if not _require(session.construction.is_operational(field),"Actual completed field"):quit(1);return
	var gathered:Dictionary=session.gather_loose(seed.id,seed.lat,seed.lon,_day())
	if not _require(gathered.ok and session.production.available(crop_id)>=2,"Actual finite gathered crop seed stock"):quit(1);return
	var opening:int=session.production.available(crop_id);var day:int=_day()
	var rule:Dictionary={"api":1,"action":"farm_auto_sow","instance_id":field,"enabled":true,"crop_id":crop_id,"retain_units":opening-1}
	var invalid:=rule.duplicate(true);invalid.retain_units=1.5
	check(not session.command(invalid,day).ok and not session.command(rule,day+1).ok,"Public rejects unsafe policy and stale date")
	if not _require(session.command(rule,day).ok and session.farms.auto_sow.has(field) and session.farms.rows.is_empty() and session.production.available(crop_id)==opening,"Actual opt-in no instant seed debit"):quit(1);return
	check(session.command({"api":1,"action":"farm_auto_harvest","instance_id":field,"enabled":true},day).ok,"Independent auto-harvest permission")
	if not _require(session.save(ecology,SAVE,view),"Real checksummed save with new field policy"):quit(1);return
	var peer=Session.new();peer.configure(world);var peer_loaded:Dictionary=peer.restore_file(SAVE)
	if not _require(not peer_loaded.is_empty() and peer.farms.snapshot()==session.farms.snapshot(),"Actual whole-session combined policy restore"):quit(1);return
	for i in 8:
		if not session.farms.rows.is_empty():break
		if not _next() or not advance(peer,peer_loaded.ecology,_day(),1):quit(1);return
	if not _require(session.farms.rows.size()==1,"Actual completed suitable day with spare willing farmer"):quit(1);return
	var id:String=session.farms.active[field];var cycle:Dictionary=session.farms.rows[id];day=_day()
	check(int(cycle.ordered_day)==day and int(cycle.sow_work)==0 and session.careers.farm_capacity(day)>session.farms.crew_spent_today,"Actual named capacity and no same-day work")
	check(session.production.available(crop_id)==opening-1 and session.production.reservation(session.farms._seed_receipt(id)).requirements=={crop_id:1},"Actual one seed committed and protected remainder")
	var own:Dictionary=session.snapshot(ecology);var other:Dictionary=peer.snapshot(peer_loaded.ecology)
	check(equal_value(own.farms,other.farms) and equal_value(own.production,other.production),"Exact policy and seed escrow after budget128/1 continuation")
	# Real public alternate crop policy on the already pending primary
	# order. It must not switch until a genuine completed harvest.
	var alternate:=""
	for candidate in Farm.CROPS:
		if candidate!=crop_id and Farm.crop_supported_at_revision(candidate,world.flora_revision()) and Farm.CROPS[candidate].kind=="general" and str(Farm.CROPS[candidate].get("required_research","")).is_empty():
			alternate=candidate;break
	var rotation:Dictionary=rule.duplicate(true);rotation["alternate_crop_id"]=alternate
	check(not alternate.is_empty() and session.command(rotation,day).ok and peer.command(rotation,day).ok,"Actual compatible public rotation enabled on pending primary")
	check(session.farms.snapshot().schema==Farm.ROTATION_SCHEMA and session.farms._next_crop(field,session.farms.auto_sow[field])==crop_id and session.farms.rows.size()==1,"No prior genuine harvest means primary remains next and no new cycle")
	check(session.save(ecology,SAVE,view),"Actual checksummed rotation save")
	var rotation_peer=Session.new();rotation_peer.configure(world)
	var rotation_loaded:Dictionary=rotation_peer.restore_file(SAVE)
	if not _require(not rotation_loaded.is_empty() and rotation_peer.farms.snapshot()==session.farms.snapshot(),"Actual ordinary saved rotation policy and queued seed restore"):quit(1);return
	var off:Dictionary={"api":1,"action":"farm_auto_sow","instance_id":field,"enabled":false}
	check(session.command(off,day).ok and peer.command(off,day).ok and session.farms.active.has(field) and session.farms.snapshot().schema==Farm.AUTO_HARVEST_SCHEMA,"Stop preserves pending ordinary crop")
	for i in 5:
		if int(session.farms.rows[id].sown_day)>=0:break
		if not _next() or not advance(peer,peer_loaded.ecology,_day(),1):quit(1);return
	var planted:int=int(session.farms.rows[id].sown_day)
	check(planted>day and session.farms.rows[id].sow_work==1 and session.farms.crew_spent_today>0 and session.production.audit().valid,"Actual later named farmer plants once with valid resource ledger")
	check(session.survival.living_count()==30 and equal_value(session.snapshot(ecology).farms,peer.snapshot(peer_loaded.ecology).farms),"All actual citizens alive and deterministic planted state")
	print("CROP_AUTO_SOW_SESSION_QA checks=",checks," failures=",failures," crop=",crop_id," ordered=",day," planted=",planted," retained=",session.production.available(crop_id)," farm_sha=",JSON.stringify(session.farms.snapshot(),"",true,true).sha256_text())
	quit(1 if failures else 0)
