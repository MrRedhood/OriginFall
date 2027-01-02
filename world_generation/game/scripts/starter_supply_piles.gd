extends RefCounted
## Read-only low-poly open stockyard projection. The actual local custody
## owner supplies exact held lots. One resource per pallet; no mixed or
## invented goods. Far yards and overflow pallets may be culled, never added
## to the ledger or combined with another resource.
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const MAX_GROUPS:=64 # same as local custody maximum active lots/site
const MAX_PALLETS:=64
const MAX_UNITS:=1000000
const MAX_TRIANGLES_PER_PALLET:=200
const MAX_TRIANGLES:=MAX_PALLETS*MAX_TRIANGLES_PER_PALLET
static var _material:StandardMaterial3D

static func valid(groups:Variant)->bool:
	if not groups is Array or groups.size()>MAX_GROUPS:return false
	var seen:Dictionary={}
	for row in groups:
		if not row is Dictionary or row.size()!=2 or not row.get("resource") is String or str(row.resource).is_empty() or str(row.resource).length()>160:return false
		if seen.has(row.resource) or not (row.get("units") is int or row.get("units") is float) or not is_finite(float(row.units)) or float(row.units)!=floorf(float(row.units)) or int(row.units)<=0 or int(row.units)>MAX_UNITS:return false
		seen[row.resource]=true
	return true

## Visual packing capacities in abstract game stock units, not physical kg.
## Deterministic for all exact catalog keys, including unfamiliar future stock.
static func style(resource:String)->Dictionary:
	var s:=resource.to_lower()
	var shape:="crate";var cap:=100;var color:=Color("#b99a69")
	if "water" in s or "sap" in s or "oil" in s and not "oilseed" in s or "resin" in s or "honey" in s:
		shape="barrel";cap=50;color=Color("#8caaa8") if "water" in s else Color("#b98a42")
	elif "metal_sheet" in s or "foil" in s or "glass_pane" in s or s=="float_glass" or "sheet" in s and not "wood" in s and not "paper" in s:
		shape="sheet";color=Color("#bfab7c") if "cork" in s else Color("#a8ccc8") if "glass" in s else Color("#b7c2c8")
	elif "ingot" in s or "metal_bar" in s or "billet" in s or s in ["refined_copper","cast_bronze","wrought_iron","pig_iron","carbon_steel","cast_iron","stainless_steel","tool_steel","steel_rebar","structural_steel_beam"]:
		shape="ingot";color=Color("#9eabb3")
	elif "brick" in s or "block" in s or "tile" in s:
		shape="brick";color=Color("#aa633e") if "clay" in s or "brick" in s and not "stone" in s else Color("#969688")
	elif "plank" in s or "board" in s or "plywood" in s or "timber" in s or "veneer" in s or "panel_stock" in s and "gypsum" not in s:
		shape="plank";color=Color("#b17b48")
	elif "firewood" in s:
		shape="firewood";color=Color("#a9784c")
	elif s.ends_with("_log") or s.ends_with("_logs") or s=="log" or s=="logs" or s.ends_with("_wood"):
		shape="log";cap=40;color=Color("#805837")
	elif "branch" in s or "twig" in s or "rod" in s or "culm" in s or "reed" in s or "bark" in s or "fiber" in s or "thatch" in s or "stalk" in s or "bamboo" in s or "cane" in s:
		shape="bundle";cap=60;color=Color("#c6b276") if "reed" in s or "fiber" in s else Color("#99734a")
	elif "gravel" in s or "sand" in s or "clay" in s or "soil" in s or "salt" in s or "flour" in s or "dust" in s or "powder" in s:
		shape="bag";cap=50;color=Color("#c7b28a") if "sand" in s or "flour" in s or "salt" in s else Color("#a48664")
	elif "stone" in s or "rock" in s or "pebble" in s or "cobble" in s or "nodule" in s or "ore" in s or "flint" in s or "chert" in s or "basalt" in s or "obsidian" in s or "limestone" in s or "dolomite" in s or "gneiss" in s or "pumice" in s:
		shape="rock";cap=14 if "large" in s or "boulder" in s else 40;color=Color("#96998c") if not "obsidian" in s and not "basalt" in s else Color("#545760")
	elif "seed" in s or "grain" in s or "wheat" in s or "rice" in s or "nut" in s or "forage" in s or "food" in s or "fruit" in s or "leaf" in s:
		shape="bag";cap=50;color=Color("#bda56c")
	# Give metal sheets/ingots a recognizable genuine material hue.
	if shape in ["sheet","ingot"]:
		if "gold" in s:color=Color("#d6bb55")
		elif "copper" in s or "bronze" in s:color=Color("#bc7c55")
		elif "brass" in s:color=Color("#c4a762")
		elif "iron" in s or "steel" in s:color=Color("#76838d")
	# Stable subtle difference for exact IDs sharing one material family.
	var shift:=float(posmod(resource.hash(),9)-4)*.012
	return {"kind":shape,"capacity":cap,"tint":color.lightened(shift) if shift>=0 else color.darkened(-shift)}

