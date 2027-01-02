extends SceneTree
const Director=preload("res://game/scripts/city_audio_director.gd")
const Storage=preload("res://game/ui/menu_storage.gd")
const Controller=preload("res://game/ui/world_menu_controller.tscn")
const Stub=preload("res://tests/stub_world.tscn")
const LocalWater=preload("res://game/scripts/local_water_audio.gd")
const Virtual=preload("res://game/scripts/virtual_world.gd")
const Coordinates=preload("res://game/scripts/virtual_world_coordinates.gd")
var checks:=0
var failures:=0
class ContextStub extends Node3D:
	var sample:Dictionary={}
	func local_audio_context()->Dictionary:return sample.duplicate(true)
func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",why)
func _initialize()->void:call_deferred("_run")
func _water_witness()->float:
	# Real seed, natural river channel, already-published actual local
	# water mesh produced by the same world renderer. No fabricated
	# water marker or test-only substitute mesh.
	var world:=Virtual.new()
	var configured:=world.configure_virtual(20270103,Coordinates.PLAY_SIDE_M,7,Virtual.FLORA_INDUSTRIAL_FIELDS,"mild")
	check(configured,"Real 500 km seeded water geography")
	if not configured:return 0.0
	var z:=250000.0
	var channel:PackedFloat64Array=world.terrain.channel_row(z)
	var river:=world.from_global_meters(channel[0],z)
	var bank:=world.from_global_meters(channel[0]+channel[1]+15.0,z)
	var inland:=world.from_global_meters(channel[0]+channel[1]+160.0,z)
	world.set_anchor(river[0],river[1])
	var near:Dictionary=world.sample(bank[0],bank[1],180)
	var far:Dictionary=world.sample(inland[0],inland[1],180)
	check(near.water=="none" and near.freshwater_distance_m<18.0 and far.water=="none" and far.freshwater_distance_m>100.0,"Actual near and far bank samples use the seeded shoreline")
	var xy:=world.local_xy(bank[0],bank[1]);var focus:=Vector3(xy[0],near.height,xy[1])
	var distant_xy:=world.local_xy(inland[0],inland[1]);var distant:=Vector3(distant_xy[0],far.height,distant_xy[1])
	var chunks:Dictionary={}
	var holder:=Node3D.new();root.add_child(holder)
	var prepared:=world.prepare_chunk_data(Vector2i.ZERO,180,true,false)
	var water_mesh:=world.water_visual_mesh(prepared)
	check(water_mesh.get_surface_count()>0,"Actual renderer produces river water mesh")
	var water:=MeshInstance3D.new();water.name="WaterSurface";water.mesh=water_mesh;holder.add_child(water);chunks[Vector2i.ZERO]=holder
	var gain:=LocalWater.volume(near,focus,chunks)
	check(gain>0.0 and gain<=LocalWater.MAX_GAIN,"Near real bank and visible published mesh permit subtle water gain")
	check(is_zero_approx(LocalWater.volume(far,distant,chunks)),"Actual far-bank sample remains silent even if the same water chunk exists")
	check(is_zero_approx(LocalWater.volume(near,distant,chunks)),"Actual distant camera cannot use stale near-surface witness")
	check(is_zero_approx(LocalWater.volume(near,focus,{})),"No published water geometry is silent")
	water.hide()
	check(is_zero_approx(LocalWater.volume(near,focus,chunks)),"Hidden published mesh is silent")
	water.show()
	var frozen:=near.duplicate(true);frozen.climate["freeze"]=true
	check(is_zero_approx(LocalWater.volume(frozen,focus,chunks)),"Frozen surface does not imply flowing water")
	holder.free()
	return gain
