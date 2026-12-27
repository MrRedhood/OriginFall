class_name OriginFallPlanetFeatures
extends RefCounted
## Exact, seed-specific named geographic features. State is rebuilt from atlas + seed.
const WIDTH:=1000
const HEIGHT:=500
const RECORD:=8
const CELL_KM2:=20000000
var mountains:Array[Dictionary]=[]
var lakes:Array[Dictionary]=[]
var rivers:Array[Dictionary]=[]
var forests:Array[Dictionary]=[]
var mountains_by_cell:Dictionary={}
var lakes_by_cell:Dictionary={}
var deposits:Array[Dictionary]=[]
var caves:Array[Dictionary]=[]
var rocks:Array[Dictionary]=[]
var geology_by_cell:Dictionary={}
var forest_ids:=PackedInt32Array()
var route_cells:=PackedByteArray()
var river_width:=PackedByteArray()
var oceans:Array[Dictionary]=[]
var seasons:Array[String]=[]
var used_names:Dictionary={}
var names_rng:=RandomNumberGenerator.new()
func _neighbors(i:int)->Array[int]:
	var x:=i%WIDTH;var y:int=i/WIDTH
	return [y*WIDTH+posmod(x-1,WIDTH),y*WIDTH+posmod(x+1,WIDTH),i-WIDTH if y>0 else -1,i+WIDTH if y<HEIGHT-1 else -1]
func _cell(i:int)->Vector2i:
	return Vector2i(i%WIDTH,i/WIDTH)
func _shuffle(values:PackedInt32Array,rng:RandomNumberGenerator)->void:
	for j in range(values.size()-1,0,-1):
		var k:=rng.randi_range(0,j);var v:=values[j];values[j]=values[k];values[k]=v