static func fill_stage(units:int,capacity:int)->int:
	if units<=0 or capacity<=0:return 0
	if units>=capacity:return 4
	if units<=roundi(float(capacity)/3.0):return 1
	if units<=floori(2.0*capacity/3.0):return 2
	return 3

## Fair bounded layout: every exact identity first, then more pallets in
## round-robin resource order; any unshown units remain real held stock.
static func layout(groups:Array,pallet_limit:int=MAX_PALLETS)->Array:
	if not valid(groups) or groups.is_empty() or pallet_limit<groups.size():return []
	var limit:=mini(MAX_PALLETS,pallet_limit)
	var ordered:Array=groups.duplicate();ordered.sort_custom(func(a,b):return a.resource<b.resource)
	var used:Dictionary={};var counts:Dictionary={};var result:Array=[]
	while result.size()<limit:
		var added:=false
		for row in ordered:
			var code:String=row.resource;var remaining:int=int(row.units)-int(used.get(code,0))
			if remaining<=0:continue
			var rule:=style(code);var cap:int=rule.capacity;var n:=mini(remaining,cap)
			result.append({"resource":code,"kind":rule.kind,"capacity":cap,"tint":rule.tint,"units":n,"stage":fill_stage(n,cap),"index":int(counts.get(code,0))})
			used[code]=int(used.get(code,0))+n;counts[code]=int(counts.get(code,0))+1;added=true
			if result.size()>=limit:break
		if not added:break
	# Stable neighboring groups (same order of resource and local index).
	result.sort_custom(func(a,b):return a.index<b.index if a.resource==b.resource else a.resource<b.resource)
	return result

static func signature(groups:Array,pallet_limit:int=MAX_PALLETS)->Array:
	var result:Array=[]
	for p in layout(groups,pallet_limit):result.append([p.resource,p.index,p.stage])
	return result

static func _face(st:SurfaceTool,pts:Array,color:Color)->void:
	for p in pts:st.set_color(color);st.add_vertex(p)

static func _box(st:SurfaceTool,center:Vector3,half:Vector3,tint:Color)->void:
	var vertices:Array[Vector3]=[]
	for z in [-1,1]:
		for y in [-1,1]:
			for x in [-1,1]:vertices.append(center+Vector3(x*half.x,y*half.y,z*half.z))
	var index:=0
	for face in [[0,1,3,0,3,2],[4,6,7,4,7,5],[0,2,6,0,6,4],[1,5,7,1,7,3],[0,4,5,0,5,1],[2,3,7,2,7,6]]:
		var shade:=tint.lightened(.08) if index==5 else tint.darkened(.10) if index==4 else tint
		for v in face:st.set_color(shade);st.add_vertex(vertices[v])
		index+=1

# Original hexagonal timber/barrel geometry, 20 triangles per piece.
static func _hex(st:SurfaceTool,at:Vector3,radius:float,half_length:float,color:Color,vertical:bool=false)->void:
	var first:Array=[];var back:Array=[]
	for i in 6:
		var angle:=TAU*float(i)/6.0
		var section:=Vector2(radius*cos(angle),radius*sin(angle))
		first.append(at+(Vector3(section.x,-half_length,section.y) if vertical else Vector3(section.x,section.y,-half_length)))
		back.append(at+(Vector3(section.x,half_length,section.y) if vertical else Vector3(section.x,section.y,half_length)))
	for i in 6:
		var j:=(i+1)%6
		_face(st,[first[i],back[i],back[j],first[i],back[j],first[j]],color.lightened(.05*float(i%3)))
	for i in range(1,5):
		_face(st,[first[0],first[i],first[i+1]],color.lightened(.22))
		_face(st,[back[0],back[i+1],back[i]],color.lightened(.22))

static func _rock(st:SurfaceTool,center:Vector3,half:Vector3,c:Color)->void:
	var top:=center+Vector3(0,half.y,0);var bottom:=center-Vector3(0,half.y,0)
	var ring:=[center+Vector3(-half.x,0,-half.z),center+Vector3(half.x,0,-half.z),center+Vector3(half.x,0,half.z),center+Vector3(-half.x,0,half.z)]
	for i in 4:
		var j:=(i+1)%4
		_face(st,[top,ring[i],ring[j]],c.lightened(.045*i));_face(st,[bottom,ring[j],ring[i]],c.darkened(.12))

