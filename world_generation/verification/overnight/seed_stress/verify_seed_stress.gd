extends SceneTree
## Additional host reproducibility evidence; no gameplay or rendering mutation.
const W=preload("res://planet_world.gd")
const Store=preload("res://game/ui/menu_storage.gd")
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
func run()->void:
	var store=Store.new();var unique:Dictionary={}
	for t in SEED_TEXTS:
		ck(store.canonical_seed(t) and t!="0","UI accepts canonical seed "+t)
		var seed:int=t.to_int();var w=W.new();var start:=Time.get_ticks_usec()
		ck(w.new_world(seed,W.FLORA_SUPPLEMENTAL),"Generation succeeds "+t)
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
		ck(absf(w.sample(f.mountains[0].lat,f.mountains[0].lon).height-230000.0)<.01,"Exact 230km highest peak "+t)
		var fresh:=0
		for lake in f.lakes:
			if lake.freshwater:fresh+=1
			ck(w.sample(lake.lat,lake.lon).water in ["freshwater lake","saline lake"],"Lake center water "+t+" "+lake.id)
		ck(fresh==342,"Freshwater 342 + saline/other542 "+t)
		for r in f.rivers:ck(w.atlas[r.mouth_cell*W.RECORD]>0 and r.path.size()>=4,"River actual ocean mouth "+t+" "+r.id)
		ck(w.flora_revision()==W.FLORA_SUPPLEMENTAL and w.world_seed==seed,"Exact active seed and flora revision "+t)
		var first:=fingerprint(w);ck(not unique.has(first.atlas),"Distinct atlas for different seed "+t);unique[first.atlas]=true
		var ms:float=(Time.get_ticks_usec()-start)/1000.0
		# Rebuild exactly, preserving no cached mutable first world.
		w=null;var replay=W.new();start=Time.get_ticks_usec()
		ck(replay.new_world(seed,W.FLORA_SUPPLEMENTAL),"Same seed regenerates "+t)
		if replay.atlas.size()!=W.WIDTH*W.HEIGHT*W.RECORD:continue
		ck(fingerprint(replay)==first,"Exact atlas/environment/features/samples replay "+t)
		print("SEED_STRESS ",JSON.stringify({"seed":t,"generate_ms":ms,"replay_ms":(Time.get_ticks_usec()-start)/1000.0,"hashes":first,"counts":counts}))
	print("SEED_STRESS_COMPLETE checks=",checks," failures=",failures," distinct_atlases=",unique.size()," seed_count=",SEED_TEXTS.size())
	quit(1 if failures else 0)
