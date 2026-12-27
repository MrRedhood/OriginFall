extends SceneTree
const OLD="res://tests/fixtures/production_catalog_364.json"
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
	var old=JSON.parse_string(FileAccess.get_file_as_string(OLD))
	if not old is Dictionary or FileAccess.get_sha256(OLD)!="032a1f127a2531c7b76b74d6687bc2ccf9519533e9c7d968f69ffd6eb7f3b20e" or old.recipes.size()!=364:quit(1);return
	var fingerprints:Dictionary={}
	for r in old.recipes:fingerprints[r.id]=JSON.stringify(_semantic(r),"",true,true).sha256_text()
	var record={"digest":FileAccess.get_sha256(OLD),"recipe_count":old.recipes.size(),"recipe_fingerprints":fingerprints,"resource_digest":JSON.stringify(old.resources,"",true,true).sha256_text(),"source_digest":old.source_sha256,"schema":int(old.schema),"ledger_unit":old.ledger_unit,"clock_unit":old.clock_unit,"eras":old.eras,"workstations":old.workstations,"workstation_sources":old.workstation_sources,"technologies":old.technologies}
	var manifest={"schema":1,"kind":"verified_additive_ancestors","ancestors":[record]}
	var f=FileAccess.open(OUT,FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(manifest,"",true,true));f.close()
	print("Compatibility manifest ",FileAccess.get_sha256(OUT)," resource fingerprint ",record.resource_digest," ancestors ",manifest.ancestors.size()," recipes ",fingerprints.size())
	quit(0)
