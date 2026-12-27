extends SceneTree
## Additional host reproducibility evidence; no gameplay or rendering mutation.
const W=preload("res://planet_world.gd")
const Store=preload("res://game/ui/menu_storage.gd")
const Habitat=preload("res://habitats.gd")
const Ecology=preload("res://game/scripts/animal_ecology.gd")
const TARGET_PROVINCES=[1,2,6,7,8,14,16,17,23,32,39,42,44,47]
const RELEVANT_PROVINCES=[1,2,6,7,23,39]
const WOOD_IDS=[150,151,154,158]
var global_supplement_count:=[0,0,0]
var global_wood:Dictionary={}
var global_positions:=0
var global_anchors:=0
var global_primary:=0
var previous_hashes:Dictionary={}
var global_wildlife:=0
const SEED_TEXTS=["1","-1","3","-3","2147483647","-2147483648","1800000000000123","1799999999999999","9223372036854775807","-9223372036854775808"]
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func fingerprint(w)->Dictionary:
	var f=w.features;var samples:Array=[]
	for j in 31:
		var c:=Vector2i((j*379)%W.WIDTH,(j*137)%W.HEIGHT)
		var point:Array=w.center(c)
		samples.append(w.sample(point[0],point[1],j*23))
	return {"atlas":w.atlas_hash(),"environment":w.environment_hash(),"features":JSON.stringify([f.oceans,f.seasons,f.mountains,f.rivers,f.lakes,f.forests,f.deposits,f.caves,f.rocks],"",true,true).sha256_text(),"samples":JSON.stringify(samples,"",true,true).sha256_text()}
func previous_fingerprints()->Dictionary:
	var path:=OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else ""
	var out:Dictionary={}
	for line in FileAccess.get_file_as_string(path).split("\n"):
		if line.begins_with("SEED_STRESS {"):
			var rec:Dictionary=JSON.parse_string(line.trim_prefix("SEED_STRESS "))
			out[rec.seed]=rec.hashes
	return out

func independent_eligible(sample:Dictionary,lat:float,revision:int)->Array[int]:
	var result:Array[int]=[]
	if revision not in [1,2] or sample.water!="none" or sample.fictional_terrain or sample.salinity!="none":return result
	var annual:=float(sample.climate.get("annual_temperature_c",INF))
	var alt:=float(sample.height);var wet:=float(sample.moisture)
	if not is_finite(annual) or not is_finite(alt) or not is_finite(wet) or not is_finite(lat) or absf(lat)>PI/2 or alt<0:return result
	var winter:=annual-15*absf(sin(lat))
	var rules:Array=Habitat.SUPPLEMENTAL_FLORA_RULES.duplicate()
	if revision==2:rules.append_array(Habitat.SUPPLEMENTAL_FLORA_RULES_REV2)
	for rule in rules:
		if int(sample.landform_id) in rule[1] and annual>=rule[2] and annual<=rule[3] and wet>=rule[4] and wet<=rule[5] and alt<=rule[6] and winter>=rule[7]:result.append(int(rule[0]))
	return result

func by_id(rows:Array,label:String)->Dictionary:
	var result:Dictionary={}
	for row in rows:
		ck(not result.has(row.id),label+" duplicate row")
		result[row.id]=row
	return result

func candidate_at(w,row:String,rec:Dictionary,revision:int,label:String)->void:
	var ll:Dictionary=w.sample(rec.lat,rec.lon,180)
	var eligible:=independent_eligible(ll,float(rec.lat),revision)
	ck(eligible==w.habitat.supplemental_flora_eligible(ll,rec.lat,revision),label+" independent habitat")
	if not rec.get("supplemental",false):return
	var n:=int(str(rec.asset).substr(4));var parts:=row.split(":")
	ck(parts.size()==4 and parts[0]=="PLANT" and parts[1]==str(w.world_seed),label+" stable global identity")
	var density:float=w.plant_noise(int(parts[2]),int(parts[3]),0,433)
	ck(density<=.12,label+" exact 12% density threshold")
	ck(not eligible.is_empty() and n in eligible,label+" selected actual climate/soil/terrain envelope")
	if not eligible.is_empty():
		var pick:=mini(eligible.size()-1,int(w.plant_noise(int(parts[2]),int(parts[3]),0,434)*eligible.size()))
		ck(n==eligible[pick],label+" exact deterministic pick")
	ck(n not in WOOD_IDS or revision==2,label+" new wood only rev2")
	if n in WOOD_IDS:
		global_wood[n]=int(global_wood.get(n,0))+1
		ck(int(ll.landform_id) in [6,7,23,39] and not ll.fictional_terrain and ll.water=="none" and ll.salinity=="none",label+" no woodland in unsuitable geography")

