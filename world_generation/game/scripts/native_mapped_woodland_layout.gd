extends RefCounted
## Read-only tree layout for verified mapped-local terrain. All placements are
## cosmetic, not individual ecological trees, harvest nodes or collisions.
## Stable source-conditioned slots use the same exact approved woodland pack.
const PACK="Fiber_Woodland_Flora_015.glb"
const FOREST=1
const NAMED=2
const CONIFER=4
const MASKS={"birch":8,"maple":16,"pine":32,"spruce":64}
const ART={
	"maple":{"id":"PLT-000149","pack":PACK,"triangles":196,"tier":"R1"},
	"spruce":{"id":"PLT-000156","pack":PACK,"triangles":292,"tier":"R1"},
	"birch_far":{"id":"PLT-000147","pack":PACK,"triangles":6,"tier":"R2"},
	"maple_far":{"id":"PLT-000149","pack":PACK,"triangles":6,"tier":"R2"},
	"pine_far":{"id":"PLT-000155","pack":PACK,"triangles":6,"tier":"R2"},
	"spruce_far":{"id":"PLT-000156","pack":PACK,"triangles":6,"tier":"R2"}
}
const R1_COST={"birch":152,"maple":196,"pine":196,"spruce":292}
# Small immutable selection table indexed by exact four source-pool bits.
const POOLS=[[],["birch"],["maple"],["birch","maple"],["pine"],["birch","pine"],["maple","pine"],["birch","maple","pine"],["spruce"],["birch","spruce"],["maple","spruce"],["birch","maple","spruce"],["pine","spruce"],["birch","pine","spruce"],["maple","pine","spruce"],["birch","maple","pine","spruce"]]
const BROAD_PROXY=["birch","maple"]
const CONIFER_PROXY=["pine","spruce"]
const QUALITY={
	"low":{"work":128,"instances":720,"triangles":24000,"near":48,"near_density":14,"far_density":22,"ground":36,"attempts":6000},
	"balanced":{"work":192,"instances":1800,"triangles":100000,"near":240,"near_density":30,"far_density":40,"ground":72,"attempts":12000},
	"high":{"work":256,"instances":3200,"triangles":160000,"near":360,"near_density":52,"far_density":60,"ground":100,"attempts":18000}
}
const MAX_X_RADIUS=28
const MAX_Y_RADIUS=15
const MAX_CELLS=(MAX_X_RADIUS*2+1)*(MAX_Y_RADIUS*2+1)
const WORK_PER_FRAME=256
const CELL_M=100.0
const CHUNK_SIDE=32
const CLEARANCE_M=18.0
const VIEW_LIMITS=[100.0,350.0,700.0,1400.0,1800.0]

## Conservative discrete camera plan. A one-cell margin and quantized near/
## overview focus avoid layout churn inside the same view band.
static func view_context(focus:Vector2i,size:float,aspect:float)->Array:
	var band:=0
	if is_finite(size):
		while band<VIEW_LIMITS.size()-1 and size>VIEW_LIMITS[band]:band+=1
	var aspect_bucket:=clampi(ceili(aspect) if is_finite(aspect) else 1,1,3)
	var stride:=1 if band<2 else 2 if band==2 else 4
	var anchor:=Vector2i(floori(float(focus.x)/stride)*stride,floori(float(focus.y)/stride)*stride)
	return [anchor,band,aspect_bucket]

static func _random(cell:Vector2i,slot:int,salt:int,seed:int)->int:
	var v:=posmod(cell.x*73856093+cell.y*19349663+slot*49979687+salt*104729+seed*83492791,2147483647)
	return posmod(v*48271+12345,2147483647)

static func _f(cell:Vector2i,slot:int,salt:int,seed:int)->float:
	return float(_random(cell,slot,salt,seed))/2147483647.0

static func _chunk(cell:Vector2i)->Vector2i:
	return Vector2i(floori(float(cell.x)/CHUNK_SIDE),floori(float(cell.y)/CHUNK_SIDE))

