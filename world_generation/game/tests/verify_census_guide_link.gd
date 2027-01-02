extends SceneTree
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Desk=preload("res://game/scripts/construction_panel.gd")
const ProfileText=preload("res://game/scripts/asset_profile_panel.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const World=preload("res://game/scripts/virtual_world.gd")
const Census=preload("res://game/scripts/city_census_office.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
	return ok
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(640,320)
	root.content_scale_size=Vector2i(640,320)
	Input.use_accumulated_input=false
	await process_frame
	if not ck(Census.enabled(),"Developer content scope"):quit(1);return
	var w:=World.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230) and s.configure(w),"Actual current V2 owner"):quit(1);return
	var pos:Array=w.from_global_meters(750050,750050)
	var profiles:=Profiles.new(s.catalog)
	var static_profile:Dictionary=profiles.definition(Census.VISUAL)
	ck(not static_profile.is_empty() and not profiles.inspect(Census.VISUAL).has("related_blueprint_id"),"Unbound original static profile has no shortcut")
	var guide:=Guide.new();root.add_child(guide)
	guide.asset_catalog=profiles;guide.bind(s.catalog);guide.set_mobile_touch_style(64,14)
	guide.position=Vector2.ZERO;guide.size=root.get_visible_rect().size
	profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	guide.bind_workshop(s.construction,s.production,func():return s.context(pos[0],pos[1]))
	var before:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
	var p:=profiles.inspect(Census.VISUAL)
	ck(p.get("related_blueprint_id","")==Census.ID and p.construction_reference_only and p.gameplay_connection.kind=="reference","Original exact visual remains reference-only; metadata points to distinct admitted plan")
	ck(profiles.definition(Census.VISUAL)==static_profile and p.construction_requirements.site_width_m==10 and p.construction_requirements.site_depth_m==8,"Unchanged original profile and historical estimate")
	ck(profiles.related_blueprint_id("BLD-000891",s.construction).is_empty() and profiles.inspect("BLD-000891").gameplay_connection.kind=="build","Activated knowledge archive owns a direct blueprint, not an inferred related plan")
	ck(ProfileText.profile_text(p).contains("Related paid blueprint") and ProfileText.profile_text(p).contains("reference estimate — no placement"),"Truthful profile text displays both historical reference and separate alias")
	if not ck(guide.open_asset_reference(Census.VISUAL) and guide.selected_id==Census.VISUAL and guide._asset_build_button.visible and guide._asset_build_button.text=="Review related blueprint" and guide.detail.text.contains(p.related_blueprint_name) and not guide.detail.text.contains(Census.ID),"Actual guide has exact related review affordance"):quit(1);return
	await process_frame
	guide.browser_scroll.ensure_control_visible(guide._asset_build_button)
	await process_frame
	ck((Geo.point(guide._asset_build_button,guide._asset_build_button.size)-Geo.point(guide._asset_build_button,Vector2.ZERO)).y>=48 and guide.wants_fullscreen_guide(320),"Compact full-window asset guide uses a 48px review touch target")
	var desk:=Desk.new();root.add_child(desk)
	if not ck(desk.bind(s.construction,s.production,func():return s.context(pos[0],pos[1])),"Actual read-only construction review owner"):quit(1);return
	desk.hide()
	ck(not desk.select_building_definition(Census.VISUAL),"Historical reference cannot directly enter paid site review")
	var requests:Array[String]=[]
	guide.asset_build_requested.connect(func(id:String):
		requests.append(id)
		if desk.select_building_definition(id):desk.show())
	guide.browser_scroll.ensure_control_visible(guide._asset_build_button)
	await process_frame
	var point:=Geo.point(guide._asset_build_button,guide._asset_build_button.size*.5)
	ck(Rect2(Vector2.ZERO,Vector2(root.size)).has_point(point),"Related blueprint is physically reachable in compact 640×320 viewport")
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
		root.push_input(event,false);await process_frame
	ck(requests==[Census.ID] and desk.visible and desk._current_def==Census.ID and desk._place.disabled,"Review opens exact larger alias even while research/era locked; no placement")
	ck(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==before,"Navigation changes no owner/stock/research state")
	desk.hide()
	ck(guide.open_asset_reference("BLD-000891") and guide._asset_build_button.visible and guide._asset_build_button.text=="Review blueprint","Actually activated knowledge archive now opens its own paid review")
	ck(profiles.inspect("BLD-003971").gameplay_connection.kind=="reference" and guide.open_asset_reference("BLD-003971") and not guide._asset_build_button.visible,"Exact unrelated still-reference design has no build action")
	guide._asset_build_button.pressed.emit()
	ck(requests==[Census.ID],"Hidden unrelated reference cannot emit build request")
	ck(guide.open_asset_reference(Census.VISUAL),"Return to original visual")
	# Change content tier first, before binding the new actual compact owner:
	# even if its UI button is still visible, revalidation prevents a stale
	# click from emitting either an alias or the old reference itself.
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	guide._asset_build_button.pressed.emit()
	ck(requests==[Census.ID],"Stale related button cannot navigate after scope changes")
	var v1:=Session.new()
	if not ck(v1.configure(w) and v1.construction.definition(Census.ID).is_empty(),"Actual compact V1 census alias absent"):quit(1);return
	profiles.construction_catalog=v1.construction;profiles.bind_gameplay_scope(w,null,v1.production)
	guide.bind_workshop(v1.construction,v1.production,func():return v1.context(pos[0],pos[1]))
	ck(guide.selected_id==Census.VISUAL and not guide._asset_build_button.visible and not guide.detail.text.contains("Related paid blueprint"),"Live rebind hides stale shortcut without losing old visual selection")
	ck(profiles.definition(Census.VISUAL)==static_profile and not profiles.inspect(Census.VISUAL).has("related_blueprint_id") and profiles.inspect(Census.VISUAL).gameplay_connection.kind=="reference","Compact V1 immutable original profile and no shortcut")
	guide._asset_build_button.pressed.emit();ck(requests==[Census.ID],"No compact V1 build request")
	# Switching only the UI owner cannot borrow the original profile's old
	# developer admission. Rebinding both real owners is required.
	ProjectSettings.set_setting("application/config/v1_content_tier","legacy")
	guide.bind_workshop(s.construction,s.production,func():return s.context(pos[0],pos[1]))
	ck(profiles.related_blueprint_id(Census.VISUAL,s.construction).is_empty(),"Mismatched bound owner rejects relation")
	profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,null,s.production)
	guide.bind_workshop(s.construction,s.production,func():return s.context(pos[0],pos[1]))
	ck(guide.selected_id==Census.VISUAL and guide._asset_build_button.visible and guide._asset_build_button.text=="Review related blueprint","Exact owner restoration restores relation")
	ck(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==before,"All guide and owner switches preserve authoritative state")
	print("CENSUS_GUIDE_LINK_QA checks=",checks," failures=",failures," target=",Census.ID," requests=",requests.size())
	guide.queue_free();desk.queue_free();await process_frame;quit(1 if failures else 0)
