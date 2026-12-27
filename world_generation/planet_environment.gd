class_name OriginFallEnvironment
extends RefCounted
## Secondary, versioned environment layer. Never changes authoritative ocean labels,
## feature IDs, or the v1 geography atlas. Values are fictional game balance.
const WIDTH:=1000
const HEIGHT:=500
const CELL_AREA_KM2:=20000000
const VERSION:=1
var provinces:=PackedByteArray()
var profiles:Dictionary={}
var counts:Dictionary={}
var enabled:=true
var seed:=0
var profile_source_bytes:=PackedByteArray()
var landmass_cells:=PackedInt32Array()
var landmasses:Array[Dictionary]=[]
func build(world,world_seed:int)->bool:
	seed=world_seed
	profile_source_bytes=FileAccess.get_file_as_bytes("res://data/environment_profiles.json")
	var records=JSON.parse_string(profile_source_bytes.get_string_from_utf8())
	if not records is Array:return false
	profiles.clear();counts.clear()
	for r in records:
		var flora:Array[int]=[]
		for n in r.flora:flora.append(int(n))
		r.flora=flora
		profiles[int(r.id)]=r;counts[int(r.id)]=0
	provinces.resize(WIDTH*HEIGHT)
	# Precompute the same row/column trigonometry and sparse lake adjacency.
	# Float64 retains the identical generated province classification.
	var atlas:PackedByteArray=world.atlas
	var routes:PackedByteArray=world.features.route_cells
	var lakes:Dictionary=world.features.lakes_by_cell
	var lake_neighbor:=PackedByteArray();lake_neighbor.resize(WIDTH*HEIGHT)
	for cell in lakes:
		var cx:int=int(cell)%WIDTH;var cy:int=int(cell)/WIDTH
		lake_neighbor[cy*WIDTH+posmod(cx-1,WIDTH)]=1
		lake_neighbor[cy*WIDTH+posmod(cx+1,WIDTH)]=1
		if cy>0:lake_neighbor[int(cell)-WIDTH]=1
		if cy<HEIGHT-1:lake_neighbor[int(cell)+WIDTH]=1
	var lon_cos:=PackedFloat64Array();lon_cos.resize(WIDTH)
	var lon_sin:=PackedFloat64Array();lon_sin.resize(WIDTH)
	for x in range(WIDTH):
		var lon:=(x+0.5)*TAU/WIDTH-PI
		lon_cos[x]=cos(lon);lon_sin[x]=sin(lon)
	var totals:=PackedInt32Array();totals.resize(256)
	var phase:=float(posmod(seed,1000003))*TAU/1000003.0
	var spin:=float(posmod(posmod(seed,1000003)*7,1000003))*TAU/1000003.0
	for y in range(HEIGHT):
		var lat:=asin((y+0.5)*2.0/HEIGHT-1.0)
		var lat_cos:=cos(lat);var py:=sin(lat)
		var row_start:=y*WIDTH
		var north_start:=maxi(0,y-1)*WIDTH;var south_start:=mini(HEIGHT-1,y+1)*WIDTH
		for x in range(WIDTH):
			var i:=row_start+x;var at:=i*8
			var b:int=atlas[at+1];var ocean:int=atlas[at]
			var h:int=atlas.decode_s16(at+2);var temp:int=atlas.decode_s8(at+4)
			var wet:=float(atlas[at+5])/255.0
			var flags:int=atlas[at+6]
			# Coherent spherical fields, not a checkerboard of independent random cells.
			var px:=lat_cos*lon_cos[x];var pz:=lat_cos*lon_sin[x]
			var n:=0.5+0.22*sin(14*px+9*pz+phase)+0.17*sin(21*py-11*pz+spin)+0.10*sin(47*px+29*py-phase)
			var rare:=0.5+0.24*sin(29*px+19*pz+spin)+0.21*sin(31*py-24*pz-phase)
			var coast:=bool(flags&4)
			if ocean>0 and not coast:
				coast=atlas[(row_start+posmod(x-1,WIDTH))*8]==0 or atlas[(row_start+posmod(x+1,WIDTH))*8]==0 or atlas[(north_start+x)*8]==0 or atlas[(south_start+x)*8]==0
			var river:bool=routes[i]>0
			var id:=1
			if ocean>0:
				if temp<-10:id=35
				elif coast:
					if temp>20 and n>.56:id=30
					else:id=31
					if temp>15 and rare>.87:id=50
				elif h<-3300 and n<.26:id=33
				elif n>.76:id=34
				else:id=32
			elif lakes.has(i):
				id=40 if lakes[i].freshwater else 41
			elif wet>.40 and n>.52 and not coast and lake_neighbor[i]>0:
				id=36
			elif coast:
				if temp<-3:id=37
				elif temp>18 and wet>.54:id=29 if n>.48 else 28
				elif h>250 and n>.48:id=27
				elif river:id=22
				else:id=26
			elif b==10:
				id=17 if n>.65 else 18 if wet>.48 and n<.34 else 16
				if rare>.86:id=47
			elif b==8:
				id=14
				if h<3000 and rare>.84:id=46
			elif b==9:
				id=13 if temp<2 else 12
				if temp>-3 and n>.66:id=38
				if temp>1 and wet>.35 and rare>.85:id=45 if n<.54 else 51
			elif b==7:
				id=15
				if rare>.84:id=46
			elif river and wet>.3:
				id=21 if h<350 else 23 if n>.53 else 39
			elif b==11 or b==14:
				id=25 if temp<10 and wet>.62 else 24
				if rare>.85:id=48
			elif b==6:
				id=8 if n>.53 else 9
				if h<350 and wet<.16:id=10
				elif h<800 and wet>.19 and n<.34:id=11
				if rare>.86:id=43 if n>.44 else 54
			elif b==13:
				id=20 if n<.33 else 38 if n>.67 else 3
				if flags&8 and rare>.83:id=53
				elif wet<.36 and rare>.87:id=54
			elif flags&8 and n>.65:
				id=19
				if rare>.85:id=53
			elif b==1:
				id=5
				if rare>.84:id=44 if n>.5 else 52
			elif b==2:
				id=6
				if rare>.86:id=42 if n>.48 else 49
			elif b==3:
				id=7
				if rare>.86:id=45 if n>.5 else 49
			elif b==5:
				id=4
				if rare>.86 and wet>.4:id=52
			else:
				id=2 if wet>.38 else 3 if wet<.25 else 1
			provinces[i]=id
			totals[id]+=1
	for id in range(totals.size()):
		if totals[id]>0 or counts.has(id):counts[id]=totals[id]
	return _build_landmasses(world)

