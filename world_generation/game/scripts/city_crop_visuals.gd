extends RefCounted
## Compact representative crop geometry derived from actual authoritative
## field-cycle state and exact existing botanical visual identities. Does not
## spawn, consume resources, change plant identities, or load archived GLBs.
const Farm=preload("res://game/scripts/city_crop_farms.gd")
const Plots=preload("res://game/scripts/livestock_plot_catalog.gd")
const MAX_CLUSTERS:=100
const STEPS:=10
# Exact form and germination fields from the existing lifecycle catalog, tested
# against the source. Height/color below are illustrative game silhouettes.
const PROFILE_FORM={"PLT-000070":["breadwheat",7],"PLT-000072":["barley",7],"PLT-000078":["maize",7],"PLT-000076":["millet",7],"PLT-000079":["quinoa",7],"PLT-000080":["buckwheat",7],"PLT-000084":["chickpea",7],"PLT-000083":["lentil",7],"PLT-000087":["soy",7],"PLT-000075":["rice",7],"PLT-000135":["sugarcane",10],"PLT-000139":["cotton_white_boll",7],"PLT-000137":["flax_blue_flower",7],"CRP-000178":["sunflower",7],"CRP-000184":["mustard",7],"PLT-000068":["einkorn",7],"PLT-000069":["emmer",7],"PLT-000071":["durum",7],"PLT-000073":["rye",7],"PLT-000074":["oats",7],"PLT-000077":["sorghum",7],"PLT-000081":["teff",7],"PLT-000082":["amaranth",7],"PLT-000085":["pea",7],"PLT-000086":["fava",7],"PLT-000088":["kidney",7],"PLT-000089":["blackbean",7],"PLT-000090":["mung",7],"PLT-000091":["cowpea",7],"PLT-000092":["pigeonpea",7],"PLT-000093":["peanut",7],"CRP-000149":["spelt",7],"CRP-000150":["pearl_millet",7],"CRP-000151":["finger_millet",7],"CRP-000152":["black_gram",7],"CRP-000154":["adzuki",7],"CRP-000179":["rapeseed",7],"CRP-000180":["sesame",7],"CRP-000181":["safflower",7],"PLT-000094":["potato",7],"PLT-000104":["garlic",7],"PLT-000227":["ginger",10],"PLT-000098":["carrot",7],"PLT-000099":["turnip",7],"PLT-000100":["beet",7],"PLT-000102":["radish",7],"PLT-000103":["onion",7],"PLT-000106":["cabbage",7],"PLT-000108":["lettuce",7],"PLT-000109":["cucumber",7],"PLT-000110":["pumpkin",7],"PLT-000112":["tomato",7],"PLT-000113":["eggplant",7],"PLT-000115":["spinach",7],"PLT-000095":["sweetpotato",7],"PLT-000096":["cassava",10],"PLT-000097":["yam",10],"PLT-000101":["parsnip",7],"PLT-000105":["leek",7],"PLT-000107":["kale",7],"PLT-000111":["squash",7],"PLT-000114":["okra",7],"PLT-000136":["sugar_beet_rosette",10],"PLT-000131":["pineapple",10],"PLT-000228":["turmeric",10],"PLT-000229":["saffron_crocus",10],"PLT-000233":["coriander",10],"PLT-000235":["dill",10],"CRP-000153":["lupin",7],"CRP-000191":["vetiver",10],"PLT-000138":["hemp_palmate",7],"PLT-000140":["jute_straight_stem",7],"PLT-000143":["kenaf",7],"PLT-000142":["ramie",10],"PLT-000262":["taro",10],"PLT-000263":["wild_rice",7],"PLT-000062":["calendula",10],"PLT-000064":["echinacea",10],"PLT-000054":["chamomile",10],"PLT-000230":["basil",10],"PLT-000232":["oregano",10]}
const VEGETABLE_LEAVES:=["potato","garlic","ginger","carrot","turnip","beet","radish","onion","cabbage","lettuce","spinach","sweetpotato","cassava","yam","parsnip","leek","kale","sugar_beet_rosette","turmeric","pineapple","taro","ramie","basil","oregano"]
const VEGETABLE_FRUITS:=["cucumber","pumpkin","tomato","eggplant","squash","okra"]
const LEGUMES:=["chickpea","lentil","soy","pea","fava","kidney","blackbean","mung","cowpea","pigeonpea","peanut","black_gram","adzuki","lupin"]
const BLOOM:=["sunflower","mustard","rapeseed","sesame","safflower","flax_blue_flower","cotton_white_boll","buckwheat","saffron_crocus","coriander","dill","calendula","echinacea","chamomile"]
const TALL:=["maize","sugarcane","sorghum","pearl_millet","vetiver","hemp_palmate","jute_straight_stem","kenaf","wild_rice"]