func build(world,seed:int)->bool:
	var rng:=RandomNumberGenerator.new();rng.seed=seed
	names_rng.seed=seed^746862;used_names.clear();oceans.clear()
	for k in range(3):oceans.append({"id":k+1,"name":_name("Ocean"),"area_km2":[500000000000,700000000000,1300000000000][k]})
	seasons=[_name("Spring"),_name("Summer"),_name("Autumn"),_name("Winter"),_name("Wet Season"),_name("Dry Season")]
	mountains.clear();lakes.clear();rivers.clear();forests.clear();mountains_by_cell.clear();lakes_by_cell.clear()
	deposits.clear();caves.clear();rocks.clear();geology_by_cell.clear()
	# Borrow the immutable packed atlas (copy-on-write), not a dynamic property per cell.
	var atlas:PackedByteArray=world.atlas
	var n:=WIDTH*HEIGHT
	var eligible_latitude:=PackedByteArray();eligible_latitude.resize(HEIGHT)
	for y in range(HEIGHT):
		eligible_latitude[y]=1 if absf(asin((y+0.5)*2.0/HEIGHT-1.0))<1.05 else 0
	forest_ids=PackedInt32Array();forest_ids.resize(n)
	route_cells=PackedByteArray();route_cells.resize(n)
	river_width=PackedByteArray();river_width.resize(n)
	var peak_cells:=PackedInt32Array();var wet_cells:=PackedInt32Array();var dry_cells:=PackedInt32Array();var headwaters:=PackedInt32Array();var wooded:=PackedInt32Array()
	var forest_ok:=PackedByteArray();forest_ok.resize(n)
	var geology:=PackedInt32Array();var karst:=PackedInt32Array();var boulders:=PackedInt32Array()
	for i in range(n):
		var at:=i*RECORD
		if atlas[at]>0:continue
		var b:int=atlas[at+1];var h:int=atlas.decode_s16(at+2);var wet:int=atlas[at+5]
		if h>750 and eligible_latitude[i/WIDTH]>0:peak_cells.append(i)
		if h>300 and (b==9 or b==10 or b==13 or b==4 or b==2 or b==3 or b==6):geology.append(i)
		if h>650 and atlas[at+6]&8:karst.append(i)
		if h>60 and b!=8 and b!=11 and b!=12 and b!=14:boulders.append(i)
		if h<2200:
			if wet>=112:wet_cells.append(i)
			else:dry_cells.append(i)
		if atlas[at+7]>0 and h>400:headwaters.append(i)
		if b==1 or b==2 or b==3 or b==9 or b==11 or (b==12 and wet>100):
			wooded.append(i);forest_ok[i]=1
	_shuffle(peak_cells,rng);_shuffle(wet_cells,rng);_shuffle(dry_cells,rng);_shuffle(headwaters,rng);_shuffle(wooded,rng);_shuffle(geology,rng);_shuffle(karst,rng);_shuffle(boulders,rng)
	if peak_cells.size()<325 or wet_cells.size()<342 or dry_cells.size()<542 or headwaters.size()<653 or wooded.size()<7000:return false
	for k in range(325):
		var i:=peak_cells[k];var p:Array=world.center(_cell(i))
		var height:=230000 if k==0 else rng.randi_range(2400,118000) if k<20 else rng.randi_range(1700,17500)
		var radius:=maxf(12000,height*rng.randf_range(2.6,5.0))
		var row:={"id":"MTN-%04d"%(k+1),"name":_name("Peak"),"lat":p[0],"lon":p[1],"height_m":height,"radius_m":radius,"cell":i}
		mountains.append(row);mountains_by_cell[i]=row
	# Saline and freshwater pools are distinct; count means lakes, not atlas cells' areas.
	var wet_index:=0;var dry_index:=0
	for k in range(884):
		var fresh:=k<342;var source:=wet_cells if fresh else dry_cells
		var idx:=wet_index if fresh else dry_index
		while idx<source.size() and mountains_by_cell.has(source[idx]):idx+=1
		if idx>=source.size():return false
		var i:=source[idx];var p:Array=world.center(_cell(i))
		if fresh:wet_index=idx+1
		else:dry_index=idx+1
		var radius:=rng.randf_range(1500,65000)
		var row:={"id":"LAK-%04d"%(k+1),"name":_name("Lake" if fresh else "Salt Lake"),"eccentricity":rng.randf_range(.45,1.0),"bearing":rng.randf_range(0,TAU),"lobes":rng.randi_range(2,7),"shape_phase":rng.randf_range(0,TAU),"lat":p[0],"lon":p[1],"freshwater":fresh,"radius_m":radius,"cell":i,"surface_m":atlas.decode_s16(i*RECORD+2)-4.0}
		lakes.append(row);lakes_by_cell[i]=row
	# Build distinct named headwater paths through the already deterministic drain graph.
	var source_ids:Dictionary={}
	for i in headwaters:
		if rivers.size()==653:break
		if source_ids.has(i) or route_cells[i]!=0:continue
		var path:=PackedInt32Array();var v:=i
		while v>=0 and atlas[v*RECORD]==0:
			path.append(v)
			var d:int=atlas[v*RECORD+7]
			if d<1 or d>4 or path.size()>10000:break
			v=_neighbors(v)[d-1]
		if path.size()<4 or v<0 or atlas[v*RECORD]==0:continue
		var width:=rng.randi_range(8,120)
		var row:={"id":"RIV-%04d"%(rivers.size()+1),"name":_name("River"),"headwater_width_m":width,"source_cell":i,"ocean":atlas[v*RECORD],"path":path,"mouth_cell":v}
		rivers.append(row);source_ids[i]=true
		for j in path:
			route_cells[j]=1
			river_width[j]=maxi(river_width[j],width)
	if rivers.size()!=653:return false
	# Largest forest exactly 500 connected equal-area cells; each later region uses a disjoint ID.
	var largest:=PackedInt32Array()
	for i in wooded:
		var seen:Dictionary={i:true};var q:=PackedInt32Array([i]);var cursor:=0
		while cursor<q.size() and q.size()<500:
			for j in _neighbors(q[cursor]):
				if j>=0 and forest_ok[j] and not seen.has(j):
					seen[j]=true;q.append(j)
					if q.size()==500:break
			cursor+=1
		if q.size()==500:largest=q;break
	if largest.size()!=500:return false
	for i in largest:forest_ids[i]=1
	_add_forest(world,1,largest)
	# Guarantee each remaining forest its own occupied seed before bounded growth.
	var seeds:=PackedInt32Array()
	for i in wooded:
		if forest_ids[i]==0:
			seeds.append(i);forest_ids[i]=seeds.size()+1
			if seeds.size()==5682:break
	if seeds.size()!=5682:return false
	for k in range(seeds.size()):
		var id:=k+2
		var q:=PackedInt32Array([seeds[k]])
		var cap:=rng.randi_range(1,32)
		if k%97==0:cap=rng.randi_range(35,90)
		var cursor:=0
		while cursor<q.size() and q.size()<cap:
			for j in _neighbors(q[cursor]):
				if j>=0 and forest_ok[j] and forest_ids[j]==0:
					forest_ids[j]=id;q.append(j)
					if q.size()==cap:break
			cursor+=1
		_add_forest(world,id,q)
	# Geological categories select eligible non-ocean cells without collapsing IDs into stock.
	var ore_types:=[["iron","PRS-000144"],["copper","PRS-000142"],["tin","PRS-000143"],["lead","PRS-000148"],["zinc","PRS-000149"],["aluminium","PRS-000152"],["gold","PRS-000003"],["tungsten","PRS-000153"],["molybdenum","PRS-000154"]]
	for i in geology:
		if deposits.size()==7894:break
		if mountains_by_cell.has(i) or lakes_by_cell.has(i):continue
		var p:Array=world.center(_cell(i))
		var biome:int=atlas[i*RECORD+1]
		var height:int=atlas.decode_s16(i*RECORD+2)
		var moisture:int=atlas[i*RECORD+5]
		var volcanic:bool=biome==10
		var province:="sedimentary basin"
		var allowed:Array=[ore_types[0],ore_types[3],ore_types[4]]
		if volcanic or biome==9:
			province="volcanic-hydrothermal" if volcanic else "uplifted igneous/metamorphic belt"
			allowed=[ore_types[0],ore_types[1],ore_types[2],ore_types[6],ore_types[7],ore_types[8]]
		elif moisture>170 and biome in [1,2,5] and height<1200:
			province="weathered lateritic province";allowed=[ore_types[0],ore_types[5]]
		elif route_cells[i]>0:
			province="alluvial placer and river sediment";allowed=[ore_types[2],ore_types[6],ore_types[0]]
		var ore:Array=allowed[rng.randi_range(0,allowed.size()-1)]
		var row:={"id":"DEP-%05d"%(deposits.size()+1),"name":_name("Deposit"),"geology":province,"cell":i,"lat":p[0],"lon":p[1],"type":ore[0],"asset":ore[1],"grade_fraction":rng.randf_range(.005,.35),"depth_m":rng.randf_range(0,1500)}
		deposits.append(row);_add_geology(i,row)
	for i in karst:
		if caves.size()==3452:break
		if mountains_by_cell.has(i) or lakes_by_cell.has(i):continue
		var p:Array=world.center(_cell(i))
		var row:={"id":"CAV-%05d"%(caves.size()+1),"name":_name("Cave"),"cell":i,"lat":p[0],"lon":p[1],"asset":"TRN-000014","entrance_width_m":rng.randf_range(3,28),"exterior_only":true,"bearing":rng.randf_range(0,TAU)}
		caves.append(row);_add_geology(i,row)
	for i in boulders:
		if rocks.size()==5942:break
		if mountains_by_cell.has(i) or lakes_by_cell.has(i):continue
		var p:Array=world.center(_cell(i))
		var height:=9000.0 if rocks.size()==0 else 10.0 if rocks.size()==1 else exp(rng.randf_range(log(10),log(9000)))
		var row:={"id":"RCK-%05d"%(rocks.size()+1),"name":_name("Rock"),"cell":i,"lat":p[0],"lon":p[1],"asset":"PRS-000129","height_m":height,"radius_m":height*rng.randf_range(.75,2.2)}
		rocks.append(row);_add_geology(i,row)
	return deposits.size()==7894 and caves.size()==3452 and rocks.size()==5942