func _build_landmasses(world)->bool:
	landmasses.clear();landmass_cells=PackedInt32Array();landmass_cells.resize(WIDTH*HEIGHT)
	var total:=0
	var atlas:PackedByteArray=world.atlas
	for i in range(WIDTH*HEIGHT):
		if atlas[i*8]>0 or landmass_cells[i]>0:continue
		var id:=landmasses.size()+1
		var q:=PackedInt32Array([i]);landmass_cells[i]=id;var at:=0
		while at<q.size():
			var u:=q[at];at+=1
			var x:=u%WIDTH;var y:int=u/WIDTH
			# Same left, right, up, down traversal; avoid per-cell temporary arrays.
			var v:=y*WIDTH+posmod(x-1,WIDTH)
			if atlas[v*8]==0 and landmass_cells[v]==0:landmass_cells[v]=id;q.append(v)
			v=y*WIDTH+posmod(x+1,WIDTH)
			if atlas[v*8]==0 and landmass_cells[v]==0:landmass_cells[v]=id;q.append(v)
			v=u-WIDTH
			if y>0 and atlas[v*8]==0 and landmass_cells[v]==0:landmass_cells[v]=id;q.append(v)
			v=u+WIDTH
			if y<HEIGHT-1 and atlas[v*8]==0 and landmass_cells[v]==0:landmass_cells[v]=id;q.append(v)
		var kind:="continent" if q.size()*CELL_AREA_KM2>=100000000000 else "island"
		var stem:String=["Aural","Nereth","Velor","Cael","Mirdan","Thalen","Orven","Fendra","Lunor","Iskar"][posmod(seed+id,10)]
		landmasses.append({"id":id,"name":stem+(" Land " if kind=="continent" else " Isle ")+str(id),"kind":kind,"cells":q.size(),"area_km2":q.size()*CELL_AREA_KM2})
		total+=q.size()
	return total==375000

