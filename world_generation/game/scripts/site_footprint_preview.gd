extends Node3D
## One render-only footprint projected from a *current authoritative site quote*.
## No building instance, collision, placement rights or stock changes.
const MAX_SIDE_M:=2000.0
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const Routes=preload("res://game/scripts/pedestrian_path_catalog.gd")
const ZONE_COLORS:={"residential":Color("#72e298"),"commercial":Color("#68abf7"),"industrial":Color("#e5b252"),"office":Color("#c6a0ee"),"municipal":Color("#70d8d1")}
const COLORS:={"suitable":Color("#8ce3ae"),"conditional":Color("#ffd081"),"prohibited":Color("#ff9185"),"pending":Color("#b6c8d8")}
var marker:MeshInstance3D
var orientation_marker:MeshInstance3D
var _material:StandardMaterial3D
var current:Dictionary={}
var updates:=0
var _strip_markers:Array[Node3D]=[]
const MAX_STRIP_SEGMENTS:=8
const MAX_BLUEPRINT_ROWS:=24

func _ready()->void:
	marker=MeshInstance3D.new();marker.name="QuotedSiteOutline";marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material=StandardMaterial3D.new();_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	marker.material_override=_material;add_child(marker)
	orientation_marker=MeshInstance3D.new();orientation_marker.name="QuotedCardinalDirection";orientation_marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	orientation_marker.material_override=_material;add_child(orientation_marker);clear()

func clear()->void:
	_hide_preview()
	current={}
	if is_instance_valid(marker):marker.hide()
	if is_instance_valid(orientation_marker):orientation_marker.hide()
	for outline in _strip_markers:
		if is_instance_valid(outline):outline.clear();outline.hide()

func show_strip(world,rows:Array,day:int)->bool:
	return _show_many(world,rows,day,MAX_STRIP_SEGMENTS,"strip")

# Bounded blueprint preview uses the exact existing terrain-following outline
# for each quoted site, never loads 24 full art packs or grants placement.
func show_blueprint(world,rows:Array,day:int)->bool:
	return _show_many(world,rows,day,MAX_BLUEPRINT_ROWS,"blueprint")

func _show_many(world,rows:Array,day:int,limit:int,label:String)->bool:
	_hide_preview()
	if rows.is_empty() or rows.size()>limit:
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
	current={label:rows.duplicate(true),"day":day,"seed":str(world.world_seed)};updates+=1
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
		marker.show();orientation_marker.visible=not quote.has("zone_kind");return true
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
		var steps:=clampi(ceili(edges[i].distance_to(edges[(i+1)%4])/2.0),2,50) if Routes.is_road(str(quote.get("definition_id",""))) else 2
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
	marker.mesh=mesh;orientation_marker.mesh=arrow_mesh
	_material.albedo_color=ZONE_COLORS.get(quote.get("zone_kind",""),COLORS[quote.status]) if quote.status in ["suitable","pending"] else COLORS[quote.status]
	marker.show();orientation_marker.visible=not quote.has("zone_kind")
	_draw_preview(world,quote,day,outer_points)
	current=full;updates+=1;return true

static func _at(world,lat:float,lon:float,offset:Vector2,day:int)->Vector3:
	var geo:Array=world.geodesic(lat,lon,float(offset.x),-float(offset.y))
	var xy:Array=world.local_xy(geo[0],geo[1]);var site:Dictionary=world.sample(geo[0],geo[1],day)
	# Display above terrain or water surface to communicate a prohibited wet site.
	var height:float=maxf(float(site.height),float(site.water_height)) if site.water!="none" else float(site.height)
	return Vector3(xy[0],height-float(world.anchor_height)+.18,xy[1])

var presenter:Node
var ghost:MeshInstance3D
var grid:MeshInstance3D
var ring:MeshInstance3D
var footprint_fill:MeshInstance3D
var _requested:=""
var _requested_plot_size:=Vector2i.ZERO
var _until_ms:=0
const Art=preload("res://game/ui/colony_art.gd")
const Thermal=preload("res://game/scripts/city_thermal_service.gd")
const ManualWater=preload("res://game/scripts/city_raw_water_tanks.gd")

func _overlay(label:String,alpha:float)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=StandardMaterial3D.new()
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(1,1,1,alpha)
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	node.material_override=mat;node.hide();add_child(node)
	return node

func _hide_preview()->void:
	set_process(false);_requested="";_requested_plot_size=Vector2i.ZERO
	if is_instance_valid(ghost):
		ghost.mesh=null;ghost.hide();ring.hide();grid.hide()
	if is_instance_valid(footprint_fill):footprint_fill.mesh=null;footprint_fill.hide()

func _process(_delta:float)->void:
	if _requested.is_empty() or not is_instance_valid(presenter) or Time.get_ticks_msec()>_until_ms:
		set_process(false);return
	var mesh:Mesh=presenter.plot_preview_mesh(_requested,_requested_plot_size.x,_requested_plot_size.y) if _requested_plot_size!=Vector2i.ZERO else presenter.preview_mesh(_requested)
	if mesh!=null:
		ghost.mesh=mesh;ghost.show();set_process(false)

