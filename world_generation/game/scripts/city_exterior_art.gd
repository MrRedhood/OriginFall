extends RefCounted
const Plans=preload("res://game/scripts/city_exterior_plans.gd")
static var _meshes:Dictionary={}
static var _icons:Dictionary={}

# Draw the same parts in the world and on cards without a baked render.
static func _parts(id:String)->Array:
	var plan:Dictionary=Plans._plans[id]
	var w:=float(plan.width_m)
	var d:=float(plan.depth_m)
	var stone:=Color("#948b75")
	var wood:=Color("#825439")
	var wall:=Color("#e1c094").darkened(float(id.hash()%7)*.035)
	var roof:=Color("#914a30") if Plans.AGES.find(plan.era)<7 else Color("#446270")
	var glass:=Color("#355263")
	var parts:=[[Vector3(0,.1,0),Vector3(w,.2,d),stone]]
	match plan.exterior_style:
		"lamp":
			var h:=3.0 if id.right(6).to_int()%2 else 2.0
			parts.append([Vector3(0,h*.5,0),Vector3(.19,h,.19),wood])
			if plan.era in ["Modern","Industrial","Far Future"]:
				parts.append([Vector3(.3,h,0),Vector3(.85,.12,.17),glass])
			parts.append([Vector3(0,h,0),Vector3(.55,.64,.55),Color("#ffd578")])
			parts.append([Vector3(0,h+.4,0),Vector3(.78,.15,.78),roof])
		"deck","yard":
			for x in [-1,1]:
				for z in [-.44,0,.44]:
					parts.append([Vector3(x*w*.47,.65,z*d),Vector3(.24,1.3,.24),wood])
				parts.append([Vector3(x*w*.47,1.15,0),Vector3(.22,.22,d),wood])
			for i in 6:
				parts.append([Vector3(0,.24,(i-2.5)*d/6),Vector3(w*.88,.1,d*.14),wall if plan.exterior_style=="deck" else Color("#69733f")])
		"tank","fixture":
			var h:=1.4 if w==3 else 2.6
			parts.append([Vector3(0,h*.5,0),Vector3(w*.78,h,d*.76),wall])
			for y in [.25,h]:
				parts.append([Vector3(0,y,0),Vector3(w*.85,.18,d*.83),roof])
			parts.append([Vector3(0,h+.11,0),Vector3(w*.62,.1,d*.62),Color("#47838c")])
			parts.append([Vector3(w*.26,h*.5,d*.4),Vector3(.18,h+.4,.18),glass])
		_:
			var h:=8.0 if plan.exterior_style=="tower" else (2.1 if plan.exterior_style=="stall" else 3.1)
			if plan.exterior_style=="compound":h=5.4
			parts.append([Vector3(0,h*.5,0),Vector3(w*.86,h,d*.86),wall])
			parts.append([Vector3(0,1.12,d*.44),Vector3(1.2,2.24,.18),wood])
			for side in [-1,1]:
				parts.append([Vector3(w*.28*side,h*.65,d*.44),Vector3(w*.14,h*.25,.16),glass])
				for z in [-.24,0,.24]:parts.append([Vector3(w*.43*side,h*.65,d*z),Vector3(.14,h*.25,d*.13),glass])
			for i in (5 if Plans.AGES.find(plan.era)<7 else 1):
				parts.append([Vector3(0,h+i*.32,0),Vector3(w,.36,d*(1-.19*i)),roof])
			if plan.exterior_style=="compound":parts.append([Vector3(w*.26,h,0),Vector3(1.1,4,1.1),stone])
	return parts

static func mesh(id:String)->ArrayMesh:
	if _meshes.has(id):return _meshes[id]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part in _parts(id):
		var box:=BoxMesh.new()
		box.size=part[1]
		var data:=box.get_mesh_arrays()
		for i in data[Mesh.ARRAY_INDEX]:
			st.set_normal(data[Mesh.ARRAY_NORMAL][i])
			st.set_color(part[2])
			st.add_vertex(data[Mesh.ARRAY_VERTEX][i]+part[0])
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	st.set_material(mat)
	if _meshes.size()>=64:_meshes.erase(_meshes.keys()[0])
	_meshes[id]=st.commit()
	return _meshes[id]

static func icon(id:String)->Texture2D:
	if _icons.has(id):return _icons[id]
	var image:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	var parts:=_parts(id)
	var size:Vector3=parts[0][1]
	var scale:=108.0/(size.x+size.z)
	var h:=0.0
	for part in parts:h=maxf(h,part[0].y+part[1].y*.5)
	scale=minf(scale,108.0/(h+(size.x+size.z)*.48))
	var origin:=Vector2(64,64+h*scale*.5)
	parts.sort_custom(func(a,b):return a[0].y+a[0].x+a[0].z < b[0].y+b[0].x+b[0].z)
	for part in parts:
		var p:Vector3=part[0]
		var half:Vector3=part[1]*.5
		var center:=origin+Vector2(p.x-p.z,(p.x+p.z)*.48-p.y)*scale
		var dx:=Vector2(1,.48)*half.x*scale
		var dz:=Vector2(-1,.48)*half.z*scale
		var dy:=Vector2.UP*half.y*scale
		var color:Color=part[2]
		_face(image,center+dx,dz,dy,color.darkened(.32))
		_face(image,center+dz,dx,dy,color)
		_face(image,center+dy,dx,dz,color.lightened(.18))
	if _icons.size()>=48:_icons.erase(_icons.keys()[0])
	_icons[id]=ImageTexture.create_from_image(image)
	return _icons[id]

static func _face(image:Image,center:Vector2,u:Vector2,v:Vector2,color:Color)->void:
	var inv:=Transform2D(u,v,center).affine_inverse()
	var radius:=u.abs()+v.abs()
	for y in range(maxi(0,floori(center.y-radius.y)),mini(128,ceili(center.y+radius.y))):
		for x in range(maxi(0,floori(center.x-radius.x)),mini(128,ceili(center.x+radius.x))):
			var uv:Vector2=(inv*Vector2(x+.5,y+.5)).abs()
			if maxf(uv.x,uv.y)<=1.0:image.set_pixel(x,y,color)
