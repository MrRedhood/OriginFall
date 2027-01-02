extends SceneTree
## Compact history QA. Synthetic future releases are data-size fixtures only:
## they never enter the actual production catalog or game.
const Catalog=preload("res://production_catalog.gd")
const Production=preload("res://production_engine.gd")
const Cohorts=preload("res://production_compatibility.gd")
const Builder=preload("res://tests/build_compatibility_manifest.gd")
var checks:=0
var failures:=0
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(label)
func _initialize()->void:call_deferred("run")
func json_text(value:Variant)->String:return JSON.stringify(value,"",true,true)
func recipe_map(c:Dictionary)->Dictionary:
	var result:Dictionary={}
	for r in c.recipes:result[r.id]=r
	return result
func advance(e:RefCounted,tick:int,budget:int)->void:
	var loops:=0
	while not e.advance_budget(tick,budget).complete:
		loops+=1
		if loops>10000:check(false,"Unbounded test budget");return
func same(a:Dictionary,b:Dictionary)->bool:
	a=a.duplicate(true);b=b.duplicate(true)
	a.erase("catalog_digest");b.erase("catalog_digest")
	return json_text(a)==json_text(b)
func decoded(m:Dictionary,c:Dictionary,recipes:Dictionary)->Dictionary:
	var raw:=json_text(m)
	return Cohorts.decode(raw,raw.sha256_text(),c,recipes)
func rejected(m:Dictionary,c:Dictionary,recipes:Dictionary,label:String)->void:
	var r:=decoded(m,c,recipes)
	check(r.approved.is_empty() and not r.errors.is_empty(),label)
