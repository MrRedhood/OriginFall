extends RefCounted
## Presentation-only sampled relief. One 49×49 immutable chart, generated on
## the existing verification worker from the actual accepted planet/anchor.
## Never owns native cells, movement cost, water, resources or game time.
const Planet=preload("res://planet_world.gd")
const Binding=preload("res://game/scripts/originai_local_geographic_binding.gd")
const MIN_M=-3200
const MAX_M=6400
const STEP=200
const SIDE=49
const CHUNK_STEPS=16
const HALF_CELL=50.0
var _heights:=PackedFloat32Array()
# RGB from actual day-zero sphere surface_color; alpha 64..255 encodes
# observed dry soil moisture. Alpha zero with neutral RGB suppresses unsupported
# wet/subcell samples rather than painting water on native dry classes.
var _surface:=PackedByteArray()
var _source_digest:=""
var datum_m:=0.0

static func enrich(verify:Callable)->Dictionary:
	var result:Dictionary=verify.call()
	if not result.get("ok",false):return result
	var r:Dictionary=result.receipt
	var planet:Planet=result.planet
	var lat:=float(r.latitude_prad)/Binding.Frame.PICORAD
	var lon:=float(r.longitude_prad)/Binding.Frame.PICORAD
	var sample:Dictionary=planet.sample(lat,lon,0)
	var datum:=float(sample.get("height",NAN))
	if not is_finite(datum):return Binding._error("Actual relief datum unavailable")
	var heights:=PackedFloat32Array();heights.resize(SIDE*SIDE)
	var surface:=PackedByteArray();surface.resize(SIDE*SIDE*4)
	for z in SIDE:
		for x in SIDE:
			# A native cell centre is rendered at +50m from its edge. The
			# chart anchor is centre (0,0), never the renderer's corner.
			var geo:=planet.geodesic(lat,lon,float(MIN_M+x*STEP)-HALF_CELL,-(float(MIN_M+z*STEP)-HALF_CELL))
			var actual:=planet.sample(geo[0],geo[1],0)
			var h:=float(actual.get("height",NAN))
			if not is_finite(h) or absf(h)>230000.0:return Binding._error("Actual relief sample unavailable")
			heights[z*SIDE+x]=h-datum
			var dry:bool=actual.get("water","")=="none" and actual.get("biome",-1) in [1,2,3,4]
			var moisture:=float(actual.get("soil_moisture",NAN))
			var palette:Variant=actual.get("surface_color")
			var at:=(z*SIDE+x)*4
			if dry and palette is Color and is_finite(moisture) and moisture>=0.0 and moisture<=1.0:
				surface[at]=roundi(clampf(palette.r,0.0,1.0)*255)
				surface[at+1]=roundi(clampf(palette.g,0.0,1.0)*255)
				surface[at+2]=roundi(clampf(palette.b,0.0,1.0)*255)
				surface[at+3]=64+roundi(moisture*191)
			else:
				# Do not infer water, geology, or habitat beyond native class.
				surface[at]=115;surface[at+1]=110;surface[at+2]=97;surface[at+3]=0
	result["presentation_relief"]={"source_digest":result.digest,"datum_m":datum,"heights":heights,"surface_rgba":surface}
	return result

func bind(result:Dictionary,digest:String)->bool:
	_heights.clear();_surface.clear();_source_digest=""
	var r:Variant=result.get("presentation_relief")
	if not r is Dictionary or digest.is_empty() or r.get("source_digest")!=digest or not r.get("heights") is PackedFloat32Array or r.heights.size()!=SIDE*SIDE or not r.get("surface_rgba") is PackedByteArray or r.surface_rgba.size()!=SIDE*SIDE*4 or not is_finite(float(r.get("datum_m",NAN))):return false
	for h in r.heights:
		if not is_finite(h) or absf(h)>460000.0:return false
	for i in range(3,r.surface_rgba.size(),4):
		if r.surface_rgba[i]!=0 and r.surface_rgba[i]<64:return false
	_heights=r.heights;_surface=r.surface_rgba;_source_digest=digest;datum_m=float(r.datum_m)
	return true

