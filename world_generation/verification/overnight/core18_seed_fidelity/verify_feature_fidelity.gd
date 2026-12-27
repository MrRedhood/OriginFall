extends SceneTree
## Independent pure-data geometry and terrain consistency audit of exact
## seeded atlas features, never loads/render assets or modifies an owner.
const W=preload("res://planet_world.gd")
const SEEDS=["1","-1","3","-3","2147483647","-2147483648","1800000000000123","1799999999999999","9223372036854775807","-9223372036854775808"]
const ORE_ASSETS={"iron":"PRS-000144","copper":"PRS-000142","tin":"PRS-000143","lead":"PRS-000148","zinc":"PRS-000149","aluminium":"PRS-000152","gold":"PRS-000003","tungsten":"PRS-000153","molybdenum":"PRS-000154"}
const FOREST_TYPES={1:"tropical rainforest",2:"temperate mixed forest",3:"boreal conifer forest",9:"montane forest",11:"wetland forest",12:"coastal forest"}
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=20:push_error(label)

func neighbors(i:int)->Array[int]:
	var x:=i%W.WIDTH;var y:int=i/W.WIDTH
	return [y*W.WIDTH+posmod(x-1,W.WIDTH),y*W.WIDTH+posmod(x+1,W.WIDTH),i-W.WIDTH if y>0 else -1,i+W.WIDTH if y<W.HEIGHT-1 else -1]
