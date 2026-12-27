extends SceneTree
const World=preload("res://planet_world.gd")
const Atlas=preload("res://planet_atlas_catalog.gd")
const AtlasPanel=preload("res://game/scripts/planet_atlas_panel.gd")
const REFERENCE_HASH="b7886e16474389b3ef54d3630ed58892852770dc94515af203a6e8dc964cdfb9"
var errors:=0
var checks:=0
var calls:Array=[]
func ck(value:bool,message:String)->void:
	checks+=1
	if not value:
		errors+=1
		push_error(message)

func _initialize()->void:
	call_deferred("_run")

func _complete(catalog:Atlas,query:Dictionary)->Dictionary:
	var n:=0
	while not bool(query.get("done",false)) and n<1000:
		var state:=catalog.scan_step(query,1000000)
		ck(state.get("ok",false),"query step succeeds")
		ck(int(state.examined)<=Atlas.CHUNK_LIMIT,"query per-step bound respected")
		if not state.get("ok",false):break
		n+=1
	ck(bool(query.get("done",false)),"bounded search terminates")
	return catalog.page(query,0,Atlas.MAX_PAGE_SIZE)

func _expected_arrays(w:World)->Array:
	var f=w.features
	return [f.oceans,f.mountains,f.rivers,f.lakes,f.forests,f.deposits,f.caves,f.rocks]

func _all_digest(catalog:Atlas,w:World)->String:
	var q:=catalog.begin_query()
	var arrays:=_expected_arrays(w)
	var hash:=HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	var cursor:=0
	var current_group:=0
	var group_row:=0
	var first:=catalog.page(q,0,1000000)
	ck(int(first.page_size)==Atlas.MAX_PAGE_SIZE and first.rows.size()==Atlas.MAX_PAGE_SIZE,"absurd page size is clamped")
	for p in range(int(first.page_count)):
		var page:=catalog.page(q,p,Atlas.MAX_PAGE_SIZE)
		ck(page.rows.size()<=Atlas.MAX_PAGE_SIZE,"all page sizes bounded")
		for row in page.rows:
			var expected:Dictionary=arrays[current_group][group_row]
			var expected_id:="OCN-%04d"%int(expected.id) if current_group==0 else str(expected.id)
			ck(row.group==Atlas.GROUPS[current_group] and row.key==expected_id and row.name==expected.name and row.source_id==expected.id,"all exact registry names/IDs/order")
			hash.update((str(row.group)+"|"+str(row.key)+"|"+str(row.name)+"\n").to_utf8_buffer())
			cursor+=1
			group_row+=1
			if group_row>=arrays[current_group].size():
				current_group+=1
				group_row=0
	ck(cursor==Atlas.TOTAL and current_group==8,"all 24836 distinct named feature rows enumerated")
	return hash.finish().hex_encode()

func _detail_check(catalog:Atlas,w:World,key:String,group:String)->Dictionary:
	var d:=catalog.detail(key)
	ck(not d.is_empty(),"detail "+key)
	if d.is_empty():return {}
	ck(d.developer_only and d.group==group and d.seed==w.world_seed,"detail is developer-only and correct active seed")
	var lat:=float(d.location.latitude_radians)
	var lon:=float(d.location.longitude_radians)
	var cell:=w.cell(lat,lon)
	var i:int=cell.y*World.WIDTH+cell.x
	ck(i==int(d.location.cell),"precise coordinate routes to original atlas cell "+key)
	ck(d.environment_province_id==w.environment.provinces[i] and d.environment_province_name==w.environment.profiles[int(w.environment.provinces[i])].name,"actual generated environment habitat at locate point")

	var point:=catalog.locate(key,catalog.revision())
	ck(point.key==key and point.latitude_radians==lat and point.longitude_radians==lon,"locate returns raw exact radians "+key)
	ck(catalog.locate(key,catalog.revision()-1).is_empty(),"stale locate request rejected")
	return d