func anchor_samples(w)->Array:
	# Bounded permutation of actual atlas cells: one actual sample per requested
	# province plus one climate-qualified per each woodland/fruit species that
	# is found in the first 18,000 cells. No planet-wide materialization.
	var anchors:Array=[];var provinces:Dictionary={};var suitable:Dictionary={};var seen:Dictionary={}
	var size:int=w.environment.provinces.size()
	var offset:int=posmod(w.world_seed,size)
	for j in range(18000):
		var i:=posmod(offset+j*15485863,size)
		var province:=int(w.environment.provinces[i])
		if province not in TARGET_PROVINCES:continue
		if provinces.has(province) and province not in RELEVANT_PROVINCES:continue
		var ll:Array=w.center(Vector2i(i%W.WIDTH,i/W.WIDTH))
		var f:Dictionary=w.sample(ll[0],ll[1],180)
		if int(f.landform_id)!=province:continue
		var add:=not provinces.has(province)
		provinces[province]=true
		for n in independent_eligible(f,float(ll[0]),2):
			if not suitable.has(n):suitable[n]=true;add=true
		if add and not seen.has(i):
			seen[i]=true;anchors.append({"lat":ll[0],"lon":ll[1],"province":province,"qualified":independent_eligible(f,float(ll[0]),2)})
		if provinces.size()==TARGET_PROVINCES.size() and suitable.size()==12:break
	ck(anchors.size()>4,"Actual diverse bounded province anchors")
	return anchors

func wildlife_at(world,ecology,lat:float,lon:float,label:String)->Array[String]:
	var pool:Array[String]=ecology.native_candidates(lat,lon)
	var sample:Dictionary=world.sample(lat,lon,180)
	var previous:Dictionary={}
	for id in pool:
		ck(not previous.has(id),label+" unique fauna candidate")
		previous[id]=true
		var profile:Dictionary=ecology.profiles[id]
		ck(profile.management!="managed" and ecology._domain_ok(profile,sample,true),label+" native fauna domain and management")
	global_wildlife+=pool.size()
	return pool

