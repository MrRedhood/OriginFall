extends "res://game/tests/verify_virtual_game_entry.gd"
const Camp=preload("res://game/scripts/settler_camp.gd")
const E=preload("res://game/scripts/animal_ecology.gd")
const Plants=preload("res://plant_ecology.gd")
const R=preload("res://game/scripts/virtual_region_state.gd")
const Geometry=preload("res://game/scripts/physical_screen_geometry.gd")
const DIFFICULTY_SEED:=-20261231117
func opening_view(w,point:Array)->Dictionary:
	var ledger:=R.new()
	ledger.configure(w.world_seed,int(w.side_length_m)/C.REGION_M)
	var geo:Array=w.global_meters(point[0],point[1])
	var region:=C.region(geo[0],geo[1],w.side_length_m)
	if not ledger.register_region(region,30) or not ledger.claim_active(region):return {}
	return {"lat":point[0],"lon":point[1],"zoom":38.0,"virtual_position":C.from_meters(geo[0],geo[1],w.side_length_m),"virtual_region_state":ledger.snapshot(),"render_window_km":12}
func same(a:Variant,b:Variant)->bool:return JSON.stringify(a,"",true,true)==JSON.stringify(b,"",true,true)
func check_opening(s,profile:String)->bool:
	var supplies:Dictionary=Camp.opening_supplies(profile)
	var actual:Dictionary=s.production.snapshot()
	check(s.camp.difficulty==profile and s.camp.residents.size()==30 and s.living_population()==30,"Exact fixed opening roster "+profile)
	check(s.camp.residents.filter(func(row):return row.sex=="male").size()==10 and s.camp.residents.filter(func(row):return row.sex=="female").size()==20,"Stable canonical 10/20 opening roster")
	check(actual.external.size()==supplies.size() and actual.reservations.is_empty(),"Only one authorized opening receipt per resource")
	for id in supplies:
		check(s.production.available(id)==supplies[id] and actual.external["camp:"+id].quantity==supplies[id] and actual.external["camp:"+id].hour==0,"Actual exact finite opening stock "+profile+" "+id)
	check(s.money!=null and not s.money.active() and s.money.public_balance==0 and s.production.audit().valid and s.money.audit().valid,"No currency created by difficulty or camp")
	check(int(s.camp.snapshot().version)==3 and int(s.camp.snapshot().opening_policy)==Camp.OPENING_POLICY_CURRENT and s.camp.snapshot().difficulty==profile,"New V2 camp pins finite opening policy and exact profile")
	check(s.production.available("hazelnut")==int(Camp.PROVISION_DAYS[profile])*30 and s.production.available("rainwater")==int(Camp.PROVISION_DAYS[profile])*30,"Exact finite adult-days of opening food/water")
	return failures==0
func direct_profiles()->void:
	var w:=V.new()
	if not w.configure_virtual(DIFFICULTY_SEED,1500000,0,9):check(false,"Actual sparse seeded world");return
	var point:Array=[]
	for z in range(50000,1450000,50000):
		for x in range(50000,1450000,50000):
			var p:Array=w.from_global_meters(x,z)
			if Camp.site(w,p[0],p[1]).is_empty():point=p;break
		if not point.is_empty():break
	check(not point.is_empty(),"Actual legal dry camp")
	if point.is_empty():return
	var all_names:Array=[]
	var previous:=0
	for id in ["extreme","hard","normal","easy"]:
		var s:=Workshop.new();var e:=E.new()
		if not check_setup(w,s,e):check(false,"Actual new city setup "+id);return
		var before:Dictionary=s.production.snapshot()
		check(not s.found_camp(point[0],point[1],"invalid") and s.camp==null and same(before,s.production.snapshot()),"Reject unknown profile before any opening credit")
		if not s.found_camp(point[0],point[1],id):check(false,"Actual founding "+id);s.close_site_clearance();return
		check_opening(s,id)
		var people:Array=s.camp.residents.duplicate(true)
		if all_names.is_empty():all_names=people
		else:check(people==all_names,"Every difficulty preserves seed, resident IDs, names, age and sex")
		check(s.production.available("hazelnut")>previous,"Distinct increasing food reserve")
		previous=s.production.available("hazelnut")
		var data:Dictionary=s.snapshot(e);var view:Dictionary=opening_view(w,point)
		if view.is_empty():check(false,"Actual virtual ledger registration");s.close_site_clearance();return
		data["view"]=view
		var frozen:Dictionary=data.duplicate(true)
		check(not s.found_camp(point[0],point[1],id) and same(s.snapshot(e).production,frozen.production),"Founding cannot be repeated for extra stock")
		var peer:=Workshop.new()
		check(peer.configure(w),"Real fresh owner for checked restoration")
		var restored:Dictionary=peer.load_snapshot(JSON.parse_string(JSON.stringify(data,"",true,true)))
		check(not restored.is_empty() and peer.camp.difficulty==id and same(peer.snapshot(restored.ecology).camp,data.camp) and same(peer.snapshot(restored.ecology).production,data.production),"Exact profile + stock restore "+id)
		if not restored.is_empty():
			var forged:Dictionary=frozen.duplicate(true)
			if id=="normal":forged.camp["difficulty"]="extreme"
			else:forged.camp["difficulty"]="easy" if id!="easy" else "hard"
			check(peer.load_snapshot(forged).is_empty() and peer.camp.difficulty==id and same(peer.snapshot(restored.ecology).production,frozen.production),"Forged profile or legacy shape cannot change previously credited stock")
			forged=frozen.duplicate(true);forged.camp.version=2;forged.camp["difficulty"]="normal"
			check(peer.load_snapshot(forged).is_empty(),"No ambiguous old-shaped policy rewrite")
			forged=frozen.duplicate(true);forged.camp.opening_policy=Camp.OPENING_POLICY_LEGACY
			check(peer.load_snapshot(forged).is_empty(),"Current camp cannot claim legacy receipt policy")
			forged=frozen.duplicate(true);forged.camp.erase("opening_policy")
			check(peer.load_snapshot(forged).is_empty(),"Current camp cannot omit policy provenance")
		peer.close_site_clearance();s.close_site_clearance()
