extends SceneTree
const Planet=preload("res://planet_world.gd")
const Frame=preload("res://game/scripts/originai_local_coordinate_frame.gd")
const TerrainAudit=preload("res://game/scripts/originai_terrain_sample_audit.gd")
const Projector=preload("res://game/scripts/originai_resource_view.gd")
const Catalog=preload("res://production_catalog.gd")
var checks:=0
var failures:=0
func ck(ok:bool,name:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(name)
func _initialize()->void:
	var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://verification/integration/native_spatial_snapshot.json"))
	ck(raw is Dictionary and raw.schema==1 and raw.before_hash==raw.after_hash and raw.stocks.size()==2 and raw.chunks.size()==25,"Actual native snapshot; read-only state hash unchanged")
	if not raw is Dictionary:quit(1);return
	var catalog:=Catalog.new()
	ck(catalog.valid,"Actual production catalog")
	for s in raw.stocks:
		# JSON numbers in u32 range are exactly representable; convert only
		# after validating integral values at this fixture boundary.
		var items:Array=[]
		var goods:Array=[]
		for v in s.raw:
			ck(Frame._integer(v,0,4294967295),"Lossless native raw quantity")
			items.append(int(v))
		for v in s.goods:
			ck(Frame._integer(v,0,4294967295),"Lossless native processed quantity")
			goods.append(int(v))
		var view:=Projector.project(s.scope,s.owner_id,int(s.completed_day),items,goods,catalog)
		ck(view.ok and view.rows.size()==21 and view.owner_id==s.owner_id and view.scope==s.scope,"Actual entity/settlement stocks projected")
		if not view.ok:continue
		ck(view.rows[2].native_key=="originai.v20.raw.wood" and view.rows[2].native_amount==(1 if s.scope=="entity" else 2),"Exact native gather/deposit outcome, no fabricated units")
		ck(not view.transactions_supported and not view.authoritative,"Never credits local inventory")
		for row in view.rows:
			ck(not row.has("resource_id") and row.missing_catalog_ids.is_empty(),"No false canonical alias; actual catalog links verified")
	var planet:=Planet.new()
	ck(planet.new_world(int(raw.native_seed_u64)),"Actual same numeric seed generated spherical planet")
	if planet.atlas.is_empty():quit(1);return
	var anchor:Array=[]
	for y in range(100,400):
		if not anchor.is_empty():break
		for x in Planet.WIDTH:
			var c:=Vector2i(x,y)
			var f:=planet.field(c)
			if f.biome!=4 or f.ocean!=0:continue
			var geo:=planet.center(c)
			if planet.sample(geo[0],geo[1],0).water=="none":
				anchor=geo;break
	ck(not anchor.is_empty(),"Real dry grassland anchor")
	if anchor.is_empty():quit(1);return
	var frame:=Frame.new()
	var d:=Frame.describe(planet,raw.world_key,raw.native_seed_u64,Vector2i.ZERO,anchor[0],anchor[1],1280)
	ck(frame.bind(planet,d,raw.world_key,raw.native_seed_u64),"Actual fixture frame bound")
	var result:=TerrainAudit.inspect(planet,frame,raw,0)
	ck(result.ok and result.sample_count==125 and result.chunks.size()==25,"25 actual native chunk receipts sampled at 125 real planet cell centres")
	if result.ok:
		ck(not result.terrain_equivalence_verified and not result.movement_authorized,"Never promotes sample agreement to full terrain equivalence")
		ck(result.mismatched_chunks>0,"Matching seed and dry anchor still do not align native terrain")
		print("TERRAIN AUDIT compared_chunks=",result.chunks.size()," samples=",result.sample_count," mismatched=",result.mismatched_chunks," mixed_samples=",result.mixed_originfall_samples," atlas=",planet.atlas_hash()," frame=",frame.fingerprint())
		var report:=FileAccess.open("user://native_spatial_terrain_audit.json",FileAccess.WRITE)
		if report!=null:
			# Vectors are diagnostic strings in this report, not an authoritative save.
			report.store_string(JSON.stringify(result,"  "));report.close()
	var malformed:Dictionary=raw.duplicate(true)
	malformed.chunks[0].travel_cost=9
	ck(not TerrainAudit.inspect(planet,frame,malformed,0).ok,"Invalid native terrain receipt rejected")
	malformed=raw.duplicate(true);malformed.chunks[1]=malformed.chunks[0]
	ck(not TerrainAudit.inspect(planet,frame,malformed,0).ok,"Duplicate chunk rejected")
	malformed=raw.duplicate(true);malformed.chunks[0].x=100
	ck(not TerrainAudit.inspect(planet,frame,malformed,0).ok,"Out-of-frame chunk rejected")
	malformed=raw.duplicate(true);malformed.world_key="other"
	ck(not TerrainAudit.inspect(planet,frame,malformed,0).ok,"Foreign world rejected")
	planet.world_seed+=1
	ck(not TerrainAudit.inspect(planet,frame,raw,0).ok,"Changed geography binding rejected")
	print("NATIVE SPATIAL SNAPSHOT checks=",checks," failures=",failures)
	quit(1 if failures else 0)