func is_bound()->bool:return _heights.size()==SIDE*SIDE and _surface.size()==SIDE*SIDE*4
func digest()->String:return _source_digest

func _h(x:int,z:int)->float:return _heights[z*SIDE+x]

func height_at(x:float,z:float)->float:
	if not is_bound() or not is_finite(x) or not is_finite(z) or x<MIN_M or x>MAX_M or z<MIN_M or z>MAX_M:return 0.0
	var gx:=(x-MIN_M)/STEP;var gz:=(z-MIN_M)/STEP
	var ix:=mini(floori(gx),SIDE-2);var iz:=mini(floori(gz),SIDE-2)
	var u:=gx-ix;var v:=gz-iz
	# Exactly the same diagonal and barycentric planes used by mesh().
	var a:=_h(ix,iz);var b:=_h(ix+1,iz);var c:=_h(ix,iz+1);var d:=_h(ix+1,iz+1)
	if u+v<=1.0:return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)

func surface_at_vertex(x:int,z:int)->Color:
	if not is_bound() or x<0 or x>=SIDE or z<0 or z>=SIDE:return Color(0.45,0.43,0.38,0)
	var i:=(z*SIDE+x)*4
	return Color8(_surface[i],_surface[i+1],_surface[i+2],_surface[i+3])

func surface_snapshot()->Dictionary:
	if not is_bound():return {}
	var dry:=0;var lo:=255;var hi:=0
	for i in range(3,_surface.size(),4):
		if _surface[i]>=64:
			dry+=1;lo=mini(lo,_surface[i]);hi=maxi(hi,_surface[i])
	return {"dry":dry,"masked":SIDE*SIDE-dry,"min_moisture":float(lo-64)/191.0 if dry>0 else 0.0,"max_moisture":float(hi-64)/191.0 if dry>0 else 0.0,"sha256":_surface.hex_encode().sha256_text()}

func normal_at(x:int,z:int)->Vector3:
	var xl:=maxi(0,x-1);var xr:=mini(SIDE-1,x+1)
	var zl:=maxi(0,z-1);var zr:=mini(SIDE-1,z+1)
	var dx:=(_h(xr,z)-_h(xl,z))/float((xr-xl)*STEP)
	var dz:=(_h(x,zr)-_h(x,zl))/float((zr-zl)*STEP)
	return Vector3(-dx,1,-dz).normalized()

func mesh(chunk:Vector2i)->ArrayMesh:
	if not is_bound() or chunk.x< -1 or chunk.x>1 or chunk.y< -1 or chunk.y>1:return null
	var vs:=PackedVector3Array();var ns:=PackedVector3Array();var idx:=PackedInt32Array();var colors:=PackedColorArray()
	var base:=(chunk+Vector2i.ONE)*CHUNK_STEPS
	for z in CHUNK_STEPS+1:
		for x in CHUNK_STEPS+1:
			vs.append(Vector3(x*STEP-1600,_h(base.x+x,base.y+z),z*STEP-1600))
			ns.append(normal_at(base.x+x,base.y+z));colors.append(surface_at_vertex(base.x+x,base.y+z))
	for z in CHUNK_STEPS:
		for x in CHUNK_STEPS:
			var i:=z*(CHUNK_STEPS+1)+x;var j:=i+CHUNK_STEPS+1
			idx.append_array(PackedInt32Array([i,i+1,j,i+1,j+1,j]))
	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vs;arrays[Mesh.ARRAY_NORMAL]=ns;arrays[Mesh.ARRAY_INDEX]=idx;arrays[Mesh.ARRAY_COLOR]=colors
	var out:=ArrayMesh.new();out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return out

func snapshot()->Dictionary:
	if not is_bound():return {}
	var lo:=INF;var hi:=-INF
	for h in _heights:lo=minf(lo,h);hi=maxf(hi,h)
	return {"source_digest":_source_digest,"datum_m":datum_m,"sample_count":_heights.size(),"grid_sha256":_heights.to_byte_array().hex_encode().sha256_text(),"min_m":lo,"max_m":hi}
