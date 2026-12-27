class_name OriginFallSeededAtlas
extends RefCounted
## Offline, deterministic, no Python dependency. Generate in a background worker.
const W:=1000
const H:=500
const N:=W*H
const QUOTAS:=[25000,35000,65000]
var heap_i:=PackedInt32Array()
var heap_s:=PackedFloat64Array()
func _push(i:int,s:float)->void:
	var k:=heap_i.size();heap_i.append(i);heap_s.append(s)
	while k>0:
		var p:int=(k-1)/2
		if heap_s[p]<s or (heap_s[p]==s and heap_i[p]<i):break
		heap_i[k]=heap_i[p];heap_s[k]=heap_s[p];k=p
	heap_i[k]=i;heap_s[k]=s
func _pop()->int:
	var i:=heap_i[0]
	var end:=heap_i.size()-1
	var v:=heap_i[end];var s:=heap_s[end]
	heap_i.resize(end);heap_s.resize(end)
	if end==0:return i
	var k:=0
	while k*2+1<end:
		var q:=k*2+1
		if q+1<end and (heap_s[q+1]<heap_s[q] or (heap_s[q+1]==heap_s[q] and heap_i[q+1]<heap_i[q])):q+=1
		if s<heap_s[q] or (s==heap_s[q] and v<heap_i[q]):break
		heap_i[k]=heap_i[q];heap_s[k]=heap_s[q];k=q
	heap_i[k]=v;heap_s[k]=s
	return i
func _adj(i:int)->Array[int]:
	var x:=i%W;var y:int=i/W
	return [y*W+posmod(x-1,W),y*W+posmod(x+1,W),i-W if y>0 else -1,i+W if y<H-1 else -1]
func _direction(a:int,b:int)->int:
	if b==a-W:return 3
	if b==a+W:return 4
	return 1 if b%W==posmod(a%W-1,W) else 2
