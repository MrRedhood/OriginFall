extends SceneTree
const Campus=preload("res://game/scripts/campus_catalog.gd")
const Presenter=preload("res://game/scripts/building_presenter.gd")
const Visuals=preload("res://game/scripts/resource_visuals.gd")
const Profiles=preload("res://game/scripts/asset_profiles.gd")
const ProfilePanel=preload("res://game/scripts/asset_profile_panel.gd")
const PACK="Dedicated_Campuses_001.glb"
const ICONS="dedicated_campus_exteriors_001.png"
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")

# Test-only reproduction of the original catalog expansion, before bespoke art.
# Its exact canonical dictionary must remain unchanged for existing saves.
func legacy_expand(base:Dictionary)->Dictionary:
	var by_id:Dictionary={}
	for row in base.records:by_id[row.id]=row
	var catalog:=base.duplicate(true)
	var prefixes:Array=catalog.get("compatible_prefix_counts",[])
	prefixes.append(base.records.size());catalog.compatible_prefix_counts=prefixes
	for i in Campus.NAMES.size():
		var id:="BLD-%06d" % (910001+i)
		var kit:="BLD-%06d" % Campus.KITS[i]
		var campus:Dictionary=by_id[kit].duplicate(true)
		campus.id=id;campus.name=Campus.NAMES[i];campus.role="civic";campus.capacity=8;campus.workstation_tags=[]
		campus.notes="Dedicated science workplace" if i==14 else "Dedicated magical workplace"
		campus.stages.append({"name":"Laboratory fittings" if i==14 else "Inscribed focus","labor_hours":16+i,"materials":{"river_pebble":12,"oak_branch":4}})
		catalog.records.append(campus)
	return catalog

class ViewSource extends RefCounted:
	var defs:Array=[]
	var rows:Array=[]
	func visual_catalog()->Dictionary:
		return {"ok":true,"version":1,"world_seed":"72","definitions":defs.duplicate(true)}
	func render_snapshot(_lat:float,_lon:float,_distance:float,_limit:int)->Dictionary:
		return {"ok":true,"version":1,"world_seed":"72","rows":rows.duplicate(true)}

func triangles(mesh:Mesh)->int:
	var count:=0
	for i in mesh.get_surface_count():
		var arrays=mesh.surface_get_arrays(i)
		count+=arrays[Mesh.ARRAY_INDEX].size()/3
	return count