func _add_geology(i:int,row:Dictionary)->void:
	if not geology_by_cell.has(i):geology_by_cell[i]=[]
	geology_by_cell[i].append(row)
func _add_forest(world,id:int,cells:PackedInt32Array)->void:
	var first:=cells[0];var b:int=world.atlas[first*RECORD+1]
	var types:={1:"tropical rainforest",2:"temperate mixed forest",3:"boreal conifer forest",9:"montane forest",11:"wetland forest",12:"coastal forest"}
	forests.append({"id":"FOR-%05d"%id,"name":_name("Forest"),"type":types.get(b,"mixed woodland"),"area_km2":cells.size()*CELL_KM2,"cells":cells})
func feature_at(world,lat:float,lon:float)->Dictionary:
	var c:Vector2i=world.cell(lat,lon)
	var out:={"mountain":{},"peak_height":0.0,"lake":{},"rock_height":0.0,"forest":forest_ids[c.y*WIDTH+c.x] if not forest_ids.is_empty() else 0}
	for y in range(maxi(0,c.y-1),mini(HEIGHT,c.y+2)):
		for dx in range(-1,2):
			var i:=y*WIDTH+posmod(c.x+dx,WIDTH)
			if mountains_by_cell.has(i):
				var m:Dictionary=mountains_by_cell[i]
				var d:float=world.distance_m(lat,lon,m.lat,m.lon)
				if d<m.radius_m:
					var h:float=m.height_m*pow(1-d/m.radius_m,1.45)
					if h>out.peak_height:out.mountain=m;out.peak_height=h
			if geology_by_cell.has(i):
				for g in geology_by_cell[i]:
					if str(g.id).begins_with("RCK"):
						var d:float=world.distance_m(lat,lon,g.lat,g.lon)
						if d<float(g.radius_m):out.rock_height=maxf(out.rock_height,g.height_m*pow(1-d/g.radius_m,1.2))
			if lakes_by_cell.has(i):
				var l:Dictionary=lakes_by_cell[i]
				if lake_edge(world,lat,lon,l)<1.0:out.lake=l
	return out

