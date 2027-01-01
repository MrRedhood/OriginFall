extends Node
## Single controller-owned offline soundtrack and bounded contextual ambience.
## No world mutation, procedural sound generation or native plugin at runtime.
const Storage=preload("res://game/ui/menu_storage.gd")
const MUSIC_BUS:=&"OriginFallMusic"
const SFX_BUS:=&"OriginFallSFX"
const MENU_THEME:="res://game/audio/originfall_theme.ogg"
const MENU_LABEL:="OriginFall Theme"
const TRACKS:=[ "res://game/audio/hearth_and_horizon.ogg", "res://game/audio/riverwork.ogg", "res://game/audio/fields_at_dusk.ogg", "res://game/audio/distant_skylines.ogg" ]
const LABELS:=["Hearth and Horizon","Riverwork","Fields at Dusk","Distant Skylines"]
const BIRDS:="res://game/audio/ambient_birds.ogg"
const CROWD:="res://game/audio/ambient_crowd.ogg"
const RAIN:="res://game/audio/ambient_rain.ogg"
const WIND:="res://game/audio/ambient_wind.ogg"
const WORK:="res://game/audio/ambient_work.ogg"
const CONTEXT_INTERVAL_MS:=1200
const FADE_SECONDS:=1.4
const MAX_PLAYERS:=5
var _music:AudioStreamPlayer
var _ambient:Dictionary={}
var _work:AudioStreamPlayer
var _world:WeakRef
var _settings:Dictionary={}
var _foreground:=true
var _index:=0
var _mode:="menu"
var _music_gain:=0.0
var _next_context:=0
var _work_seen:Dictionary={}
var _last_work_msec:=0
var _last_process_msec:=0
var _music_failed:Dictionary={}
var _load_failures:Dictionary={}
var _last_context:Dictionary={}

func _ready()->void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	Storage.ensure_audio_bus(MUSIC_BUS);Storage.ensure_audio_bus(SFX_BUS)
	_music=_player("Music",MUSIC_BUS);_music.finished.connect(_next_track)
	for key in ["birds","crowd","weather"]:
		_ambient[key]={"player":_player(str(key).capitalize(),SFX_BUS),"path":"","want":"","gain":0.0,"target":0.0}
	_work=_player("Work",SFX_BUS)
	_last_process_msec=Time.get_ticks_msec()
	if _settings.is_empty():_settings=Storage.new().read_settings()
	_apply_preferences()

func _player(title:String,bus:StringName)->AudioStreamPlayer:
	var p:=AudioStreamPlayer.new()
	p.name=title;p.bus=bus;p.max_polyphony=1;p.volume_db=-80
	add_child(p)
	return p

func set_preferences(settings:Dictionary)->void:
	_settings=settings.duplicate(true)
	if is_instance_valid(_music):_apply_preferences()

func _music_allowed()->bool:
	return _foreground and not bool(_settings.get("master_muted",false)) and not bool(_settings.get("music_muted",false)) and float(_settings.get("music_volume",.55))>0 and float(_settings.get("master_volume",.75))>0

func _sfx_allowed()->bool:
	return _foreground and not bool(_settings.get("master_muted",false)) and not bool(_settings.get("sfx_muted",false)) and float(_settings.get("sfx_volume",.65))>0 and float(_settings.get("master_volume",.75))>0

func _apply_preferences()->void:
	Storage.new().apply_audio(_settings)
	if not _music_allowed():
		if _music.playing:_music.stream_paused=true
		_music_gain=0.0
	else:
		if _music.stream==null or not _music.playing:_start_track()
		else:_music.stream_paused=false
	if not _sfx_allowed():_silence_world()
	_next_context=0

func _load(path:String,loop:bool)->AudioStreamOggVorbis:
	if _load_failures.has(path):return null
	var audio:=ResourceLoader.load(path,"AudioStreamOggVorbis",ResourceLoader.CACHE_MODE_IGNORE) as AudioStreamOggVorbis
	if audio==null:
		_load_failures[path]=true
		return null
	audio.loop=loop
	return audio

func _start_track()->void:
	if not _music_allowed() or not is_instance_valid(_music):return
	# Only one music stream at a time; no crossfade/overlapping decoder.
	if _mode=="menu":
		var menu_song:=_load(MENU_THEME,true)
		if menu_song!=null and menu_song.get_length()>=45 and menu_song.get_length()<=81:
			_play_song(menu_song)
		return
	for i in TRACKS.size():
		var path:String=TRACKS[_index]
		if not _music_failed.has(path):
			var song:=_load(path,false)
			if song!=null and song.get_length()>=45 and song.get_length()<=81:
				_play_song(song)
				return
			_music_failed[path]=true
		_index=(_index+1)%TRACKS.size()

func _play_song(song:AudioStreamOggVorbis)->void:
	_music.stop();_music.stream=song;_music.volume_db=-80;_music.stream_paused=false;_music_gain=0.0;_music.play()

func _next_track()->void:
	if _mode=="menu":
		_music.stream=null
		if _music_allowed():_start_track()
		return
	_index=(_index+1)%TRACKS.size()
	_music.stream=null
	if _music_allowed():_start_track()

func set_world(world:Node)->void:
	_world=weakref(world) if is_instance_valid(world) else null
	_silence_world()
	_next_context=0
	var mode:="game" if is_instance_valid(world) else "menu"
	if mode!=_mode:
		_mode=mode;_index=0
		_music.stop();_music.stream=null;_music_gain=0.0
		if _music_allowed():_start_track()