func actual_meshes(n:Node,found:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		var name:=str(n.name)
		# Same safe normalization used in the actual renderer for importer names.
		if name.begins_with("BLD_"):name="BLD-"+name.substr(4)
		found[name]=n
	for child in n.get_children():actual_meshes(child,found)

func _fixture(env_name:String,rel:String)->Dictionary:
	var path:=OS.get_environment(env_name)
	if path.is_empty():path=ProjectSettings.globalize_path("res://").path_join("../docs/assets/"+rel)
	var d=JSON.parse_string(FileAccess.get_file_as_string(path))
	return d if d is Dictionary else {}

func run()->void:
	var art:=_fixture("CAMPUS_ART_QA","dedicated_campus_exteriors_manifest.json")
	var icon_evidence:=_fixture("CAMPUS_ICON_QA","dedicated_campus_exteriors_icon_manifest.json")
	ck(art.get("records",[]).size()==15 and icon_evidence.get("records",[]).size()==15,"verified exact QA fixtures")
	if art.is_empty() or icon_evidence.is_empty():quit(1);return
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/building_definitions.json"))
	var expanded:Dictionary=Campus.expand(base)
	var old:=legacy_expand(base)
	ck(expanded.records.size()==110 and expanded==old,"exact gameplay definition dictionary unchanged")
	ck(JSON.stringify(expanded).sha256_text()==JSON.stringify(old).sha256_text(),"exact historical save fingerprint unchanged")
	var by_id:Dictionary={}
	for d in expanded.records:by_id[d.id]=d
	var visual_index=JSON.parse_string(FileAccess.get_file_as_string("res://game/data/campus_visual_manifest.json"))
	ck(FileAccess.get_sha256("res://game/building_assets/"+PACK)==visual_index.packs[0].sha256,"exact staged runtime GLB SHA")
	var scene=load("res://game/building_assets/"+PACK) as PackedScene
	ck(scene!=null,"actual Godot imported pack")
	if scene==null:quit(1);return
	var pack:=scene.instantiate()
	var found:Dictionary={};actual_meshes(pack,found)
	ck(found.size()==75,"all 75 actual independent mesh nodes")
	var src:=ViewSource.new()
	for r in art.records:
		var d:Dictionary=by_id[r.id]
		ck(Campus.is_campus(r.id) and Campus.visual_id(r.id)==r.id and Campus.visual_pack(r.id,str(d.pack_file))==PACK,"exact original campus override "+r.id)
		ck(d.width_m==r.width_m and d.depth_m==r.depth_m and d.site_width_m==r.site_width_m and d.site_depth_m==r.site_depth_m,"inherited gameplay footprint preserved "+r.id)
		ck(d.pack_file!=PACK,"historic construction pack reference retained "+r.id)
		for role in r.runtime_mesh_roles:
			var expected:Dictionary=r.runtime_mesh_roles[role]
			var ob=found.get(expected.node)
			ck(ob is MeshInstance3D,"actual named role "+expected.node)
			if not ob is MeshInstance3D:continue
			ck(ob.position.is_zero_approx(),"runtime origin "+expected.node)
			ck(triangles(ob.mesh)==int(expected.triangles),"exact imported triangles "+expected.node)
			var aabb:AABB=ob.mesh.get_aabb()
			ck(aabb.position.y>=-.002 and absf(aabb.position.x)<=float(r.site_width_m)/2+.003 and absf(aabb.end.x)<=float(r.site_width_m)/2+.003 and absf(aabb.position.z)<=float(r.site_depth_m)/2+.003 and absf(aabb.end.z)<=float(r.site_depth_m)/2+.003,"exact ground/site bounds "+expected.node)
			var mat:=ob.mesh.surface_get_material(0) as StandardMaterial3D
			ck(ob.mesh.get_surface_count()==1 and mat!=null and mat.vertex_color_use_as_albedo and mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null,"one actual PBR material with both textures "+expected.node)
		src.defs.append({"id":r.id,"pack_file":d.pack_file,"mesh_roles":d.mesh_roles,"state_mesh_proxy":false})
		src.rows.append({"id":"BUILD-"+r.id.right(3),"definition_id":r.id,"status":"complete","condition":10000,"distance_m":25.0,"position":[float(src.rows.size()*8),0.0,0.0],"orientation_deg":90})
	pack.free()
	ck(not Campus.is_campus("BLD-910016") and Campus.visual_pack("BLD-000004","Primitive_Shelters_001.glb")=="Primitive_Shelters_001.glb","unknown and existing asset unchanged")
	var presenter:=Presenter.new();root.add_child(presenter)
	ck(presenter.bind_source(src),"actual presenter binds visual-only campus provider")
	var result:Dictionary={}
	for _frame in range(180):
		result=presenter.refresh(0.0,0.0,800.0)
		if int(result.get("unresolved",1))==0 and int(result.get("visible",0))==15:break
		await create_timer(.01).timeout
	ck(result.get("ok",false) and result.get("unresolved")==0 and result.get("visible")==15 and result.get("cached_packs")==1 and result.get("failed_packs",{}).is_empty(),"actual lazy presenter loads exactly one campus pack")
	for role in ["R0","R1","R2","frame","damaged"]:
		for row in src.rows:
			row.status="building" if role=="frame" else "complete"
			row.condition=1800 if role=="damaged" else 10000
			row.distance_m=25.0 if role in ["R0","frame","damaged"] else (220.0 if role=="R1" else 520.0)
		result=presenter.refresh(0.0,0.0,800.0);ck(result.get("unresolved")==0,"actual state transition "+role)
		var snapshot:=presenter.view_snapshot()
		for row in src.rows:
			ck(snapshot.meshes[row.id].mesh==row.definition_id+"_"+role and snapshot.meshes[row.id].orientation_deg==90,"exact state mesh and orientation "+row.definition_id+" "+role)
			var actor:=presenter.get_node_or_null(row.id)
			ck(actor!=null and actor.get_node_or_null("CampusBeacon")!=null and actor.get_node("CampusBeacon").visible==(role not in ["frame","damaged"]),"existing campus animation visibility "+row.definition_id+" "+role)
	var picks:=presenter.inspection_candidates();ck(picks.size()==15,"all campus exteriors independently tap-selectable")
	var ids:Dictionary={}
	for pick in picks:ids[pick.asset]=true
	ck(ids.size()==15,"tap selection preserves exact campus ID")
	presenter.queue_free();await process_frame
	# Actual resource icon atlas and profiles.
	var v:=Visuals.new();var profiles:=Profiles.new()
	var panel:=ProfilePanel.new();root.add_child(panel)
	var icon_by_id:Dictionary={}
	for row in icon_evidence.records:icon_by_id[row.id]=row
	ck(FileAccess.get_sha256("res://game/resource_icons/"+ICONS)==icon_evidence.atlas_sha256,"actual exact icon atlas checksum")
	var tex:AtlasTexture=v.asset_icon(art.records[0].id) as AtlasTexture
	ck(tex!=null and tex.atlas.get_size()==Vector2(800,480),"actual imported icon atlas dimensions")
	if tex==null:quit(1);return
	var pixels:=tex.atlas.get_image();pixels.convert(Image.FORMAT_RGBA8)
	var hashes:Dictionary={}
	for r in art.records:
		var row:Dictionary=icon_by_id[r.id]
		var bound:Dictionary=v.index.assets.get(r.id,{})
		ck(bound.get("pack")==ICONS and bound.get("asset_id")==r.id and bound.get("rect")==row.rect,"exact dedicated icon binding "+r.id)
		var actual:=v.asset_icon(r.id) as AtlasTexture
		var rect:=Rect2(float(row.rect[0]),float(row.rect[1]),160,160)
		ck(actual!=null and actual.region==rect and actual.get_size()==Vector2(160,160),"exact actual icon slice "+r.id)
		var data:=pixels.get_region(Rect2i(int(rect.position.x),int(rect.position.y),160,160)).get_data()
		for i in range(0,data.size(),4):
			if data[i+3]<255:data[i]=0;data[i+1]=0;data[i+2]=0
		var hasher:=HashingContext.new();hasher.start(HashingContext.HASH_SHA256);hasher.update(data);var digest:=hasher.finish().hex_encode()
		ck(digest==row.coverage_and_opaque_rgba_sha256 and not hashes.has(digest),"unique exact imported source icon pixels "+r.id)
		hashes[digest]=true
		var inspected:=profiles.inspect(r.id)
		ck(inspected.get("asset_id")==r.id and inspected.get("name")==r.name and panel.open_profile(inspected),"actual asset profile + exact dedicated icon "+r.id)
		ck(panel.icon.visible and panel.icon.texture is AtlasTexture and panel.icon.texture.region==rect,"actual tap profile shows correct custom tile "+r.id)
	ck(hashes.size()==15 and v.order.size()==1 and profiles.cache_count()==1,"bounded one atlas/shard, 15 unique icons")
	var searched:=0
	for row in profiles.reference_rows():
		if row[0] in ids:searched+=1
	ck(searched==15,"all new campus entries visible in world guide profile search")
	ck(v.asset_icon("BLD-910016")==null,"unknown campus cannot acquire generic icon")
	panel.queue_free();await process_frame
	print("CAMPUS_DEDICATED_VISUALS checks=",checks," failures=",failures," ids=15 roles=75 icons=15")
	quit(1 if failures else 0)
