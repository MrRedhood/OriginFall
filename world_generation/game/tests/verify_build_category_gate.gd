extends "res://game/tests/verify_census_office.gd"
const Menu=preload("res://game/ui/build_catalog.gd")
const Geo=preload("res://game/scripts/physical_screen_geometry.gd")
const Cobbler=preload("res://game/scripts/city_cobbler_workshop.gd")
const WoodTub=preload("res://game/scripts/city_wood_tub_workshop.gd")
const WoodTool=preload("res://game/scripts/city_wood_tool_workshop.gd")
const SeedBank=preload("res://game/scripts/city_seed_bank.gd")
const Timber=preload("res://game/scripts/city_raw_water_catalog.gd")
func frames()->void:
	for i in 6:await process_frame
func click(control:Control)->void:
	var point:=Geo.point(control,control.size*.5)
	print("CLICK ",control.name," ",control.text," rect=",Rect2(Geo.point(control,Vector2.ZERO),Geo.point(control,control.size)-Geo.point(control,Vector2.ZERO)))
	for down in [true,false]:
		var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT;event.pressed=down;event.position=point;event.global_position=point
		root.push_input(event,false);await process_frame
	await frames()
func search(view:Control,query:String)->void:
	view.search.text=query;view._populate();await frames()
func ids(view:Control)->Array:return view.matches.map(func(d):return d.id)
func run()->void:
	root.size=Vector2i(640,320)
	await frames()
	if not ck(Census.enabled(),"Developer tier"):quit(1);return
	var w:=W.new();var e:=E.new();var s:=Session.new()
	if not ck(w.configure_virtual(20261230,1500000,0,9) and e.initialize(w,Plants.new(w.world_seed),null,false) and s.configure(w) and s.ensure_gathering(e),"Actual seeded world and owners"):quit(1);return
	var camp:=temperate_camp(w)
	if not ck(not camp.is_empty() and s.found_camp(camp[0],camp[1]),"Real founder settlement"):quit(1);return
	s.set_site_async_generation(false)
	var parent:=Control.new();root.add_child(parent);parent.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var desk:=CensusPanel.new();parent.add_child(desk)
	if not ck(desk.bind(s.construction,s.production,func():return s.context(camp[0],camp[1])),"Real bound catalog owner"):quit(1);return
	var view:=Menu.new();view.configure(parent,desk);desk.catalog=view
	var previewed:Array[String]=[];var research_opened:Array[String]=[]
	view.preview_requested.connect(func(id):previewed.append(id))
	view.configure_research_shortcut(func(id):return s.research.locked_playable_building_family(id),func(id,family):
		if s.research.locked_playable_building_family(id)!=family:return false
		research_opened.append(family);return true)
	view.open();await frames()
	ck(view.entries.size()==51,"Exact fresh 51 available plans")
	var starter:=ids(view)
	var before:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
	for group in Menu.GROUPS:
		await click(view.tabs[Menu.GROUPS.find(group)])
		ck(view.group==group and view.matches.all(func(d):return group=="All" or Art.category(d)==group),"Physical navigation limits exact category "+group)
		ck(view.matches.all(func(d):return d.id in starter),"Default category excludes locked and references "+group)
	ck(Census.ID not in starter and Timber.TIMBER_ID not in starter,"Census/timber hidden initially")
	await click(view.all_plans)
	# This fixture deliberately uses historical flora revision9; the current
	# compiler's revision15 adds only three exact perennial orchard modules.
	var ledger:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/city_playability_manifest.json"))
	var current_ids:Array=ledger.domains.buildings.playable_ids
	var reference_ids:Array=ledger.domains.buildings.reference_only_ids
	var historic_orchards:Array=["PBL-000128","PBL-000129","PBL-000130"]
	var actual:Dictionary={};var owner_actual:Dictionary={};var expected:Dictionary={}
	for d in view.entries:actual[str(d.id)]=str(d.playability)
	for d in s.construction.definitions():owner_actual[str(d.id)]=Playability.building(d,s.catalog,s.construction).status
	for id in current_ids:expected[id]=Playability.REFERENCE if id in historic_orchards else Playability.PLAYABLE
	for id in reference_ids:expected[id]=Playability.REFERENCE
	var playable_count:=view.entries.filter(func(d):return d.playability==Playability.PLAYABLE).size()
	var reference_count:=view.entries.filter(func(d):return d.playability==Playability.REFERENCE).size()
	print("BUILD_CATEGORY_SCOPE revision=",w.flora_revision()," playable=",playable_count," reference=",reference_count)
	ck(w.flora_revision()==9 and ledger.flora_revision==15 and ledger.counts.buildings=={"playable":1387,"reference_only":988} and historic_orchards.all(func(id):return id in current_ids) and view.entries.size()==2375 and playable_count==1384 and reference_count==991 and owner_actual==expected and actual==expected,"Exact revision9 gate: only three later orchard modules remain reference; all other current manifest IDs/statuses match")
	for id in ["PBL-000076","PBL-000086","PBL-000090"]:
		var rows:Array=view.entries.filter(func(d):return d.id==id)
		ck(rows.size()==1 and rows[0].playability==Playability.PLAYABLE and Art.category(rows[0])=="Stores" and id not in starter and view.locked.has(id),"New exact finite custody plan is research-gated in Stores "+id)
	for id in ["BLD-000131","BLD-000451","BLD-000452","BLD-000453","BLD-000454","BLD-000455","BLD-000456","BLD-000458"]:
		var rows:Array=view.entries.filter(func(d):return d.id==id)
		ck(rows.size()==1 and rows[0].playability==Playability.PLAYABLE and Art.category(rows[0])=="Stores" and id not in starter and view.locked.has(id),"Existing wood sort yard is research-gated in Stores "+id)
	for id in ["BLD-000858","BLD-000859","BLD-000878","BLD-000879","BLD-000888","BLD-000889"]:
		var rows:Array=view.entries.filter(func(d):return d.id==id)
		ck(rows.size()==1 and rows[0].playability==Playability.PLAYABLE and Art.category(rows[0])=="Research" and id not in starter and view.locked.has(id),"Subject grade school appears research-gated in Research "+id)
	var craft_groups:Dictionary={"BLD-000141":"Craft","BLD-000142":"Craft","BLD-000143":"Craft","BLD-000144":"Craft","BLD-000267":"Craft","BLD-005701":"Craft","BLD-005861":"Food","BLD-005916":"Food","PBL-000015":"Food","PBL-000031":"Food","PBL-000175":"Craft"}
	for id in craft_groups:
		var rows:Array=view.entries.filter(func(d):return d.id==id)
		ck(rows.size()==1 and rows[0].playability==Playability.PLAYABLE and Art.category(rows[0])==craft_groups[id] and id not in starter and view.locked.has(id),"Paid manual workshop appears in exact research-gated category "+id)
	var tailor_rows:Array=view.entries.filter(func(d):return d.id=="PBL-000088")
	ck(tailor_rows.size()==1 and tailor_rows[0].playability==Playability.PLAYABLE and Art.category(tailor_rows[0])=="Craft" and "PBL-000088" not in starter and view.locked.has("PBL-000088"),"New exact manual tailor plan is research-gated in Craft")
	await click(view.tabs[Menu.GROUPS.find("All")])
	await search(view,Census.VISUAL)
	ck(Census.ID in ids(view) and Census.VISUAL in ids(view) and view.matches.filter(func(d):return d.id==Census.VISUAL).front().playability==Playability.REFERENCE,"Original historical reference still independently searchable and non-placeable")
	await search(view,SeedBank.VISUAL)
	ck(SeedBank.ID in ids(view) and SeedBank.VISUAL in ids(view),"Exact original and paid alias searchable in All")
	await click(view.tabs[Menu.GROUPS.find("Stores")])
	await search(view,SeedBank.VISUAL)
	ck(ids(view)==[SeedBank.ID],"Paid alias belongs to Stores, original reference retains historical Food category")
	var seed_index:=ids(view).find(SeedBank.ID)
	if not ck(seed_index>=0,"Exact paid seed bank card exists"):quit(1);return
	view._select(seed_index);await frames()
	ck(view.preview.disabled and view.research_shortcut.visible and view._shortcut_family==SeedBank.GATE and view.info.text.contains("14 × 10 tiles") and view.info.text.contains("whole lot up to 50"),"Locked Modern seed bank has precise footprint, actual custody and gate")
	await click(view.tabs[Menu.GROUPS.find("Craft")])
	await search(view,WoodTool.VISUAL)
	ck(WoodTool.ID in ids(view) and WoodTool.VISUAL in ids(view),"Actual original and new paid wooden-tool card searchable")
	var tool_index:=ids(view).find(WoodTool.ID)
	if not ck(tool_index>=0,"Exact live manual wood-tool alias"):quit(1);return
	view._select(tool_index);await frames()
	ck(view.preview.disabled and view.research_shortcut.visible and view._shortcut_family==WoodTool.GATE and view.info.text.contains("7 × 6 tiles") and view.info.text.contains("Manual wooden flax-breaking-tool stock only"),"Correct Industrial lock, exact footprint, limited manual stock capability")
	await search(view,WoodTub.VISUAL)
	ck(WoodTub.ID in ids(view) and WoodTub.VISUAL in ids(view),"Original container card and exact paid developer tub workshop both searchable")
	var tub_index:=ids(view).find(WoodTub.ID)
	if not ck(tub_index>=0,"Exact developer tub workshop card"):quit(1);return
	view._select(tub_index);await frames()
	ck(view.preview.disabled and view.research_shortcut.visible and view._shortcut_family==WoodTub.GATE and view.info.text.contains("9 × 6 tiles") and view.info.text.contains("Manual staved wooden wash-tub stock only"),"Correct locked Industrial card footprint and no false household hygiene service")
	await search(view,Cobbler.VISUAL)
	ck(Cobbler.ID in ids(view) and Cobbler.VISUAL in ids(view),"Original boutique cobbler and exact developer footwear-stock card searchable")
	var cobbler_index:=ids(view).find(Cobbler.ID)
	if not ck(cobbler_index>=0,"Exact developer cobbler workshop card"):quit(1);return
	view._select(cobbler_index);await frames()
	ck(view.preview.disabled and view.research_shortcut.visible and view._shortcut_family==Cobbler.GATE and view.info.text.contains("5 × 4 tiles") and view.info.text.contains("Manual wooden clog inventory production only"),"Correct locked Industrial card footprint and no false footwear repair/retail/equipment effect")
	await click(view.tabs[Menu.GROUPS.find("Services")])
	await search(view,Census.VISUAL)
	ck(Census.ID in ids(view) and view.matches.all(func(d):return Art.category(d)=="Services"),"Search original visual finds actual alias only in matching category")
	var index:=ids(view).find(Census.ID)
	if not ck(index>=0,"Exact census alias search"):quit(1);return
	view._select(index);await frames()
	ck(view.preview.disabled and view.research_shortcut.visible and view._shortcut_family==Census.GATE and view.info.text.contains("12 × 10 tiles"),"Census locked with correct research and containing reservation")
	view._preview()
	ck(view.visible and previewed.is_empty(),"Locked preview click cannot navigate")
	await click(view.research_shortcut)
	ck(research_opened==[Census.GATE] and previewed.is_empty(),"Physical locked shortcut navigates exact family only")
	ck(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==before,"All browsing preserves actual owners")
	desk.show();view.open();await frames()
	await click(view.tabs[Menu.GROUPS.find("Water")])
	await search(view,Timber.TIMBER_ID)
	ck(ids(view)==[Timber.TIMBER_ID] and view.preview.disabled and view._shortcut_family==Timber.TIMBER_GATE,"Timber exists only in correct water category, exact lock")
	# Progress normal game using actual paid hearth; explicit historical QA
	# earned research balance accelerates only point accrual, not purchases.
	if not ck(gather_other_stock(w,s,e) and gather_mineral(w,s,"cobble",[43811962,87578895],27) and gather_mineral(w,s,"river_pebble",[43804466,87596256],15) and gather_mineral(w,s,"alluvial_clay",[43804467,87596256],12),"Real finite materials"):quit(1);return
	var hearth:=paid_plan(w,s,"BLD-000031",camp,0,8)
	if not ck(not hearth.is_empty(),"Real paid hearth"):quit(1);return
	var day:=0
	for target in range(1,25):
		day=target
		if not ck(day_to(e,s,day),"Elapsed named labor"):quit(1);return
		if s.current_era()=="Neolithic" and s.construction.is_operational(hearth.id):break
	if not ck(s.current_era()=="Neolithic" and construction_bills(s,hearth),"Actual Neolithic era, paid hearth"):quit(1);return
	view._refresh_access()
	ck(view.preview.disabled and view._shortcut_family==Timber.TIMBER_GATE,"Era advancement alone cannot bypass research")
	if not ck(s.research.restore({"schema":1,"earned":60,"spent":0,"last_day":day,"purchased":{},"legacy":[]},day,s.camp.rank,s.research.starter) and buy_family(s,Census.ID,day) and buy_family(s,Timber.TIMBER_ID,day),"Actual ordered paid unlock commands from explicit QA earned balance"):quit(1);return
	view.all_plans.set_pressed_no_signal(false);view._refresh_access(true);await frames()
	ck(view.group=="Water" and ids(view)==[Timber.TIMBER_ID] and not view.preview.disabled and not view.research_shortcut.visible,"Purchased timber becomes previewable without all-plans mode")
	await click(view.tabs[Menu.GROUPS.find("Services")])
	await search(view,Census.VISUAL)
	ck(ids(view)==[Census.ID] and not view.preview.disabled and not view.research_shortcut.visible,"After full gate, visual search resolves only real eligible census")
	var after:=JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)
	var target:=Geo.point(view.preview,view.preview.size)-Geo.point(view.preview,Vector2.ZERO)
	ck(target.x>=47.5 and target.y>=47.5,"Compact Preview touch target")
	await click(view.preview)
	ck(previewed==[Census.ID] and not view.visible and desk._current_def==Census.ID,"Physical unlocked button opens exact read-only site review")
	ck(JSON.stringify([s.construction.snapshot(),s.production.snapshot(),s.research.snapshot()],"",true,true)==after,"Site review does not place, spend, or consume")
	view._preview()
	ck(previewed==[Census.ID],"Hidden stale preview cannot emit")
	parent.queue_free();s.close_site_clearance();await frames()
	ProjectSettings.set_setting("application/config/v1_content_tier","v1")
	var compact:=Session.new()
	if not ck(compact.configure(w) and compact.found_camp(camp[0],camp[1]) and compact.construction.definition(Census.ID).is_empty(),"Actual compact V1 owner excludes census alias"):quit(1);return
	var p2:=Control.new();root.add_child(p2);p2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var d2:=CensusPanel.new();p2.add_child(d2)
	if not ck(d2.bind(compact.construction,compact.production,func():return compact.context(camp[0],camp[1])),"Actual compact menu owner"):quit(1);return
	var v2:=Menu.new();v2.configure(p2,d2);d2.catalog=v2
	ck(v2.set_v1_mode(true),"Actual compact art roster")
	v2.open();await frames()
	var compact_starter:=ids(v2)
	compact_starter.sort();starter.sort()
	ck(v2.entries.size()==51 and compact_starter==starter,"Same exact 51 compact starter plans")
	await click(v2.all_plans)
	await click(v2.tabs[Menu.GROUPS.find("All")])
	await search(v2,Census.VISUAL)
	ck(Census.ID not in ids(v2) and ids(v2)==[Census.VISUAL] and v2.preview.disabled and not v2.research_shortcut.visible,"Compact sees original census reference, no operational alias or shortcut")
	await click(v2.tabs[Menu.GROUPS.find("Food")])
	await search(v2,SeedBank.VISUAL)
	ck(ids(v2)==[SeedBank.VISUAL] and v2.preview.disabled and not v2.research_shortcut.visible,"V1 keeps historical seed bank reference only")
	await click(v2.tabs[Menu.GROUPS.find("Craft")])
	await search(v2,WoodTool.VISUAL)
	ck(ids(v2)==[WoodTool.VISUAL] and v2.preview.disabled and not v2.research_shortcut.visible,"V1 keeps original tool workshop reference only")
	await search(v2,WoodTub.VISUAL)
	ck(ids(v2)==[WoodTub.VISUAL] and v2.preview.disabled and not v2.research_shortcut.visible,"V1 keeps original container workshop reference only")
	await search(v2,Cobbler.VISUAL)
	ck(ids(v2)==[Cobbler.VISUAL] and v2.preview.disabled and not v2.research_shortcut.visible,"V1 keeps original cobbler reference only")
	await click(v2.tabs[Menu.GROUPS.find("Water")])
	await search(v2,Timber.TIMBER_ID)
	ck(ids(v2)==[Timber.TIMBER_ID] and v2.preview.disabled and v2.selection.playability==Playability.REFERENCE,"Compact timber reference cannot become operational")
	await click(v2.all_plans)
	ck(v2.matches.is_empty(),"Compact default water category hides timber reference")
	print("BUILD_CATEGORY_GATE_QA checks=",checks," failures=",failures," starter=",starter.size()," developer=",playable_count+reference_count)
	p2.queue_free();compact.close_site_clearance();await frames();quit(int(failures>0))