func compare_habitats(legacy,prior,modern,seed_text:String)->Dictionary:
	var anchors:=anchor_samples(modern)
	var eo:=Ecology.new();var ep:=Ecology.new();var em:=Ecology.new()
	ck(eo.initialize(legacy,null,null,true) and ep.initialize(prior,null,null,true) and em.initialize(modern,null,null,true),"Actual 156 fauna registries "+seed_text)
	var primary:=0;var counts:=[0,0,0];var added:=0
	var rows_checked:=0;var wood_counts:Dictionary={}
	for loc in anchors:
		var label:="%s province%d"%[seed_text,loc.province]
		var views:=[legacy.render_snapshot(),prior.render_snapshot(),modern.render_snapshot()]
		var samples:Array=[]
		for w in views:
			w.set_anchor(loc.lat,loc.lon)
			samples.append(w.sample(loc.lat,loc.lon,180))
		ck(samples[0]==samples[1] and samples[1]==samples[2],label+" same climate and geographical sample")
		ck(views[0].flora_revision()==0 and views[1].flora_revision()==1 and views[2].flora_revision()==2,label+" exact immutable render copies")
		ck(wildlife_at(legacy,eo,loc.lat,loc.lon,label)==wildlife_at(prior,ep,loc.lat,loc.lon,label) and wildlife_at(prior,ep,loc.lat,loc.lon,label)==wildlife_at(modern,em,loc.lat,loc.lon,label),label+" unchanged actual fauna candidates")
		# One full real 128m chunk at each geographically selected anchor; no
		# fake coordinate/candidate state or rendering assets required.
		var a:=by_id(views[0].natural_instances(Vector2i.ZERO,180),label+" rev0")
		var b:=by_id(views[1].natural_instances(Vector2i.ZERO,180),label+" rev1")
		var c:=by_id(views[2].natural_instances(Vector2i.ZERO,180),label+" rev2")
		for id in a:
			ck(b.has(id) and c.has(id) and a[id]==b[id] and a[id]==c[id],label+" preserved primary natural/geology/detail row")
			ck(not a[id].get("supplemental",false),label+" historical no supplemental")
			primary+=1
		for id in b:
			if a.has(id):continue
			counts[1]+=1
			ck(b[id].get("supplemental",false) and c.has(id),label+" prior slot not removed")
			candidate_at(views[1],id,b[id],1,label)
			if c.has(id):
				# Revision2 may intentionally change the chosen species at a
				# legacy-empty supplemental slot, but stable location, pose,
				# identity and supplemental flag stay exact.
				for field in ["id","lat","lon","position","rotation","scale","supplemental"]:
					ck(c[id].get(field)==b[id].get(field),label+" same supplemental slot "+field)
		for id in c:
			if a.has(id):continue
			counts[2]+=1
			ck(c[id].get("supplemental",false),label+" no legacy stock created at a prior empty slot")
			candidate_at(views[2],id,c[id],2,label)
			if not b.has(id):
				added+=1
				var f:Dictionary=views[2].sample(c[id].lat,c[id].lon,180)
				ck(independent_eligible(f,c[id].lat,1).is_empty(),label+" newly occupied only where rev1 had no eligible species")
			var n:=int(str(c[id].asset).substr(4))
			if n in WOOD_IDS:wood_counts[n]=int(wood_counts.get(n,0))+1
		rows_checked+=a.size()+b.size()+c.size()
		global_positions+=64 # nominal 128m/16m grid surface slots, not exact at boundaries
	global_anchors+=anchors.size();global_primary+=primary
	for i in 3:global_supplement_count[i]+=counts[i]
	ck(anchors.size()>0 and primary>0,label_for_seed(seed_text)+" nonempty actual comparison")
	return {"anchors":anchors.size(),"primary_rows":primary,"supplemental_rows":counts,"added_rev2_slots":added,"woodland_ids":wood_counts,"total_rows_compared":rows_checked,"provinces":anchors.map(func(x):return x.province)}

func label_for_seed(seed_text:String)->String:return seed_text

