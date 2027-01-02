extends RefCounted
## Sparse one-metre world lattice. Store rectangles, never allocate the
## 1,500,000² cells. No changes to the terrain generation chunk contract.
const TILE_M:=1.0
const POLICY:="city_tiles_1m_v1"
static func enabled(world)->bool:
	return world!=null and world.has_method("virtual_contract") and world.virtual_contract() in ["originfall.virtual_square.v2","originfall.virtual_square.v3"] and world.has_method("global_meters") and world.has_method("from_global_meters")
static func dimensions(def:Dictionary,orientation:int)->Vector2i:
	var w:=ceili(float(def.site_width_m)/TILE_M)
	var d:=ceili(float(def.site_depth_m)/TILE_M)
	return Vector2i(d,w) if orientation in [90,270] else Vector2i(w,d)
static func snap(world,lat:float,lon:float,dims:Vector2i)->Dictionary:
	if not enabled(world) or dims.x<1 or dims.y<1 or dims.x>2000 or dims.y>2000:return {}
	var pos:Array=world.global_meters(lat,lon)
	if pos.size()!=2 or not is_finite(pos[0]) or not is_finite(pos[1]):return {}
	var x:=roundi(float(pos[0])/TILE_M-float(dims.x)/2)
	var z:=roundi(float(pos[1])/TILE_M-float(dims.y)/2)
	if x<0 or z<0 or (x+dims.x)*TILE_M>world.side_length_m or (z+dims.y)*TILE_M>world.side_length_m:return {}
	var geo:Array=world.from_global_meters((x+float(dims.x)/2)*TILE_M,(z+float(dims.y)/2)*TILE_M)
	return {"lat":geo[0],"lon":geo[1],"tiles":{"x":x,"z":z,"width":dims.x,"depth":dims.y}}
static func drag(world,a:Array,b:Array,min_side:int=10,max_side:int=200)->Dictionary:
	if not enabled(world) or a.size()!=2 or b.size()!=2 or min_side not in [1,2,10] or max_side<min_side or max_side>200:return {}
	var p:Array=world.global_meters(a[0],a[1]);var q:Array=world.global_meters(b[0],b[1])
	var ax:=floori(p[0]);var az:=floori(p[1]);var bx:=floori(q[0]);var bz:=floori(q[1])
	var w:=clampi(absi(bx-ax)+1,min_side,max_side);var d:=clampi(absi(bz-az)+1,min_side,max_side)
	var x:=ax-w+1 if bx<ax else ax;var z:=az-d+1 if bz<az else az
	if x<0 or z<0 or x+w>world.side_length_m or z+d>world.side_length_m:return {}
	var geo:Array=world.from_global_meters(x+float(w)/2,z+float(d)/2)
	return {"lat":geo[0],"lon":geo[1],"width":w,"depth":d}
static func overlaps(a:Dictionary,b:Dictionary)->bool:
	return a.x<b.x+b.width and b.x<a.x+a.width and a.z<b.z+b.depth and b.z<a.z+a.depth
static func valid_rectangle(value:Variant)->bool:
	if not value is Dictionary or value.size()!=4:return false
	for k in ["x","z","width","depth"]:
		var n:Variant=value.get(k)
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<0 or n>2000000:return false
	return value.width>=1 and value.width<=2000 and value.depth>=1 and value.depth<=2000
