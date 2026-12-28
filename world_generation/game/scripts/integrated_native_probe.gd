extends Node
## Passive observation in isolated native-enabled developer APK; no commands,
## stock, clock or menu control. CI drives actual on-screen buttons via adb.
var _last_sig:=""
var _last_at:=0
var _sequence:=0

func _center(c:Control)->Array[int]:
	var p:Vector2=c.get_screen_transform()*(c.size*0.5)
	return [roundi(p.x),roundi(p.y)]

func _button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var result:=_button(child,caption)
		if result!=null:return result
	return null

func _emit(marker:String,report:Dictionary)->void:
	var sig:=marker+JSON.stringify(report)
	if sig==_last_sig:return
	_last_sig=sig
	_sequence+=1
	report["sequence"]=_sequence
	print(marker,JSON.stringify(report))

func _process(_delta:float)->void:
	var now:=Time.get_ticks_msec()
	if now-_last_at<180:return
	_last_at=now
	var active:=get_tree().current_scene
	if active==null or not str(active.scene_file_path).ends_with("world_menu_controller.tscn"):return
	var world:Node=active.world
	var canonical:=ClassDB.class_exists("OriginAICanonicalWorld")
	var workforce:=ClassDB.class_exists("OriginAIWorkforce")
	if world==null:
		var menu:Control=active.menu
		var play:=menu.find_child("PlayButton",true,false)
		if play is Button and play.is_visible_in_tree() and play.size.x>1:
			_emit("ORIGINFALL_NATIVE_HOME ",{"play":_center(play),"canonical_extension":canonical,"workforce_extension":workforce,"os":OS.get_name()})
			return
		var native_button:=menu.find_child("NativeSettlementButton",true,false)
		if native_button is Button and native_button.is_visible_in_tree() and native_button.size.x>1:
			var scroll:ScrollContainer=menu.scroll
			var view:=scroll.get_global_rect()
			var center:Vector2=native_button.get_global_rect().get_center()
			var upper:=scroll.get_screen_transform()*Vector2(scroll.size.x*0.5,scroll.size.y*0.24)
			var lower:=scroll.get_screen_transform()*Vector2(scroll.size.x*0.5,scroll.size.y*0.80)
			_emit("ORIGINFALL_NATIVE_PLAY ",{"native_button":_center(native_button),"enabled":not native_button.disabled,"in_scroll_view":view.has_point(center),"swipe_start":[roundi(lower.x),roundi(lower.y)],"swipe_end":[roundi(upper.x),roundi(upper.y)]})
		return
	if not str(world.scene_file_path).ends_with("native_canonical_preview.tscn"):return
	var buttons:Dictionary={}
	for caption in ["New founders","+1 day","Save","Load","Inspect","Menu"]:
		var button:=_button(world,caption)
		if button!=null and button.is_visible_in_tree() and button.size.x>1 and not button.disabled:buttons[caption]=_center(button)
	var state:Dictionary=world.session.last_state
	var names:Array[String]=[]
	var ids:Array[String]=[]
	for id in world.rows:
		ids.append(str(id));names.append(str(world.rows[id].display_name))
	names.sort();ids.sort()
	var report:Dictionary={"schema":1,"canonical_extension":canonical,"workforce_extension":workforce,"scene":"native_canonical_preview","buttons":buttons,"population":int(state.get("humans",-1)),"day":int(state.get("day",-1)),"pending_days":int(state.get("pending_days",-1)),"hash":str(state.get("hash","")),"ids":ids,"names":names,"inspect_close":world.inspect_close,"terrain_chunks":world.terrain_nodes.size(),"terrain_expected":world.terrain_stream.wanted.size(),"terrain_pending":world.terrain_stream.pending.size(),"terrain_matches_plan":world.terrain_nodes.size()==world.terrain_stream.wanted.size() and world.terrain_stream.wanted.all(func(c):return world.terrain_nodes.has(c)),"visual_nodes":world.visual_nodes.size(),"status":str(world.last_status),"renderer":RenderingServer.get_current_rendering_method(),"os":OS.get_name()}
	_emit("ORIGINFALL_NATIVE_STATE ",report)