func _initialize()->void:call_deferred("run")
func run()->void:
	var sums:Dictionary={"forest_cells":0,"river_cells":0,"deposits":0,"forests":0,"caves":0,"rocks":0,"mountains":0,"lakes":0}
	var all_ore:Dictionary={};var all_forest_types:Dictionary={}
	for t in SEEDS:
		var start:=Time.get_ticks_usec()
		var w:=W.new();ck(w.new_world(t.to_int(),W.FLORA_WOODLAND),"generate "+t)
		if w.atlas.is_empty():continue
		var f=w.features;var atlas:=w.atlas;var cells:=Vector2i(W.WIDTH,W.HEIGHT)
		var forest_owners:Dictionary={};var forest_sizes:Dictionary={};var forest_types:Dictionary={}
		var dep_types:Dictionary={};var flow_cells:=0
		for tree in f.forests:
			var id:int=str(tree.id).substr(4).to_int()
			var set:Dictionary={};var q:Array[int]=[]
			ck(tree.cells.size()>0 and tree.cells.size()<=500 and tree.area_km2==tree.cells.size()*W.CELL_KM2,"Exact bounded forest area "+t+" "+tree.id)
			for cell in tree.cells:
				var i:int=cell;var at:=i*W.RECORD
				var biome:int=atlas[at+1];var wet:int=atlas[at+5]
				ck(atlas[at]==0 and (biome in [1,2,3,9,11] or (biome==12 and wet>100)),"Forest actual eligible terrain "+tree.id)
				ck(not forest_owners.has(i) and not set.has(i) and f.forest_ids[i]==id,"Forest nonoverlapping cell owner "+tree.id)
				forest_owners[i]=id;set[i]=true
			q.append(int(tree.cells[0]));var visited:Dictionary={q[0]:true};var cursor:=0
			while cursor<q.size():
				for n in neighbors(q[cursor]):
					if set.has(n) and not visited.has(n):visited[n]=true;q.append(n)
				cursor+=1
			ck(visited.size()==tree.cells.size(),"Forest connected shape "+tree.id)
			var first:int=tree.cells[0]
			ck(str(tree.type)==FOREST_TYPES.get(int(atlas[first*W.RECORD+1]),"mixed woodland"),"Forest exact geographic type "+tree.id)
			forest_types[tree.type]=int(forest_types.get(tree.type,0))+1
			forest_sizes[tree.cells.size()]=true;sums.forests+=1
		ck(f.forests.size()==5683 and f.forests[0].cells.size()==500 and forest_sizes.size()>10 and forest_types.size()>2,"Forest size/type diversity "+t)
		for i in range(f.forest_ids.size()):
			if f.forest_ids[i]>0:
				ck(forest_owners.get(i,0)==f.forest_ids[i],"Every indexed forest cell assigned "+t)
		sums.forest_cells+=forest_owners.size()
		for k in forest_types:all_forest_types[k]=int(all_forest_types.get(k,0))+int(forest_types[k])
		var river_sources:Dictionary={}
		for river in f.rivers:
			var route:PackedInt32Array=river.path
			ck(route.size()>=4 and route[0]==river.source_cell and not river_sources.has(river.source_cell),"Distinct actual river source "+river.id)
			river_sources[river.source_cell]=true
			ck(atlas[int(river.mouth_cell)*W.RECORD]>0 and atlas[int(river.mouth_cell)*W.RECORD]==river.ocean,"Named river correct actual ocean mouth "+river.id)
			for j in range(route.size()):
				var i:=int(route[j]);var at:=i*W.RECORD
				var d:int=atlas[at+7]
				var following:int=route[j+1] if j+1<route.size() else river.mouth_cell
				ck(d>=1 and d<=4 and neighbors(i)[d-1]==following and atlas[at]==0 and f.route_cells[i]==1 and f.river_width[i]>=river.headwater_width_m,"Actual continuous flow graph "+river.id)
				flow_cells+=1
			sums.river_cells+=route.size()
		var mountain_cells:Dictionary={};var lake_cells:Dictionary={};var deposit_cells:Dictionary={};var cave_cells:Dictionary={};var rock_cells:Dictionary={}
		for mountain in f.mountains:
			var i:int=mountain.cell;var at:=i*W.RECORD
			ck(atlas[at]==0 and atlas.decode_s16(at+2)>750 and absf(float(mountain.lat))<1.05 and mountain.height_m<=230000 and mountain.height_m>=1700,"Mountain actual allowed geography/height "+mountain.id)
			ck(not mountain_cells.has(i),"Unique mountain cell "+mountain.id);mountain_cells[i]=true;sums.mountains+=1
		for lake in f.lakes:
			var i:int=lake.cell;var at:=i*W.RECORD
			ck(not lake_cells.has(i) and not mountain_cells.has(i) and atlas[at]==0 and atlas.decode_s16(at+2)<2200,"Lake independent plausible basin "+lake.id)
			ck(bool(lake.freshwater)==(atlas[at+5]>=112) and lake.radius_m>=1500 and lake.radius_m<=65000,"Lake fresh/saline basin class and size "+lake.id)
			lake_cells[i]=true;sums.lakes+=1
		for dep in f.deposits:
			var i:int=dep.cell;var at:=i*W.RECORD;var biome:int=atlas[at+1];var hauteur:=atlas.decode_s16(at+2);var moisture:int=atlas[at+5]
			ck(atlas[at]==0 and hauteur>300 and biome in [9,10,13,4,2,3,6] and not mountain_cells.has(i) and not lake_cells.has(i) and not deposit_cells.has(i),"Deposit actual eligible unique land geology "+dep.id)
			deposit_cells[i]=true
			var geology:="sedimentary basin";var allowed:=["iron","lead","zinc"]
			if biome in [9,10]:
				geology="volcanic-hydrothermal" if biome==10 else "uplifted igneous/metamorphic belt"
				allowed=["iron","copper","tin","gold","tungsten","molybdenum"]
			elif moisture>170 and biome in [1,2,5] and hauteur<1200:
				geology="weathered lateritic province";allowed=["iron","aluminium"]
			elif f.route_cells[i]>0:
				geology="alluvial placer and river sediment";allowed=["tin","gold","iron"]
			ck(dep.geology==geology and dep.type in allowed and dep.asset==ORE_ASSETS[dep.type] and dep.grade_fraction>=.005 and dep.grade_fraction<=.35 and dep.depth_m>=0 and dep.depth_m<=1500,"Actual deposit matches terrain-specific approved material list "+dep.id)
			dep_types[dep.type]=int(dep_types.get(dep.type,0))+1
			sums.deposits+=1
		for k in dep_types:all_ore[k]=int(all_ore.get(k,0))+int(dep_types[k])
		for cave in f.caves:
			var i:int=cave.cell;var at:=i*W.RECORD
			ck(atlas[at]==0 and atlas.decode_s16(at+2)>650 and bool(atlas[at+6]&8) and not mountain_cells.has(i) and not lake_cells.has(i) and not cave_cells.has(i),"Actual eligible karst exterior "+cave.id)
			ck(cave.exterior_only and cave.entrance_width_m>=3 and cave.entrance_width_m<=28,"Cave exterior only and bounded entrance "+cave.id)
			cave_cells[i]=true;sums.caves+=1
		for rock in f.rocks:
			var i:int=rock.cell;var at:=i*W.RECORD
			ck(atlas[at]==0 and atlas.decode_s16(at+2)>60 and int(atlas[at+1]) not in [8,11,12,14] and not mountain_cells.has(i) and not lake_cells.has(i) and not rock_cells.has(i),"Actual eligible rock placement "+rock.id)
			ck(rock.height_m>=10 and rock.height_m<=9000 and rock.radius_m>=rock.height_m*.75 and rock.radius_m<=rock.height_m*2.2,"Measured rock height/radius range "+rock.id)
			rock_cells[i]=true;sums.rocks+=1
		print("FEATURE_FIDELITY ",JSON.stringify({"seed":t,"atlas":w.atlas_hash(),"elapsed_ms":(Time.get_ticks_usec()-start)/1000.0,"forest_cells":forest_owners.size(),"forest_size_count":forest_sizes.size(),"forest_types":forest_types,"river_path_steps":flow_cells,"deposit_types":dep_types}))
	print("FEATURE_FIDELITY_SUMMARY ",JSON.stringify({"tests":checks,"failures":failures,"totals":sums,"ore_types":all_ore,"forest_types":all_forest_types}))
	quit(1 if failures else 0)
