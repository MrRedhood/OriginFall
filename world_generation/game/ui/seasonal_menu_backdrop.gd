extends Control
## Main-menu illustration-only seasonal animation. One CanvasItem, a fixed
## 24-item array and at most 15 redraws/sec. No particle nodes, physics,
## simulations, terrain or per-frame allocations. Does not touch world RNG.
const SEASONS: Array[String] = ["Spring","Summer","Autumn","Winter"]
const PARTICLE_COUNT:=24
const REDRAW_SECONDS:=1.0/15.0
const TINTS: Array[Color]=[
	Color(1.0,1.02,0.94), Color(1.08,1.01,0.86),
	Color(1.12,0.94,0.70), Color(0.85,0.95,1.13)
]
var season_index:=0
var _rng:=RandomNumberGenerator.new()
var _particles:Array[Vector4]=[]
var _elapsed:=0.0
var _phase:=0.0

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
	_rng.randomize()
	choose_season()
	visibility_changed.connect(_refresh_processing)
	_refresh_processing()

func choose_season()->void:
	set_season(_rng.randi_range(0,SEASONS.size()-1))

func set_season(index:int)->void:
	season_index=clampi(index,0,SEASONS.size()-1)
	_particles.clear()
	for i in PARTICLE_COUNT:
		# Positions normalized to viewport. No respawn allocation or nodes.
		_particles.append(Vector4(_rng.randf(),_rng.randf(),_rng.randf(),_rng.randf()))
	_phase=0.0;_elapsed=0.0
	queue_redraw()

func season_name()->String:return SEASONS[season_index]
func scene_tint()->Color:return TINTS[season_index]

func _refresh_processing()->void:
	set_process(is_visible_in_tree() and not Engine.is_editor_hint())

func _process(delta:float)->void:
	_elapsed=minf(REDRAW_SECONDS*2.0,_elapsed+maxf(delta,0.0))
	if _elapsed<REDRAW_SECONDS:return
	var seconds:=_elapsed;_elapsed=0.0
	_phase=fposmod(_phase+seconds,180.0)
	for i in _particles.size():
		var p:=_particles[i]
		var drift:float=0.013 if season_index==3 else 0.04 if season_index==2 else 0.008
		var fall:float=0.036 if season_index==3 else 0.055 if season_index==2 else 0.019
		if season_index==1:fall=-0.014
		p.x=fposmod(p.x+(drift+0.007*sin(_phase*1.8+p.z*6.28))*seconds,1.0)
		p.y=fposmod(p.y+fall*(0.6+p.w)*seconds,1.0)
		_particles[i]=p
	queue_redraw()

func _draw()->void:
	if size.x<=0.0 or size.y<=0.0:return
	var scale_factor:=clampf(minf(size.x/960.0,size.y/600.0),0.8,1.7)
	# Seasonal color wash is deliberately light so the underlying rendered
	# art and title remain legible in every season.
	if season_index==3:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.68,0.82,0.94,0.12))
	elif season_index==2:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.63,0.24,0.05,0.10))
	elif season_index==1:
		draw_rect(Rect2(Vector2.ZERO,size),Color(1.0,0.86,0.52,0.06))
	else:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.92,0.98,0.75,0.05))
	for i in _particles.size():
		var item:=_particles[i]
		var point:=Vector2(item.x,item.y)*size
		var radius:=(1.6+item.z*2.2)*scale_factor
		match season_index:
			3: # Snow, small translucent flakes with occasional bright center.
				draw_circle(point,radius,Color(0.94,0.98,1.0,0.52+item.w*0.25))
			2: # Wind-blown leaf silhouettes (two crossed segments, no sprite textures).
				var angle:=_phase*1.2+item.z*6.28
				var axis:=Vector2(cos(angle),sin(angle))*radius*1.35
				var shade:=Color("#e7ba69") if i%2==0 else Color("#c77242")
				shade.a=0.72
				draw_line(point-axis,point+axis,shade,2.0*scale_factor,true)
				draw_line(point-axis*0.45,point+Vector2(-axis.y,axis.x)*0.7,shade,1.6*scale_factor,true)
			1: # Sunlit motes.
				var alpha:=0.16+0.16*(0.5+0.5*sin(_phase*2.2+item.z*6.28))
				draw_circle(point,radius*0.7,Color(1.0,0.94,0.68,alpha))
			_: # Spring blossom petals.
				var hue:=Color(1.0,0.83,0.82,0.65) if i%2==0 else Color(0.98,0.95,0.82,0.62)
				draw_circle(point,radius,hue)
