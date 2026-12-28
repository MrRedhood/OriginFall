extends RefCounted
## Shared, render-only terrain material: no owner writes, extra nodes or mesh density.
const Surface=preload("res://terrain_surface.gdshader")
const DetailTexture=preload("res://game/assets/terrain_detail.png")
const LEVELS:={"low":0,"balanced":1,"high":2}

static func create()->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Surface
	var image:=DetailTexture.get_image()
	# Import settings may omit mipmaps; generate once for predictable alias-safe sampling.
	if not image.has_mipmaps():image.generate_mipmaps()
	m.set_shader_parameter("detail_texture",ImageTexture.create_from_image(image))
	m.set_shader_parameter("detail_level",1)
	return m

static func apply_quality(m:ShaderMaterial,profile:String)->void:
	m.set_shader_parameter("detail_level",LEVELS.get(profile,1))

static func apply_anchor(m:ShaderMaterial,seed:int,lat:float,lon:float,radius:float)->void:
	# Bounded metre phase: double-precision CPU modulo, never giant GPU
	# coordinates. A local frame is continuous across chunk boundaries.
	var sx:=float(posmod(seed,1021));var sz:=float(posmod(seed,1031))
	m.set_shader_parameter("detail_phase",Vector2(fposmod(lon*radius*cos(lat)+sx,720),fposmod(-lat*radius+sz,720)))

