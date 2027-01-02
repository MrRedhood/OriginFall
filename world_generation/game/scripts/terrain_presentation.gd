extends RefCounted
## Shared, render-only terrain material: no owner writes, extra nodes or mesh density.
const Surface=preload("res://terrain_surface.gdshader")
const DetailTexture=preload("res://game/assets/terrain_detail.png")
const LEVELS:={"low":0,"balanced":1,"high":2}
static var _cached_detail:Texture2D

static func detail_texture()->Texture2D:
	# Android stages verify actual ETC2+mipmaps before packaging. Use the
	# imported Texture2D directly instead of a GPU readback and duplicate
	# ImageTexture allocation on every terrain scene.
	if OS.has_feature("android") or ProjectSettings.get_setting("application/config/v1_content_tier","legacy")=="v1":
		return DetailTexture
	if _cached_detail!=null:return _cached_detail
	var image:=DetailTexture.get_image()
	_cached_detail=DetailTexture
	# An unoptimized editor import can lack mips; generate just one bounded
	# host/editor fallback once. Never use this path for Android.
	if image!=null and not image.has_mipmaps():
		if not image.is_compressed() or image.decompress()==OK:
			if image.generate_mipmaps()==OK:_cached_detail=ImageTexture.create_from_image(image)
	return _cached_detail

static func create()->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Surface
	m.set_shader_parameter("detail_texture",detail_texture())
	m.set_shader_parameter("detail_level",1)
	return m

static func apply_quality(m:ShaderMaterial,profile:String)->void:
	m.set_shader_parameter("detail_level",LEVELS.get(profile,1))

static func apply_anchor(m:ShaderMaterial,seed:int,lat:float,lon:float,radius:float)->void:
	# Bounded metre phase: double-precision CPU modulo, never giant GPU
	# coordinates. A local frame is continuous across chunk boundaries.
	var sx:=float(posmod(seed,1021));var sz:=float(posmod(seed,1031))
	m.set_shader_parameter("planar_phase",false)
	m.set_shader_parameter("detail_phase",Vector2(fposmod(lon*radius*cos(lat)+sx,720),fposmod(-lat*radius+sz,720)))

static func apply_virtual_anchor(m:ShaderMaterial,seed:int,x:float,z:float)->void:
	# 720m is an exact multiple of all active texture wavelengths (48, 24, 8,
	# 1.8 m). Independent planar phase ensures rebasing does not slide grain.
	m.set_shader_parameter("planar_phase",true)
	m.set_shader_parameter("detail_phase",Vector2(fposmod(x+float(posmod(seed,1021)),720.0),fposmod(z+float(posmod(seed,1031)),720.0)))