func lake_edge(world,lat:float,lon:float,l:Dictionary)->float:
	var dl:=fposmod(lon-l.lon+PI,TAU)-PI
	var bearing:=atan2(sin(dl)*cos(lat),cos(l.lat)*sin(lat)-sin(l.lat)*cos(lat)*cos(dl))-float(l.bearing)
	var d:float=world.distance_m(lat,lon,l.lat,l.lon)
	var radial:=sqrt(pow(cos(bearing),2)+pow(sin(bearing)/float(l.eccentricity),2))
	return d*radial/(l.radius_m*(1+0.15*sin(l.lobes*bearing+l.shape_phase)))
func _name(suffix:String)->String:
	const A:=["Ael","Aer","Ash","Aur","Bel","Bri","Cael","Cor","Dar","Del","Dun","Eir","El","Fen","Gal","Glen","Hal","Iri","Iso","Kael","Kel","Kor","Lun","Lor","Mar","Mer","Mir","Ner","Nor","Orel","Orin","Pel","Quel","Rav","Ren","Rho","Sael","Sel","Sol","Tal","Ter","Thal","Tor","Ul","Val","Vel","Ver","Wyn","Yar","Zel"]
	const B:=["adar","alon","ar","ara","avel","brin","cairn","dara","dell","den","dor","drin","dun","el","en","era","eth","fall","fen","gard","glen","hal","har","heim","iel","in","ion","ira","is","lar","len","lor","mar","mere","mir","moor","nar","nel","neth","nor","or","ora","ran","ren","rin","ros","sar","sel","shan","sil","sol","sten","tar","thal","tor","ul","ur","val","var","ven","wyn","yr","zan","zel"]
	var base:String=A[names_rng.randi_range(0,A.size()-1)]+B[names_rng.randi_range(0,B.size()-1)]+" "+suffix
	var v:=base
	var n:=2
	while used_names.has(v):
		v=base+" "+str(n);n+=1
	used_names[v]=true
	return v