func _silence_world()->void:
	for row in _ambient.values():
		var p:AudioStreamPlayer=row.player
		p.stop();p.stream=null;p.volume_db=-80
		row.path="";row.want="";row.gain=0.0;row.target=0.0
	if is_instance_valid(_work):_work.stop();_work.stream=null
	_work_seen.clear();_last_context={}

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_foreground=false
		if is_instance_valid(_music):_apply_preferences()
	elif what==NOTIFICATION_APPLICATION_RESUMED:
		_foreground=true
		if is_instance_valid(_music):_apply_preferences()

func _visible_context()->Dictionary:
	if not _sfx_allowed() or _world==null:return {}
	var world:Variant=_world.get_ref()
	if not is_instance_valid(world) or world.is_queued_for_deletion() or not world.is_inside_tree() or not world.has_method("local_audio_context"):return {}
	if world is Node3D and not world.is_visible_in_tree():return {}
	if world is CanvasItem and not world.is_visible_in_tree():return {}
	var sample:Variant=world.call("local_audio_context")
	return sample if sample is Dictionary and bool(sample.get("ready",false)) else {}

func _set_ambient(key:String,path:String,volume:float)->void:
	var row:Dictionary=_ambient[key]
	row.want=path if volume>0.0 else ""
	row.target=clampf(volume,0,.60) # headroom even with all user gains at maximum

func _update_context(now:int)->void:
	var sample:=_visible_context()
	_last_context=sample
	if sample.is_empty():
		# No distant map ambience, hidden world or fabricated activity.
		_silence_world()
		return
	_set_ambient("birds",BIRDS,float(sample.get("birds",0.0)))
	_set_ambient("crowd",CROWD,float(sample.get("crowd",0.0)))
	var weather:String=str(sample.get("weather",""))
	_set_ambient("weather",RAIN if weather=="rain" else WIND if weather=="wind" else "",float(sample.get("weather_volume",0.0)) if weather in ["rain","wind"] else 0.0)
	var work:Dictionary=sample.get("work",{}) if sample.get("work") is Dictionary else {}
	var progressed:=false
	for id in work:
		if _work_seen.has(id) and int(work[id])>int(_work_seen[id]):progressed=true
	_work_seen=work.duplicate()
	if progressed and not bool(sample.get("paused",true)) and now-_last_work_msec>=CONTEXT_INTERVAL_MS and not _work.playing:
		var sound:=_load(WORK,false)
		if sound!=null:
			_work.stream=sound;_work.volume_db=-8;_work.play();_last_work_msec=now

func _update_ambient(seconds:float)->void:
	for row in _ambient.values():
		var p:AudioStreamPlayer=row.player
		var goal:float=float(row.target) if row.path==row.want else 0.0
		row.gain=move_toward(float(row.gain),goal,seconds*.9)
		p.volume_db=linear_to_db(maxf(float(row.gain),.0001))
		if row.gain<=.0001 and (row.want!=row.path or row.want.is_empty()):
			p.stop();p.stream=null;row.path=""
			if not str(row.want).is_empty():
				var stream:=_load(str(row.want),true)
				if stream!=null:
					p.stream=stream;row.path=row.want;p.play()
				else:row.want="";row.target=0.0

func _process(_delta:float)->void:
	var now:=Time.get_ticks_msec()
	var seconds:=clampf(float(now-_last_process_msec)/1000.0,0.0,.15)
	_last_process_msec=now
	if _music_allowed() and _music.playing and not _music.stream_paused:
		var point:=_music.get_playback_position()
		var length:=_music.stream.get_length()
		_music_gain=move_toward(_music_gain,1.0,seconds/FADE_SECONDS)
		var factor:=_music_gain if _mode=="menu" else minf(_music_gain,clampf((length-point)/FADE_SECONDS,0.0,1.0))
		_music.volume_db=linear_to_db(maxf(factor,.0001))
	if _sfx_allowed():
		if not _last_context.is_empty() and _world!=null:
			var visible_world:Variant=_world.get_ref()
			if not is_instance_valid(visible_world) or (visible_world is Node3D and not visible_world.is_visible_in_tree()) or (visible_world is CanvasItem and not visible_world.is_visible_in_tree()):_silence_world()
		if now>=_next_context:
			_next_context=now+CONTEXT_INTERVAL_MS
			_update_context(now)
		_update_ambient(seconds)
	else:
		# Already stopped at preference/background boundary.
		_next_context=0
	if not _work.playing and _work.stream!=null:_work.stream=null

## Bounded presentation telemetry/QA; no simulation ownership.
func audio_snapshot()->Dictionary:
	var ambient:Dictionary={}
	var count:=int(_music.playing and not _music.stream_paused)
	for key in _ambient:
		var row:Dictionary=_ambient[key];var p:AudioStreamPlayer=row.player
		ambient[key]={"playing":p.playing,"path":row.path,"want":row.want}
		count+=int(p.playing)
	count+=int(_work.playing)
	return {"track":MENU_LABEL if _mode=="menu" else LABELS[_index],"mode":_mode,"track_index":-1 if _mode=="menu" else _index,"music_playing":_music.playing and not _music.stream_paused,"music_loaded":_music.stream!=null,"ambient":ambient,"work":_work.playing,"simultaneous":count,"players":get_child_count(),"foreground":_foreground,"context":not _last_context.is_empty()}