static func _row(cell:Vector2i,ordinal:int,seed:int,relief:RefCounted,far:bool)->Dictionary:
	# Stable disjoint 12.5m grid slots with naturalistic bounded jitter and a generous
	# clearing around the actual native cell centre / symbolic site art.
	var shift:=_random(cell,0,1,seed)%64
	var slot:=(ordinal*17+shift)%64
	var offset:=Vector2(6.25+float(slot%8)*12.5,6.25+float(slot/8)*12.5)
	# Adjacent 12.5m slot centres stay at least 4.9m apart even
	# at opposite jitter extrema; overlapping crowns are normal.
	offset+=Vector2((_f(cell,slot,2,seed)-0.5)*7.6,(_f(cell,slot,3,seed)-0.5)*7.6)
	if offset.distance_squared_to(Vector2(50,50))<CLEARANCE_M*CLEARANCE_M:return {}
	var mask:int=relief.woodland_at(float(cell.x)*CELL_M+offset.x,float(cell.y)*CELL_M+offset.y)
	if (mask&FOREST)==0:return {}
	var available:Array=POOLS[(mask>>3)&15]
	var exact_pool:=not available.is_empty()
	# An actual dry forest biome still supports a generic tree silhouette
	# when no compatible model in the one approved low-cost pack exists.
	# Never present these as discovered, living or harvestable species.
	if not exact_pool:available=CONIFER_PROXY if (mask&CONIFER)!=0 else BROAD_PROXY
	var kind:String=available[_random(cell,slot,4,seed)%available.size()]
	var scale:=0.82+_f(cell,slot,5,seed)*0.40
	var yaw:=_f(cell,slot,6,seed)*TAU
	return {"cell":cell,"terrain":2,"offset":offset,"kind":kind+"_far" if far else kind,"scale":scale,"yaw":yaw,"tier":"R2" if far else "R1","source_pool_match":exact_pool,"source_named_forest":bool(mask&NAMED),"visual_only":true}

static func _add(wanted:Dictionary,row:Dictionary)->void:
	var kind:String=row.kind
	if not wanted.has(kind):wanted[kind]=[]
	wanted[kind].append(row)

## Resumable planner. Work units are one tested cell centre or one candidate
## tree slot, never a nondeterministic elapsed-wallclock budget. Near sort
## is at most 25 (or 15 close ultra-wide) cells; wide far traversal uses a
## stable seeded modular permutation without sorting thousands of hashes.
static func begin(chunks:Dictionary,focus:Vector2i,profile:String,band:int,aspect_bucket:int,relief:RefCounted)->Dictionary:
	if relief==null or not relief.is_bound() or not QUALITY.has(profile) or chunks.size()>9:return {}
	band=clampi(band,0,VIEW_LIMITS.size()-1)
	aspect_bucket=clampi(aspect_bucket,1,3)
	var q:Dictionary=QUALITY[profile]
	var upper:float=VIEW_LIMITS[band]
	var rx:=mini(MAX_X_RADIUS,ceili(upper*float(aspect_bucket)*0.5/CELL_M)+1)
	var ry:=mini(MAX_Y_RADIUS,ceili(upper*0.75/CELL_M)+2)
	var near_radius:=1 if band==0 else 2
	return {"chunks":chunks,"focus":focus,"profile":profile,"band":band,"aspect_bucket":aspect_bucket,"relief":relief,"seed":str(relief.digest()).substr(0,7).hex_to_int(),"q":q,"rx":rx,"ry":ry,"near_radius":near_radius,"near":[],"far":[],"scan":0,"phase":0,"ordinal":0,"cursor":0,"far_stride":1,"far_start":0,"wanted":{},"used":{},"instances":0,"triangles":0,"near_count":0,"far_count":0,"attempts":0,"work_peak":0,"pumps":0,"tree_budget":int(q.instances)-int(q.ground),"triangle_budget":int(q.triangles)-int(q.ground)*168}

static func _far_stride(count:int)->int:
	# Coprime to far.size: each eligible cell exactly once per round.
	for prime in [97,89,83,79,73,67,61,59,53,47,43,41,37,31,29,23,19,17,13,11,7,5,3]:
		if prime<count and count%prime!=0:return prime
	return 1

static func _complete(job:Dictionary)->Dictionary:
	return {"wanted":job.wanted,"instances":job.instances,"triangles":job.triangles,"near":job.near_count,"far":job.far_count,"checked_cells":job.scan,"eligible_cells":job.near.size() if job.band==0 else job.far.size(),"attempts":job.attempts,"band":job.band,"aspect_bucket":job.aspect_bucket,"radius":Vector2i(job.rx,job.ry),"work_peak":job.work_peak,"pumps":job.pumps}

