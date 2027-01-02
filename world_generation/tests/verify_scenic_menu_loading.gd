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
	ck(title!=null and title.text=="ORIGINFALL" and title.is_visible_in_tree(),"Exact game name appears over full-bleed backdrop")
	ck(art.texture!=null and art.texture.get_size()==Vector2(1280,720),"Original city render, not generic backdrop")
	ck(art.mouse_filter==Control.MOUSE_FILTER_IGNORE and weather.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Scenic ornaments do not intercept actual input")
	ck(weather.is_processing() and weather._particles.size()==24 and weather.get_child_count()==0,"Actual bounded ornament layer")
	for i in 4:
		weather.set_season(i);menu._refresh_backdrop()
		ck(weather.season_name()==["Spring","Summer","Autumn","Winter"][i] and weather._particles.size()==24,"All seasons share fixed allocation")
		ck(art.modulate==weather.scene_tint(),"Real rendered tint follows selected season")
		menu._seasonal_backdrop._process(0.2)
		ck(weather._particles.all(func(p):return p.x>=0 and p.x<1 and p.y>=0 and p.y<1),"Animated ornaments stay bounded")
	menu.find_child("PlayButton",true,false).pressed.emit();await frames()
	ck(not weather.is_processing() and not weather.visible and menu.page==menu.Page.PLAY,"Ornaments inactive on world selection")
	menu.find_child("BackButton",true,false).pressed.emit();await frames()
	ck(weather.is_processing() and menu.page==menu.Page.HOME,"Return restores scenic animation")
	menu.hide();await frames()
	ck(not weather.is_processing() and art.texture==null and menu._city_scrim.texture==null,"Hidden main menu releases backdrop and pauses ornaments")
	menu.show();await frames(10)
	ck(weather.is_processing() and art.texture!=null,"Returning from world loads same backdrop without a second scene")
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
