extends RefCounted
## Monotonic frame observation for presentation only. No world/session refs,
## timer, simulation budget or per-frame allocation. A real frame timestamp
## is not assumed to represent a physical GPU benchmark.
const Profiles=preload("res://game/scripts/preview_quality_profiles.gd")
const WINDOW_US:=2000000
const STALE_GAP_US:=5000000
const DEGRADE_WINDOWS:=2
const RECOVER_WINDOWS:=10
const COOLDOWN_US:=5000000
var _preferences:Dictionary=Profiles.default_preferences()
var _tier:=0
var _maximum:=0
var _enabled:=false
var _wanted_us:=16667.0
var _last_us:=-1
var _elapsed_us:=0
var _frames:=0
var _slow:=0
var _bad_windows:=0
var _good_windows:=0
var _cooldown_until:=0
var changes:=0
var _cached_label:=""

func configure(preferences:Dictionary)->bool:
	if not Profiles.is_valid(preferences):return false
	_preferences=Profiles.normalize(preferences)
	_enabled=Profiles.automatic(_preferences)
	_maximum=Profiles.PROFILE_ORDER.find(_preferences.profile)
	_tier=0 if _enabled else _maximum
	_wanted_us=1000000.0/float(clampi(int(_preferences.fps_cap),35,60))
	changes=0;_update_label();reset_observation()
	return true

func enabled()->bool:return _enabled
func profile()->String:return Profiles.PROFILE_ORDER[_tier]
func maximum_profile()->String:return Profiles.PROFILE_ORDER[_maximum]

func effective_preferences()->Dictionary:
	var result:=_preferences.duplicate(true)
	result.profile=profile()
	return result

func label()->String:return _cached_label
func _update_label()->void:
	_cached_label="Auto: %s (max %s)"%[Profiles.describe(profile()).label,Profiles.describe(maximum_profile()).label] if _enabled else str(Profiles.describe(profile()).label)

func reset_observation()->void:
	_last_us=-1;_elapsed_us=0;_frames=0;_slow=0
	_bad_windows=0;_good_windows=0;_cooldown_until=0

func _clear_window()->void:
	_elapsed_us=0;_frames=0;_slow=0

## Returns true only for a newly selected existing visual tier. The caller
## performs the one bounded profile transition. Ineligible intervals reset
## hysteresis rather than being interpreted as slow rendering.
func sample(now_us:int,eligible:bool)->bool:
	if not _enabled:return false
	if not eligible or now_us<0:
		if _last_us>=0:reset_observation()
		return false
	if _last_us<0:
		_last_us=now_us
		return false
	var gap:=now_us-_last_us
	_last_us=now_us
	if gap<=0 or gap>STALE_GAP_US:
		reset_observation();_last_us=now_us
		return false
	if now_us<_cooldown_until:
		return false
	_elapsed_us+=gap;_frames+=1
	if float(gap)>_wanted_us*1.25:_slow+=1
	if _elapsed_us<WINDOW_US:return false
	var mean:=float(_elapsed_us)/maxf(1.0,float(_frames))
	var slow_fraction:=float(_slow)/maxf(1.0,float(_frames))
	var bad:=mean>_wanted_us*1.15 or slow_fraction>=0.25
	var good:=mean<=_wanted_us*1.08 and slow_fraction<=0.03
	_clear_window()
	if bad:_bad_windows+=1;_good_windows=0
	elif good:_good_windows+=1;_bad_windows=0
	else:_good_windows=0;_bad_windows=0
	var next:=_tier
	if _bad_windows>=DEGRADE_WINDOWS and _tier>0:next=_tier-1
	elif _good_windows>=RECOVER_WINDOWS and _tier<_maximum:next=_tier+1
	_bad_windows=mini(_bad_windows,DEGRADE_WINDOWS)
	_good_windows=mini(_good_windows,RECOVER_WINDOWS)
	if next==_tier:return false
	_tier=next;changes+=1;_update_label();_bad_windows=0;_good_windows=0
	_cooldown_until=now_us+COOLDOWN_US
	return true
