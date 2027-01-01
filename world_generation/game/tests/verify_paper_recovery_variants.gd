extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-006501","BLD-006971"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "PAPER_RECOVERY_VARIANTS_QA"
func test_era()->String:return "Modern"
func era_day()->int:return 210
func build_deadline()->int:return 250
