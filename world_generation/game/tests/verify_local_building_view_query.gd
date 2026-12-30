extends SceneTree
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Catalog=preload("res://production_catalog.gd")
const Source=preload("res://game/scripts/building_view_source.gd")
const GenericFixture=preload("res://game/tests/verify_construction.gd").FixtureWorld
class MetricFixture extends "res://planet_world.gd":
	# Real authoritative sphere distance/geodesic/local_xy, explicit suitable
	# test terrain. Plans go through actual placement/overlap/ID/owner code.
	var distance_calls:=0
	func assess_site(_lat:float,_lon:float,_footprint_m:float,_day:int=0)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int=0)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:
		distance_calls+=1
		return super.distance_m(a,b,c,d)
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func prior(source_world,owner,lat:float,lon:float,radius:float,limit:int)->Dictionary:
	# Exact previous local adapter, deliberately copying all noncancelled
	# scalar rows, scanning all center distances and sorting before limiting.
	var candidates:Array=[]
	for r in owner.building_view_rows():
		var dist:=float(source_world.distance_m(lat,lon,float(r.lat),float(r.lon)))
		if is_finite(dist) and dist<=radius:candidates.append({"row":r,"distance":dist})
	candidates.sort_custom(func(a,b):return a.distance<b.distance if a.distance!=b.distance else str(a.row.id)<str(b.row.id))
	var rows:Array=[]
	for i in mini(candidates.size(),limit):
		var r:Dictionary=candidates[i].row
		var xy:Array=source_world.local_xy(float(r.lat),float(r.lon))
		var row:={"id":str(r.id),"definition_id":str(r.definition_id),"status":str(r.status),"condition":int(r.condition),"orientation_deg":int(r.get("orientation_deg",0)),"distance_m":float(candidates[i].distance),"position":[float(xy[0]),float(r.height_m)-float(source_world.anchor_height),float(xy[1])]}
		if row.status in ["planned","building"] and owner.has_method("progress"):
			var progress=owner.progress(row.id)
			if progress is Dictionary and int(progress.get("labor_total",0))>0:
				row["labor_progress_bp"]=clampi(floori(10000.0*float(progress.labor_done)/float(progress.labor_total)),0,10000)
		rows.append(row)
	return {"ok":true,"version":1,"world_seed":str(source_world.world_seed),"rows":rows}