func write_catalog(path:String,body:Dictionary)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(json_text(body));f.close()
func run()->void:
	var start:=Time.get_ticks_usec()
	var current=Catalog.new()
	var body:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Catalog.PATH))
	var raw:=FileAccess.get_file_as_string(Catalog.COMPAT_PATH)
	var m:Dictionary=JSON.parse_string(raw)
	var recipes:=recipe_map(body)
	var snapshots:Array=[]
	check(current.valid and current.compatibility_errors.is_empty() and raw.sha256_text()==Catalog.COMPAT_SHA256,"Exact pinned current compact history validates")
	check(m.schema==2 and m.ancestors.size()==30 and Builder.ANCESTORS.size()==30 and raw.to_utf8_buffer().size()<120000,"All thirty exact releases including pinned 1072, compact below 120KB")
	for path in Builder.ANCESTORS:
		var c=Catalog.new(path)
		var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
		check(c.valid and c.digest==Builder.ANCESTORS[path][1] and current.accepts_save_digest(c.digest),"Actual exact historical release "+path)
		snapshots.append({"digest":c.digest,"catalog":fixture})
		var expected_ids:=recipe_map(fixture)
		for r in body.recipes:
			check(current.save_recipe_allowed(c.digest,r.id)==expected_ids.has(r.id),"Exact membership for "+path+" recipe "+r.id)
		for id in body.resources:
			check(current.save_resource_allowed(c.digest,id)==fixture.resources.has(id),"Exact membership for "+path+" resource "+id)
	var regenerated:=Cohorts.build(snapshots)
	check(json_text(regenerated)==raw,"Manifest independently rebuilt from all pinned fixtures")
	var decoded_history:=Cohorts.decode(raw,Catalog.COMPAT_SHA256,body,recipes)
	check(decoded_history.approved.size()==30 and decoded_history.approved.has(Builder.ANCESTORS["res://tests/fixtures/production_catalog_1072.json"][1]) and decoded_history.errors.is_empty(),"Exact thirty accepted ancestors including pinned 1072")
	var bad:=m.duplicate(true);bad.ancestors[0].digest="f".repeat(64)
	var tampered:=Cohorts.decode(json_text(bad),Catalog.COMPAT_SHA256,body,recipes)
	check(tampered.approved.is_empty() and not tampered.errors.is_empty(),"Tampered saved digest mapping without repinning rejected")
	check(not current.accepts_save_digest("f".repeat(64)),"Unknown persisted catalog digest rejected")
	bad=m.duplicate(true);bad.ancestors[1].digest=bad.ancestors[0].digest;rejected(bad,body,recipes,"Duplicate history digest rejected even in structural validation")
	bad=m.duplicate(true);bad.groups.recipes[1].ids.append(bad.groups.recipes[0].ids[0]);rejected(bad,body,recipes,"Cross-cohort duplicate rejected")
	bad=m.duplicate(true);bad.groups.resources[0].ids.reverse();rejected(bad,body,recipes,"Unsorted IDs rejected")
	bad=m.duplicate(true);bad.ancestors[3].counts.resources+=1;rejected(bad,body,recipes,"Forged cumulative membership count rejected")
	bad=m.duplicate(true);bad.groups.technologies=[];rejected(bad,body,recipes,"Missing cohort entries rejected")
	bad=m.duplicate(true);bad.contract.schema=[];rejected(bad,body,recipes,"Malformed shared contract rejected")
	bad=m.duplicate(true);bad.groups.resources[0].sha256="not a hash";rejected(bad,body,recipes,"Malformed cohort fingerprint rejected")
	bad=m.duplicate(true);bad.groups.extra=[];rejected(bad,body,recipes,"Unknown group rejected")
	bad=m.duplicate(true);bad.ancestors[0].counts.recipes=Cohorts.MAX_IDS_PER_GROUP+1;rejected(bad,body,recipes,"Oversize count rejected")
	bad=m.duplicate(true);bad.ancestors[0].counts.recipes=1.5;rejected(bad,body,recipes,"Fractional count rejected")
	bad=m.duplicate(true);bad.groups.recipes[0].ids[0]="x".repeat(161);rejected(bad,body,recipes,"Oversize identifier rejected")
	var huge:=" ".repeat(Cohorts.MAX_BYTES+1)
	check(Cohorts.decode(huge,huge.sha256_text(),body,recipes).approved.is_empty(),"Oversized raw data rejected before JSON decode")
	# Actual metadata changes may only invalidate the prefix introducing them
	# and subsequent releases. None of the prior subsets is silently accepted.
	var changed:=body.duplicate(true);changed.resources.camp_dried_wild_forage.uses="altered QA only"
	var h:=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.size()==6 and not h.approved.has(m.ancestors[6].digest) and not h.approved.has(m.ancestors[7].digest) and not h.approved.has(m.ancestors[8].digest) and not h.approved.has(m.ancestors[9].digest) and not h.approved.has(m.ancestors[10].digest),"490 resource mutation rejects 490 and all dependent successors")
	changed=body.duplicate(true);changed.resources.erase("blueberry")
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.is_empty(),"Historical resource removal rejects all ancestors that contained it")
	changed=body.duplicate(true);changed.workstations["BLD-000031"]="altered QA only"
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.is_empty(),"Historical station metadata mutation rejects all")
	changed=body.duplicate(true);changed.workstation_sources["BLD-000031"]="altered QA only"
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.is_empty(),"Historical station source mutation rejects all")
	changed=body.duplicate(true);changed.technologies["food.hearth"]="altered QA only"
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.is_empty(),"Historical technology mutation rejects all")
	changed=body.duplicate(true);changed.source_sha256="f".repeat(64)
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.is_empty(),"Historical source digest mutation rejects all")
	changed=body.duplicate(true)
	for r in changed.recipes:
		if r.id=="camp_dry_blueberry":r.min_hours+=1
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed,recipe_map(changed))
	check(h.approved.size()==7 and not h.approved.has(m.ancestors[7].digest) and not h.approved.has(m.ancestors[8].digest),"500 recipe mutation rejects 500 and 505")
	# Real production from exact 500 before an additive fixture catalog.
	var historic500=Catalog.new("res://tests/fixtures/production_catalog_500.json")
	var p=Production.new(historic500)
	check(p.credit_external("blueberry",12,"fixture:fruit") and p.credit_external("dry_firewood",2,"fixture:fuel") and p.start("camp_dry_blueberry","job:500","BLD-000031",["food.hearth"],1,"Stone Age","station:0"),"500 actual production pending")
	advance(p,24,1)
	var saved:Dictionary=JSON.parse_string(json_text(p.snapshot()))
	var future:=body.duplicate(true)
	# Adds a synthetic catalog resource only, not a new playable recipe.
	var fictional_record:Dictionary=future.resources.blueberry.duplicate(true);fictional_record.id="qa_future_stock";fictional_record.name="QA future fixture stock";future.resources.qa_future_stock=fictional_record
	var path:="user://cohort_future_500_fixture.json";write_catalog(path,future)
	var upgraded=Catalog.new(path);var p2=Production.new(upgraded)
	check(upgraded.valid and upgraded.accepts_save_digest(historic500.digest) and not upgraded.save_resource_allowed(historic500.digest,"qa_future_stock"),"500 exact saved catalog accepted after additive fixture")
	check(p2.restore(saved) and same(p.snapshot(),p2.snapshot()),"500 exact partial production save")
	advance(p,49,1);advance(p2,49,100)
	check(same(p.snapshot(),p2.snapshot()) and p2.audit().valid,"500 deterministic different-budget replay")
	var forgery=Production.new(upgraded)
	check(forgery.credit_external("qa_future_stock",1,"fixture:new"),"Future fixture stock")
	var forged:Dictionary=forgery.snapshot();forged.catalog_digest=historic500.digest
	check(not p2.restore(forged),"Future stock cannot masquerade as 500 save")
	# A real newly introduced forest-workplace receipt must not be
	# accepted as a historical 500-catalog pending job.
	var new_recipe=Production.new(current)
	check(new_recipe.credit_external("oak_branch",8,"fixture:new_camp_feedstock") and new_recipe.start("wood_camp_bundle_oak_branch","fixture:505","BLD-000121",["wood.basic"],1,"Stone Age","station:new_camp"),"New exact forest workplace production fixture")
	var forged_recipe:Dictionary=new_recipe.snapshot();forged_recipe.catalog_digest=historic500.digest
	check(not Production.new(current).restore(forged_recipe),"505 forest recipe cannot masquerade as 500 save")
	# Actual exact 505 historical new-workplace job continuation and
	# newest recipe membership rejection under the earlier catalog.
	var historic505=Catalog.new("res://tests/fixtures/production_catalog_505.json")
	var source505=Production.new(historic505)
	check(source505.credit_external("camp_dried_wild_forage",6,"fixture:505:forage") and source505.credit_external("walnut",3,"fixture:505:nut") and source505.start("forage_hut_pack_walnut","fixture:505:pending","BLD-000130",["food.hearth"],1,"Stone Age","station:old_hut"),"Exact 505 original forest-ration production fixture")
	advance(source505,3,1)
	var migrated505=Production.new(current)
	check(migrated505.restore(JSON.parse_string(json_text(source505.snapshot()))) and same(source505.snapshot(),migrated505.snapshot()),"505 earlier pending job migrates into new catalog")
	advance(source505,12,1);advance(migrated505,12,100)
	check(same(source505.snapshot(),migrated505.snapshot()) and migrated505.audit().valid,"505 exact completed continuation")
	var new512=Production.new(current)
	check(new512.credit_external("sloe",6,"fixture:512:fruit") and new512.credit_external("dry_firewood",1,"fixture:512:fuel") and new512.start("camp_dry_sloe","fixture:512:new","BLD-000031",["food.hearth"],1,"Stone Age","station:hearth"),"512 exact new recipe pending")
	var counterfeit505:Dictionary=new512.snapshot();counterfeit505.catalog_digest=historic505.digest
	check(not Production.new(current).restore(counterfeit505),"505 digest cannot masquerade as 512 recipe")
	var changed_station:=body.duplicate(true);changed_station.workstations["BLD-000121"]="modified QA station"
	h=Cohorts.decode(raw,Catalog.COMPAT_SHA256,changed_station,recipe_map(changed_station))
	check(h.approved.size()==8 and not h.approved.has(historic505.digest) and not h.approved.has(m.ancestors[9].digest) and not h.approved.has(m.ancestors[10].digest),"505 station metadata mutation rejects introducing release and dependent successors")
	var historic512=Catalog.new("res://tests/fixtures/production_catalog_512.json")
	var source512=Production.new(historic512)
	check(source512.credit_external("sloe",6,"fixture:512:prior:fruit") and source512.credit_external("dry_firewood",1,"fixture:512:prior:fuel") and source512.start("camp_dry_sloe","fixture:512:prior","BLD-000031",["food.hearth"],1,"Stone Age","station:prior_hearth"),"Exact 512 prior pending production")
	advance(source512,6,1)
	var migrated512=Production.new(current)
	check(migrated512.restore(JSON.parse_string(json_text(source512.snapshot()))) and same(source512.snapshot(),migrated512.snapshot()),"512 exact pending historical receipt restored")
	advance(source512,48,1);advance(migrated512,48,100)
	check(same(source512.snapshot(),migrated512.snapshot()) and migrated512.audit().valid,"Historical 512 equivalent completed continuation")
	var new519=Production.new(current)
	check(new519.credit_external("common_reed",12,"fixture:519:reed") and new519.start("basket_hut_sort_whole_reed","fixture:519:new","BLD-000118",["fiber.prepare"],1,"Stone Age","station:weave"),"Current dedicated weaving recipe")
	var counterfeit512:Dictionary=new519.snapshot();counterfeit512.catalog_digest=historic512.digest
	check(not Production.new(current).restore(counterfeit512),"512 digest cannot conceal new 519 weaving recipe")
	var historic519=Catalog.new("res://tests/fixtures/production_catalog_519.json")
	var source519=Production.new(historic519)
	check(source519.credit_external("elderberry",6,"fixture:519:prior:fruit") and source519.start("forage_hut_sort_elderberry_seed","fixture:519:prior","BLD-000130",["food.hearth"],1,"Stone Age","station:prior_hut"),"Exact previous processed seed pending work")
	advance(source519,3,1)
	var migrated519=Production.new(current)
	check(migrated519.restore(JSON.parse_string(json_text(source519.snapshot()))) and same(source519.snapshot(),migrated519.snapshot()),"Exact historical 519 pending seed work restored")
	advance(source519,12,1);advance(migrated519,12,100)
	check(same(source519.snapshot(),migrated519.snapshot()) and migrated519.audit().valid,"519 seed receipt continuation equivalent")
	var new522=Production.new(current)
	check(new522.credit_external("river_pebble",12,"fixture:522:pebbles") and new522.start("river_station_grade_pebbles","fixture:522:new","BLD-000162",["stone.aggregate"],1,"Stone Age","station:river"),"Current exact new river workplace route")
	var counterfeit519:Dictionary=new522.snapshot();counterfeit519.catalog_digest=historic519.digest
	check(not Production.new(current).restore(counterfeit519),"519 digest cannot conceal new 522 river route and station")
	check(not current.save_recipe_allowed(historic519.digest,"river_station_grade_pebbles"),"Exact new station recipe never appears in prior 519")
	# Build future-size cohorts: simulated ordered additive release documents.
	# Structural sharing on this test harness keeps fixture copies shallow.
	var size_start:=Time.get_ticks_usec()
	var synthetic:=snapshots.duplicate()
	var next:=body.duplicate(false);next.recipes=body.recipes.duplicate(false);next.resources=body.resources.duplicate(false)
	for revision in range(snapshots.size(),Cohorts.MAX_ANCESTORS):
		next=next.duplicate(false)
		next.recipes=next.recipes.duplicate(false);next.resources=next.resources.duplicate(false)
		for n in range(10):
			var id:="qa_stock_%02d_%02d"%[revision,n]
			var resource:Dictionary=body.resources.blueberry.duplicate(true);resource.id=id;resource.name=id
			next.resources[id]=resource
			var r:Dictionary=body.recipes[-1].duplicate(true);r.id="qa_recipe_%02d_%02d"%[revision,n];r.name=r.id;r.inputs={id:10};next.recipes.append(r)
		synthetic.append({"digest":("synthetic-size-fixture:"+str(revision)).sha256_text(),"catalog":next})
	var expanded:=Cohorts.build(synthetic)
	var build_us:=Time.get_ticks_usec()-size_start
	var expanded_raw:=json_text(expanded)
	check(not expanded.is_empty() and expanded.ancestors.size()==64 and expanded_raw.to_utf8_buffer().size()<Cohorts.MAX_BYTES,"64 simulated additive release manifests remain bounded")
	var decode_start:=Time.get_ticks_usec()
	var expanded_decoded:=Cohorts.decode(expanded_raw,expanded_raw.sha256_text(),next,recipe_map(next))
	var decode_us:=Time.get_ticks_usec()-decode_start
	check(expanded_decoded.approved.size()==64 and expanded_decoded.errors.is_empty(),"64 simulated cohort manifest validates within explicit limit")
	check(expanded_decoded.recipe_ranks["qa_recipe_63_09"]==63 and expanded_decoded.resource_ranks["qa_stock_63_09"]==63,"Exact introduced rank in last cohort")
	var over:=synthetic.duplicate();over.append(synthetic[-1]);check(Cohorts.build(over).is_empty(),"Builder cannot exceed ancestor cap")
	bad=expanded.duplicate(true);bad.ancestors.append(bad.ancestors[-1]);rejected(bad,next,recipe_map(next),"Decoder cannot exceed ancestor cap")
	var nonadditive:=snapshots.slice(0,2);var broken:Dictionary=nonadditive[1].duplicate(true);broken.catalog.resources.erase("blueberry");nonadditive[1]=broken
	check(Cohorts.build(nonadditive).is_empty(),"Generator rejects historical resource removal")
	nonadditive=snapshots.slice(0,2);broken=nonadditive[1].duplicate(true);broken.catalog.recipes[0].min_hours+=1;nonadditive[1]=broken
	check(Cohorts.build(nonadditive).is_empty(),"Generator rejects historical recipe rewrite")
	# Size-only, one hypothetical 11,300-resource target catalog; not a
	# production content claim. The operational catalog remains separate.
	var scale:=body.duplicate(false);scale.resources=body.resources.duplicate(false)
	for n in range(11300-scale.resources.size()):
		var id:="qa_extra_stock_%05d"%n
		scale.resources[id]={"id":id,"name":id,"era":"Stone Age"}
	var scale_manifest:=Cohorts.build([{"digest":"synthetic-large-resource-fixture".sha256_text(),"catalog":scale}])
	var scale_raw:=json_text(scale_manifest)
	var scale_result:=Cohorts.decode(scale_raw,scale_raw.sha256_text(),scale,recipe_map(scale))
	check(not scale_manifest.is_empty() and scale.resources.size()==11300 and scale_result.approved.size()==1 and scale_result.errors.is_empty() and scale_result.resource_ranks.size()==11300,"Size-only 11,300-resource candidate fits bounded manifest")
	print("COHORT_QA checks=",checks," failures=",failures," real_ancestors=",m.ancestors.size()," new_bytes=",raw.to_utf8_buffer().size()," synthetic_ancestors=64 synthetic_bytes=",expanded_raw.to_utf8_buffer().size()," large_resource_fixture_bytes=",scale_raw.to_utf8_buffer().size()," synthetic_build_us=",build_us," synthetic_decode_us=",decode_us," total_us=",Time.get_ticks_usec()-start)
	quit(1 if failures else 0)