func _run()->void:
	var started:=Time.get_ticks_msec()
	var w:=World.new()
	ck(w.load_atlas(),"reference world built")
	var catalog:=Atlas.new()
	ck(catalog.bind_world(w),"bind reference world")
	ck(catalog.count()==24836,"exact total count")
	var expected_counts:=[3,325,653,884,5683,7894,3452,5942]
	for i in range(Atlas.GROUPS.size()):
		var group:=Atlas.GROUPS[i]
		var q:=catalog.begin_query("",group)
		var page:=catalog.page(q,0,20)
		ck(q.done and q.virtual and q.matches.is_empty(),"empty category query avoids scan and allocation")
		ck(catalog.group_count(group)==expected_counts[i] and page.total==expected_counts[i],"exact category count "+group)
		var last:=catalog.page(q,2147483647,20)
		ck(last.page==last.page_count-1 and last.last==expected_counts[i],"out of range page clamps")
	var hash:=_all_digest(catalog,w)
	ck(hash==REFERENCE_HASH,"reference names match independent exported seed registry digest")
	print("ATLAS_REFERENCE_NAMES ",hash)
	var peak:=_detail_check(catalog,w,"MTN-0001","mountain")
	ck(peak.name=="Mardell Peak" and int(peak.known.height_m)==230000 and peak.location.latitude_radians==w.features.mountains[0].lat and peak.location.longitude_radians==w.features.mountains[0].lon,"named 230 km summit and own coordinates")
	var lake:=_detail_check(catalog,w,"LAK-0001","lake")
	ck(lake.name=="Valara Lake" and lake.known.freshwater and lake.known.radius_m==w.features.lakes[0].radius_m,"freshwater lake radius source")
	var salt:=_detail_check(catalog,w,"LAK-0343","lake")
	ck(not salt.known.freshwater,"saline subtype source")
	var river:=_detail_check(catalog,w,"RIV-0001","river")
	ck(river.name=="Iririn River" and river.known.path_cell_count==w.features.rivers[0].path.size() and river.location.cell==w.features.rivers[0].source_cell,"headwater and real route length in cells")
	var mouth_cell:=w.cell(river.known.mouth_latitude_radians,river.known.mouth_longitude_radians)
	ck(mouth_cell.y*World.WIDTH+mouth_cell.x==river.known.mouth_cell and w.atlas[river.known.mouth_cell*World.RECORD]==river.known.destination_ocean_source_id,"river mouth exact route to known ocean")
	var forest:=_detail_check(catalog,w,"FOR-00001","forest")
	ck(forest.known.area_km2==10000000000 and forest.known.cell_count==500 and forest.known.forest_type==w.features.forests[0].type and forest.location.cell==w.features.forests[0].cells[0],"largest forest area and representative cell")
	var deposit:=_detail_check(catalog,w,"DEP-00001","deposit")
	ck(deposit.name=="Zellor Deposit" and deposit.known.grade_fraction==w.features.deposits[0].grade_fraction and not deposit.known.has("quantity") and not deposit.known.has("stock"),"deposit grade is data, no invented stock")
	var cave:=_detail_check(catalog,w,"CAV-00001","cave")
	ck(cave.name=="Ashnar Cave" and cave.known.exterior_only and cave.known.entrance_width_m==w.features.caves[0].entrance_width_m,"cave exterior source")
	var rock:=_detail_check(catalog,w,"RCK-00001","rock")
	ck(rock.name=="Aerren Rock" and rock.known.height_m==9000.0,"largest rock source height")
	for i in range(1,4):
		var ocean:=_detail_check(catalog,w,"OCN-%04d"%i,"ocean")
		ck(ocean.source_id==i and ocean.name==w.features.oceans[i-1].name and ocean.known.area_km2==w.features.oceans[i-1].area_km2 and w.atlas[int(ocean.location.cell)*World.RECORD]==i,"ocean representative coordinate belongs to real source basin")
	ck(catalog.detail("MTN-0000").is_empty() and catalog.detail("DEP-7894").is_empty() and catalog.detail("OCN-0004").is_empty() and catalog.detail("FOR-99999").is_empty() and catalog.detail("RIV-+001").is_empty(),"strict invalid IDs rejected")
	ck(not catalog.begin_query("x","unknown").valid,"invalid category rejected")
	var query:=catalog.begin_query("mArDeLl pEaK","all")
	ck(not catalog.page(query).ok,"incomplete search cannot produce stale partial results")
	var result:=_complete(catalog,query)
	ck(result.total==1 and result.rows[0].key=="MTN-0001","case-insensitive exact named search")
	var forged:=catalog.begin_query("lead","deposit")
	forged.cursor=-1
	ck(not catalog.scan_step(forged).ok,"invalid cursor state rejected safely")
	var forged_page:=catalog.begin_query("lead","deposit")
	_complete(catalog,forged_page)
	if forged_page.matches.size()>0:
		var invalid_matches:PackedInt32Array=forged_page.matches
		invalid_matches[0]=-1
		forged_page.matches=invalid_matches
		ck(not catalog.page(forged_page).ok,"invalid caller-owned result index rejected")
	var source_height:int=int(w.features.mountains[0].height_m)
	peak.known.height_m=1
	ck(catalog.detail("MTN-0001").known.height_m==source_height and w.features.mountains[0].height_m==source_height,"returned detail is independent immutable-by-contract snapshot")
	peak=catalog.detail("MTN-0001")
	var id_query:=catalog.begin_query("DEP-07894","deposit")
	var id_result:=_complete(catalog,id_query)
	ck(id_result.total==1 and id_result.rows[0].key=="DEP-07894","last deposit ID searchable")
	var no_query:=catalog.begin_query("impossible-object-name-abc123","all")
	var no_result:=_complete(catalog,no_query)
	ck(no_result.total==0 and no_result.rows.is_empty() and no_result.first==0 and no_result.last==0,"no matches returns safe empty page")
	var fresh_query:=catalog.begin_query("freshwater","lake")
	ck(_complete(catalog,fresh_query).total==342,"freshwater query exact")
	var salt_query:=catalog.begin_query("saline","lake")
	ck(_complete(catalog,salt_query).total==542,"saline query exact")
	var lead_query:=catalog.begin_query("lead sedimentary basin","deposit")
	var actual_lead:=0
	for r in w.features.deposits:
		if r.type=="lead" and r.geology=="sedimentary basin":actual_lead+=1
	ck(_complete(catalog,lead_query).total==actual_lead,"actual geology/type query exact")
	var tiny_budgets:=catalog.begin_query("lead sedimentary basin","deposit")
	var iterations:=0
	while not tiny_budgets.done:
		var step:=catalog.scan_step(tiny_budgets,37,1000)
		ck(step.ok and int(step.examined)<=37,"small/time-budget search bounded")
		iterations+=1
		if iterations>1000:break
	ck(tiny_budgets.done and tiny_budgets.matches==lead_query.matches and tiny_budgets.total==lead_query.total,"query results deterministic across permitted budget/time scheduling")

	var bounded:=catalog.begin_query("x".repeat(500)+" extra","all")
	ck(bounded.tokens.size()==1 and bounded.tokens[0].length()==Atlas.MAX_QUERY_CHARS,"oversize query input trimmed")
	# Actual developer UI controls, page navigation, selection and signal.
	var panel:=AtlasPanel.new()
	root.add_child(panel)
	await process_frame
	panel.locate_requested.connect(func(key,lat,lon,seed):calls.append([key,lat,lon,seed]))
	ck(panel.bind_world(w) and panel.open_atlas(),"open real atlas UI")
	ck(panel.rows.item_count==Atlas.PAGE_SIZE and panel.title_label.text.contains("Developer"),"default page bounded and clearly developer view")
	await process_frame
	var panel_rect:=panel.get_global_rect()
	var viewport_rect:=root.get_visible_rect()
	ck(viewport_rect.encloses(panel_rect),"actual panel fits app logical viewport")
	ck(panel.rows.item_count<=Atlas.MAX_PAGE_SIZE and panel.find_children("*","Label",true,false).size()<15,"bounded controls and no all-feature label nodes")
	ck(panel.close_button.size.y>=44 and panel.prev_button.size.y>=44 and panel.next_button.size.y>=44,"mobile button touch targets")
	print("ATLAS_UI_LAYOUT viewport=",viewport_rect," panel=",panel_rect," list=",panel.rows.get_global_rect())

	panel.next_button.pressed.emit()
	ck(panel.rows.item_count==Atlas.PAGE_SIZE and panel.page_label.text.begins_with("2 /"),"next page button")
	panel.prev_button.pressed.emit()
	ck(panel.page_label.text.begins_with("1 /"),"previous page button")
	panel.category_picker.select(2)
	panel.category_picker.item_selected.emit(2)
	ck(panel.rows.item_count==Atlas.PAGE_SIZE and panel.result_label.text.begins_with("325 matching"),"actual category option filter")
	panel.search_edit.text="MTN-0001"
	panel.search_edit.text_changed.emit("MTN-0001")
	ck(panel.rows.item_count==0 and panel.next_button.disabled,"search invalidates old visible rows immediately")
	panel.search_edit.text_submitted.emit("MTN-0001")
	var frame_count:=0
	while panel.is_processing() and frame_count<120:
		await process_frame
		frame_count+=1
	ck(panel.rows.item_count==1 and panel.rows.get_item_metadata(0)=="MTN-0001","actual search control and bounded frame search")
	panel.rows.select(0)
	panel.rows.item_selected.emit(0)
	ck(panel.detail_view.visible and not panel.browse_view.visible and panel.detail_body.text.contains("230000"),"tap exact explorer result opens actual detail UI")
	panel.locate_button.pressed.emit()
	ck(calls.size()==1 and calls[0][0]=="MTN-0001" and calls[0][1]==peak.location.latitude_radians and calls[0][2]==peak.location.longitude_radians and calls[0][3]==w.world_seed,"locate emits injected signal with exact raw coordinates; no world mutation")
	panel.back_button.pressed.emit()
	ck(panel.browse_view.visible and panel.rows.item_count==1,"back preserves exact filtered page")
	panel.rows.select(0)
	panel.rows.item_selected.emit(0)
	var stale:=catalog.begin_query("mountain","all")
	var old_revision:=catalog.revision()
	var old_seed:=w.world_seed
	var old_hash:=hash
	var immutable_hash:=_all_digest(catalog,w)
	ck(immutable_hash==old_hash,"developer atlas actions do not mutate feature registry")

	var new_world:=World.new()
	ck(new_world.new_world(1234567),"real different seed generated")
	ck(catalog.bind_world(new_world) and panel.bind_world(new_world),"new seed rebind")
	ck(not catalog.scan_step(stale).ok and catalog.locate("MTN-0001",old_revision).is_empty(),"stale search and locate invalidated")
	panel.locate_button.pressed.emit()
	ck(calls.size()==1,"stale UI selection cannot jump after rebind")
	var new_hash:=_all_digest(catalog,new_world)
	ck(new_hash!=old_hash and new_world.world_seed!=old_seed,"different seed has different actual named registry")
	var new_peak:=_detail_check(catalog,new_world,"MTN-0001","mountain")
	ck(new_peak.name==new_world.features.mountains[0].name and new_peak.location.latitude_radians==new_world.features.mountains[0].lat,"new seed details follow new registry")
	print("ATLAS_NEW_NAMES ",new_hash)
	ck(panel.open_atlas() and panel.rows.item_count==Atlas.PAGE_SIZE,"new seed reset UI to bounded first page")
	panel.rows.item_selected.emit(0)
	panel.locate_button.pressed.emit()
	ck(calls.size()==2 and calls[1][0]=="OCN-0001" and calls[1][3]==new_world.world_seed,"new seed ocean locate actual UI signal")
	var routed:=new_world.cell(calls[1][1],calls[1][2])
	ck(new_world.atlas[(routed.y*World.WIDTH+routed.x)*World.RECORD]==1,"new ocean actual cell route")
	panel.close_button.pressed.emit()
	ck(not panel.visible and not panel.is_processing(),"close stops query work")
	root.remove_child(panel);panel.free()
	print("ATLAS_QA checks=",checks," failures=",errors," elapsed_ms=",Time.get_ticks_msec()-started)
	quit(1 if errors else 0)
