extends Node3D
## One render-only footprint projected from a *current authoritative site quote*.
## No building instance, collision, placement rights or stock changes.
const MAX_SIDE_M:=2000.0
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const COLORS:={"suitable":Color("#8ce3ae"),"conditional":Color("#ffd081"),"prohibited":Color("#ff9185"),"pending":Color("#b6c8d8")}
var marker:MeshInstance3D
var orientation_marker:MeshInstance3D
var _material:StandardMaterial3D
var current:Dictionary={}
var updates:=0
var _strip_markers:Array[Node3D]=[]
const MAX_STRIP_SEGMENTS:=8

func _ready()->void:
	marker=MeshInstance3D.new();marker.name="QuotedSiteOutline";marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material=StandardMaterial3D.new();_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	marker.material_override=_material;add_child(marker)
	orientation_marker=MeshInstance3D.new();orientation_marker.name="QuotedCardinalDirection";orientation_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orientation_marker.material_override=_material;add_child(orientation_marker);clear()

func clear()->void:
	current={}
	if is_instance_valid(marker):marker.hide()
	if is_instance_valid(orientation_marker):orientation_marker.hide()
	for outline in _strip_markers:
		if is_instance_valid(outline):outline.clear();outline.hide()

func show_strip(world,rows:Array,day:int)->bool:
	if rows.is_empty() or rows.size()>MAX_STRIP_SEGMENTS:
		clear();return false
	if is_instance_valid(marker):marker.hide()
	if is_instance_valid(orientation_marker):orientation_marker.hide()
	while _strip_markers.size()<rows.size():
		var outline:Node3D=get_script().new()
		add_child(outline);_strip_markers.append(outline)
	for i in _strip_markers.size():
		var outline=_strip_markers[i]
		if i>=rows.size():outline.clear();outline.hide();continue
		if not rows[i] is Dictionary or not outline.show_quote(world,rows[i],day):
			clear();return false
		outline.show()
	current={"strip":rows.duplicate(true),"day":day,"seed":str(world.world_seed)};updates+=1
	return true

func show_quote(world,quote:Dictionary,day:int)->bool:
	for outline in _strip_markers:
		if is_instance_valid(outline):outline.clear();outline.hide()
	if marker==null or world==null or not quote.get("lat") is float or not quote.get("lon") is float or not quote.get("status") in COLORS or not quote.get("orientation_deg") in [0,90,180,270]:
		clear();return false
	var w:=float(quote.get("width_m",0));var d:=float(quote.get("depth_m",0))
	var lat:float=quote.lat;var lon:float=quote.lon
	if not is_finite(w) or not is_finite(d) or w<=0 or d<=0 or w>MAX_SIDE_M or d>MAX_SIDE_M or not is_finite(lat) or not is_finite(lon) or absf(lat)>PI/2 or absf(lon)>PI:
		clear();return false
	var full:=quote.duplicate(true)
	full["seed"]=str(world.world_seed);full["anchor_lat"]=world.anchor_lat;full["anchor_lon"]=world.anchor_lon;full["anchor_height"]=world.anchor_height;full["day"]=day
	if full==current:
		marker.show();orientation_marker.show();return true
	# Quote dimensions already reflect the validated cardinal rotation. Build
	# a bounded ribbon along exact site perimeter, split at midpoint to follow
	# local relief. Sample at actual geographic metre offsets, not map pixels.
	var edges:=[Vector2(-w/2,-d/2),Vector2(w/2,-d/2),Vector2(w/2,d/2),Vector2(-w/2,d/2)]
	var band:=minf(minf(w,d)*.25,minf(1.0,maxf(.3,minf(w,d)*.035)))
	var inner:=[Vector2(-w/2+band,-d/2+band),Vector2(w/2-band,-d/2+band),Vector2(w/2-band,d/2-band),Vector2(-w/2+band,d/2-band)]
	var outer_points:=PackedVector3Array();var inner_points:=PackedVector3Array()
	# Eight unique perimeter points per ring, not duplicated terrain reads
	# for adjacent ribbon segments. The inner ring has closed/mitered corners.
	for i in range(4):
		# Long road quotes follow the same ≤2m terrain resolution as the
		# actual mesh. Preserve the existing exact geometry for all other sites.
		var steps:=clampi(ceili(edges[i].distance_to(edges[(i+1)%4])/2.0),2,50) if quote.get("definition_id","")==Routes.ROAD_ID else 2
		for j in range(steps):
			var a:Vector2=edges[i].lerp(edges[(i+1)%4],float(j)/steps)
			var b:Vector2=inner[i].lerp(inner[(i+1)%4],float(j)/steps)
			var v0:=_at(world,lat,lon,a,day);var v1:=_at(world,lat,lon,b,day)
			if not v0.is_finite() or not v1.is_finite():clear();return false
			outer_points.append(v0);inner_points.append(v1)
	var vertices:=PackedVector3Array()
	for i in range(outer_points.size()):
		var next:=(i+1)%outer_points.size()
		var v0:=outer_points[i];var v1:=outer_points[next];var v2:=inner_points[next];var v3:=inner_points[i]
		vertices.append_array(PackedVector3Array([v0,v1,v2,v0,v2,v3]))

	var arrays:=[];arrays.resize(Mesh.ARRAY_MAX);arrays[Mesh.ARRAY_VERTEX]=vertices
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	# A separate orientation arrow preserves the exact existing perimeter geometry.
	# It indicates local authored facing (0=north, 90=east), not an inferred door.
	var direction:=Vector2(sin(deg_to_rad(float(quote.orientation_deg))),-cos(deg_to_rad(float(quote.orientation_deg))))
	var side:=Vector2(-direction.y,direction.x)
	var half_axis:=d/2.0 if int(quote.orientation_deg) in [0,180] else w/2.0
	var half_cross:=w/2.0 if int(quote.orientation_deg) in [0,180] else d/2.0
	var length:=minf(half_axis*.76,12.0)
	var head_width:=minf(half_cross*.55,length*.46)
	var shaft_width:=head_width*.32
	var tail:=-direction*length*.4
	var neck:=direction*length*.38
	var tip:=direction*length
	var arrow_offsets:=[tail-side*shaft_width,tail+side*shaft_width,neck+side*shaft_width,tail-side*shaft_width,neck+side*shaft_width,neck-side*shaft_width,neck-side*head_width,neck+side*head_width,tip]
	var arrow_vertices:=PackedVector3Array()
	for offset in arrow_offsets:
		var av:=_at(world,lat,lon,offset,day)
		if not av.is_finite():clear();return false
		arrow_vertices.append(av+Vector3(0,.04,0))
	var arrow_arrays:=[];arrow_arrays.resize(Mesh.ARRAY_MAX);arrow_arrays[Mesh.ARRAY_VERTEX]=arrow_vertices
	var arrow_mesh:=ArrayMesh.new();arrow_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrow_arrays)
	marker.mesh=mesh;orientation_marker.mesh=arrow_mesh;_material.albedo_color=COLORS[quote.status];marker.show();orientation_marker.show()
	current=full;updates+=1;return true

static func _at(world,lat:float,lon:float,offset:Vector2,day:int)->Vector3:
	var geo:Array=world.geodesic(lat,lon,float(offset.x),-float(offset.y))
	var xy:Array=world.local_xy(geo[0],geo[1]);var site:Dictionary=world.sample(geo[0],geo[1],day)
	# Display above terrain or water surface to communicate a prohibited wet site.
	var height:float=maxf(float(site.height),float(site.water_height)) if site.water!="none" else float(site.height)
	return Vector3(xy[0],height-float(world.anchor_height)+.18,xy[1])