func province_at(world,lat:float,lon:float)->int:
	var c:Vector2i=world.cell(lat,lon)
	return provinces[c.y*WIDTH+c.x] if not provinces.is_empty() else 1

func coast_distance(world,lat:float,lon:float,c:Vector2i,marine:bool)->float:
	var best:=INF
	var fx:=fposmod(lon+PI,TAU)/TAU*WIDTH-c.x
	var fy:=((sin(lat)+1)*.5*HEIGHT)-c.y
	# Distances in metres to the actual equal-area land/sea boundary.
	var dx:float=TAU/WIDTH*world.RADIUS_M*maxf(.0001,cos(lat))
	var dy:float=2.0/HEIGHT*world.RADIUS_M/maxf(.0001,cos(lat))
	for d in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]:
		var near:Vector2i=c+d
		if near.y<0 or near.y>=HEIGHT:continue
		var other:int=world.atlas[(near.y*WIDTH+posmod(near.x,WIDTH))*8]
		if (other>0)==marine:continue
		var v:float=(fx if d.x<0 else 1-fx)*dx if d.x!=0 else (fy if d.y<0 else 1-fy)*dy
		best=minf(best,maxf(0,v))
	return best

func climate(world,lat:float,lon:float,day:int,base:Dictionary)->Dictionary:
	var yday:=posmod(day,365)
	var annual:=float(base.temp)+cos(TAU*yday/365.0)*sin(lat)*15.0
	# North day zero is midwinter, south is midsummer. Tropical wet/dry cycles
	# are based on moisture and seasonal variation, not a fixed northern calendar.
	var hem_day:=posmod(yday+(183 if lat<0 else 0),365)
	var seasonal:= -cos(TAU*yday/365.0)*sin(lat)
	var moist:=clampf(float(base.moisture)+.20*seasonal,0.0,1.0)
	var season_index:=posmod(int(floor((hem_day+45)/91.25)),4)
	var season_slot:int=[3,0,1,2][season_index]
	if absf(lat)<.33:season_slot=4 if moist>.48 else 5
	var a:=floori(float(day)/4.0);var blend:=fposmod(float(day),4.0)/4.0
	var current:float=world.noise_at(lat,lon,600000.0,901+posmod(a,100003))
	var next:float=world.noise_at(lat,lon,600000.0,901+posmod(a+1,100003))
	var weather:=lerpf(current,next,blend)
	var altitude:=maxf(float(base.height),0)
	var t:=clampf(annual+seasonal*15+(weather-.5)*7 - maxf(0,altitude-5000)*.002,-85,58)
	var humidity:=clampf(moist*.85+(weather-.5)*.25+.1,0,1)
	var precipitation:=maxf(0,(humidity-.32)*40*maxf(0,(weather-.30)*2.0))
	var snow:=clampf((-t/9.0)*humidity*3.0,0,3.0) if t<0 else 0.0
	var declination:=.4091*sin(TAU*(yday-80)/365.0)
	var hours:=24.0*acos(clampf(-tan(lat)*tan(declination),-1,1))/PI
	var wind:=clampf(2+absf(sin(lat))*6+weather*8+maxf(0,altitude/2000),0,45)
	return {"season":world.features.seasons[season_slot],"season_slot":season_slot,"local_year_day":hem_day,"temperature_c":t,"annual_temperature_c":annual,"humidity":humidity,"precipitation_mm_day":precipitation,"snow_cover_m":snow,"daylight_hours":hours,"wind_m_s":wind,"wind_bearing_rad":fposmod(lon+TAU*weather,TAU),"storm":weather>.86 and humidity>.65,"drought":humidity<.20 and t>20,"freeze":t<0}