func _run()->void:
	var base:="user://audio_test_"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base))
	var storage:=Storage.new(base)
	var settings:=storage.default_settings()
	for path in [Director.MENU_THEME]+Director.TRACKS+[Director.BIRDS,Director.CROWD,Director.RAIN,Director.WIND,Director.WORK,Director.WATER]:
		var song:=ResourceLoader.load(path,"AudioStreamOggVorbis",ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
		check(song!=null and song.get_length()>0.9,"Actual built-in imported Vorbis "+path)
		if path==Director.MENU_THEME or path in Director.TRACKS:
			var seconds:float=55.26315625 if path==Director.MENU_THEME else [80.0,64.0,72.0,64.0][Director.TRACKS.find(path)]
			check(song!=null and is_equal_approx(song.get_length(),seconds),"Actual exact compact score duration "+path)
	var water_gain:=_water_witness()
	var water_clip:=ResourceLoader.load(Director.WATER,"AudioStreamOggVorbis",ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	check(water_clip!=null and is_equal_approx(water_clip.get_length(),12.0),"Actual original 12-second water ambience source")
	var d:=Director.new()
	d.set_preferences(settings);root.add_child(d)
	await process_frame
	check(d.audio_snapshot().mode=="menu" and d.audio_snapshot().track=="Under an Unwritten Sky" and d.audio_snapshot().music_playing and d._music.stream.loop and is_equal_approx(d._music.stream.get_length(),55.26315625),"Separate actual looping Aman-selected original menu theme")
	check(d.audio_snapshot().players==5 and d.audio_snapshot().simultaneous==1 and d._music.max_polyphony==1,"Exactly one music voice and bounded five allocated players")
	d._music_gain=1.0;d._process(0.0)
	check(is_equal_approx(d._music.volume_db,-3.5),"Selected menu score is loudness-matched without modifying the master or preferences")
	var context:=ContextStub.new();root.add_child(context)
	d.set_world(context)
	check(d.audio_snapshot().mode=="game" and d.audio_snapshot().track=="Hearth and Horizon" and d.audio_snapshot().music_playing and not d._music.stream.loop,"Switch to distinct simulation score without overlap")
	d._music_gain=1.0;d._process(0.0)
	check(is_zero_approx(d._music.volume_db),"Gameplay music does not inherit menu loudness trim")
	for label in ["Riverwork","Fields at Dusk","Distant Skylines","Hearth and Horizon"]:
		d._music.finished.emit()
		check(d.audio_snapshot().track==label and d.audio_snapshot().simultaneous==1,"Actual sequential playlist transition "+label)
	# Exact local observations supplied by the scene; fixture deliberately
	# exercises scheduler boundaries without forging any actual city event.
	context.sample={"ready":true,"birds":.6,"crowd":.45,"weather":"rain","weather_volume":.5,"work":{"BUILD-00001":3},"paused":false}
	d._update_context(1000);d._update_ambient(.1)
	var a:=d.audio_snapshot()
	check(a.ambient.birds.playing and a.ambient.crowd.playing and a.ambient.weather.playing and not a.work and a.simultaneous==4,"Actual loop voices sourced from bounded context; initial progress does not imply event")
	check(d._ambient.birds.player.stream.loop and d._ambient.crowd.player.stream.loop and d._ambient.weather.player.stream.loop,"Actual environmental loops")
	d._update_context(2200)
	check(not d.audio_snapshot().work,"No work sound for unchanged observed labor")
	context.sample.work["BUILD-00001"]=4
	d._update_context(3400)
	check(d.audio_snapshot().work and d.audio_snapshot().simultaneous==5 and not d._work.stream.loop,"Actual positive progress triggers one nonlooping work voice")
	d._work.stop();d._work.stream=null
	context.sample.work["BUILD-00001"]=5;context.sample.paused=true
	d._update_context(4600)
	check(not d.audio_snapshot().work,"Paused context cannot fabricate work sound")
	context.sample.weather="wind";context.sample.paused=false
	d._update_context(5800);d._update_ambient(1.0)
	check(d.audio_snapshot().ambient.weather.path==Director.WIND and d.audio_snapshot().simultaneous<=5,"Single weather voice switches without overlap")
	context.sample["water_volume"]=water_gain;context.sample.weather=""
	d._update_context(7000);d._update_ambient(1.0)
	check(d.audio_snapshot().ambient.weather.path==Director.WATER and d._ambient.weather.player.stream.loop and d.audio_snapshot().simultaneous==4,"Real near-bank witness uses same bounded weather voice, actual water decoder looping")
	context.sample.weather="rain"
	d._update_context(8200);d._update_ambient(1.0)
	check(d.audio_snapshot().ambient.weather.path==Director.RAIN and d.audio_snapshot().simultaneous==4,"Actual rain replaces water without an extra voice")
	context.sample.weather="";context.sample.water_volume=0.0
	d._update_context(9400);d._update_ambient(1.0)
	check(not d.audio_snapshot().ambient.weather.playing and d.audio_snapshot().ambient.weather.path.is_empty(),"Leaving water proximity releases weather slot")
	context.sample.water_volume=water_gain
	d._update_context(10600);d._update_ambient(1.0)
	check(d.audio_snapshot().ambient.weather.path==Director.WATER,"Returning near water restores only water voice")
	context.hide();d._update_context(11800)
	check(d.audio_snapshot().simultaneous==1 and not d.audio_snapshot().context,"Hidden world immediately silences ambient and work")
	context.show();d._update_context(13000);d._update_ambient(.1)
	settings.sfx_muted=true;d.set_preferences(settings)
	check(d.audio_snapshot().simultaneous==1 and not d.audio_snapshot().ambient.weather.playing and AudioServer.is_bus_mute(AudioServer.get_bus_index(Director.SFX_BUS)),"Independent SFX mute stops all environmental streams including water")
	settings.music_muted=true;d.set_preferences(settings)
	check(not d.audio_snapshot().music_playing and d.audio_snapshot().simultaneous==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index(Director.MUSIC_BUS)),"Independent music mute pauses decoder output")
	settings.music_muted=false;settings.sfx_muted=false;d.set_preferences(settings)
	check(d.audio_snapshot().music_playing,"Unmute restores same score")
	d._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(not d.audio_snapshot().foreground and d.audio_snapshot().simultaneous==0,"Background app pauses music and releases ambient streams")
	d._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(d.audio_snapshot().foreground and d.audio_snapshot().music_playing,"Foreground restores score")
	settings.master_muted=true;d.set_preferences(settings)
	check(d.audio_snapshot().simultaneous==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Master")),"Master mute independently silences every channel")
	settings.master_muted=false;d.set_preferences(settings)
	d.set_world(null)
	check(d.audio_snapshot().track=="Under an Unwritten Sky" and d.audio_snapshot().simultaneous==1 and d._music.stream.loop,"Returning menu restores separate main theme")
	# Real shutdown must release the active backend decoder, not just the
	# scene's stream property. Hold only weak playback refs to prove release.
	var active:=d._music.get_stream_playback()
	var playback_ref:WeakRef=weakref(active) if active!=null else null
	active=null
	check(playback_ref!=null,"Actual playing menu decoder captured before shutdown")
	check(await d.drain_shutdown(),"Actual detached audio-server playback ownership drains before graceful exit")
	check(playback_ref!=null and playback_ref.get_ref()==null and d.shutdown_drained() and d.audio_snapshot().simultaneous==0 and not d.audio_snapshot().music_loaded,"No decoder or active owned stream after shutdown")
	d.set_world(context);d.set_preferences(settings);d._next_track()
	check(d.audio_snapshot().simultaneous==0 and not d.audio_snapshot().music_loaded,"Closed director cannot restart soundtrack from late scene/preferences/finished callbacks")
	context.free();d.free()
	# Real scene bridge, not just direct scheduler. The same single director
	# spans menu/world/return, and committed settings survive local storage.
	check(storage.write_settings(settings),"Persist new audio preferences")
	var c:=Controller.instantiate();c.storage=storage;c.world_scene=Stub;root.add_child(c)
	for i in 600:
		await process_frame
		if is_instance_valid(c.audio_director):break
	check(is_instance_valid(c.audio_director),"Actual startup eventually initializes single director")
	if not is_instance_valid(c.audio_director):c.free();quit(1);return
	var instance_id:int=c.audio_director.get_instance_id()
	check(c.audio_director.audio_snapshot().track=="Under an Unwritten Sky","Actual main scene starts menu theme")
	c.menu.start_requested.emit(582,false)
	for i in 600:
		if is_instance_valid(c.world):break
		await process_frame
	check(is_instance_valid(c.world),"Actual world entry eventually succeeds")
	if not is_instance_valid(c.world):c.free();quit(1);return
	check(c.audio_director.get_instance_id()==instance_id and c.audio_director.audio_snapshot().mode=="game" and c.audio_director.audio_snapshot().simultaneous==1,"Actual world bridge switches same director once")
	c.world.world_return.emit()
	for i in 600:
		await process_frame
		if c.world==null:break
	check(c.audio_director.get_instance_id()==instance_id and c.audio_director.audio_snapshot().track=="Under an Unwritten Sky" and c.audio_director.audio_snapshot().simultaneous==1,"Actual return bridge uses same player and theme")
	# Exercise the actual menu Exit signal (not a synthetic direct quit).
	c.menu.exit_requested.emit()
	check(c._exiting and c.audio_director._closing and c.audio_director.audio_snapshot().simultaneous==0 and not c.audio_director.audio_snapshot().music_loaded,"Actual confirmed menu Exit stops and detaches audio before process shutdown")
	print("CITY_AUDIO_QA checks=",checks," failures=",failures," music_tracks=5 simultaneous_cap=5")
	if failures:quit(1)
