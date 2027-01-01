extends SceneTree
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const AliasCatalog=preload("res://game/scripts/city_v1_paid_alias_catalog.gd")
const Reserve=preload("res://game/scripts/city_manual_reserve_depot.gd")
const Glass=preload("res://game/scripts/city_glass_workshop.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Grain=preload("res://game/scripts/city_grain_elevator.gd")
const Segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
const Water=preload("res://game/scripts/city_raw_water_catalog.gd")
const Notice=preload("res://game/scripts/city_public_notice_board.gd")
const Play=preload("res://game/scripts/city_playability.gd")
const ViewSource=preload("res://game/scripts/building_view_source.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfileText=preload("res://game/scripts/asset_profile_panel.gd")
const Exteriors=preload("res://game/scripts/city_exterior_plans.gd")
const FIXTURE="res://tests/fixtures/v1_pre_joint_paid_alias_save.json"
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
	return ok
func _initialize()->void:call_deferred("run")
func _normalize(d:Dictionary)->Dictionary:return JSON.parse_string(JSON.stringify(d,"",true,true))
func _snapshot(session,ecology,view:Dictionary)->Dictionary:
	var d:Dictionary=session.snapshot(ecology);d.view=view.duplicate(true);return _normalize(d)
func _nodes(presenter,pack:String,ids:Array)->bool:
	var exact:Dictionary={}
	for id in ids:
		for role in ["R0","R1","R2"]:exact[id+"_"+role]=true
	return presenter._allowed.get(pack,{})==exact
func run()->void:
	root.size=Vector2i(640,320);root.content_scale_size=Vector2i(640,320)
	for i in 6:await process_frame
	var original_tier:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var w:=World.new();var s:=Session.new();var e:=Ecology.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and s.configure(w) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.ensure_gathering(e),"Actual compact V1 world and owners"):quit(1);return
	var fingerprint:String=s.construction.catalog_fingerprint()
	var old_compact:Dictionary=s.definitions.duplicate(true);old_compact.records.resize(2366);old_compact.compatible_prefix_counts=old_compact.compatible_prefix_counts.filter(func(n):return int(n)<2366)
	var old_compact_sha:String=JSON.stringify(old_compact).sha256_text()
	ck(s.definitions.records.size()==2368 and s.definitions.records.slice(2364,2366).map(func(d):return d.id)==AliasCatalog.IDS and s.definitions.records.slice(2366).map(func(d):return d.id)==["BLD-920002","BLD-920003"] and 2364 in s.definitions.compatible_prefix_counts and 2365 in s.definitions.compatible_prefix_counts and 2366 in s.definitions.compatible_prefix_counts,"Explicit chronological V1 suffix Reserve then Glass, then both paved roads")
	var historical:Dictionary=s.construction._predecessor_definition_ids(AliasCatalog.BASE_SHA)
	ck(historical.size()==2364 and not historical.has(Reserve.ID) and not historical.has(Glass.ID),"Exact old V1 prefix excludes both new paid IDs")
	for id in [Census.ID,Grain.ID,Segmented.ID]:ck(s.construction.definition(id).is_empty(),"Other developer-only alias remains absent "+id)
	ck(not Water.timber_tier() and Play.building(s.construction.definition(Water.TIMBER_ID),s.catalog,s.construction).status==Play.REFERENCE,"Timber shell still reference-only in compact V1")
	var old:Variant=JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not ck(old is Dictionary and old.construction.catalog_fingerprint==AliasCatalog.BASE_SHA,"Genuine actual pre-admission V1 writer snapshot"):quit(1);return
	var restored:Dictionary=s.load_snapshot(old)
	if not ck(not restored.is_empty(),"Old exact V1 save restores under new admitted suffix"):quit(1);return
	e=restored.ecology;var now:=_snapshot(s,e,old.view);var compare:=now.duplicate(true);compare.construction.catalog_fingerprint=AliasCatalog.BASE_SHA
	# A later additive production catalog legitimately writes the current
	# digest; old exact digest membership must still be verified before
	# normalizing only that metadata in the full state comparison.
	ck(s.catalog.accepts_save_digest(str(old.production.catalog_digest)) and now.production.catalog_digest==s.catalog.digest,"Exact old production ancestry accepted; new snapshot binds current digest")
	compare.production.catalog_digest=old.production.catalog_digest
	ck(compare==old and s.living_population()==30,"All prior full owner state preserved, only exact construction and production catalog fingerprints change")
	var counts:={"playable":0,"reference_only":0}
	for d in s.construction.definitions():counts[Play.building(d,s.catalog,s.construction).status]+=1
	ck(counts=={"playable":1098,"reference_only":1268},"Exact compact playable/reference counts: actual paid aliases, custody, education and manual workshops")
	for id in ["PBL-000076","PBL-000086","PBL-000090"]:
		var d:Dictionary=s.construction.definition(id)
		ck(not d.is_empty() and Play.building(d,s.catalog,s.construction).status==Play.PLAYABLE and s.research.gates.has(id),"Existing compact identity now admits exact research-gated custody "+id)
	for id in ["BLD-000131","BLD-000451","BLD-000452","BLD-000453","BLD-000454","BLD-000455","BLD-000456","BLD-000458"]:
		var d:Dictionary=s.construction.definition(id)
		ck(not d.is_empty() and Play.building(d,s.catalog,s.construction).effects==["owned_storage"] and s.research.gates.has(id),"Existing compact wood yard admits only actual researched custody "+id)
	for id in ["BLD-000858","BLD-000859","BLD-000878","BLD-000879","BLD-000888","BLD-000889"]:
		var d:Dictionary=s.construction.definition(id)
		ck(not d.is_empty() and Play.building(d,s.catalog,s.construction).effects==["education"] and s.research.gates.has(id),"Existing compact subject school admits ordinary research-gated grade education only "+id)
	for id in ["BLD-000141","BLD-000142","BLD-000143","BLD-000144","BLD-000267","BLD-005701","BLD-005861","BLD-005916","PBL-000015","PBL-000031","PBL-000175"]:
		var d:Dictionary=s.construction.definition(id)
		ck(not d.is_empty() and Play.building(d,s.catalog,s.construction).effects==["manual_recipe"] and s.research.gates.has(id),"Existing compact workshop admits only real manual recipe "+id)
	var tailor:Dictionary=s.construction.definition("PBL-000088")
	ck(not tailor.is_empty() and Play.building(tailor,s.catalog,s.construction).effects==["manual_recipe"] and s.research.gates.has("PBL-000088"),"Existing compact tailor identity admits only the real research-gated manual recipe effect")
	for plan in [[Reserve.ID,Reserve.VISUAL,Reserve.GATE,Reserve.PACK,Reserve.PACK_BYTES,Reserve.PACK_SHA256,1986],[Glass.ID,Glass.VISUAL,Glass.GATE,Glass.PACK,Glass.PACK_BYTES,Glass.PACK_SHA256,193]]:
		var id:String=plan[0];var visual:String=plan[1]
		ck(s.construction.definition(id).era=="Industrial" and s.construction.research_family(id)==plan[2] and Play.building(s.construction.definition(visual),s.catalog,s.construction).status==Play.REFERENCE,"Actual Industrial gate and unchanged original reference "+id)
		var path:String="res://game/building_assets/"+str(plan[3])
		ck(FileAccess.get_file_as_bytes(path).size()==int(plan[4]) and FileAccess.get_sha256(path)==plan[5],"Existing byte-identical compact V1 pack "+str(plan[3]))
		var card:=Art.v1_picture(id) as AtlasTexture;var exact:=Art.exterior(Exteriors.cell(visual)) as AtlasTexture;var normal:=Art.picture(id) as AtlasTexture
		ck(Exteriors.cell(visual)==plan[6] and card!=null and exact!=null and normal!=null and card.atlas.resource_path==exact.atlas.resource_path and normal.atlas.resource_path==exact.atlas.resource_path and card.region==exact.region and normal.region==exact.region and Art.developer_authored_picture(id)==null,"Exact already-staged gallery card, no new developer WebP "+id)
	var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	for pair in [[Reserve.VISUAL,Reserve.ID],[Glass.VISUAL,Glass.ID]]:
		var old_profile:Dictionary=profiles.inspect(pair[0])
		ck(old_profile.gameplay_connection.kind=="reference" and old_profile.related_blueprint_id==pair[1] and old_profile.related_blueprint_scope=="current_city" and ProfileText.profile_text(old_profile).contains("this city's content tier"),"Existing historical reference links to exact compact paid blueprint "+pair[1])
	var camp:Array=s.camp.point
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk:=Desk.new();parent.add_child(desk);ck(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Actual compact build desk")
	var menu:=Menu.new();menu.configure(parent,desk);desk.catalog=menu
	ck(menu.set_v1_mode(true),"Actual compact card roster");menu.open();await process_frame
	ck(menu.entries.size()==47 and not menu.entries.any(func(d):return d.id in AliasCatalog.IDS),"No additional starter plans")
	menu.all_plans.button_pressed=true;menu._refresh_access(true)
	for pair in [[Reserve.VISUAL,Reserve.ID],[Glass.VISUAL,Glass.ID]]:
		menu.search.text=pair[0];menu._populate();await process_frame
		var hits:Array=menu.matches.map(func(d):return d.id)
		ck(pair[0] in hits and pair[1] in hits and menu.locked.has(pair[1]),"Exact historical search retains paid alias's normal Industrial research lock")
	parent.queue_free();await process_frame
	var source:=ViewSource.new();ck(source.configure(w,s.construction),"Actual compact view source")
	var presenter:=Presenter.new();root.add_child(presenter)
	if not ck(presenter.bind_source(source),"Actual compact presenter admits exact owner definitions"):quit(1);return
	ck(_nodes(presenter,Reserve.PACK,[Notice.ID,Reserve.VISUAL]),"Only exact six shared notice/reserve nodes")
	print("V1_SHARED_GLASS_ALLOWLIST ",presenter._allowed.get(Glass.PACK,{}))
	ck(_nodes(presenter,Glass.PACK,["PBL-000135","PBL-000148","PBL-000151","PBL-000155","PBL-000157",Glass.VISUAL]),"Only exact eighteen shared utility/trade/glass nodes")
	for plan in [[Reserve.ID,Reserve.PACK,Reserve.VISUAL,Reserve.TRIANGLES],[Glass.ID,Glass.PACK,Glass.VISUAL,Glass.TRIANGLES]]:
		var preview:Mesh=null;var until:=Time.get_ticks_msec()+15000
		while Time.get_ticks_msec()<until and preview==null:
			preview=presenter.preview_mesh(plan[0]);await process_frame
		ck(preview!=null and preview.get_faces().size()/3==plan[3].R0,"Actual imported R0 placement preview "+plan[0])
		for role in plan[3]:
			var mesh:Mesh=presenter._cache.get(plan[1],{}).get(plan[2]+"_"+role)
			ck(mesh!=null and mesh.get_faces().size()/3==plan[3][role],"Exact approved imported role "+str(plan[0])+" "+role)
	presenter.queue_free();await process_frame
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	var dev:=Session.new()
	if not ck(dev.configure(w) and dev.ensure_gathering(e),"Actual developer reader"):quit(1);return
	var allowed:Dictionary=dev.construction._predecessor_definition_ids(fingerprint)
	ck(allowed.size()==2368 and allowed.has("BLD-920002") and allowed.has("BLD-920003") and allowed.has(Reserve.ID) and allowed.has(Glass.ID) and not allowed.has(Census.ID) and not allowed.has(Grain.ID) and not allowed.has(Segmented.ID),"Exact reconstructed compact alternate excludes all developer-only alias IDs")
	var old_allowed:Dictionary=dev.construction._predecessor_definition_ids(old_compact_sha)
	ck(old_allowed.size()==2366 and old_allowed.has(Reserve.ID) and old_allowed.has(Glass.ID) and not old_allowed.has("BLD-920002") and not old_allowed.has("BLD-920003"),"Actual old compact alternate fingerprint still admits exactly its historical IDs")
	ck(dev.construction._predecessor_definition_ids("0".repeat(64)).is_empty(),"Arbitrary alternate fingerprint rejected")
	var migrated:=dev.load_snapshot(now)
	if not ck(not migrated.is_empty(),"Actual current compact writer loads in developer"):quit(1);return
	var dnow:=_snapshot(dev,migrated.ecology,now.view);dnow.construction.catalog_fingerprint=fingerprint
	ck(dnow==now,"Cross-tier full prior owner state exact except catalog fingerprint")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	ck(s.load_snapshot(_snapshot(dev,migrated.ecology,now.view)).is_empty(),"Unknown larger developer save fingerprint not silently admitted by compact reader")
	ProjectSettings.set_setting("application/config/v1_content_tier",original_tier)
	s.close_site_clearance();dev.close_site_clearance()
	print("V1_PAID_ALIAS_ADMISSION_QA checks=",checks," failures=",failures," base=2364 active=2368 fingerprint=",fingerprint)
	quit(int(failures>0))
