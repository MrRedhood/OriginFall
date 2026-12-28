extends SceneTree
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
const Controller=preload("res://game/scripts/auto_graphics_quality.gd")
const GraphicsPanel=preload("res://game/scripts/preview_quality_panel.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
var checks:=0
var failures:=0
var now:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func feed(c,gap:int,seconds:float,eligible:bool=true)->void:
	for _i in range(ceili(seconds*1000000.0/float(gap))):
		now+=gap;c.sample(now,eligible)
func run()->void:
	var manual:Dictionary={"schema":1,"profile":"high","fps_cap":60}
	var auto:Dictionary=Profiles.with_auto(manual,true)
	ck(Profiles.is_valid(manual) and not Profiles.automatic(manual),"legacy graphics remain exact manual")
	ck(Profiles.normalize(manual)==manual,"legacy schema unchanged")
	ck(Profiles.is_valid(auto) and auto=={"schema":2,"profile":"high","fps_cap":60,"auto_quality":true},"explicit adaptive schema")
	ck(not Profiles.is_valid({"schema":2,"profile":"high","fps_cap":60,"auto_quality":1}),"non-boolean policy rejected")
	ck(not Profiles.is_valid({"schema":2,"profile":"high","fps_cap":60}),"missing policy rejected")
	ck(not Profiles.is_valid({"schema":1,"profile":"high","fps_cap":60,"auto_quality":true}),"malformed legacy settings rejected")
	var c=Controller.new()
	ck(c.configure(auto) and c.profile()=="low" and c.maximum_profile()=="high","adaptive starts existing Performance tier")
	ck(c.effective_preferences().fps_cap==60,"cap not altered")
	feed(c,16667,18.0);ck(c.profile()=="low","no premature recovery")
	feed(c,16667,4.0);ck(c.profile()=="balanced","sustained stable recovery one tier")
	feed(c,16667,21.0);ck(c.profile()=="balanced","cooldown and long recovery avoid oscillation")
	feed(c,16667,6.0);ck(c.profile()=="high","sustained recovery reaches ceiling")
	feed(c,50000,2.5);ck(c.profile()=="high","one slow interval never degrades")
	feed(c,50000,5.0);ck(c.profile()=="balanced","sustained slow 2 windows reduces one tier")
	feed(c,1000000,10.0);ck(c.profile()=="low","continued severe stutter reduces to minimum")
	feed(c,50000,20.0);ck(c.profile()=="low","floor respected")
	feed(c,16667,18.0)
	var changes:int=c.changes
	c.sample(now+10000000,true);now+=10000000
	ck(c.changes==changes and c.profile()=="low","long interruption resets observation without transition")
	feed(c,16667,7.0);ck(c.profile()=="low","interrupted partial recovery is not retained")
	feed(c,16667,30.0,false);ck(c.profile()=="low" and c.changes==changes,"ineligible map/save/background does not adapt")
	feed(c,16667,19.0);ck(c.profile()=="low","resume starts fresh observation window")
	feed(c,16667,3.0);ck(c.profile()=="balanced","fresh resumed stable recovery")
	# Explicit low ceiling remains low even after unlimited fast synthetic frames.
	ck(c.configure(Profiles.with_auto({"schema":1,"profile":"low","fps_cap":35},true)),"low cap")
	feed(c,28571,60.0);ck(c.profile()=="low" and c.changes==0 and c.effective_preferences().fps_cap==35,"low ceiling and chosen low FPS cap preserved")
	ck(c.configure(Profiles.with_auto({"schema":1,"profile":"balanced","fps_cap":35},true)),"35 FPS user ceiling")
	feed(c,28571,25.0);ck(c.profile()=="balanced","35 capped cadence qualifies as stable")
	feed(c,28571,45.0);ck(c.profile()=="balanced","selected Balanced maximum respected")
	ck(c.configure(manual),"manual high")
	feed(c,100000,60.0);ck(c.profile()=="high" and c.changes==0 and not c.enabled(),"manual choice never adapts")
	var base:="user://auto_graphics_test_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var store:=Storage.new(base)
	ck(store.write_settings({"schema":2,"master_volume":0.5,"menu_scale":1.25,"graphics":auto}),"actual auto preference persisted")
	ck(store.read_settings().graphics==auto,"read exact user ceiling, not effective tier")
	var panel:=GraphicsPanel.new();root.add_child(panel);await process_frame
	panel.set_preferences(auto)
	ck(panel.auto_choice.button_pressed and panel.profile_choice.selected==2 and panel.profile_title.text.contains("Maximum"),"actual UI clearly indicates maximum")
	var old_fps:=Engine.max_fps;var old_time:=Engine.time_scale
	var changes_ui:Array=[]
	panel.preferences_changed.connect(func(p):changes_ui.append(p))
	panel.auto_choice.button_pressed=false
	ck(changes_ui.size()==1 and not Profiles.automatic(panel.preferences()) and panel.preferences().profile=="high","toggle manual retains chosen tier")
	ck(Engine.max_fps==old_fps and Engine.time_scale==old_time,"uncommitted toggle cannot modify engine or simulation")
	var manual_store:=panel.preferences()
	ck(store.write_settings({"schema":2,"master_volume":0.5,"menu_scale":1.25,"graphics":manual_store}) and store.read_settings().graphics==manual_store,"persist explicit manual switch")
	ck(not Profiles.automatic(store.read_settings().graphics),"manual selection remains manual after reload")
	ck(store.write_settings({"schema":2,"master_volume":0.5,"menu_scale":1.0,"graphics":manual}) and store.read_settings().graphics==manual,"legacy manual persisted without silent migration")
	panel.queue_free();await process_frame
	print("AUTO_GRAPHICS_UNIT checks=",checks," failures=",failures," synthetic_timestamps_only=true")
	quit(1 if failures else 0)
