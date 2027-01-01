extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-000257", "BLD-000277", "BLD-000287", "BLD-000258", "BLD-000268", "BLD-000278", "BLD-000288", "BLD-000259", "BLD-000269", "BLD-005771", "BLD-000281"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "LIME_GYPSUM_CLINKER_QA"
func build_workers()->int:return 1
func test_era()->String:return "Modern"
func era_day()->int:return 210
func build_deadline()->int:return 265