static func _stack(st:SurfaceTool,origin:Vector3,scale:float,pile:Dictionary)->void:
	var level:int=pile.stage;var kind:String=pile.kind;var c:Color=pile.tint
	# Low timber skids; stock is NOT an extra constructed pallet asset.
	for x in [-.29,.29]:_box(st,origin+Vector3(x,.035,0)*scale,Vector3(.08,.035,.46)*scale,Color("#806345"))
	_box(st,origin+Vector3(0,.085,0)*scale,Vector3(.48,.017,.45)*scale,Color("#aa885f"))
	var piece_base:=.105
	match kind:
		"log","firewood":
			# Two long rounded pieces per level; compact six-sided silhouettes.
			for k in level:
				for i in 2:
					var radius:=.105 if kind=="log" else .085
					_hex(st,origin+Vector3(float(i*2-1)*.24,piece_base+radius+float(k)*radius*1.82,0)*scale,radius*scale,.36*scale,c.lightened(.04*float(i)))
		"rock":
			for k in level:
				for i in (3 if k==0 else 2):
					_rock(st,origin+Vector3((float(i)-.8)*.25,piece_base+.115+float(k)*.16,.07*float(i%2))*scale,Vector3(.15,.115,.23)*scale,c.lightened(.07*float(i%3)))
		"barrel":
			# One to four upright hexagonal casks; no pretend liquid plane.
			for i in level:
				_hex(st,origin+Vector3((float(i%2)-.5)*.48,piece_base+.18,(floorf(i/2.0)-.5)*.47)*scale,.195*scale,.18*scale,c,true)
		"plank","sheet":
			for k in level:
				var thick:=.075 if kind=="plank" else .035
				# Split planks into two, metal sheets stay readable as broad sheets.
				if kind=="plank":
					for i in 2:_box(st,origin+Vector3(float(i*2-1)*.215,piece_base+thick*(2*k+1),0)*scale,Vector3(.20,thick,.405)*scale,c.lightened(.06*float(i)))
				else:_box(st,origin+Vector3(0,piece_base+thick*(2*k+1),0)*scale,Vector3(.405,thick,.385)*scale,c.lightened(.035*float(k%2)))
		"bundle":
			for k in level:
				for i in 2:
					_hex(st,origin+Vector3(float(i*2-1)*.22,piece_base+.09+float(k)*.155,0)*scale,.09*scale,.39*scale,c.lightened(.07*float(i)))
		"bag":
			for k in level:
				for i in 2:
					# Broad hexagonal filled sacks sit horizontally with a raised bulge.
					_hex(st,origin+Vector3(float(i*2-1)*.21,piece_base+.115+float(k)*.22,0)*scale,.115*scale,.28*scale,c.lightened(.06*float((i+k)%2)))
		"brick","ingot","crate":
			for k in level:
				var thick:=.09 if kind in ["brick","ingot"] else .115
				for i in 2:
					_box(st,origin+Vector3(float(i*2-1)*.215,piece_base+thick*(2*k+1),0)*scale,Vector3(.20,thick,.31)*scale,c.lightened(.05*float((i+k)%3)))
	# Small straps mark an exactly-full sheet, plank or ingot load.
	# No straps on rounded loads, which already consume the larger budget.
	if level==4 and kind in ["sheet","plank","ingot"]:
		var h:=.035 if kind=="sheet" else .075 if kind=="plank" else .09
		for z in [-.23,.23]:_box(st,origin+Vector3(0,piece_base+h*8.0+.008,z)*scale,Vector3(.415,.008,.022)*scale,Color("#82694b"))

# The existing yard mesh is a triangle fan over its surveyed perimeter. Use
# the exact same interpolation so stacks rest on the true sloped pad.
static func _ground(x:float,z:float,w:float,d:float,heights:Array,floor_y:float)->float:
	if heights.is_empty():return floor_y
	var points:=Plots.perimeter_points(int(w),int(d))
	if points.size()!=heights.size():return floor_y
	var p:=Vector2(x,z)
	for i in points.size():
		var j:=(i+1)%points.size();var a:Vector2=points[i];var b:Vector2=points[j]
		var det:=a.cross(b)
		if absf(det)<.000001:continue
		var wa:=p.cross(b)/det;var wb:=a.cross(p)/det
		if wa>=-.0001 and wb>=-.0001 and wa+wb<=1.0001:return floor_y+wa*float(heights[i])+wb*float(heights[j])
	return floor_y

static func mesh_for_layout(pallets:Array,width:float,depth:float,heights:Array=[],floor_y:float=.055)->ArrayMesh:
	if pallets.is_empty() or pallets.size()>MAX_PALLETS or width<1 or depth<1:return null
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var columns:=mini(pallets.size(),maxi(1,ceili(sqrt(float(pallets.size())*width/depth))))
	var rows:=ceili(float(pallets.size())/columns)
	var cell_x:=minf(width*.84/columns,1.65);var cell_z:=minf(depth*.84/rows,1.65)
	var scale:=minf(cell_x,cell_z)*.86
	for i in pallets.size():
		var x:=(float(i%columns)-float(columns-1)*.5)*cell_x
		var z:=(floorf(float(i)/columns)-float(rows-1)*.5)*cell_z
		_stack(surface,Vector3(x,_ground(x,z,width,depth,heights,floor_y),z),scale,pallets[i])
	surface.generate_normals()
	if _material==null:
		_material=StandardMaterial3D.new();_material.vertex_color_use_as_albedo=true;_material.roughness=1.0;_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.set_material(_material)
	return surface.commit()

static func mesh(groups:Array,width:int,depth:int)->ArrayMesh:
	return mesh_for_layout(layout(groups),float(width),float(depth))
