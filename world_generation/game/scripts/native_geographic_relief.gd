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
# Same actual 200 m sphere samples: dry forest biome, named-forest
# membership, boreal flag and exact compatible palette IDs. No stock/map
# of individual ecological trees and no additional planet query.
const WOODLAND_FOREST=1
const WOODLAND_NAMED=2
const WOODLAND_CONIFER=4
const WOODLAND_POOL={147:8,149:16,155:32,156:64}
var _heights:=PackedFloat32Array()
# RGB from actual day-zero sphere surface_color; alpha 64..255 encodes
# observed dry soil moisture. Alpha zero with neutral RGB suppresses unsupported
# wet/subcell samples rather than painting water on native dry classes.
var _surface:=PackedByteArray()
var _woodland:=PackedByteArray()
var _source_digest:=""
var datum_m:=0.0
var _side:=SIDE
var _min_m:=MIN_M
var _max_m:=MAX_M
var _extent:=1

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
	var extent:=2 if r.get("schema")==2 else 1
	var side:=(2*extent+1)*CHUNK_STEPS+1
	var min_m:=-extent*3200
	var heights:=PackedFloat32Array();heights.resize(side*side)
	var surface:=PackedByteArray();surface.resize(side*side*4)
	var woodland:=PackedByteArray();woodland.resize(side*side)
	for z in side:
		for x in side:
			# A native cell centre is rendered at +50m from its edge. The
			# chart anchor is centre (0,0), never the renderer's corner.
			var geo:=planet.geodesic(lat,lon,float(min_m+x*STEP)-HALF_CELL,-(float(min_m+z*STEP)-HALF_CELL))
			var actual:=planet.sample(geo[0],geo[1],0)
			var h:=float(actual.get("height",NAN))
			if not is_finite(h) or absf(h)>230000.0:return Binding._error("Actual relief sample unavailable")
			heights[z*side+x]=h-datum
			var dry:bool=actual.get("water","")=="none" and actual.get("biome",-1) in ([1,2,3,4,6,9,11,12] if extent==2 else [1,2,3,4])
			var moisture:=float(actual.get("soil_moisture",NAN))
			var palette:Variant=actual.get("surface_color")
			var at:=(z*side+x)*4
			if dry and int(actual.biome) in [1,2,3]:
				var mask:=WOODLAND_FOREST
				if int(actual.get("forest_id",0))>0:mask|=WOODLAND_NAMED
				if int(actual.biome)==3:mask|=WOODLAND_CONIFER
				for model in actual.get("vegetation_pool",[]):mask|=int(WOODLAND_POOL.get(int(model),0))
				woodland[z*side+x]=mask
			if dry and palette is Color and is_finite(moisture) and moisture>=0.0 and moisture<=1.0:
				surface[at]=roundi(clampf(palette.r,0.0,1.0)*255)
				surface[at+1]=roundi(clampf(palette.g,0.0,1.0)*255)
				surface[at+2]=roundi(clampf(palette.b,0.0,1.0)*255)
				surface[at+3]=64+roundi(moisture*191)
			else:
				# Do not infer water, geology, or habitat beyond native class.
				surface[at]=115;surface[at+1]=110;surface[at+2]=97;surface[at+3]=0
	result["presentation_relief"]={"source_digest":result.digest,"datum_m":datum,"heights":heights,"surface_rgba":surface,"woodland":woodland}
	return result

func bind(result:Dictionary,digest:String)->bool:
	_heights.clear();_surface.clear();_woodland.clear();_source_digest=""
	var r:Variant=result.get("presentation_relief")
	var receipt:Variant=result.get("receipt",{})
	var extent:=2 if receipt is Dictionary and receipt.get("schema")==2 else 1
	var side:=(2*extent+1)*CHUNK_STEPS+1
	if not r is Dictionary or digest.is_empty() or r.get("source_digest")!=digest or not r.get("heights") is PackedFloat32Array or r.heights.size()!=side*side or not r.get("surface_rgba") is PackedByteArray or r.surface_rgba.size()!=side*side*4 or not r.get("woodland") is PackedByteArray or r.woodland.size()!=side*side or not is_finite(float(r.get("datum_m",NAN))):return false
	for h in r.heights:
		if not is_finite(h) or absf(h)>460000.0:return false
	for i in range(3,r.surface_rgba.size(),4):
		if r.surface_rgba[i]!=0 and r.surface_rgba[i]<64:return false
	for i in r.woodland.size():
		var mask:int=r.woodland[i]
		if mask>127 or (mask!=0 and ((mask&WOODLAND_FOREST)==0 or r.surface_rgba[i*4+3]<64)):return false
	_heights=r.heights;_surface=r.surface_rgba;_woodland=r.woodland;_source_digest=digest;datum_m=float(r.datum_m)
	_extent=extent;_side=side;_min_m=-extent*3200;_max_m=(extent+1)*3200
	return true

