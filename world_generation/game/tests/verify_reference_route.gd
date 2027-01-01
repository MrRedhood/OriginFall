extends SceneTree
const W=preload("res://game/scripts/virtual_world.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Camp=preload("res://game/scripts/settler_camp.gd")
const CensusPanel=preload("res://game/scripts/construction_panel.gd")
const Playability=preload("res://game/scripts/city_playability.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+label)
	return ok
func _initialize()->void:call_deferred("run")

const Menu=preload("res://game/ui/build_catalog.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Guide=preload("res://game/scripts/recipe_book_panel.gd")
const Blueprint=preload("res://game/scripts/city_blueprint_planner.gd")
const Tiles=preload("res://game/scripts/construction_tiles.gd")
# Earlier PBL-000160 now has actual paid weather-refuge support. The
# advanced microgrid shelter remains a distinct historical reference.
const ReferenceID="PBL-000169"
const StarterID="BLD-000031"

func frames()->void:
	for i in 6:await process_frame

func click(control:Control)->void:
	var point:=Geo.point(control,control.size*.5)
	for down in [true,false]:
		var ev:=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=down;ev.position=point;ev.global_position=point
		root.push_input(ev,false);await process_frame
	await frames()

func run()->void:
	root.size=Vector2i(640,320)
	await frames()
	for tier in ["legacy","v1"]:
		ProjectSettings.set_setting("application/config/v1_content_tier",tier)
		var w:=W.new();var ec:=E.new();var s:=Session.new()
		if not ck(w.configure_virtual(20261230,1500000,0,9) and ec.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(ec),tier+" actual world and construction owner"):quit(1);return
		var camp:=temperate_camp(w)
		if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]) and s.research!=null,tier+" real founders and daily research"):quit(1);return
		var p:=Control.new();root.add_child(p);p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var desk:=CensusPanel.new();p.add_child(desk)
		var commands:Array=[]
		ck(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1]),func(raw):commands.append(raw.duplicate(true));return s.command(raw,0)),tier+" actual desk")
		var view:=Menu.new();view.configure(p,desk);desk.catalog=view
		if tier=="v1":ck(view.set_v1_mode(true),"Compact art roster")
		var previewed:Array=[]
		view.preview_requested.connect(func(id):previewed.append(id))
		var before:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
		var active:Dictionary=s.construction.definition("PBL-000160")
		ck(not active.is_empty() and Playability.building(active,s.catalog,s.construction).effects==["temporary_weather_refuge"],tier+" former shelter now has actual paid temporary weather refuge effect only")
		var d:Dictionary=s.construction.definition(ReferenceID)
		ck(not d.is_empty() and Playability.building(d,s.catalog,s.construction).status==Playability.REFERENCE,tier+" exact historical shell classified reference")
		var footprint:=Tiles.dimensions(d,0)
		var layout:Dictionary={"schema":1,"width":footprint.x,"depth":footprint.y,"rows":[{"definition_id":ReferenceID,"x":0,"z":0,"width":footprint.x,"depth":footprint.y,"orientation_deg":0,"material_plan":"standard","plot_width":0,"plot_depth":0}]}
		var paste:=Blueprint.quote(s,{"layout":layout,"anchor":camp,"rotation":0},0)
		ck(not paste.ok and str(paste.reason).contains("Reference-only design cannot be pasted"),tier+" exact historical shell cannot enter ordinary district paste")
		view.open();await frames()
		# Independently derive all unlocked actionable IDs from the authoritative
		# definition/research state, not the UI's own filtered entry list.
		var context:Dictionary=s.context(camp[0],camp[1])
		var expected:Array=[]
		for plan in s.construction.definitions():
			if Playability.building(plan,s.catalog,s.construction).status==Playability.REFERENCE:continue
			if not str(context.get("research_gates",{}).get(plan.id,"")).is_empty():continue
			if Construction.ERA_ORDER.find(context.era)<Construction.ERA_ORDER.find(Camp.required(plan,Construction.ERA_ORDER,true)):continue
			if not plan.techs.all(func(tech):return tech in context.techs):continue
			expected.append(plan.id)
		expected.sort()
		var visible_ids:Array=view.entries.map(func(row):return row.id)
		visible_ids.sort()
		ck(visible_ids==expected and StarterID in expected and ReferenceID not in expected,tier+" default exactly exposes every actionable starter and excludes reference shell; expected="+str(expected.size())+" actual="+str(visible_ids.size()))
		await click(view.all_plans)
		await click(view.tabs[Menu.GROUPS.find("All")])
		view.search.text=ReferenceID;view._populate();await frames()
		ck(view.matches.size()==1 and view.selection.id==ReferenceID,tier+" All Plans finds historical shell only")
		if view._active_tiles.has(0):await click(view._active_tiles[0])
		ck(view.preview.disabled and view.preview.text=="View only" and view.info.text.contains("Reference only"),tier+" physical selection remains explicitly view-only")
		await click(view.preview);view._preview()
		ck(previewed.is_empty() and commands.is_empty() and view.visible,tier+" physical click and stale callback cannot enter preview or command")
		ck(not desk.select_building_definition(ReferenceID) and desk._current_def!=ReferenceID,tier+" explicit desk navigation cannot select shell")
		var profiles:=Profiles.new(s.catalog);profiles.construction_catalog=s.construction;profiles.bind_gameplay_scope(w,ec,s.production)
		var guide:=Guide.new();p.add_child(guide)
		guide.asset_catalog=profiles;guide.bind(s.catalog);guide.bind_workshop(s.construction,s.production,func():return s.context(camp[0],camp[1]))
		guide.position=Vector2.ZERO;guide.size=root.get_visible_rect().size
		var guide_requests:Array=[]
		guide.asset_build_requested.connect(func(id):guide_requests.append(id);desk.select_building_definition(id))
		ck(guide.open_asset_reference(ReferenceID) and profiles.connection_kind(ReferenceID)=="reference" and not guide._asset_build_button.visible,tier+" live guide no build shortcut")
		guide._asset_build_button.pressed.emit()
		ck(guide_requests.is_empty() and commands.is_empty(),tier+" stale guide request cannot dispatch")
		guide.hide();view.open();await frames()
		view.search.text=StarterID;view._populate();await frames()
		ck(view.selection.id==StarterID and not view.preview.disabled,tier+" valid starter remains navigable")
		await click(view.preview)
		ck(previewed==[StarterID] and desk._current_def==StarterID and commands.is_empty(),tier+" only exact starter site review opened, no automatic construction")
		ck(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==before,tier+" every reference and starter preview preserves actual owner/stock/research")
		p.queue_free();s.close_site_clearance();await frames()
	print("REFERENCE_ROUTE_QA checks=",checks," failures=",failures)
	quit(int(failures>0))

func temperate_camp(w)->Array:
	for z in range(800000,1400000,50000):
		for x in range(100000,1400000,50000):
			var p:Array=w.from_global_meters(x,z);var base:Dictionary=w.sample(p[0],p[1],180)
			if base.water!="none" or base.moisture>.45 or not Camp.site(w,p[0],p[1]).is_empty():continue
			var mild:=true
			for at in [180,190,200,210,220,230]:
				var t:float=w.sample(p[0],p[1],at).temp
				if t<16.0 or t>28.0:mild=false;break
			if mild:return p
	return []

