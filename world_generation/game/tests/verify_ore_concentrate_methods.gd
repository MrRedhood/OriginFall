extends "res://game/tests/verify_manual_workshop_variants.gd"
func variant_ids()->Array:return ["BLD-000201", "BLD-000211", "BLD-000202", "BLD-000212", "BLD-000204", "BLD-000268", "BLD-000255"]
func legacy_test_id(ids:Array)->String:return str(ids[0])
func result_marker()->String:return "ORE_CONCENTRATE_METHODS_QA"
func build_workers()->int:return 1
func build_deadline()->int:return 185