func run()->void:
	previous_hashes=previous_fingerprints()
	ck(previous_hashes.size()==SEED_TEXTS.size(),"Read exact prior rev1 logged fingerprint for all signed seeds")
	ck(W.flora_contract(1)=="d0916f62162b8569b3926e49deb82ee3ecf298a7995ca25dc5b3f578d7f8232f" and W.flora_contract(2)=="931dfb888c6d7466ed6c114751201e2b57aac51d9ecaa82c779964054543fc4a","Exact published flora contracts")
	var store=Store.new();var unique:Dictionary={}

	for t in SEED_TEXTS:
		ck(store.canonical_seed(t) and t!="0","UI accepts canonical seed "+t)
		var seed:int=t.to_int();var w=W.new();var start:=Time.get_ticks_usec()
		ck(w.new_world(seed,W.FLORA_WOODLAND),"Generation succeeds "+t)
		if w.atlas.size()!=W.WIDTH*W.HEIGHT*W.RECORD:continue
		var counts:=[0,0,0,0]
		for j in range(0,w.atlas.size(),W.RECORD):counts[w.atlas[j]]+=1
		ck(counts==[375000,25000,35000,65000],"Exact area quotas "+t)
		ck(absf(4.0*PI*W.RADIUS_M*W.RADIUS_M/1000000.0-10000000000000.0)<.01,"Metric spherical area "+t)
		var f=w.features;var groups=[f.oceans,f.mountains,f.rivers,f.lakes,f.forests,f.deposits,f.caves,f.rocks]
		var expected:=[3,325,653,884,5683,7894,3452,5942];var names:Dictionary={}
		for idx in groups.size():
			ck(groups[idx].size()==expected[idx],"Group count "+t+" "+str(idx))
			for row in groups[idx]:
				ck(not str(row.get("name","")).is_empty() and not names.has(row.name),"Unique nonempty name "+t+" "+str(row.get("id")))
				names[row.name]=true
		ck(names.size()==24836 and f.forests[0].area_km2==10000000000,"Exact named and largest forest "+t)
		var season_names:Dictionary={}
		for name in f.seasons:
			ck(not str(name).is_empty() and not names.has(name) and not season_names.has(name),"Unique actual named season "+t)
			season_names[name]=true
		ck(season_names.size()==6,"Six named seasons "+t)
		ck(f.oceans.map(func(o):return o.area_km2)==[500000000000,700000000000,1300000000000],"Exact individual ocean area fields "+t)
		for rock in f.rocks:ck(rock.height_m>=10 and rock.height_m<=9000,"Rock height bound "+t)
		for cave in f.caves:ck(cave.exterior_only,"Exterior-only caves "+t)
		ck(absf(w.sample(f.mountains[0].lat,f.mountains[0].lon).height-230000.0)<.01,"Exact 230km highest peak "+t)
		var fresh:=0
		for lake in f.lakes:
			if lake.freshwater:fresh+=1
			ck(w.sample(lake.lat,lake.lon).water in ["freshwater lake","saline lake"],"Lake center water "+t+" "+lake.id)
		ck(fresh==342,"Freshwater 342 + saline/other542 "+t)
		for r in f.rivers:ck(w.atlas[r.mouth_cell*W.RECORD]>0 and r.path.size()>=4,"River actual ocean mouth "+t+" "+r.id)
		ck(w.flora_revision()==W.FLORA_WOODLAND and w.world_seed==seed,"Exact active seed and flora revision "+t)
		var first:=fingerprint(w);ck(not unique.has(first.atlas),"Distinct atlas for different seed "+t);unique[first.atlas]=true
		var ms:float=(Time.get_ticks_usec()-start)/1000.0
		ck(previous_hashes.has(t) and previous_hashes[t]==first,"Exact prior revision1 geography fingerprint "+t)
		# Rebuild exactly, preserving no cached mutable first world.
		var legacy:=W.new();var prior:=W.new()
		var legacy_start:=Time.get_ticks_usec()
		ck(legacy.new_world(seed,W.FLORA_LEGACY) and prior.new_world(seed,W.FLORA_SUPPLEMENTAL),"Independent legacy and prior world generation "+t)
		ck(fingerprint(legacy)==first and fingerprint(prior)==first,"All three independent geography hashes unchanged "+t)
		var habitat_report:=compare_habitats(legacy,prior,w,t)
		var cross_ms:float=(Time.get_ticks_usec()-legacy_start)/1000.0
		legacy=null;prior=null;w=null
		var replay=W.new();start=Time.get_ticks_usec()
		ck(replay.new_world(seed,W.FLORA_WOODLAND),"Same seed regenerates "+t)
		if replay.atlas.size()!=W.WIDTH*W.HEIGHT*W.RECORD:continue
		ck(fingerprint(replay)==first,"Exact atlas/environment/features/samples replay "+t)
		print("SEED_STRESS ",JSON.stringify({"seed":t,"generate_ms":ms,"replay_ms":(Time.get_ticks_usec()-start)/1000.0,"hashes":first,"counts":counts,"cross_revision_ms":cross_ms,"habitat":habitat_report}))
	ck(global_wood.size()==4,"All four new timber species emitted by real bounded natural chunks")
	ck(global_supplement_count[1]>0 and global_supplement_count[2]>=global_supplement_count[1],"Supplemental occupancy retained or expanded only where eligible")
	print("HABITAT_STRESS_SUMMARY ",JSON.stringify({"actual_anchors":global_anchors,"primary_rows":global_primary,"supplemental_rows":global_supplement_count,"woodland_counts":global_wood,"fauna_candidates_checked":global_wildlife}))
	print("SEED_STRESS_COMPLETE checks=",checks," failures=",failures," distinct_atlases=",unique.size()," seed_count=",SEED_TEXTS.size())
	quit(1 if failures else 0)