func _draw_preview(world,quote:Dictionary,day:int,points:PackedVector3Array)->void:
	_hide_preview()
	var id:=str(quote.get("definition_id",""))
	if id.is_empty() or Routes.is_route(id) or not is_instance_valid(presenter):return
	if ghost==null:
		ghost=_overlay("PlannedExterior",.56)
		ghost.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL
		ghost.material_override.cull_mode=BaseMaterial3D.CULL_BACK
		grid=_overlay("PlacementGrid",.8)
		ring=_overlay("ServiceRadius",.8)
		footprint_fill=_overlay("QuotedFootprintFill",.22)
	var tint:Color=COLORS[quote.status]
	# White architectural ghost distinguishes an unplaced design from
	# completed art. Keep the terrain ribbon/grid status tint and mark
	# an explicitly prohibited exterior red.
	var silhouette:=Color("#f3f3e8") if quote.status!="prohibited" else Color("#ff9185")
	ghost.material_override.albedo_color=Color(silhouette,.48)
	ghost.position=_at(world,quote.lat,quote.lon,Vector2.ZERO,day)-Vector3.UP*.16
	ghost.rotation.y=-deg_to_rad(float(quote.orientation_deg))
	# The exact finite quote perimeter and its sampled center define 8
	# transparent triangles, not a solid collision surface.
	var floor_mesh:=ImmediateMesh.new()
	floor_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var center:=ghost.position+Vector3.UP*.14
	for i in points.size():
		floor_mesh.surface_add_vertex(center)
		floor_mesh.surface_add_vertex(points[i]-Vector3.UP*.02)
		floor_mesh.surface_add_vertex(points[(i+1)%points.size()]-Vector3.UP*.02)
	floor_mesh.surface_end()
	footprint_fill.mesh=floor_mesh
	footprint_fill.material_override.albedo_color=Color(tint,.22)
	footprint_fill.show()
	if Plots.is_plot(id) and Plots.valid_size(quote.get("plot_width"),quote.get("plot_depth"),id):
		if not bool(quote.get("dragging",false)):
			_requested_plot_size=Vector2i(int(quote.plot_width),int(quote.plot_depth))
			var mesh:Mesh=presenter.plot_preview_mesh(id,_requested_plot_size.x,_requested_plot_size.y)
			if mesh!=null:ghost.mesh=mesh;ghost.show()
			else:_requested=id;_until_ms=Time.get_ticks_msec()+10000;set_process(true)
	elif Art.SURVEY_MESH.has(id):
		ghost.mesh=Art.SURVEY_MESH[id];ghost.show()
	else:
		_requested=id;_until_ms=Time.get_ticks_msec()+10000;set_process(true)
	# Interpolate across the perimeter samples already used by the outline.
	# No extra terrain reads for each individual grid line.
	var lines:=ImmediateMesh.new()
	var started:=false
	for axis in 2:
		var count:=maxi(1,ceili(float(quote.width_m if axis==0 else quote.depth_m)))
		var stride:=maxi(1,ceili(count/40.0)) if quote.get("tile_grid",false) else maxi(1,ceili(count/16.0))
		for i in range(stride,count,stride):
			if not started:lines.surface_begin(Mesh.PRIMITIVE_LINES);started=true
			var t:=float(i)/count
			var j:=axis*2
			lines.surface_add_vertex(points[j].lerp(points[j+2],t))
			lines.surface_add_vertex(points[(j+6)%8].lerp(points[j+4],t))
	if started:
		lines.surface_end()
		grid.material_override.albedo_color=Color(tint,.82);grid.mesh=lines;grid.show()
	else:grid.hide()
	var thermal:Dictionary=Thermal.spec(id)
	var water_reach:=ManualWater.manual_reach(id)
	var market_range:=Art.market_preview_spec(id)
	var radius:=float(thermal.get("radius_m",water_reach if water_reach>0 else market_range.get("manual_reach",Art.RANGES.get(id,0))))
	if not is_finite(radius) or radius<=0 or radius>600:return
	var band:=ImmediateMesh.new()
	band.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var dir:=Vector2.from_angle(TAU*float(i%48)/48.0)
		var point:=_at(world,quote.lat,quote.lon,dir*radius,day)
		band.surface_add_vertex(point)
		band.surface_add_vertex(point-Vector3(dir.x,0,dir.y)*maxf(1.0,radius*.017))
	band.surface_end()
	# Actual service/manual-reach rings are planned eligibility, never active green.
	ring.material_override.albedo_color=Color("#53dcdacc") if thermal.is_empty() and water_reach<=0 and market_range.is_empty() else Color("#ff9185cc") if quote.status=="prohibited" else Color("#ffd081cc")
	ring.mesh=band;ring.show()
