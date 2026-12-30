extends SceneTree
const Lights=preload("res://game/scripts/city_outdoor_lighting_catalog.gd")
const Service=preload("res://game/scripts/city_outdoor_lighting.gd")
const Catalog=preload("res://production_catalog.gd")
const Construction=preload("res://game/scripts/building_construction.gd")
const Production=preload("res://production_engine.gd")
const Session=preload("res://game/scripts/independent_session.gd")
const Research=preload("res://game/scripts/settlement_research.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Art=preload("res://game/ui/colony_art.gd")
class FixtureWorld:
	extends RefCounted
	var world_seed:=764
	var radius:=892062058.076
	var anchor_height:=10.0
	var side_length_m:=1500000
	func virtual_contract()->String:return "originfall.virtual_square.v2"
	func global_meters(lat:float,lon:float)->Array:return [lon*radius+750000,750000-lat*radius]
	func from_global_meters(x:float,z:float)->Array:return [(750000-z)/radius,(x-750000)/radius]
	func geodesic(lat:float,lon:float,east:float,north:float)->Array:return [lat+north/radius,lon+east/radius]
	func assess_site(_lat:float,_lon:float,_footprint:float,_day:int)->Dictionary:
		return {"result":"suitable","slope_degrees":0.0,"submerged":false,"soil":"loam","water_distance_m":100.0,"landform":"plain","hazards":[]}
	func sample(_lat:float,_lon:float,_day:int)->Dictionary:
		return {"height":10.0,"water":"none","soil_moisture":0.4,"biome":4,"climate":{}}
	func distance_m(a:float,b:float,c:float,d:float)->float:return sqrt(pow(a-c,2)+pow(b-d,2))*radius
	func local_xy(lat:float,lon:float)->Array:return [lon*radius,-lat*radius]
var checks:=0
var failures:=0
var max_triangles:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL "+msg)
func _initialize()->void:call_deferred("run")
func advance(owner,stock,lighting,day:int,budget:int)->bool:
	for i in 100000:
		var r:Dictionary=owner.advance_budget(day,budget)
		if not r.ok:return false
		if not r.pending:break
	for i in 100000:
		var r:Dictionary=stock.advance_budget(day*24,budget)
		if r.complete:break
	return lighting.advance_day(day).ok
func run()->void:
	var catalog:=Catalog.new()
	ck(catalog.valid,"actual resource/recipe catalog")
	var oil_recipe:=catalog.recipe("press_sesame_seed")
	ck(oil_recipe.get("era")=="Bronze Age" and oil_recipe.get("outputs",{}).has("sesame_oil"),"actual oil fuel recipe exists before bottle production")
	ck(Lights.IDS.size()==7 and Lights.source_summary().size()==3 and Lights.audit().size()==62 and Lights.audit().filter(func(a):return a.status=="blocked").size()==55,"exact original source cohort")
	for id in ["LGT-000002","LGT-000008","LGT-000034","LGT-000037","LGT-000051","LGT-000113"]:
		ck(not Lights.has(id) and Lights.mesh(id)==null,"unsupported portable, attached or electric ID denied")
	for id in Lights.IDS:
		var d:=Lights.definition(id)
		ck(d.role=="lighting" and catalog.has_resource(Lights.fuel(id)) and d.get("procedural_outdoor_light")==true,"real finite fuel construction definition")
		for stage in d.stages:
			for res in stage.materials:ck(catalog.has_resource(res),"actual construction material")
		var card:=Lights.picture(id)
		ck(card!=null and card.get_width()==128,"actual authored geometry build card")
		for near in [false,true]:
			for lit in [false,true]:
				var m:=Lights.mesh(id,lit,near)
				ck(m!=null,"actual source-derived original mesh")
				if m==null:continue
				var count:=0;var glow:=0
				for i in m.get_surface_count():
					var ar:=m.surface_get_arrays(i);var vertices:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var indices:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
					count+=indices.size()/3
					var mat:=m.surface_get_material(i) as StandardMaterial3D
					if mat.emission_enabled:glow+=1
					ck(ar[Mesh.ARRAY_NORMAL].size()==vertices.size() and ar[Mesh.ARRAY_COLOR].size()==vertices.size() and ar[Mesh.ARRAY_TEX_UV].size()==vertices.size() and indices.size()%3==0,"source vertex/normals/UV/index bindings preserved")
					for n in range(0,indices.size(),3):
						var a:=vertices[indices[n]];var b:=vertices[indices[n+1]];var c:=vertices[indices[n+2]]
						ck(a.is_finite() and b.is_finite() and c.is_finite() and (b-a).cross(c-a).length_squared()>1e-16,"nondegenerate actual source triangle")
				max_triangles=maxi(max_triangles,count)
				ck(count<=800 and count>0 and (glow>0)==lit,"bounded exact mesh and emissive only when lit")
				var aabb:=m.get_aabb()
				ck(aabb.size.x<=d.site_width_m+.001 and aabb.size.z<=d.site_depth_m+.001 and absf(aabb.position.y)<.012,"measured original site envelope")
	if "--data-only" in OS.get_cmdline_user_args():
		print("CITY_OUTDOOR_LIGHT_DATA checks=",checks," failures=",failures," max_triangles=",max_triangles);quit(1 if failures else 0);return
	var world:=FixtureWorld.new();var session:=Session.new()
	ck(session.configure(world),"actual V2 integrated catalog")
	var defs:Dictionary=session.definitions
	ck(defs.records.size()>=688 and 681 in defs.compatible_prefix_counts,"exact 681 predecessor prefix retained")
	for i in Lights.IDS.size():ck(defs.records[681+i].id==Lights.IDS[i],"exact appended lighting identity order")
	var predecessor:=defs.duplicate(true)
	predecessor.records.resize(681)
	predecessor.compatible_prefix_counts=predecessor.compatible_prefix_counts.filter(func(n):return int(n)<681)
	var before_owner:=Construction.new();var after_owner:=Construction.new();var empty_stock:=Production.new(catalog)
	ck(before_owner.configure(world,empty_stock,predecessor,0,16) and after_owner.configure(world,empty_stock,defs,0,16) and after_owner.restore(before_owner.snapshot()),"exact preceding construction saves compatible")
	var previous_research:=Research.new();var current_research:=Research.new()
	previous_research.bind(before_owner,catalog,Session.TECHS);current_research.bind(after_owner,catalog,Session.TECHS)
	for key in previous_research.gates:ck(current_research.gates.get(key)==previous_research.gates[key],"historical research gating unchanged")
	ck(not current_research.gates.has(Lights.IDS[0]) and current_research.nodes.get("outdoor_oil_lighting",{}).get("prior")=="outdoor_lighting","starter bonfire and explicit research prerequisites")
	for id in Lights.IDS.slice(1):
		var gate:String=current_research.gates.get(id,"")
		ck(gate in ["outdoor_lighting","outdoor_oil_lighting"] and current_research.nodes[gate].buildings.any(func(r):return r.id==id),"actual research unlock registration")
	var stock:=Production.new(catalog);var owner:=Construction.new();var lighting:=Service.new()
	ck(owner.configure(world,stock,defs,0,16) and lighting.configure(owner,stock),"actual integrated construction and finite fuel owner")
	var instances:Array[String]=[]
	for i in Lights.IDS.size():
		var id:String=Lights.IDS[i];var d:=Lights.definition(id)
		ck(owner.definition(id)==d,"integrated exact lamp definition")
		for stage in d.stages:
			for res in stage.materials:ck(stock.credit_external(res,int(stage.materials[res]),"fixture:lamp:"+id+":"+res),"finite paid construction material")
		var site:=world.from_global_meters(750000.0+i*5,750000.0)
		var p:=owner.place(id,site[0],site[1],0,d.techs,true,d.era)
		ck(p.ok,"actual placed lamp "+id)
		if not p.ok:continue
		var inst:String=p.instance.id;instances.append(inst)
		ck(lighting.state(inst).is_empty() and not lighting.set_enabled(inst,true).ok,"unfinished fixture cannot emit or receive toggle")
		ck(owner.set_crew(inst,1).ok,"one actual worker")
	if instances.size()!=7:quit(1);return
	ck(stock.credit_external("dry_firewood",4,"fixture:wood") and stock.credit_external("sesame_oil",3,"fixture:oil"),"finite fuel acquisition")
	ck(advance(owner,stock,lighting,1,37),"actual paid installation and day one lamp fuel")
	ck(stock.available("dry_firewood")==0 and stock.available("sesame_oil")==0,"all seven real nightly fuel units paid exactly once")
	for inst in instances:
		var st:=lighting.state(inst)
		ck(st.lit and st.funded and st.enabled and stock.reservation(st.receipt_id).status=="consumed","funded actual lit state")
	var presenter:=Presenter.new();root.add_child(presenter);ck(presenter.bind(world,owner),"actual full renderer roster accepts LGT definitions")
	presenter.bind_lighting(lighting)
	ck(presenter.refresh(0,0,200).ok,"actual daylight presentation")
	for inst in instances:
		var row:Dictionary=presenter.view_snapshot().meshes.get(inst,{})
		ck("_off_" in str(row.get("mesh","")) and int(row.get("surface_count",0))==1,"daylight suppresses funded emission")
	presenter.set_lighting_night(true)
	ck(presenter.refresh(0,0,200).ok,"actual night renderer refresh")
	for inst in instances:
		var row:Dictionary=presenter.view_snapshot().meshes.get(inst,{})
		ck("_lit_" in str(row.get("mesh","")) and int(row.get("surface_count",0))==2,"paid lamp actual emissive rendering")
	ck(Art.v1_picture(Lights.IDS[0])!=null,"actual categorized build-menu image")
	ck(not lighting.advance_day(1).ok,"same day duplicate debit denied")
	ck(lighting.set_enabled(instances[0],false).ok and not lighting.state(instances[0]).lit,"manual off immediately disables glow")
	ck(lighting.set_enabled(instances[0],true).ok and lighting.state(instances[0]).lit,"same paid night resume without new debit")
	ck(lighting.set_enabled(instances[0],false).ok,"persist requested disabled")
	ck(presenter.refresh(0,0,200).ok and "_off_" in str(presenter.view_snapshot().meshes.get(instances[0],{}).get("mesh","")),"manual disabled state immediately suppresses nightly renderer")
	presenter.free()
	var saved:Dictionary=JSON.parse_string(JSON.stringify(lighting.snapshot()))
	var restored_stock:=Production.new(catalog);var restored_owner:=Construction.new();var restored:=Service.new()
	ck(restored_stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot()))) and restored_owner.configure(world,restored_stock,defs,0,16) and restored_owner.restore(JSON.parse_string(JSON.stringify(owner.snapshot()))) and restored.configure(restored_owner,restored_stock) and restored.restore(saved,1),"actual paired save restores stock, paid fixtures and toggle")
	ck(not restored.state(instances[0]).enabled and not restored.state(instances[0]).lit and restored.state(instances[1]).lit,"restored requested and funded state")
	var changed:Dictionary=saved.duplicate(true);changed.fuel_receipts.pop_back()
	ck(not restored.restore(changed,1),"omitted consumed fuel receipt rejected")
	changed=saved.duplicate(true);changed.fuel_receipts.append(changed.fuel_receipts[0])
	ck(not restored.restore(changed,1),"duplicated fuel receipt rejected")
	changed=saved.duplicate(true);changed.disabled.append("BUILD-99999999")
	ck(not restored.restore(changed,1),"nonexistent fixture state rejected")
	ck(not restored.restore(null,1),"cannot erase paid fuel history with absent component")
	ck(advance(owner,stock,lighting,2,37) and advance(restored_owner,restored_stock,restored,2,1),"next night advances deterministically without fuel")
	for inst in instances:ck(not lighting.state(inst).lit and not restored.state(inst).lit,"insufficient fuel stays dark")
	ck(lighting.snapshot()==restored.snapshot() and stock.snapshot()==restored_stock.snapshot() and stock.audit().valid,"identical fuel receipts and conserved resources")
	ck(stock.credit_external("dry_firewood",1,"fixture:single") and restored_stock.credit_external("dry_firewood",1,"fixture:single"),"one finite replenishment")
	ck(advance(owner,stock,lighting,3,37) and advance(restored_owner,restored_stock,restored,3,1),"actual next funded night")
	ck(not lighting.state(instances[0]).lit and lighting.state(instances[1]).lit and not lighting.state(instances[2]).lit,"disabled fixture skipped, deterministic eligible order")
	ck(lighting.snapshot()==restored.snapshot() and stock.snapshot()==restored_stock.snapshot() and stock.audit().valid and lighting.expected_reservation_ids().size()==8,"finite receipts and no duplicate consumption")
	print("CITY_OUTDOOR_LIGHT_QA checks=",checks," failures=",failures," fixtures=",instances.size()," receipts=",lighting.expected_reservation_ids().size()," max_triangles=",max_triangles)
	quit(1 if failures else 0)