static func from_owner(farms,field_id:String)->Dictionary:
	if farms==null or not farms.valid:return {}
	var cycle:Dictionary=farms.rows.get(farms.active.get(field_id,""),{})
	if cycle.is_empty() or int(cycle.harvest_day)>=0 or int(cycle.expired_day)>=0:return {}
	var crop:=str(cycle.crop)
	var asset:=str(Farm.CROP_ASSETS.get(crop,""))
	if not PROFILE_FORM.has(asset):return {}
	var profile:Array=PROFILE_FORM[asset]
	var phase:="sowing"
	var stage:=0;var cover:=0
	if int(cycle.sown_day)>=0:
		phase="germinating"
		if int(cycle.growth_days)>=int(profile[1]):
			phase="growing"
			stage=clampi(floori(float(cycle.growth_days)/float(Farm.CROPS[crop].days)*STEPS),1,STEPS-1)
			cover=STEPS
	if int(cycle.mature_day)>=0:
		phase="mature";stage=STEPS;cover=STEPS
		if int(cycle.harvest_order_day)>=0:
			phase="harvesting"
			cover=clampi(ceili((1.0-float(cycle.harvest_work)/float(cycle.area))*STEPS),0,STEPS)
	if cycle.get("early_harvest",false):
		phase="harvesting_early"
		cover=clampi(ceili((1.0-float(cycle.harvest_work)/float(cycle.area))*STEPS),0,STEPS)
	return {"crop":crop,"asset":asset,"form":str(profile[0]),"phase":phase,"stage":stage,"cover":cover}

static func valid_state(state:Variant)->bool:
	if not state is Dictionary:return false
	if state.is_empty():return true
	if state.size()!=6 or not state.get("crop") is String or not state.get("asset") is String or not state.get("form") is String or not state.get("phase") is String:return false
	if Farm.CROP_ASSETS.get(state.crop)!=state.asset or not PROFILE_FORM.has(state.asset) or PROFILE_FORM[state.asset][0]!=state.form:return false
	for n in [state.get("stage"),state.get("cover")]:
		if not (n is int or n is float) or not is_finite(float(n)) or float(n)!=floorf(float(n)) or n<0 or n>STEPS:return false
	match state.phase:
		"sowing","germinating":return state.stage==0 and state.cover==0
		"growing":return state.stage>0 and state.stage<STEPS and state.cover==STEPS
		"mature":return state.stage==STEPS and state.cover==STEPS
		"harvesting":return state.stage==STEPS
		"harvesting_early":return state.stage>=6 and state.stage<STEPS
	return false

static func _triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,color:Color)->void:
	st.set_color(color);st.add_vertex(a);st.add_vertex(b);st.add_vertex(c)

static func _diamond(st:SurfaceTool,p:Vector3,wide:float,high:float,color:Color)->void:
	var top:=p+Vector3.UP*high
	var bottom:=p-Vector3.UP*high
	var x:=Vector3.RIGHT*wide
	var z:=Vector3.BACK*wide
	for offset in [x,z]:
		_triangle(st,top,p+offset,bottom,color)
		_triangle(st,top,bottom,p-offset,color)

static func _cluster(st:SurfaceTool,p:Vector3,form:String,height:float,width:float,stage:int)->void:
	var ripe:=stage>=STEPS-1
	var legume:=form in LEGUMES
	var tall:=form in TALL
	var bloom:=form in BLOOM
	var green:=Color("#5c8541").lerp(Color("#8c9b49"),float(stage)/STEPS)
	if form in VEGETABLE_LEAVES or form in VEGETABLE_FRUITS:
		# Broad green above-ground leaves; root stocks remain underground.
		# Fruit colors appear near maturity, within same fixed eight triangles.
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			_triangle(st,p-axis*width*.1,p+axis*width*.1,p+Vector3.UP*height,green)
			_triangle(st,p+Vector3.UP*height*.2,p+axis*width+Vector3.UP*height*.45,p+Vector3.UP*height*.75,green)
		var color:=Color("#6d934b")
		if ripe and form=="tomato":color=Color("#d45f49")
		elif ripe and form=="eggplant":color=Color("#68426f")
		elif ripe and form in ["pumpkin","squash"]:color=Color("#ad753e")
		elif ripe and form=="pineapple":color=Color("#c4a04b")
		var crown_position:=p+Vector3.UP*height*(.45 if form in VEGETABLE_FRUITS else .7)
		_diamond(st,crown_position,width*.8,height*.15,color)
		return
	var crown:=Color("#d4ac55") if ripe else Color("#8fa74c")
	if form=="saffron_crocus":crown=Color("#8f76be") if ripe else green
	elif legume:crown=Color("#779d47")
	elif form=="cotton_white_boll":crown=Color("#f0e6cf") if ripe else green
	elif form=="flax_blue_flower":crown=Color("#7e8fcc") if ripe else green
	elif form in ["sunflower","mustard","rapeseed"]:crown=Color("#e5ba43") if ripe else green
	elif form=="safflower":crown=Color("#d18445") if ripe else green
	elif bloom:crown=Color("#d7c6aa") if ripe else green
	# Fixed four leaf/stem triangles; upright grain, broad bean, tall cane
	# and flowering/oilseed silhouettes distinguish actual crop archetypes.
	var top:=p+Vector3.UP*height
	for axis in [Vector3.RIGHT,Vector3.BACK]:
		var leaf:=width*(.9 if legume or tall else .5)
		_triangle(st,p-axis*width*.10,p+axis*width*.10,top,green)
		_triangle(st,p+Vector3.UP*height*.35,p+axis*leaf+Vector3.UP*height*.55,p+Vector3.UP*height*.64,green)
	var center:=p+Vector3.UP*height*(.72 if legume else .90)
	var crown_width:=width*(.9 if legume or bloom else .40)
	var crown_height:=height*(.20 if legume else .13)
	_diamond(st,center,crown_width,crown_height,crown)