## Returns a layout only when the entire job is complete. Partial layouts
## remain private renderer data. No work changes authoritative simulation.
static func pump(job:Dictionary,budget:int=WORK_PER_FRAME)->Dictionary:
	if job.is_empty() or budget<=0:return {}
	var remaining:=budget
	var focus:Vector2i=job.focus
	var q:Dictionary=job.q
	var relief:RefCounted=job.relief
	var seed:int=job.seed
	var band:int=job.band
	var width:int=2*int(job.rx)+1
	var scan_limit:int=width*(2*int(job.ry)+1)
	while remaining>0 and int(job.phase)<3:
		if int(job.phase)==0:
			if int(job.scan)>=scan_limit:
				job.near.sort_custom(func(a:Vector2i,b:Vector2i)->bool:
					var da:=a.distance_squared_to(focus);var db:=b.distance_squared_to(focus)
					return da<db if da!=db else (a.y<b.y if a.y!=b.y else a.x<b.x))
				if not job.far.is_empty():
					job.far_stride=_far_stride(job.far.size())
					job.far_start=_random(focus,0,17,seed)%job.far.size()
				job.phase=1;job.ordinal=0;job.cursor=0
				continue
			var index:int=job.scan
			var x:=index%width-int(job.rx)
			@warning_ignore("integer_division")
			var y:=index/width-int(job.ry)
			job.scan+=1;remaining-=1
			var c:=focus+Vector2i(x,y)
			if int(job.chunks.get(_chunk(c),0))!=2:continue
			if (int(relief.woodland_at((float(c.x)+0.5)*CELL_M,(float(c.y)+0.5)*CELL_M))&FOREST)==0:continue
			if band<2 and absi(x)<=int(job.near_radius)+(1 if band==0 and int(job.aspect_bucket)==3 else 0) and absi(y)<=int(job.near_radius):job.near.append(c)
			if band>0:job.far.append(c)
			continue
		var is_far:bool=int(job.phase)==2
		var cells:Array=job.far if is_far else job.near
		var density:int=int(q.far_density) if is_far else int(q.near_density)
		var phase_complete:bool=cells.is_empty() or int(job.ordinal)>=mini(64,density+12) or int(job.instances)>=int(job.tree_budget) or int(job.attempts)>=int(q.attempts) or (not is_far and int(job.near_count)>=int(q.near))
		if phase_complete:
			job.phase+=1;job.ordinal=0;job.cursor=0
			continue
		if int(job.cursor)>=cells.size():
			job.cursor=0;job.ordinal+=1
			continue
		var ordinal:int=job.ordinal
		var index:int=job.cursor
		var chosen:int=(int(job.far_start)+index*int(job.far_stride))%cells.size() if is_far else index
		var c:Vector2i=cells[chosen]
		job.cursor+=1;job.attempts+=1;remaining-=1
		var slot:=Vector3i(c.x,c.y,ordinal)
		if is_far and not job.used.is_empty() and job.used.has(slot):continue
		if not is_far and band==1 and c.distance_squared_to(focus)>4 and _random(c,ordinal,29,seed)%100>50:continue
		var row:=_row(c,ordinal,seed,relief,is_far)
		if row.is_empty():continue
		var cost:int=6 if is_far else int(R1_COST[row.kind])
		if int(job.triangles)+cost>int(job.triangle_budget):continue
		_add(job.wanted,row);job.instances+=1;job.triangles+=cost
		if is_far:job.far_count+=1
		else:
			job.near_count+=1
			job.used[slot]=true
	job.work_peak=maxi(int(job.work_peak),budget-remaining)
	job.pumps+=1
	return _complete(job) if int(job.phase)>=3 else {}

## Pure deterministic planning entry for tests/diagnostics. Runtime calls
## begin/pump across frames. Different positive budgets produce same rows.
static func plan(chunks:Dictionary,focus:Vector2i,profile:String,band:int,aspect_bucket:int,relief:RefCounted,budget:int=WORK_PER_FRAME)->Dictionary:
	var job:=begin(chunks,focus,profile,band,aspect_bucket,relief)
	if job.is_empty() or budget<=0:return {}
	var result:Dictionary={}
	while result.is_empty():result=pump(job,budget)
	return result
