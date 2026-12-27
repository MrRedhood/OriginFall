extends "res://game/tests/verify_stone_age_bootstrap.gd"
const SEED=1234567
func run()->void:
	var w=World.new();ck(w.new_world(SEED),"Actual generated legacy geography")
	var p=Plants.new(w.world_seed);var e=Ecology.new();ck(e.initialize(w,p),"Actual old ecology")
	var s=Session.new();ck(s.configure(w) and s.ensure_gathering(e),"Actual old session")
	var oak:Dictionary={}
	var view=w.render_snapshot();view.set_anchor(-0.79519478035817,-2.62951306029604)
	for z in range(-1,2):
		for x in range(-1,2):
			for item in view.natural_instances(Vector2i(x,z),180):
				if item.asset=="PLT-000026":oak=item;break
			if not oak.is_empty():break
		if not oak.is_empty():break
	ck(not oak.is_empty() and e.register_plant(oak,true),"Actual old oak candidate")
	if oak.is_empty():quit(1);return
	var branch:Dictionary=s.loose._branch_definition(oak.id,"oak_branch",e.plant_locations)
	ck(s.gather_loose(branch.id,oak.lat,oak.lon,0).ok and s.production.available("oak_branch")>=4,"Actual old finite branches")
	ck(s.gather_plant(e,oak,"wood",oak.lat,oak.lon).ok and s.production.available("oak_log")>=10,"Actual old finite logs")
	harvest_rivers(w,s)
	ck(s.production.available("river_pebble")>=3,"Actual legacy river source")
	var yard:=vacant(w,s,oak,"BLD-000133",0)
	ck(not yard.is_empty(),"Actual old site retains legacy placement")
	if yard.is_empty():quit(1);return
	var result:Dictionary=s.command({"api":1,"action":"place","definition_id":"BLD-000133","lat":yard.lat,"lon":yard.lon,"accept_conditional":true},0)
	ck(result.ok,"Actual old yard planned")
	if not result.ok:quit(1);return
	var id:String=result.instance.id
	ck(s.command({"api":1,"action":"set_crew","instance_id":id,"workers":2},0).ok,"Old finite manual crew")
	day_to(e,s,6)
	ck(s.construction.is_operational(id),"Actual old yard completed")
	var job:Dictionary=s.command({"api":1,"action":"start_recipe","instance_id":id,"recipe_id":"split_oak_log","workers":2},6)
	ck(job.ok,"Old active production reservation")
	var snapshot:Dictionary=s.snapshot(e)
	ck(snapshot.schema==4 and snapshot.ecology.version==1 and not snapshot.has("flora_revision"),"Exact old save schema")
	var path:="user://legacy_flora_fixture.json"
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(path+".prev"):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+".prev"))
	ck(s.save(e,path,{"lat":yard.lat,"lon":yard.lon,"zoom":80.0}),"Old implementation commits progressed generation")
	print("LEGACY_GENERATED_FIXTURE checks=",checks," failures=",failures," source=",oak.id," yard=",id," job=",job.get("job_id","")," day=",s.construction.current_day()," stock=",s.production.inventory_snapshot()," path=",ProjectSettings.globalize_path(path)," hash=",FileAccess.get_sha256(path))
	s.close_site_clearance();quit(1 if failures else 0)