static func _terrain_height(w:int,d:int,heights:Array,u:float,v:float)->float:
	# The existing plot base uses the same four surveyed corner elevations.
	# Match this procedural surface without requesting extra world samples.
	if heights.is_empty():return .10
	var nx:=clampi(ceili(float(w)/4),2,50)
	var nz:=clampi(ceili(float(d)/4),2,50)
	return lerpf(lerpf(float(heights[0]),float(heights[nx]),u),lerpf(float(heights[2*nx+nz]),float(heights[nx+nz]),u),v)+.10

static func overlay(w:int,d:int,heights:Array,state:Dictionary)->ArrayMesh:
	if not Plots.valid_size(w,d,"PBL-000115") or (not heights.is_empty() and not Plots.valid_surface(heights,w,d)) or not valid_state(state) or state.is_empty() or state.stage==0 or state.cover==0:return null
	var cols:=clampi(ceili(float(w)/2.0),1,10)
	var rows:=clampi(ceili(float(d)/2.0),1,10)
	var count:=cols*rows
	var visible:=mini(MAX_CLUSTERS,ceili(count*float(state.cover)/STEPS))
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var form:String=state.form
	var mature_height:=1.6 if form in TALL else .45 if form in LEGUMES else 1.15 if form=="sunflower" else .85
	if form in VEGETABLE_LEAVES:mature_height=.45 if form!="ginger" else .8
	elif form in VEGETABLE_FRUITS:mature_height=.60 if form in ["cucumber","pumpkin"] else .85
	var spacing:=minf(float(w)/cols,float(d)/rows)
	var width:=minf(spacing*.30,.36)
	var growth:=float(state.stage)/STEPS
	var height:=mature_height*(.22+.78*growth)
	# Harvest progression clears clusters in stable row order. The result
	# is representational, not a count of authoritative plant entities.
	for i in visible:
		var col:=i%cols;var row:=i/cols
		var u:=(float(col)+.5)/cols;var v:=(float(row)+.5)/rows
		var p:=Vector3((u-.5)*w,_terrain_height(w,d,heights,u,v),(v-.5)*d)
		if spacing>=4.0:
			# At strategic zoom, represent the canopy patch rather than inflate
			# individual plant size or allocate thousands of stem meshes.
			var half_u:=.31/cols;var half_v:=.38/rows
			var a:=Vector3((u-half_u-.5)*w,_terrain_height(w,d,heights,u-half_u,v-half_v)+height*.15,(v-half_v-.5)*d)
			var b:=Vector3((u+half_u-.5)*w,_terrain_height(w,d,heights,u+half_u,v-half_v)+height*.15,(v-half_v-.5)*d)
			var c:=Vector3((u+half_u-.5)*w,_terrain_height(w,d,heights,u+half_u,v+half_v)+height*.15,(v+half_v-.5)*d)
			var q:=Vector3((u-half_u-.5)*w,_terrain_height(w,d,heights,u-half_u,v+half_v)+height*.15,(v+half_v-.5)*d)
			var canopy:=Color("#9b9a4d") if int(state.stage)>=STEPS-1 and form not in LEGUMES and form not in VEGETABLE_LEAVES and form not in VEGETABLE_FRUITS else Color("#628b48")
			_triangle(st,a,b,c,canopy);_triangle(st,a,c,q,canopy)
		_cluster(st,p,form,height,width,int(state.stage))
	st.generate_normals()
	var mat:=StandardMaterial3D.new();mat.vertex_color_use_as_albedo=true;mat.roughness=1.0;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()

static func decorate(base:ArrayMesh,w:int,d:int,heights:Array,state:Dictionary)->ArrayMesh:
	if base==null or not valid_state(state):return null
	var crop:=overlay(w,d,heights,state)
	if crop==null:return base
	var merged:=base.duplicate() as ArrayMesh
	merged.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,crop.surface_get_arrays(0))
	merged.surface_set_material(merged.get_surface_count()-1,crop.surface_get_material(0))
	return merged