func sample(world,lat:float,lon:float,day:int,base:Dictionary)->Dictionary:
	var c:Vector2i=world.cell(lat,lon)
	var id:=province_at(world,lat,lon)
	var marine:bool=base.ocean>0
	var coastal:=coast_distance(world,lat,lon,c,marine)
	var fresh:float=base.get("freshwater_distance_m",INF)
	var lake_distance:float=base.get("lake_distance_m",INF)
	var w:String=base.water
	var h:float=base.height
	var ch:=climate(world,lat,lon,day,base)
	var n:float=world.noise_at(lat,lon,2200.0,711)
	var m:float=world.noise_at(lat,lon,180.0,712)
	var fine:float=world.noise_at(lat,lon,35.0,713)
	var sub:float=world.noise_at(lat,lon,430.0,714)
	# A globally anchored wind/ice wave in metre-sized wavelengths, modulated
	# by coherent regional noise. No chart-relative repeating tiles.
	var bearing:=float(posmod(seed,6283))*.001
	var wx:float=world.RADIUS_M*cos(lat)*cos(lon)
	var wy:float=world.RADIUS_M*sin(lat)
	var wz:float=world.RADIUS_M*cos(lat)*sin(lon)
	var along:float=wx*cos(bearing)+wz*sin(bearing)+.31*wy
	var dune_wave:=pow(.5+.5*sin(TAU*along/(95.0+float(posmod(seed,121)))+m*1.8),1.9)
	var crevasse:=pow(1.0-absf(sin(TAU*along/67.0+sub*2.0)),8.0)
	# Province is a regional candidate, not every point in the region. Real
	# waterfront types activate only at their physical shoreline/channel.
	if marine:
		if coastal<60000:
			h=maxf(h,-maxf(1.0,coastal*.017))
			if ch.annual_temperature_c>20 and coastal<3500 and h>-70:
				id=50 if id==50 else 30
			elif id not in [35,50]:id=31
		elif id in [30,31,50]:id=32
		if id==33:h-=1400*pow(n,2)
		elif id==34:h=minf(-300,h+850*pow(n,2))
	elif h>4500 and w=="none":
		id=14
	elif w in ["freshwater lake","saline lake"]:
		id=40 if w=="freshwater lake" else 41
	elif w=="none" and lake_distance<6000:
		id=36
	elif w=="river" or fresh<450:
		if coastal<5000:id=22
		elif h<300:id=21
		else:id=23
	elif coastal<4500:
		if ch.annual_temperature_c<-3:id=37
		elif ch.annual_temperature_c>16 and base.moisture>.60:id=29 if n>.4 else 28
		elif h>150:id=27
		else:id=26
	elif id in [22,26,27,28,29,37]:
		id=4 if ch.annual_temperature_c>19 else 1
	elif id in [36,40,41]:
		id=36 if fresh<3000 else 24 if base.moisture>.62 else 1
	elif id in [21,23,39] and fresh>8000:
		id=6 if base.biome==2 else 4 if base.biome==5 else 1
	var p:Dictionary=profiles.get(id,profiles[1])
	var shape:String=p.shape
	var relief:=0.0
	# Smooth multi-scale shapes. No geometry changes at the named 230 km
	# summit, lake centers, exact ocean domain, or conserved river network.
	if w=="none" and not marine and h<4200:
		match shape:
			"dunes","starglass":relief=30*dune_wave+9*(sub-.5)+3*(m-.5)
			"mesa","plateau":relief=75*smoothstep(.30,.68,n)+9*(m-.5)
			"ridge","skyvine","stormbark":relief=110*pow(absf(2*n-1),1.5)+25*(m-.5)
			"glacial","fjord":relief=-80*pow(1-absf(2*n-1),4)+12*(m-.5)
			"ice":relief=20*(sub-.5)-8*crevasse
			"frostsilk","tundra":relief=12*(sub-.5)+5*absf(2*m-1)
			"lava","ashflower":relief=26*pow(absf(2*sub-1),2)+12*pow(absf(2*m-1),3)+4*(fine-.5)
			"caldera":relief=70*pow(sin(PI*n),4)-32*pow(1-n,2)
			"karst","gravemica":relief=48*pow(absf(2*n-1),2)-32*pow(1-absf(2*m-1),8)
			"canyon":relief=-100*pow(1-absf(2*sub-1),5)+24*smoothstep(.30,.70,m)
			"cliff":relief=90*smoothstep(.38,.65,n)
			"crystal":relief=42*pow(absf(2*sub-1),3)+12*pow(absf(2*m-1),3)
			"marsh","bog","mistcap","salt","tidal","floodplain","delta","lakeshore":relief=2*(m-.5)
			"valley","terrace":relief=13*smoothstep(.2,.8,n)+3*(m-.5)
			_:relief=15*(n-.5)+5*(m-.5)
		var gx:=fposmod(lon+PI,TAU)/TAU*WIDTH
		var gy:=(sin(lat)+1)*.5*HEIGHT
		var ex:float=minf(fposmod(gx,1.0),1-fposmod(gx,1.0))*TAU/WIDTH*world.RADIUS_M*maxf(.001,cos(lat))
		var ey:float=minf(fposmod(gy,1.0),1-fposmod(gy,1.0))*2.0/HEIGHT*world.RADIUS_M/maxf(.001,cos(lat))
		var damp:=smoothstep(0.0,95.0,minf(fresh,coastal))*smoothstep(0.0,1200.0,minf(ex,ey))
		h=maxf(.15,h+relief*damp)
		if coastal<5000 and coastal!=INF:
			h=lerpf(.15,h,smoothstep(0.0,5000.0,coastal))
		# Small spring/oasis pools, distinct from the catalogued 884 major lakes.
		if shape in ["oasis","thermal"] and n>.73 and m>.79 and fresh>500 and not world.features.geology_by_cell.has(c.y*WIDTH+c.x):
			w="thermal spring" if shape=="thermal" else "oasis pool"
			base.water_height=h-0.3;h-=1.3
	var salinity:= "marine" if marine else "saline" if w=="saline lake" else "mineral-rich" if w=="thermal spring" else "fresh" if w in ["river","freshwater lake","oasis pool"] else "none"
	var hazards:Array[String]=[]
	if ch.storm:hazards.append("storm")
	if ch.drought:hazards.append("drought")
	if ch.temperature_c>38:hazards.append("heat")
	if ch.temperature_c<-18:hazards.append("cold")
	if shape in ["lava","caldera","thermal","ashflower"]:hazards.append("geothermal")
	if shape in ["cliff","ridge","canyon","skyvine"]:hazards.append("steep terrain")
	if shape in ["bog","marsh","tidal","mistcap","delta"]:hazards.append("waterlogged")
	if shape in ["floodplain","delta","terrace"] and ch.precipitation_mm_day>18:hazards.append("flood exposure")
	var fert:=clampf(float(base.moisture)*.65+0.22,0,1)
	if p.soil.contains("loam"):fert=minf(1,fert+.15)
	if shape in ["dunes","salt","ice","lava","crystal","starglass"]:fert*=.25
	if shape in ["marsh","bog","mistcap"]:fert*=.60
	var surface:Color=Color(p.color)
	surface=surface.lerp(Color("#e5edf0"),clampf(ch.snow_cover_m/2,0,.85)) if not marine else surface
	surface=surface.darkened(clampf(ch.humidity*.08+(fine-.5)*.12,0,.20))
	if w!="none" and not marine:
		surface=Color("#83a7b0") if salinity=="saline" else Color("#88b6a2") if salinity=="mineral-rich" else Color("#4e879b")
		if shape in ["delta","floodplain","marsh","mistcap"]:surface=surface.lerp(Color("#79896b"),.28)
		if ch.storm:surface=surface.darkened(.13)
	if marine and id==35:surface=Color("#c5e2e9")
	if shape in ["dunes","starglass"]:surface=surface.darkened(.12*(1-dune_wave))
	if shape=="ice":surface=surface.lerp(Color("#719baa"),.25*crevasse)
	if shape in ["lava","ashflower"]:surface=surface.darkened(.22*pow(absf(2*m-1),2))
	var travel:float=p.travel_cost*(1+clampf(ch.snow_cover_m*.20,0,.6))
	if w!="none":travel=maxf(travel,2.2)
	var water_feature:="none"
	if w=="river":
		var here:Dictionary=world.field(c)
		var direction:int=here.drain
		if direction>=1 and direction<=4:
			var dirs:=[Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1)]
			var dir:Vector2i=dirs[direction-1]
			var ahead:Array=world.geodesic(lat,lon,dir.x*32.0,dir.y*32.0)
			var down:Dictionary=world.sample_base(ahead[0],ahead[1],day)
			if down.water=="river":
				var grade:=absf(float(base.water_height)-float(down.water_height))/32.0
				water_feature="waterfall candidate" if grade>.22 else "rapids" if grade>.055 else "river reach"
	elif w=="thermal spring" or w=="oasis pool":water_feature=w
	elif marine and id==30:water_feature="shallow reef"
	elif marine and id==35:water_feature="seasonal sea ice"
	elif w in ["freshwater lake","saline lake"]:water_feature=w
	var surface_depth:=maxf(0,float(base.water_height)-h) if w!="none" else 0.0
	var land_id:int=landmass_cells[c.y*WIDTH+c.x]
	base.merge({"landmass_id":land_id,"water_feature":water_feature,"water_depth_m":surface_depth,"height":minf(h,230000),"water":w,"temp":ch.temperature_c,"season":ch.season,"climate":ch,"province_id":province_at(world,lat,lon),"landform_id":id,"landform":p.name,"fictional_terrain":p.fictional,"surface_color":surface,"soil_type":p.soil,"soil_fertility":fert,"soil_moisture":ch.humidity,"salinity":salinity,"travel_cost":travel,"hazards":hazards,"vegetation_pool":p.flora,"coast_distance_m":coastal,"freshwater_distance_m":fresh},true)
	return base

func image()->Image:
	# Province IDs are bytes. Parse each unique possible palette entry once,
	# preserving the exact legacy RGB conversion and default profile fallback.
	var palette:=PackedByteArray();palette.resize(256*3)
	for id in range(256):
		var color:=Color(profiles.get(id,profiles[1]).color)
		var at:=id*3
		palette[at]=roundi(color.r*255);palette[at+1]=roundi(color.g*255);palette[at+2]=roundi(color.b*255)
	var pixels:=PackedByteArray();pixels.resize(WIDTH*HEIGHT*3)
	for y in range(HEIGHT):
		var src_row:=y*WIDTH
		var dst_row:=(HEIGHT-1-y)*WIDTH*3
		for x in range(WIDTH):
			var at:=int(provinces[src_row+x])*3
			var i:=dst_row+x*3
			pixels[i]=palette[at];pixels[i+1]=palette[at+1];pixels[i+2]=palette[at+2]
	return Image.create_from_data(WIDTH,HEIGHT,false,Image.FORMAT_RGB8,pixels)