func run()->void:
	var w=MetricFixture.new();var catalog=Catalog.new();var p=Production.new(catalog);var c=Construction.new()
	var defs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	ck(c.configure(w,p,defs),"actual construction owner and metric sphere fixture")
	var scattered:Array=[]
	# 960 genuinely accepted dispersed plans, 58 genuine local dense plans,
	# 6 special cases. Existing maximum 1,024 remains unchanged.
	for i in 960:
		var lat:float=-.5+float(i/32)*.03;var lon:float=-.5+float(i%32)*.03
		var placed:Dictionary=c.place("BLD-000001",lat,lon,0)
		if not placed.ok:ck(false,"dispersed fixture placement "+str(i));quit(1);return
		scattered.append([lat,lon,str(placed.instance.id)])
	ck(scattered.size()==960,"960 genuine dispersed accepted plans")
	var dense_lat:=.62;var dense_lon:=2.4
	for i in 58:
		var q:Array=w.geodesic(dense_lat,dense_lon,float(i%8-3)*20.0,float(i/8-3)*20.0)
		var placed:Dictionary=c.place("BLD-000001",q[0],q[1],0,[],true)
		if not placed.ok:ck(false,"dense fixture placement "+str(i));quit(1);return
	var seam:Dictionary=c.place("BLD-000001",.12,PI-5.0/w.RADIUS_M,0)
	var pole:Dictionary=c.place("BLD-000001",PI/2.0-100.0/w.RADIUS_M,0.0,0)
	# Exactly symmetric distances at the equator; tie must use stable string ID.
	var tie_a:Dictionary=c.place("BLD-000001",0.0,1e-7,0)
	var tie_b:Dictionary=c.place("BLD-000001",0.0,-1e-7,0)
	var largest:Dictionary={}
	var largest_r:=0.0
	for d in defs.records:
		var r:float=c._radius(d)
		if r>largest_r:largest_r=r;largest=d
	var large:Dictionary=c.place(largest.id,-1.1,1.9,0,largest.techs,true,largest.era)
	var cell_edge:=asin(4096.0*100.0/w.RADIUS_M)
	var boundary:Dictionary=c.place("BLD-000001",cell_edge+0.3/w.RADIUS_M,2.8,0)
	ck(seam.ok and pole.ok and tie_a.ok and tie_b.ok and large.ok and boundary.ok and c.instance_count()==1024,"actual date line/pole/tie/largest catalog footprint/cell-edge plans at cap")
	if failures:quit(1);return
	ck(not c.place("BLD-000001",1.0,0.5,0).ok and c.instance_count()==1024,"existing owner capacity unchanged")
	var source:=Source.new();ck(source.configure(w,c),"exact owner epoch-safe view source")
	var snapshot:Dictionary=c.snapshot();var p_snapshot:Dictionary=p.snapshot()
	var old_calls:=0;var new_calls:=0;var old_us:=0;var new_us:=0
	for i in 96:
		var loc:Array=scattered[i]
		var lat:float=loc[0];var lon:float=loc[1]+(0.1/w.RADIUS_M if i%2==0 else .015)
		w.set_anchor(lat,lon)
		w.distance_calls=0;var time:=Time.get_ticks_usec()
		var a:Dictionary=prior(w,c,lat,lon,420,48)
		old_us+=Time.get_ticks_usec()-time;old_calls+=w.distance_calls
		w.distance_calls=0;time=Time.get_ticks_usec()
		var b:Dictionary=source.render_snapshot(lat,lon,420,48)
		new_us+=Time.get_ticks_usec()-time;new_calls+=w.distance_calls
		ck(a==b,"exact old/new complete view row parity "+str(i))
		if i%2==0:ck(b.rows.size()==1 and b.rows[0].id==loc[2],"actual nearest dispersed record "+str(i))
		else:ck(b.rows.is_empty(),"exact empty local dispersed view "+str(i))
	ck(new_calls<old_calls/30,"indexed broad phase eliminates distant distance calculations")
	var dense_cases:=[[dense_lat,dense_lon,2000.0,48],[dense_lat,dense_lon,420.0,1],[dense_lat,dense_lon,40.0,48],[dense_lat,dense_lon,2000.0,0]]
	for q in dense_cases:
		w.set_anchor(q[0],q[1]);var a:Dictionary=prior(w,c,q[0],q[1],q[2],q[3]);var b:Dictionary=source.render_snapshot(q[0],q[1],q[2],q[3])
		ck(a==b,"exact dense top-k/zero/near cap parity")
	ck(source.render_snapshot(dense_lat,dense_lon,2000,48).rows.size()==48,"dense >48 chooses only bounded nearest")
	w.distance_calls=0
	ck(source.render_snapshot(dense_lat,dense_lon,2000,0).rows.is_empty() and w.distance_calls==0,"zero cap performs no exact distance calculations")
	var queries=[ [.12,-PI+5.0/w.RADIUS_M,2000.0,seam.instance.id],[PI/2.0-100.0/w.RADIUS_M,PI/2.0,2000.0,pole.instance.id],[cell_edge-0.3/w.RADIUS_M,2.8,2000.0,boundary.instance.id],[-1.1,1.9+1000.0/w.RADIUS_M,2000.0,large.instance.id] ]
	for q in queries:
		w.set_anchor(q[0],q[1])
		var a:Dictionary=prior(w,c,q[0],q[1],q[2],48);var b:Dictionary=source.render_snapshot(q[0],q[1],q[2],48)
		ck(a==b and b.rows.any(func(r):return r.id==q[3]),"exact wrapped/polar/cell/actual large building view "+str(q[3]))
	w.set_anchor(0,0);var ties:Dictionary=source.render_snapshot(0,0,420,48)
	ck(ties==prior(w,c,0,0,420,48) and ties.rows.size()==2 and ties.rows[0].distance_m==ties.rows[1].distance_m and ties.rows[0].id==tie_a.instance.id and ties.rows[1].id==tie_b.instance.id,"exact equal distance tie sorted by stable ID")
	var scalar:Array=c.building_view_nearest(dense_lat,dense_lon,2000,48)
	ck(scalar.size()==48 and scalar[0].size()==9 and scalar[0].has("distance_m") and not scalar[0].has("receipt"),"bounded scalar-only owner projection")
	var first_id:String=scalar[0].id;scalar[0].id="forged"
	ck(c.building_view_nearest(dense_lat,dense_lon,2000,48)[0].id==first_id,"returned scalar records are independent")
	ck(not source.render_snapshot(0,0,2000,49).ok and not source.render_snapshot(0,0,2001,48).ok and c.building_view_nearest(NAN,0,420,48).is_empty(),"bounded invalid query contract")
	ck(c.snapshot()==snapshot and p.snapshot()==p_snapshot,"all view reads preserve exact authoritative state")
	var restored=Construction.new();var p2=Production.new(catalog)
	ck(p2.restore(JSON.parse_string(JSON.stringify(p_snapshot))) and restored.configure(w,p2,defs) and restored.restore(JSON.parse_string(JSON.stringify(snapshot))),"actual paired 1024 owner save/load")
	var rsource:=Source.new();ck(rsource.configure(w,restored),"restored local exact owner bind")
	w.set_anchor(.12,-PI+5.0/w.RADIUS_M)
	var after:Dictionary=rsource.render_snapshot(.12,-PI+5.0/w.RADIUS_M,420,48)
	ck(after==prior(w,restored,.12,-PI+5.0/w.RADIUS_M,420,48) and after.rows[0].id==seam.instance.id,"restore rebuilt index and exact wrap result")
	ck(restored.cancel(seam.instance.id).ok and rsource.render_snapshot(.12,-PI+5.0/w.RADIUS_M,420,48).rows.is_empty(),"cancellation removes actual view index entry")
	# Supported footprint upper-bound fixture: view still uses the historic
	# center-radius rule, not newly introduced footprint intersection semantics.
	var max_defs:Dictionary=defs.duplicate(true)
	for d in max_defs.records:
		if d.id=="BLD-000001":d.site_width_m=2000.0;d.site_depth_m=2000.0
	var large_p=Production.new(catalog);var large_c=Construction.new()
	ck(large_c.configure(w,large_p,max_defs),"valid synthetic maximum-footprint catalog fixture")
	var large_plan:Dictionary=large_c.place("BLD-000001",.8,.3,0)
	var large_source:=Source.new();ck(large_plan.ok and large_source.configure(w,large_c),"accepted max footprint plan")
	var edge_in:Array=w.geodesic(.8,.3,1999.0,0.0);var edge_out:Array=w.geodesic(.8,.3,2001.0,0.0)
	w.set_anchor(edge_in[0],edge_in[1])
	ck(large_source.render_snapshot(edge_in[0],edge_in[1],2000,48)==prior(w,large_c,edge_in[0],edge_in[1],2000,48) and large_source.render_snapshot(edge_in[0],edge_in[1],2000,48).rows.size()==1,"maximum footprint center just inside exact bound")
	w.set_anchor(edge_out[0],edge_out[1])
	ck(large_source.render_snapshot(edge_out[0],edge_out[1],2000,48)==prior(w,large_c,edge_out[0],edge_out[1],2000,48) and large_source.render_snapshot(edge_out[0],edge_out[1],2000,48).rows.is_empty(),"maximum footprint center just outside preserves old exact semantics")
	# Generic non-sphere fixture does not share the Cartesian metric contract,
	# so the fallback scans exact distances while still limiting scalar rows.
	var generic=GenericFixture.new();var gp=Production.new(catalog);var gc=Construction.new()
	ck(gc.configure(generic,gp,defs),"generic non-sphere fixture owner")
	ck(gc.place("BLD-000001",0.0,0.0,0).ok and gc.place("BLD-000001",0.0,0.000001,0).ok,"generic actual plans")
	var gs:=Source.new();ck(gs.configure(generic,gc),"generic owner binding")
	ck(gs.render_snapshot(0,0,2000,48)==prior(generic,gc,0,0,2000,48),"generic nonmetric exact fallback parity")
	# Worst-case single local settlement at the existing full 1024-record cap:
	# no broad-phase can skip visible centers; prove exact top-48 without
	# copying/sorting every scalar record, and report actual host observation.
	var dense_p=Production.new(catalog);var dense_c=Construction.new()
	ck(dense_c.configure(w,dense_p,defs),"fully local settlement owner")
	for i in 1024:
		var q:Array=w.geodesic(.91,-2.3,float(i%32-15)*8.0,float(i/32-15)*8.0)
		if not dense_c.place("BLD-000001",q[0],q[1],0).ok:
			ck(false,"genuine fully local placement "+str(i));quit(1);return
	ck(dense_c.instance_count()==1024,"fully local 1024 genuine accepted plans")
	var dense_source:=Source.new();ck(dense_source.configure(w,dense_c),"fully local source")
	var dense_old_calls:=0;var dense_new_calls:=0;var dense_old_us:=0;var dense_new_us:=0
	for i in 12:
		var q:Array=w.geodesic(.91,-2.3,float(i%4-2)*11.0,float(i/4-1)*13.0)
		w.set_anchor(q[0],q[1])
		w.distance_calls=0;var t:=Time.get_ticks_usec()
		var a:Dictionary=prior(w,dense_c,q[0],q[1],420,48)
		dense_old_us+=Time.get_ticks_usec()-t;dense_old_calls+=w.distance_calls
		w.distance_calls=0;t=Time.get_ticks_usec()
		var b:Dictionary=dense_source.render_snapshot(q[0],q[1],420,48)
		dense_new_us+=Time.get_ticks_usec()-t;dense_new_calls+=w.distance_calls
		ck(a==b and b.rows.size()==48,"fully local 1024 exact top-48 parity "+str(i))
	ck(dense_old_calls==dense_new_calls,"dense local case honestly evaluates all visible candidates")
	# Stationary camera reuse is only ID/distance selection. A later
	# complete-day work change must project fresh actual status, and a
	# separate cancellation must invalidate membership.
	var accepted_record_count:=c.instance_count()
	var stationary:=source.render_snapshot(dense_lat,dense_lon,2000,48)
	w.distance_calls=0
	var repeated:=source.render_snapshot(dense_lat,dense_lon,2000,48)
	ck(repeated==stationary and w.distance_calls==repeated.rows.size(),"identical camera center reuses bounded nearest IDs")
	var selected_id:String=stationary.rows[0].id
	ck(c.set_crew(selected_id,0).ok,"real worker reassignment does not alter occupied center")
	w.distance_calls=0
	var unchanged:=source.render_snapshot(dense_lat,dense_lon,2000,48)
	ck(unchanged==stationary and w.distance_calls==unchanged.rows.size(),"nonspatial work change keeps exact nearest selection")
	ck(c.cancel(selected_id).ok,"cancel actual local selected project")
	w.distance_calls=0
	var membership:=source.render_snapshot(dense_lat,dense_lon,2000,48)
	ck(not membership.rows.any(func(r):return r.id==selected_id) and w.distance_calls>membership.rows.size() and membership==prior(w,c,dense_lat,dense_lon,2000,48),"actual cancellation invalidates nearest membership")
	# Fresh projection after work is not a cached row, even with the same
	# camera. Use the independent dense owner so prior save parity is intact.
	var dense_point:Array=w.geodesic(.91,-2.3,0.0,0.0)
	w.set_anchor(dense_point[0],dense_point[1])
	var active_before:=dense_source.render_snapshot(dense_point[0],dense_point[1],420,48)
	var active_id:String=active_before.rows[0].id
	for resource in defs.records[0].stages[0].materials:
		ck(dense_p.credit_external(resource,int(defs.records[0].stages[0].materials[resource]),"fixture:stationary-progress:"+str(resource)),"finite actual material")
	# Clear the initial planned crew, then target the selected local ID.
	for r in dense_c.list_instances():
		if int(r.crew)>0:ck(dense_c.set_crew(r.id,0).ok,"release initial fixture crew")
	ck(dense_c.set_crew(active_id,1).ok and dense_c.advance_budget(1,2048).ok,"actual work stage advances")
	w.distance_calls=0
	var active_after:=dense_source.render_snapshot(dense_point[0],dense_point[1],420,48)
	ck(active_after.rows[0].id==active_id and active_after.rows[0].labor_progress_bp>active_before.rows[0].labor_progress_bp and w.distance_calls==active_after.rows.size(),"cached nearest IDs never cache stale building progress")
	print("DENSE_LOCAL_BUILDING_QUERY records=",dense_c.instance_count()," queries=12 old_calls=",dense_old_calls," indexed_calls=",dense_new_calls," old_usec=",dense_old_us," indexed_usec=",dense_new_us)
	print("LOCAL_BUILDING_VIEW_QUERY checks=",checks," failures=",failures," accepted_records=",accepted_record_count," remaining_after_cancel=",c.instance_count()," old_calls=",old_calls," indexed_calls=",new_calls," old_usec=",old_us," indexed_usec=",new_us," dense_cap=48")
	quit(1 if failures else 0)
