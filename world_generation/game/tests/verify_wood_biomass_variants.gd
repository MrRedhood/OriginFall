extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-000147", "BLD-000148", "BLD-000491", "BLD-000492", "BLD-000493", "BLD-000494", "BLD-000495", "BLD-000496", "BLD-000498", "BLD-000499", "BLD-000459", "BLD-000469", "BLD-000479", "BLD-000489", "BLD-006061", "BLD-006066"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "WOOD_BIOMASS_CORK_QA"
func build_workers()->int:return 1
func build_deadline()->int:return 190