func is_bound()->bool:return _heights.size()==_side*_side and _surface.size()==_side*_side*4 and _woodland.size()==_side*_side
func digest()->String:return _source_digest

func _h(x:int,z:int)->float:return _heights[z*_side+x]

func height_at(x:float,z:float)->float:
	if not is_bound() or not is_finite(x) or not is_finite(z) or x<_min_m or x>_max_m or z<_min_m or z>_max_m:return 0.0
	var gx:=(x-_min_m)/STEP;var gz:=(z-_min_m)/STEP
	var ix:=mini(floori(gx),_side-2);var iz:=mini(floori(gz),_side-2)
	var u:=gx-ix;var v:=gz-iz
	# Exactly the same diagonal and barycentric planes used by mesh().
	var a:=_h(ix,iz);var b:=_h(ix+1,iz);var c:=_h(ix,iz+1);var d:=_h(ix+1,iz+1)
	if u+v<=1.0:return a+(b-a)*u+(c-a)*v
	return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)

# Exact supported grid mask at the corners (diagnostic); conservative
# intersection of all four points is the only interior eligibility.
func woodland_vertex(x:int,z:int)->int:
	if not is_bound() or x<0 or z<0 or x>=_side or z>=_side:return 0
	return int(_woodland[z*_side+x])

func woodland_at(x:float,z:float)->int:
	if not is_bound() or not is_finite(x) or not is_finite(z) or x<_min_m or x>_max_m or z<_min_m or z>_max_m:return 0
	var ix:=mini(floori((x-_min_m)/STEP),_side-2)
	var iz:=mini(floori((z-_min_m)/STEP),_side-2)
	var at:=iz*_side+ix
	return int(_woodland[at])&int(_woodland[at+1])&int(_woodland[at+_side])&int(_woodland[at+_side+1])

func woodland_snapshot()->Dictionary:
	if not is_bound():return {}
	var forest:=0;var named:=0;var match_pool:=0
	for v in _woodland:
		if (v&WOODLAND_FOREST)!=0:
			forest+=1
			if (v&WOODLAND_NAMED)!=0:named+=1
			if (v&120)!=0:match_pool+=1
	return {"forest_vertices":forest,"named_vertices":named,"pool_vertices":match_pool,"sha256":_woodland.hex_encode().sha256_text()}

func surface_at_vertex(x:int,z:int)->Color:
	if not is_bound() or x<0 or x>=_side or z<0 or z>=_side:return Color(0.45,0.43,0.38,0)
	var i:=(z*_side+x)*4
	return Color8(_surface[i],_surface[i+1],_surface[i+2],_surface[i+3])

func surface_snapshot()->Dictionary:
	if not is_bound():return {}
	var dry:=0;var lo:=255;var hi:=0
	for i in range(3,_surface.size(),4):
		if _surface[i]>=64:
			dry+=1;lo=mini(lo,_surface[i]);hi=maxi(hi,_surface[i])
	return {"dry":dry,"masked":_side*_side-dry,"min_moisture":float(lo-64)/191.0 if dry>0 else 0.0,"max_moisture":float(hi-64)/191.0 if dry>0 else 0.0,"sha256":_surface.hex_encode().sha256_text()}

func normal_at(x:int,z:int)->Vector3:
	var xl:=maxi(0,x-1);var xr:=mini(_side-1,x+1)
	var zl:=maxi(0,z-1);var zr:=mini(_side-1,z+1)
	var dx:=(_h(xr,z)-_h(xl,z))/float((xr-xl)*STEP)
	var dz:=(_h(x,zr)-_h(x,zl))/float((zr-zl)*STEP)
	return Vector3(-dx,1,-dz).normalized()

func mesh(chunk:Vector2i)->ArrayMesh:
	if not is_bound() or chunk.x< -_extent or chunk.x>_extent or chunk.y< -_extent or chunk.y>_extent:return null
	var vs:=PackedVector3Array();var ns:=PackedVector3Array();var idx:=PackedInt32Array();var colors:=PackedColorArray()
	var base:=(chunk+Vector2i.ONE*_extent)*CHUNK_STEPS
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
