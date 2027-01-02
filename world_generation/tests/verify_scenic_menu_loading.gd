extends SceneTree
## Real menu and loading presentation. No world/renderer test stubs for the
## views; exercise actual controls and actual saved-prefs entry.
const Menu=preload("res://game/ui/main_menu.tscn")
const Loading=preload("res://game/ui/loading_progress.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("run")
func ck(condition:bool,why:String)->void:
	checks+=1
	if not condition:failures+=1;push_error(why)
func frames(n:int=5)->void:
	for i in n:await process_frame
func run()->void:
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(720,480)
	var base:="user://menu_season_qa_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var menu=Menu.instantiate();menu.storage=Storage.new(base);root.add_child(menu)
	await frames(10)
	var title=menu.find_child("GameWordmark",true,false) as Label
	var art:TextureRect=menu._city_art
	var weather=menu._seasonal_backdrop
	var scenic=menu._scenic_display
	ck(title!=null and title.text=="OriginFall" and title.is_visible_in_tree(),"Exact game name appears over full-bleed backdrop")
	ck(art.texture!=null and art.texture.get_size()==Vector2(1280,720),"Original city render, not generic backdrop")
	ck(art.mouse_filter==Control.MOUSE_FILTER_IGNORE and weather.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Scenic ornaments do not intercept actual input")
	ck(weather.is_processing() and weather._particles.size()==24 and weather.get_child_count()==0,"Actual bounded ornament layer")
	var crest:Control=menu.find_child("OriginFallSettlementCrest",true,false)
	var resume:Button=menu.find_child("ContinueButton",true,false)
	ck(crest!=null and crest.is_visible_in_tree() and resume.disabled and menu.find_child("LanguageButton",true,false)==null,"Original brand and disabled Continue only when there is no save, no language control")
	var metrics:Dictionary=scenic.metrics()
	ck(metrics.ready and metrics.active and metrics.triangles>1000 and metrics.triangles<=scenic.MAX_TRIANGLES and metrics.mesh_instances<=scenic.MAX_MESH_INSTANCES and metrics.surfaces<=scenic.MAX_SURFACES and metrics.viewport_pixels<=scenic.MAX_PIXELS,"Actual bounded 3D display resource counts")
	ck((metrics.authored_instances==9 if ResourceLoader.exists(scenic.HOUSING_PACK,"PackedScene") else metrics.authored_instances==0),"Uses real existing housing roles when the pack is staged; bounded fallback when absent")
	ck(metrics.yards==1 and metrics.farms==2 and scenic._viewport.own_world_3d and scenic._viewport.get_child_count()==1,"Real yard/farm assets and isolated presentation-only scene")
	var first:Vector3=metrics.camera
	var updates:int=metrics.render_updates
	for i in 10:scenic._process(.1)
	ck(scenic.metrics().camera.distance_to(first)>.01 and scenic.metrics().render_updates>updates,"Real camera moves in actual 3D scene")
	var old_updates:int=scenic.metrics().render_updates
	for i in 15:scenic._process(.001)
	ck(scenic.metrics().render_updates==old_updates,"Tiny intervals do not schedule unbounded rendering")
	root.size=Vector2i(2400,1080);await frames()
	ck(scenic.metrics().viewport_pixels<=scenic.MAX_PIXELS,"High-resolution window keeps display viewport allocation bounded")
	root.size=Vector2i(640,320);await frames()
	ck(scenic.metrics().viewport_pixels<=640*320,"Compact physical viewport does not over-render logical canvas")
	root.size=Vector2i(720,480);await frames()
	for i in 4:
		weather.set_season(i);menu._refresh_backdrop()
		ck(weather.season_name()==["Spring","Summer","Autumn","Winter"][i] and weather._particles.size()==24,"All seasons share fixed allocation")
		ck(art.modulate==weather.scene_tint(),"Real rendered tint follows selected season")
		menu._seasonal_backdrop._process(0.2)
		ck(weather._particles.all(func(p):return p.x>=0 and p.x<1 and p.y>=0 and p.y<1),"Animated ornaments stay bounded")
	menu.find_child("PlayButton",true,false).pressed.emit();await frames()
	ck(not weather.is_processing() and not weather.visible and menu.page==menu.Page.PLAY and not scenic.metrics().ready and scenic.metrics().viewport_pixels==0,"Ornaments and 3D render targets released on world selection")
	menu.find_child("BackButton",true,false).pressed.emit();await frames()
	ck(weather.is_processing() and menu.page==menu.Page.HOME and scenic.metrics().ready,"Return restores actual scenic animation")
	menu.hide();await frames()
	ck(not weather.is_processing() and art.texture==null and menu._city_scrim.texture==null and not scenic.is_processing() and scenic.metrics().viewport_pixels==0 and scenic.metrics().mesh_instances==0,"Hidden main menu releases backdrop and all 3D resources")
	menu.show();await frames(10)
	ck(weather.is_processing() and art.texture!=null and scenic.metrics().ready,"Returning from world reconstructs only the bounded display")
	var curtain=Loading.new();root.add_child(curtain)
	curtain.start_art()
	curtain.show_phase("Preparing terrain…","Actual work",0.37)
	await frames()
	var bar=curtain._bar
	ck(is_equal_approx(bar.actual_filled_fraction(),0.37) and not bar.indeterminate,"Water level uses exact observed fraction")
	curtain.show_phase("Preparing nearby residents…","Unknown")
	ck(bar.indeterminate and is_zero_approx(bar.value) and is_zero_approx(bar.actual_filled_fraction()),"Indeterminate phase cannot imply completion or retain stale fill")
	curtain.show_phase("Streaming terrain…","Actual work",1.0)
	ck(is_equal_approx(bar.actual_filled_fraction(),1.0),"Completed vessel uses exact caller observation")
	curtain.show_failure("Missing fixture")
	ck(not bar.visible and not bar.is_processing() and curtain._retry.visible,"Failed load does not show fake progress")
	curtain.show_phase("Retrying…","Real new request",0.05)
	ck(bar.visible and bar.is_processing() and is_equal_approx(bar.actual_filled_fraction(),0.05),"Retry begins with observed new fraction")
	curtain.hide_progress();await frames()
	ck(not bar.is_processing() and not curtain.is_showing(),"Hidden loading surface does not animate")
	curtain.queue_free();menu.queue_free();await frames()
	print("SCENIC_MENU_LOADING_QA checks=",checks," failures=",failures," seasons=4 particles=24")
	quit(1 if failures else 0)
