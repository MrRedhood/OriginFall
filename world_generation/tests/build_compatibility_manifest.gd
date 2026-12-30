extends SceneTree
const ANCESTORS={"res://tests/fixtures/production_catalog_364.json":[364,"032a1f127a2531c7b76b74d6687bc2ccf9519533e9c7d968f69ffd6eb7f3b20e"],"res://tests/fixtures/production_catalog_457.json":[457,"389a5a40d7d250843e6fe6a47c209342ffcc2e9e1e731e5b4bb63aa296cddafb"],"res://tests/fixtures/production_catalog_461.json":[461,"64a1afe52c90fe22408774aa720a9c556f7b9c3548aaf85157219b6235b1fdca"],"res://tests/fixtures/production_catalog_464.json":[464,"75566e7d4061767d5a18ff68d987c4046d02088a81980f208b32ece54c9f8007"],"res://tests/fixtures/production_catalog_476.json":[476,"18787437020468c473e401786cdf098a10b834d6a7206fcf18cc7b0e1c1342e4"],"res://tests/fixtures/production_catalog_484.json":[484,"2a458afba0a442713b520af10eb98e245d24afb1e2c14804d6ab5df947ef40fd"],"res://tests/fixtures/production_catalog_490.json":[490,"869f9f79e1968fff5d0886600f7b76c8a9c2ace2d7f26343b561e4cceb95bafc"],"res://tests/fixtures/production_catalog_500.json":[500,"52bd9e0f76f67ae8b678cc3188ac605d5fe66b657fff4eb8c13c566c73489651"],"res://tests/fixtures/production_catalog_505.json":[505,"24a503474a0a033a22c6706c21d411c1422e2ca9ba3edd9bec8f11ab52bfbf76"],"res://tests/fixtures/production_catalog_512.json":[512,"9e443bba47fa0e9b0dad819498f979f530db7707e7d70b3cb4056b5715675a94"],"res://tests/fixtures/production_catalog_519.json":[519,"ee5901d76ea8a753b0904b8ed3316e617635e2c271af774be8317b754a3ec071"],"res://tests/fixtures/production_catalog_522.json":[522,"2c1c439d558f8d8ba4aa3d221a9836383c6226af91d9a23fc21fcfb3f91f4df9"],"res://tests/fixtures/production_catalog_652.json":[652,"a3f9f90143c1cfdc85df75944544968ac25a515cc645f6413a8b573c2c1fe272"],"res://tests/fixtures/production_catalog_682.json":[682,"0e0c19ebd8f293deb172ae6bfe9c19b073fcba1e54ff30cd9a95160a22abd787"],"res://tests/fixtures/production_catalog_683.json":[683,"07b70fb3b498c42768dec33ac6d6a01300fab895719e17b883c0b7901e27dded"],"res://tests/fixtures/production_catalog_742.json":[742,"3bf1f6571db60cebf8dbbf97dbda991e828f1c9c68824f8a0c0a1496bff1832f"],"res://tests/fixtures/production_catalog_787.json":[787,"6fdfee2a8157702bf34faee8aac0e3e725566b907fa94fd2f2025214f9db635b"],"res://tests/fixtures/production_catalog_789.json":[789,"0734f85d0b1d4286d153d44cc69b5fb391e4ee8e765760b547ad10e310b355a5"],"res://tests/fixtures/production_catalog_800.json":[800,"877bb1505a7a97996d7b7e115fcd01ea330e173fa63b693862cadaa61893c934"],"res://tests/fixtures/production_catalog_842.json":[842,"a7932d9cd5bb77c3917d7569d28b43bbaecb914e76e4cb09fe4adadf418ed13d"]}
const OUT="res://data/production_compatibility.json"
const Compatibility=preload("res://production_compatibility.gd")
func _initialize()->void:
	var snapshots:Array=[]
	for path in ANCESTORS:
		var expected:Array=ANCESTORS[path]
		var old=JSON.parse_string(FileAccess.get_file_as_string(path))
		if not old is Dictionary or FileAccess.get_sha256(path)!=expected[1] or old.recipes.size()!=expected[0]:quit(1);return
		snapshots.append({"digest":expected[1],"catalog":old})
	var manifest:=Compatibility.build(snapshots)
	if manifest.is_empty():push_error("Non-additive or oversized historical catalog");quit(1);return
	var f=FileAccess.open(OUT,FileAccess.WRITE)
	if f==null:quit(1);return
	f.store_string(JSON.stringify(manifest,"",true,true));f.close()
	print("Compatibility manifest ",FileAccess.get_sha256(OUT)," ancestors ",manifest.ancestors.size()," bytes ",FileAccess.get_file_as_string(OUT).to_utf8_buffer().size())
	quit(0)