func check_setup(w,s,e)->bool:
	return e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e)
func run()->void:
	direct_profiles()
	root.size=Vector2i(640,320)
	var controller:=Menu.instantiate();root.add_child(controller)
	await process_frame;controller.menu.show_play()
	await process_frame;await process_frame
	var choose:OptionButton=controller.menu.find_child("OpeningDifficulty",true,false)
	check(choose!=null and choose.item_count==4 and controller.menu.requested_difficulty()=="normal","Actual compact new-world profile selector, Standard default")
	if choose==null:controller.queue_free();await process_frame;quit(1);return
	controller.menu.scroll.ensure_control_visible(choose)
	await process_frame;await process_frame
	var physical:=Geometry.screen_from_local(choose).y.length()*choose.size.y
	check(physical>=43.9,"Actual compact physical difficulty touch target")
	check(Geometry.screen_from_local(choose).x.length()*choose.size.x>=43.9 and choose.get_popup().get_theme_constant("v_separation")*Geometry.screen_from_local(choose).y.length()>=43.9,"Dropdown and options preserve physical touch spacing")
	check(choose.get_item_metadata(0)=="easy" and choose.get_item_metadata(1)=="normal" and choose.get_item_metadata(2)=="hard" and choose.get_item_metadata(3)=="extreme","Stable semantic keys in all menu selections")
	choose.select(3);choose.item_selected.emit(3)
	check(controller.menu.requested_difficulty()=="extreme" and controller.menu.opening_hint.text.contains("210 food / 210 water") and controller.menu.opening_hint.text.contains("7 days"),"Visible exact extreme stock quote")
	controller.menu.seed_editor.text=str(DIFFICULTY_SEED)
	if controller.storage.save_exists(DIFFICULTY_SEED):check(false,"Dedicated QA seed already exists");controller.queue_free();await process_frame;quit(1);return
	controller.menu.start_button.pressed.emit()
	await controller.await_world_instance()
	var scene=controller.world
	check(scene!=null and scene.requested_difficulty=="extreme","Actual menu/controller passes selected profile to new world")
	if scene==null:controller.queue_free();await process_frame;quit(1);return
	check(await wait_for(func():return scene.worker==null and scene.workshop!=null and scene.workshop.ready and scene.camp_picker!=null and not scene.camp_picker.confirm.disabled,90000),"Actual legal camp placement prepared")
	if scene.camp_picker==null or scene.camp_picker.confirm.disabled:controller.queue_free();await process_frame;quit(1);return
	check(scene.camp_picker.heading.text.contains("Extreme") and scene.world.side_length_m==1500000 and scene.render_window_km==12,"Actual marker shows challenge; physical map size unchanged")
	scene._place_camp()
	check(scene.workshop.camp!=null and scene.camp_picker==null,"Actual selected marker founds camp")
	if scene.workshop.camp!=null:
		check_opening(scene.workshop,"extreme")
		var path:="user://qa_difficulty_extreme_checked.json"
		if FileAccess.file_exists(path):check(false,"Dedicated QA save already exists")
		else:
			var view:Dictionary=opening_view(scene.world,scene.workshop.camp.point)
			check(scene.workshop.save(scene.living.ecology,path,view),"Actual checksummed Extreme game file")
			var peer:=Workshop.new();check(peer.configure(scene.world),"Actual new restore owner")
			var restored:Dictionary=peer.restore_file(path)
			check(not restored.is_empty() and peer.camp.difficulty=="extreme" and peer.production.available("rainwater")==210,"File restore preserves exact nondefault opening challenge")
			peer.close_site_clearance()
	controller.queue_free();await process_frame
	print("NEW_GAME_DIFFICULTY_QA checks=",checks," failures=",failures," profiles=4 settlers=30 hard_map_km=1500 window_km=12")
	quit(1 if failures else 0)