func generate(seed:int)->PackedByteArray:
	var rng:=RandomNumberGenerator.new();rng.seed=seed
	var rotation:=rng.randf_range(-PI,PI)
	var phase:=rng.randf_range(0,TAU)
	var center_lons:=[rotation-TAU/3+rng.randf_range(-0.18,0.18),rotation+rng.randf_range(-0.18,0.18),rotation+TAU/3+rng.randf_range(-0.18,0.18)]
	var center_lats:=[rng.randf_range(-0.5,0.5),rng.randf_range(-0.55,0.55),rng.randf_range(-0.45,0.45)]
	# On selected seeds two named basins abut, creating one connected sea while
	# the exact disjoint accounting labels and area quotas are preserved.
	if posmod(seed,3)==0:
		center_lons=[rotation-.47,rotation+.47,rotation+PI]
		var shared_lat:=rng.randf_range(-.35,.35)
		center_lats=[shared_lat,shared_lat+rng.randf_range(-.08,.08),rng.randf_range(-.5,.5)]
	var center_x:=PackedFloat64Array();var center_y:=PackedFloat64Array();var center_z:=PackedFloat64Array()
	for k in range(3):
		center_x.append(cos(center_lats[k])*cos(center_lons[k]));center_y.append(sin(center_lats[k]));center_z.append(cos(center_lats[k])*sin(center_lons[k]))
	var owner:=PackedByteArray();owner.resize(N)
	var scores:=PackedFloat64Array();scores.resize(N)
	var elevation:=PackedInt32Array();elevation.resize(N)
	var climate:=PackedByteArray();climate.resize(N*2)
	var atlas:=PackedByteArray();atlas.resize(N*8)
	var ocean:=PackedByteArray();ocean.resize(N)
	var start:=[0,0,0];var best:=[-2.0,-2.0,-2.0]
	var cs:=PackedFloat64Array();var ss:=PackedFloat64Array()
	for x in range(W):
		var l:=(x+0.5)*TAU/W-PI;cs.append(cos(l));ss.append(sin(l))
	for y in range(H):
		var py:=(y+0.5)*2.0/H-1.0
		var rr:=sqrt(1-py*py)
		# These scalar terms depend only on the row, not its longitude.
		var latitude_heat:=32-53*pow(absf(py),1.35)
		var latitude_dryness:=.24*exp(-pow((absf(asin(py))-.48)/.21,2))
		for x in range(W):
			var i:=y*W+x
			var px:=rr*cs[x];var pz:=rr*ss[x]
			var n:=sin(8*px+5*pz+phase)*0.44+sin(15*py+11*pz-phase)*0.22+sin(29*px-19*py+phase)*0.12+sin(67*pz+48*py)*0.06
			var top:=-2.0;var region:=0
			for k in range(3):
				var dot:=px*center_x[k]+py*center_y[k]+pz*center_z[k]
				if dot>top:top=dot;region=k
				if dot>best[k]:best[k]=dot;start[k]=i
			owner[i]=region
			scores[i]=-top+0.24*n
			var ridge:=pow(1-absf(sin(13*px+17*pz+phase)),6)
			elevation[i]=int(maxf(20,260+1200*n+3500*ridge*maxf(0,n+0.65)))
			var temperature:=latitude_heat-elevation[i]*.005+4*sin(9*pz+phase)
			climate[i*2]=clampi(int(temperature)+80,0,127)
			var wet:=.52+.23*sin(11*px+9*py-phase)+.13*sin(27*pz+16*py+phase)-latitude_dryness
			climate[i*2+1]=clampi(int(wet*255),0,255)
	for k in range(3):
		heap_i.clear();heap_s.clear()
		var seen:=PackedByteArray();seen.resize(N)
		_push(start[k],scores[start[k]]);seen[start[k]]=1
		var count:=0
		while count<QUOTAS[k] and not heap_i.is_empty():
			var i:=_pop();ocean[i]=k+1;count+=1
			for j in _adj(i):
				if j>=0 and owner[j]==k and seen[j]==0:
					seen[j]=1;_push(j,scores[j])
		if count!=QUOTAS[k]:return PackedByteArray()
	# Multi-source priority flood; starts at all coastal land cells. 
	heap_i.clear();heap_s.clear()
	var drain:=PackedByteArray();drain.resize(N)
	var visited:=ocean.duplicate()
	var order:=PackedInt32Array()
	var filled:=elevation.duplicate()
	for i in range(N):
		if ocean[i]!=0:continue
		var x:=i%W;var y:int=i/W;var row:=y*W
		var direction:=0
		if ocean[row+posmod(x-1,W)]!=0:direction=1
		elif ocean[row+posmod(x+1,W)]!=0:direction=2
		elif y>0 and ocean[i-W]!=0:direction=3
		elif y<H-1 and ocean[i+W]!=0:direction=4
		if direction!=0:
			drain[i]=direction;visited[i]=1;_push(i,elevation[i])
	while not heap_i.is_empty():
		var i:=_pop();order.append(i)
		for j in _adj(i):
			if j>=0 and visited[j]==0:
				visited[j]=1;drain[j]=_direction(j,i);filled[j]=maxi(filled[i],elevation[j]);_push(j,filled[j])
	if order.size()!=375000:return PackedByteArray()
	var runoff:=PackedInt32Array();runoff.resize(N)
	for i in order:runoff[i]=1+climate[i*2+1]/32
	for k in range(order.size()-1,-1,-1):
		var i:=order[k];var d:int=drain[i]
		var destination:int
		match d:
			1:destination=i-1 if i%W>0 else i+W-1
			2:destination=i+1 if i%W<W-1 else i-W+1
			3:destination=i-W
			4:destination=i+W
			_:return PackedByteArray()
		runoff[destination]+=runoff[i]
	for i in range(N):
		var z:=i*8
		var t:=int(climate[i*2])-80
		var wet:=climate[i*2+1]/255.0
		var e:=elevation[i]
		var b:=4;var f:=0
		if ocean[i]>0:
			b=0;e=-1000-int(2400*absf(scores[i]))
		else:
			if t>20 and wet>.64:b=1
			elif t>1 and t<=20 and wet>.52:b=2
			elif t>-12 and t<=6 and wet>.43:b=3
			elif t>18 and wet>.27:b=5
			if wet<.28 and t>3:b=6
			if t<=-8 and t>-22:b=7
			if t<=-22:b=8
			if e>1200 and wet<.4 and t>0:b=13
			if e>2400 and t>-22:b=9
			if e>1600 and sin(scores[i]*59+phase)>.93:b=10;f|=16
			if e<300 and wet>.72:b=11
			if filled[i]-e>130 and wet>.46 and e<1700:f|=2;b=14
			if runoff[i]>=1200:f|=1
			if e>900 and sin(scores[i]*123+phase)>.92:f|=8
			var x:=i%W;var y:int=i/W;var row:=y*W
			if ocean[row+posmod(x-1,W)]>0 or ocean[row+posmod(x+1,W)]>0 or (y>0 and ocean[i-W]>0) or (y<H-1 and ocean[i+W]>0):
				f|=4
				if t>0:b=12;e=mini(e,300)
		atlas[z]=ocean[i];atlas[z+1]=b;atlas.encode_s16(z+2,e);atlas.encode_s8(z+4,t)
		atlas[z+5]=climate[i*2+1];atlas[z+6]=f;atlas[z+7]=drain[i]
	return atlas
