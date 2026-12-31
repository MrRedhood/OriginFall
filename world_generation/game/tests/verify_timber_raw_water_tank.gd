extends "res://game/tests/verify_staffed_water_service.gd"
## Real paid catchment and historic exterior on a declared deterministic
## dry/rainy V2 terrain fixture; only its actual escrow owners create water.
const Session=preload("res://game/scripts/independent_session.gd")
const Tanks=preload("res://game/scripts/city_raw_water_catalog.gd")
const TankOwner=preload("res://game/scripts/city_raw_water_tanks.gd")
const TankPanel=preload("res://game/scripts/city_raw_water_panel.gd")
const Classifier=preload("res://game/scripts/city_playability.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const Art=preload("res://game/ui/colony_art.gd")
const Menu=preload("res://game/ui/build_catalog.gd")
const ViewSource=preload("res://game/scripts/building_view_source.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
class RainV2 extends RainWorld:
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
func _tank_day(owner,service,tanks,day:int)->bool:return _day(owner,service,day) and tanks.advance_day(day).ok
func frames()->void:
	for i in 5:await process_frame
func _click(control:Control)->void:
	var pt:=Geometry.point(control,control.size*.5)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=pt;e.global_position=pt;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;root.push_input(e,false)
	await frames()
func _catalog_ui(owner,stock,point:Array)->void:
	root.size=Vector2i(640,320)
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel:=PanelScript.new();parent.add_child(panel)
	ctx={"lat":point[0],"lon":point[1],"day":owner.current_day(),"techs":[],"era":"Stone Age","camp":true,"research_enabled":true,"research_gates":{Tanks.TIMBER_ID:Tanks.TIMBER_GATE}}
	check(panel.bind(owner,stock,func():return ctx),"Actual compact construction panel owner")
	var view:=Menu.new();view.configure(parent,panel);panel.catalog=view
	var stock_before:Dictionary=stock.snapshot();var construction_before:Dictionary=owner.snapshot()
	view.open();await frames()
	check(not view.matches.any(func(d):return d.id==Tanks.TIMBER_ID),"Default compact menu hides locked timber tank")
	await _click(view.all_plans)
	await _click(view.tabs[view.GROUPS.find("Water")])
	view.search.text=Tanks.TIMBER_ID;view._populate();await frames()
	check(view.matches.size()==1 and view.selection.id==Tanks.TIMBER_ID and view.preview.disabled and view.preview.text=="Locked" and view.info.text.contains("Raw rainwater capacity · 16"),"Exact locked water card has actual capacity, not a free service")
	view._preview()
	check(view.visible and owner.snapshot()==construction_before and stock.snapshot()==stock_before,"Locked card cannot mutate owner")
	ctx.era="Neolithic";ctx.techs=["research."+Tanks.TIMBER_GATE];ctx.research_gates={}
	view._refresh_access(true)
	await _click(view.all_plans)
	check(not view.all_plans.button_pressed and view.matches.size()==1 and view.selection.id==Tanks.TIMBER_ID and not view.preview.disabled and view.preview.text=="Preview site" and view.info.text.contains("No passive collection") and not view.info.text.contains("No production or service effects"),"Researched exact card ready; no contradictory exterior-only note")
	var width:=view.preview.size.x*Geometry.screen_from_local(view.preview).x.length();var height:=view.preview.size.y*Geometry.screen_from_local(view.preview).y.length()
	var authored:=Art.developer_authored_picture(Tanks.TIMBER_ID)
	check(width>=47.5 and height>=47.5 and authored!=null and authored.get_size()==Vector2(128,128) and view.hero.texture==authored and authored.resource_path.ends_with("developer_card_WTR-000023.webp"),"Actual physical compact preview target and exact original R0 card")
	await _click(view.close_button)
	check(not view.visible and owner.snapshot()==construction_before and stock.snapshot()==stock_before,"Physical close and read-only UI")
	parent.queue_free();await frames()
func run()->void:
	if not Tanks.timber_tier():
		check(false,"Developer-only verifier requires legacy asset stage");quit(1);return
	var w:=RainV2.new();var session:=Session.new(true)
	check(session.configure(w),"Actual V2 owner, declared deterministic rainfall fixture")
	if not session.ready:quit(1);return
	catalog=session.catalog;def_data=session.definitions
	var p:=Production.new(catalog);var owner=make(w,p,0,8)
	var research:=Research.new();research.bind(owner,catalog,Session.TECHS)
	var original:Dictionary=owner.definition(Tanks.TIMBER_ID)
	var fingerprint:String=owner.catalog_fingerprint()
	var prior_fingerprint:="2ed51e1f15e376a312cb6328a7f99b2a2be48b35de5ca7b67ab8819cab67f22d"
	check(fingerprint==prior_fingerprint or owner._predecessor_definition_ids(prior_fingerprint).has(Tanks.TIMBER_ID),"Historical exact timber definition retained in current or approved predecessor catalog")
	check(original.role=="exterior" and original.capacity==0 and Tanks.timber_supported(owner,original) and owner.research_family(Tanks.TIMBER_ID)==Tanks.TIMBER_GATE,"Exact original 6x6 Neolithic paid shell and gate")
	check(Classifier.building(original,catalog,owner).effects==["raw_water_storage"] and Classifier.executable_recipes(original,catalog,owner).is_empty() and Classifier.building(owner.definition("WTR-000027"),catalog,owner).status=="reference_only","Only existing raw-water custody; ferrocement reference remains blocked")
	var forged:=original.duplicate(true);forged.site_width_m=7
	check(not Tanks.timber_supported(owner,forged) and Classifier.building(forged,catalog,owner).status=="reference_only","Forgery cannot admit a tank")
	owner.assign_camp([0.0,-200.0/w.radius])
	var water:=Water.new(w,p,owner);var tanks:=TankOwner.new(w,p,owner,water);owner.set_raw_tanks(tanks)
	check(water.valid and tanks.view("unknown").is_empty() and TankOwner.manual_reach(Tanks.TIMBER_ID)==TankOwner.REACH_M,"No new stock or phantom tank")
	add_materials(p,owner.definition(Water.BASIN_TYPE),"timber-basin",8)
	add_materials(p,original,"timber-water",8)
	var source:=owner.place(Water.BASIN_TYPE,0,0,0,["stone_tools"],false,"Stone Age")
	var pos:=w.geodesic(0,0,40.0,0.0);var techs:=["research."+Tanks.TIMBER_GATE]
	check(source.ok and not owner.assess(Tanks.TIMBER_ID,pos[0],pos[1],0,[],"Neolithic").ok and not owner.assess(Tanks.TIMBER_ID,pos[0],pos[1],0,techs,"Stone Age").ok,"Actual source site and research/era locks")
	var tank:=owner.place(Tanks.TIMBER_ID,pos[0],pos[1],0,techs,false,"Neolithic")
	check(tank.ok and tank.instance.tiles.width==6 and tank.instance.tiles.depth==6,"Exact paid snapped tank site")
	if not source.ok or not tank.ok:quit(1);return
	var sid:String=source.instance.id;var tid:String=tank.instance.id
	check(not tanks.transfer(sid,tid,1,0,0,0,1).ok and owner.set_crew(sid,3).ok and owner.set_crew(tid,5).ok,"Pending structure cannot reserve anything; paid crew")
	var day:=0
	while day<30:
		day+=1;check(_tank_day(owner,water,tanks,day),"Actual completed weather/calendar boundary "+str(day))
		if owner.is_operational(tid) and water.basins.has(sid) and int(water.basins[sid].remaining)>=16:break
	check(owner.is_operational(tid) and water.basins.has(sid) and tanks.view(tid).capacity==16 and tanks.view(tid).stored==0,"Real completed tank holds zero free output and finite capacity")
	for i in original.stages.size():check(p.reservation("build:"+tid+":stage:"+str(i)).status=="consumed","Exact original paid stage "+str(i))
	var pre_stock:Dictionary=p.snapshot();var pre_tank:Dictionary=tanks.snapshot();var pre_water:Dictionary=water.snapshot();var pre_construction:Dictionary=owner.snapshot();var before:int=p.available("rainwater")
	# A pre-gate historic exterior can still restore as an inert paid shell,
	# never as a raw-water receiver or an eligible service overlay site.
	for row in pre_construction.buildings:
		if row.id==tid:row.accepted_techs.erase("research."+Tanks.TIMBER_GATE)
	var old_stock:=Production.new(catalog);var old_owner=make(w,old_stock,0,2);var old_research:=Research.new();old_research.bind(old_owner,catalog,Session.TECHS);old_owner.assign_camp([0.0,-200.0/w.radius])
	check(old_stock.restore(pre_stock) and old_owner.restore(pre_construction) and old_owner.is_operational(tid),"Historical paid exterior restores structurally without a retrospective research grant")
	var old_water:=Water.new(w,old_stock,old_owner);var old_tanks:=TankOwner.new(w,old_stock,old_owner,old_water);old_owner.set_raw_tanks(old_tanks)
	check(old_water.restore(pre_water) and old_tanks.restore(pre_tank,day),"Historical empty receiver owner state restores")
	check(old_tanks.view(tid).is_empty() and old_owner.local_water_view(tid,0,0,day).is_empty() and old_tanks.access_view(tid,0,0,day).is_empty(),"Historical unresearched shell advertises no raw-water action")
	check(old_owner.planning_sites(0,0,400.0,[Tanks.TIMBER_ID]).total==0 and owner.planning_sites(0,0,400.0,[Tanks.TIMBER_ID]).total==1,"Service query omits only unadmitted historical tank before bounded nearest counts")
	var old_before:=old_stock.snapshot()
	check(not old_tanks.transfer(sid,tid,1,0,0,day,1).ok and old_before==old_stock.snapshot(),"Historical shell cannot receive stock")
	check(not tanks.transfer(sid,tid,1,0,1000.0/w.radius,day,1).ok and pre_stock==p.snapshot() and pre_tank==tanks.snapshot(),"Remote transfer rejected before ownership change")
	var q:=tanks.transfer(sid,tid,10,0,0,day,1)
	check(q.ok and tanks.view(tid).in_transit==10 and tanks.view(tid).stored==0 and p.available("rainwater")==before and not tanks.withdraw(q.id,0,0,day).ok,"Actual held basin receipt in transit, not communal stock")
	check(tanks.transfer(sid,tid,10,0,0,day,1).replayed and not tanks.transfer(sid,tid,9,0,0,day,1).ok,"Idempotent transfer and conflicting replay rejected")
	check(p.reservation(q.receipt_id).requirements=={"rainwater":10} and p.reservation(q.receipt_id).status=="reserved","Exactly one owned raw reservation")
	day+=1;check(_tank_day(owner,water,tanks,day) and tanks.view(tid).stored==10,"Arrives on real next day")
	var q2:=tanks.transfer(sid,tid,6,0,0,day,2)
	check(q2.ok and tanks.view(tid).free==0 and not tanks.transfer(sid,tid,1,0,0,day,3).ok,"Six more units fill 16 including incoming; overflow rejected")
	w.freezing=true;day+=1
	check(_tank_day(owner,water,tanks,day) and tanks.view(tid).in_transit==6 and not tanks.access_view(tid,0,0,day).ready,"Frozen stocked tank retains actual custody without withdrawal")
	w.freezing=false;day+=1
	check(_tank_day(owner,water,tanks,day) and tanks.view(tid).stored==16 and tanks.access_view(tid,0,0,day).withdrawable_lots==2,"Thaw releases two eligible whole lots, no duplicate")
	var view:Dictionary=owner.local_water_view(tid,0,0,day)
	check(view.summary.kind=="raw_water_tank" and view.summary.capacity==16 and view.summary.potable==false and view.lots.size()==2,"Actual selected building view reads existing tank authority")
	var panel:=TankPanel.new();root.add_child(panel);var dispatched:Array=[]
	panel.configure(func(cmd):dispatched.append(cmd.duplicate(true)));panel.set_mobile_touch_style(52,16);panel.update_selection({"raw_tank_boundary":true},tid,view)
	check(panel.visible and panel.transfer_button.disabled and not panel.withdraw_button.disabled and panel.withdraw_button.custom_minimum_size.y>=48,"Full tank shows real whole-lot touch withdrawal")
	panel.queue_free()
	check(not owner.demolish(tid,techs).ok and water.summary().conserved and p.audit().valid,"No deletion of custody owner; stock conservation")
	var save_p:Dictionary=JSON.parse_string(JSON.stringify(p.snapshot()));var save_c:Dictionary=JSON.parse_string(JSON.stringify(owner.snapshot()));var save_w:Dictionary=JSON.parse_string(JSON.stringify(water.snapshot()));var save_t:Dictionary=JSON.parse_string(JSON.stringify(tanks.snapshot()))
	var p2:=Production.new(catalog);var c2=make(w,p2,0,2);var r2:=Research.new();r2.bind(c2,catalog,Session.TECHS);c2.assign_camp([0.0,-200.0/w.radius])
	check(p2.restore(save_p) and c2.restore(save_c) and c2.catalog_fingerprint()==fingerprint,"Exact current stock/construction save pair with historical fingerprint")
	var water2:=Water.new(w,p2,c2);var tanks2:=TankOwner.new(w,p2,c2,water2);c2.set_raw_tanks(tanks2)
	check(water2.restore(save_w) and tanks2.restore(save_t,day) and tanks2.snapshot()==tanks.snapshot(),"Exact water and tank owner save restore")
	var omitted:Dictionary=save_c.duplicate(true)
	for row in omitted.buildings:
		if row.id==tid:row.accepted_techs.erase("research."+Tanks.TIMBER_GATE)
	var omitted_stock:=Production.new(catalog);var omitted_owner=make(w,omitted_stock,0,2);var omitted_research:=Research.new();omitted_research.bind(omitted_owner,catalog,Session.TECHS);omitted_owner.assign_camp([0.0,-200.0/w.radius])
	check(omitted_stock.restore(save_p) and omitted_owner.restore(omitted),"Omitted gate remains only structurally compatible")
	var omitted_water:=Water.new(w,omitted_stock,omitted_owner);var omitted_tanks:=TankOwner.new(w,omitted_stock,omitted_owner,omitted_water)
	check(omitted_water.restore(save_w),"Actual basin receipts still validate")
	var omitted_before:Dictionary=omitted_stock.snapshot();var omitted_tank_before:Dictionary=omitted_tanks.snapshot()
	check(not omitted_tanks.restore(save_t,day) and omitted_stock.snapshot()==omitted_before and omitted_tanks.snapshot()==omitted_tank_before,"Forged omission of accepted gate cannot restore held receipt ownership or mutate stock")
	var bad:Dictionary=save_t.duplicate(true);bad.rows[q.id].definition_id="WTR-000027"
	check(not tanks2.restore(bad,day) and tanks2.snapshot()==tanks.snapshot(),"Forged reference destination cannot restore")
	check(tanks2.withdraw(q.id,0,0,day).ok and not tanks2.withdraw(q.id,0,0,day).ok and tanks2.withdraw(q2.id,0,0,day).ok and tanks2.view(tid).stored==0 and p2.available("rainwater")==before+16 and p2.available("potable_water")==0 and p2.audit().valid and water2.summary().conserved,"Withdraw exactly 16 raw units once; no potable stock")
	var profile:=Profiles.new(catalog);profile.construction_catalog=c2;profile.bind_gameplay_scope(w,null,p2)
	var card:Dictionary=profile.inspect(Tanks.TIMBER_ID)
	check(card.gameplay_connection.kind=="build" and card.construction_requirements.capacity==16 and card.construction_requirements.role=="water" and card.use.contains("No passive collection") and card.status.contains("Exact authored R0 build card"),"Actual guide reports verified capacity and exact authored build-card scope")
	var card_art:=Art.developer_authored_picture(Tanks.TIMBER_ID)
	check(Art.category(original)=="Water" and card_art!=null and card_art.get_size()==Vector2(128,128) and card_art.resource_path.ends_with("developer_card_WTR-000023.webp") and Art.picture(Tanks.TIMBER_ID)==card_art,"Exact water category with exact imported original R0 thumbnail")
	await _catalog_ui(c2,p2,pos)
	# Existing original pack node allowlist, real imported mesh and bounded LODs.
	var vs:=ViewSource.new();check(vs.configure(w,c2),"Actual renderer source")
	var entry:Dictionary={}
	for d in vs.visual_catalog().definitions:
		if d.id==Tanks.TIMBER_ID:entry=d;break
	check(entry.get("authored_timber_raw_tank",false) and entry.pack_file==Tanks.TIMBER_PACK and entry.mesh_roles==Tanks.TIMBER_ROLES,"Exact source roles of original timber art")
	var presenter:=PresenterScript.new();root.add_child(presenter);check(presenter.bind_source(vs),"Actual strict original art binding")
	var expected_nodes:Dictionary={}
	for role in Tanks.TIMBER_TRIANGLES:expected_nodes[Tanks.TIMBER_ID+"_"+str(role)]=true
	var segmented=preload("res://game/scripts/city_segmented_raw_tank.gd")
	if segmented.enabled():
		for role in segmented.TRIANGLES:expected_nodes[segmented.VISUAL+"_"+str(role)]=true
	check(presenter._allowed[Tanks.TIMBER_PACK]==expected_nodes,"Only exact timber and admitted segmented original nodes allowed; all other WTR references excluded")
	var mesh:Mesh
	for i in 500:
		mesh=presenter.preview_mesh(Tanks.TIMBER_ID)
		if mesh!=null:break
		await create_timer(.01).timeout
	check(mesh!=null and mesh.get_aabb().size.x<=6.0 and mesh.get_aabb().size.z<=6.0,"Actual original imported preview fits paid site")
	if mesh!=null:
		var cached:Dictionary=presenter._cache[Tanks.TIMBER_PACK]
		for role in Tanks.TIMBER_TRIANGLES:
			var original_mesh:Mesh=cached.get(Tanks.TIMBER_ID+"_"+role)
			check(original_mesh!=null and original_mesh.get_faces().size()/3==Tanks.TIMBER_TRIANGLES[role],"Exact original imported triangle count "+role)
		var visible:Dictionary=presenter.refresh(pos[0],pos[1],50)
		check(visible.ok and presenter.view_snapshot().meshes.has(tid),"Completed actual authored visual rendered in-world")
	presenter.queue_free();await process_frame
	# Compact V1 builds do not include or display this developer asset; old
	# ordinary histories stay valid. Explicit new developer receipts cannot
	# be silently imported as unsupported V1 state.
	var old_tier:Variant=ProjectSettings.get_setting("application/config/v1_content_tier","legacy")
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	check(not Tanks.timber_supported(c2,original) and TankOwner.manual_reach(Tanks.TIMBER_ID)==0 and Classifier.building(original,catalog,c2).status=="reference_only" and tanks2.view(tid).is_empty(),"Compact V1 retains reference-only and no tank authority")
	check(not TankOwner.new(w,p2,c2,water2).restore(save_t,day),"V1 rejects developer-only ownership rather than losing stock")
	ProjectSettings.set_setting("application/config/v1_content_tier",old_tier)
	print("TIMBER_RAW_TANK_QA checks=",tested," failures=",failed," capacity=16 transferred=16 original_fingerprint=",fingerprint);quit(int(failed>0))
