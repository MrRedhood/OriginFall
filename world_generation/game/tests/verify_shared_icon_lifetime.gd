extends SceneTree
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const GuidePanel=preload("res://game/scripts/recipe_book_panel.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
var checks:=0
var failures:=0
func ck(value:bool,label:String)->void:
	checks+=1
	if not value:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func atlas_id(icon:TextureRect)->int:
	return icon.texture.atlas.get_instance_id() if icon.texture is AtlasTexture else 0
func cache_state(source)->Dictionary:
	var r={}
	for name in source.order:
		var t:Texture2D=source._cache[name]
		r[name]={"id":t.get_instance_id(),"pixels":int(t.get_width()*t.get_height()),"rgba_estimate":int(t.get_width()*t.get_height()*4)}
	return r
func wait_world(menu)->bool:
	var end:=Time.get_ticks_msec()+150000
	while Time.get_ticks_msec()<end:
		var sc=menu.world
		if sc!=null and sc.living!=null and sc.living.ready_for_life and sc.workshop.ready and sc.living.focus_job==null:return true
		await create_timer(.05).timeout
	return false
func run()->void:
	root.size=Vector2i(960,600);await process_frame
	var menu=Controller.instantiate();root.add_child(menu);await process_frame
	menu.menu.find_child("PlayButton",true,false).pressed.emit()
	var seed:LineEdit=menu.menu.find_child("WorldSeed",true,false);seed.text="20261227";seed.text_changed.emit(seed.text)
	menu.menu.find_child("StartNewButton",true,false).pressed.emit()
	await menu.await_world_instance()
	ck(await wait_world(menu),"actual current world is ready")
	if menu.world==null or not menu.world.workshop.ready:quit(1);return
	var sc=menu.world;sc.living.game_speed=0.0
	var p=sc.profile_panel;var g=sc.recipe_book
	var source=p.visuals
	ck(source==g.visuals,"actual preview injects exactly one provider")
	var actual_refs:int=source.index.assets.size()+source.index.resources.size()
	ck(source.index.packs.size()<=32 and actual_refs>=578,"current actual expanded icon catalog")
	var state:Dictionary=sc.workshop.production.snapshot()
	var construction_state:Dictionary=sc.workshop.construction.snapshot()
	var id:="APE-000001"
	ck(p.open_profile(sc.profile_catalog.inspect(id)) and p.visible and atlas_id(p.icon)!=0,"actual profile open with original exact icon")
	var first_id:=atlas_id(p.icon);var first_ref:WeakRef=weakref(p.icon.texture.atlas)
	p.reference_button.pressed.emit()
	ck(g.visible and g.selected_id==id and not p.visible,"actual profile-to-guide signal path switches view")
	ck(atlas_id(g.icon)==first_id,"same pack reuses identical actual decoded atlas object")
	ck(p.icon.texture==null and not p.icon.visible,"closed profile releases icon texture")
	var region:Rect2=g.icon.texture.region
	sc._toggle_recipe_book()
	ck(not g.visible and g.icon.texture==null and g.selected_id==id,"actual guide toggle hides/releases but retains reference")
	sc._toggle_recipe_book()
	ck(g.visible and g.icon.texture!=null and atlas_id(g.icon)==first_id and g.icon.texture.region==region,"guide reopens exact selected icon from shared cache")
	# Replay same three-pack sequence as the independently measured old implementation.
	g.hide();ck(p.open_profile(sc.profile_catalog.inspect("PRS-000118")),"second exact material stock profile")
	var material_id:=atlas_id(p.icon);p.close_profile()
	ck(g.open_asset_reference("PFS-000001"),"third exact food stock guide")
	var food_id:=atlas_id(g.icon);g.hide()
	await process_frame;await process_frame
	var shared_cache:=cache_state(source)
	ck(shared_cache.size()==2 and material_id!=food_id and source.order.size()==2,"shared cache holds two distinct actual atlas objects")
	ck(first_ref.get_ref()==null,"obsolete atlas no longer retained after eviction")
	ck(p.icon.texture==null and g.icon.texture==null,"both hidden views retain no texture wrapper")
	var rgba_bytes:=0
	for row in shared_cache.values():rgba_bytes+=int(row.rgba_estimate)
	print("SHARED_ICON_MEASURE first_profile_id=",first_id," same_guide=true distinct_cache_objects=",shared_cache.size()," estimated_rgba_bytes=",rgba_bytes," current=",shared_cache)
	# Reopen resource details with genuinely scrollable text. Hide/reopen must not
	# refilter, rebuild details or clear selection/page/list position.
	ck(g.open_resource_reference("dry_firewood") and g.icon.texture!=null,"actual resource icon path")
	await process_frame;await process_frame
	var bar:VScrollBar=g.detail.get_v_scroll_bar()
	var available:=maxf(0.0,bar.max_value-bar.page)
	ck(available>10.0,"actual resource detail has scrollable content")
	bar.value=minf(125.0,available)
	await process_frame
	var saved_scroll:=bar.value
	var old_text:String=g.detail.text;var old_page:int=g._page;var old_search:String=g.search.text;var old_mode:int=g.mode.selected
	var old_selected:PackedInt32Array=g.list.get_selected_items()
	ck(saved_scroll>0.0,"actual nonzero scroll fixture")
	sc._toggle_recipe_book()
	ck(g.icon.texture==null and not g.visible and g.selected_id=="dry_firewood","hidden resource releases wrapper")
	await process_frame;await process_frame
	sc._toggle_recipe_book()
	await process_frame;await process_frame
	ck(g.visible and g.icon.texture!=null and g.selected_id=="dry_firewood","resource icon restored")
	ck(g.detail.text==old_text and g.search.text==old_search and g.mode.selected==old_mode and g._page==old_page and g.list.get_selected_items()==old_selected,"exact unchanged detail/search/mode/page/selection")
	ck(is_equal_approx(bar.value,saved_scroll),"exact preserved detail scroll after real layout")
	print("SHARED_ICON_SCROLL available=",available," before=",saved_scroll," after=",bar.value)
	bar.value=maxf(0.0,bar.max_value-bar.page-2.0);var near_end:=bar.value
	g.hide();await process_frame;await process_frame
	g.open_guide();await process_frame;await process_frame
	ck(is_equal_approx(bar.value,near_end),"near-end scroll remains exact after hide/reopen")
	print("SHARED_ICON_NEAR_END before=",near_end," after=",bar.value)
	# List paging/scroll also survives toggling the guide without re-filtering.
	g.find_reference("");ck(g.select_reference("wild_apple"),"exact ID can select a later resource page")
	await process_frame;await process_frame
	var listbar:VScrollBar=g.list.get_v_scroll_bar()
	var listmax:=maxf(0.0,listbar.max_value-listbar.page)
	ck(listmax>0.0 and g._page>0,"actual paged list can scroll")
	listbar.value=listmax-1.0;var list_before:=listbar.value;var page_before:int=g._page
	g.hide();await process_frame;g.open_guide();await process_frame;await process_frame
	ck(g._page==page_before and g.selected_id=="wild_apple" and is_equal_approx(listbar.value,list_before) and g.icon.texture!=null,"exact page, list scroll and icon survive toggle")
	# Asset, resource and recipe paths retain the same exact selected icon logic.
	ck(g.find_reference("dry_firewood",true)>0 and g.select_reference("dry_firewood") and g.icon.texture!=null,"recipe output icon")
	g.hide();ck(g.icon.texture==null,"hidden recipe releases texture")
	g.open_guide();ck(g.icon.texture!=null and g.selected_id=="dry_firewood","recipe output icon restored")
	ck(g.open_asset_reference("FAU-000001") and g.icon.texture==null and not g.icon.visible,"unknown/missing icon path clears stale texture")
	# A direct hide, not Close, preserves the complete profile and its icon identity.
	g.hide();ck(p.open_profile(sc.profile_catalog.inspect("PFS-000001")),"profile with separate exact icon")
	var p_title:String=p.title_label.text;var p_text:String=p.body.text;var p_rev:int=p.profile_revision
	p.hide();ck(p.icon.texture==null and p.current.asset_id=="PFS-000001","hidden profile preserves selected data while releasing texture")
	p.show();ck(p.icon.texture!=null and p.title_label.text==p_title and p.body.text==p_text and p.profile_revision==p_rev,"profile reopened without re-inspection")
	p.close_profile();ck(p.current.is_empty() and p.icon.texture==null,"explicit close still clears profile state")
	# Direct profile ancestor visibility is also a real CanvasItem lifecycle.
	ck(p.open_profile(sc.profile_catalog.inspect("EST-000003")),"long current stock profile")
	await process_frame;await process_frame
	var profile_bar:VScrollBar=p.body.get_v_scroll_bar()
	var profile_scrollable:=maxf(0.0,profile_bar.max_value-profile_bar.page)
	ck(profile_scrollable>10.0,"actual profile detail can scroll")
	profile_bar.value=maxf(0.0,profile_scrollable-2.0);var profile_scroll:=profile_bar.value
	p.hide();await process_frame;await process_frame
	p.show();await process_frame;await process_frame
	ck(p.icon.texture!=null and is_equal_approx(profile_bar.value,profile_scroll),"direct hidden profile restores near-end scroll")
	sc.ui_root.hide();ck(p.icon.texture==null and not p.is_visible_in_tree(),"ancestor hide releases actual profile texture")
	sc.ui_root.show();ck(p.icon.texture!=null and p.is_visible_in_tree(),"ancestor show restores actual profile texture")
	p.close_profile()
	# Changing/rebinding presentation must release stale wrappers.
	g.open_resource_reference("wild_apple");ck(g.icon.texture!=null,"valid selection before re-filter")
	g.find_reference("no-such-stock-profile");ck(g.icon.texture==null and g.selected_id.is_empty(),"filter reset releases stale texture")
	ck(sc.workshop.production.snapshot()==state and sc.workshop.construction.snapshot()==construction_state,"all display actions leave authoritative stock/construction unchanged")
	# Standalone callers retain independent default providers and injection support.
	var isolated_p=ProfilePanel.new();var isolated_g=GuidePanel.new();root.add_child(isolated_p);root.add_child(isolated_g)
	ck(isolated_p.visuals!=isolated_g.visuals,"standalone default providers remain isolated")
	isolated_p.queue_free();isolated_g.queue_free()
	var injected=Visuals.new();var test_p=ProfilePanel.new(injected);var test_g=GuidePanel.new(injected)
	root.add_child(test_p);root.add_child(test_g);ck(test_p.visuals==test_g.visuals and test_p.visuals==injected,"standalone injection works")
	test_p.queue_free();test_g.queue_free();injected=null
	var lifetime:WeakRef=weakref(source);source=null
	sc.world_return.emit();await process_frame;await process_frame
	ck(menu.world==null and lifetime.get_ref()==null,"per-world shared provider released on actual world return")
	ck(is_instance_valid(menu.audio_director) and menu.audio_director.audio_snapshot().music_playing,"Actual return-to-menu soundtrack active before fixture teardown")
	ck(await menu.audio_director.drain_shutdown(),"Actual menu teardown drains detached audio-server decoder before controller disposal")
	ck(menu.audio_director.shutdown_drained() and not menu.audio_director.audio_snapshot().music_loaded and menu.audio_director.audio_snapshot().simultaneous==0,"No retained playable audio stream at menu controller teardown")
	menu.queue_free();await process_frame;await process_frame
	print("SHARED_ICON_LIFETIME checks=",checks," failures=",failures," exact_refs=",actual_refs)
	quit(1 if failures else 0)
