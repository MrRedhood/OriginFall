extends SceneTree
const ANCESTORS={"res://tests/fixtures/production_catalog_364.json":[364,"032a1f127a2531c7b76b74d6687bc2ccf9519533e9c7d968f69ffd6eb7f3b20e"],"res://tests/fixtures/production_catalog_457.json":[457,"389a5a40d7d250843e6fe6a47c209342ffcc2e9e1e731e5b4bb63aa296cddafb"],"res://tests/fixtures/production_catalog_461.json":[461,"64a1afe52c90fe22408774aa720a9c556f7b9c3548aaf85157219b6235b1fdca"],"res://tests/fixtures/production_catalog_464.json":[464,"75566e7d4061767d5a18ff68d987c4046d02088a81980f208b32ece54c9f8007"],"res://tests/fixtures/production_catalog_476.json":[476,"18787437020468c473e401786cdf098a10b834d6a7206fcf18cc7b0e1c1342e4"],"res://tests/fixtures/production_catalog_484.json":[484,"2a458afba0a442713b520af10eb98e245d24afb1e2c14804d6ab5df947ef40fd"],"res://tests/fixtures/production_catalog_490.json":[490,"869f9f79e1968fff5d0886600f7b76c8a9c2ace2d7f26343b561e4cceb95bafc"]}
const OUT="res://data/production_compatibility.json"
const FIELDS=["id","name","inputs","outputs","loss_units","era","tech","workstation","min_hours","labor_hours","max_workers"]
func _semantic(r:Dictionary)->Dictionary:
	var result:Dictionary={}
	for field in FIELDS:
		if field in ["inputs","outputs"]:
			var q:Dictionary={}
			for id in r[field]:q[id]=int(r[field][id])
			result[field]=q
		elif field in ["loss_units","min_hours","labor_hours","max_workers"]:result[field]=int(r[field])
		else:result[field]=r[field]
	return result
func _initialize()->void:
	var records:Array=[]
	var resource_sets:Dictionary={}
	for path in ANCESTORS:
		var expected:Array=ANCESTORS[path]
		var old=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not old is Dictionary or FileAccess.get_sha256(path)!=expected[1] or old.recipes.size()!=expected[0]:quit(1);return
		var fingerprints:Dictionary={}
		for r in old.recipes:fingerprints[r.id]=JSON.stringify(_semantic(r),"",true,true).sha256_text()
		var resource_ids:Array=old.resources.keys();resource_ids.sort()
		var resource_digest:String=JSON.stringify(old.resources,"",true,true).sha256_text()
		if resource_sets.has(resource_digest) and resource_sets[resource_digest]!=resource_ids:quit(1);return
		resource_sets[resource_digest]=resource_ids
		var record={"digest":FileAccess.get_sha256(path),"recipe_count":old.recipes.size(),"recipe_fingerprints":fingerprints,"resource_count":resource_ids.size(),"resource_digest":resource_digest,"source_digest":old.source_sha256,"schema":int(old.schema),"ledger_unit":old.ledger_unit,"clock_unit":old.clock_unit,"eras":old.eras,"workstations":old.workstations,"workstation_sources":old.workstation_sources,"technologies":old.technologies}
		records.append(record)
	var manifest={"schema":1,"kind":"verified_additive_ancestors","ancestors":records,"resource_sets":resource_sets}
	var f=FileAccess.open(OUT,FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(manifest,"",true,true));f.close()
	print("Compatibility manifest ",FileAccess.get_sha256(OUT)," ancestors ",manifest.ancestors.size())
	quit(0)
