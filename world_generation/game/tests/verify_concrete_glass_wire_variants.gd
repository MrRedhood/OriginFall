extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["PBL-000156", "BLD-000279", "BLD-000289", "BLD-005786", "BLD-005796", "PBL-000154", "BLD-006496", "PBL-000152"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "CONCRETE_GLASS_WIRE_QA"
func build_workers()->int:return 1
func test_era()->String:return "Modern"
func era_day()->int:return 210
func build_deadline()->int:return 265
